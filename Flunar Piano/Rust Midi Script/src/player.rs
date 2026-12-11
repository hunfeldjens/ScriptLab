//! Rate limiting and precisely timed playback

use std::cmp::Ordering;
use std::collections::{BTreeMap, BinaryHeap};

use crate::clock::Clock;
use crate::convert::{build_song_events, Event, Voice};
use crate::midi::{
    send_control_change, send_note_off, send_note_on, send_program_change, MidiOut,
    ALL_NOTES_OFF, ALL_SOUND_OFF,
};
use crate::nbs::Song;
use crate::report::PlaybackReport;
use crate::Result;

pub const RATE_WINDOW_SECONDS: f64 = 1.01;
pub const MAXIMUM_SCHEDULER_LAG_SECONDS: f64 = 0.005;

/// Delays notes so that every 1.01 s window holds at most
/// `maximum_notes_per_second` notes. `None` means no limit
pub fn schedule_events(
    events: &[Event],
    maximum_notes_per_second: Option<usize>,
    report: &mut PlaybackReport,
) -> Vec<(f64, Voice)> {
    let mut scheduled: Vec<(f64, Voice)> = Vec::new();
    let mut previous_time = 0.0f64;
    for event in events {
        let original_time = event.time;
        for voice in &event.voices {
            let mut actual_time = original_time.max(previous_time);
            if let Some(limit) = maximum_notes_per_second.filter(|limit| scheduled.len() >= *limit) {
                let window_start = scheduled[scheduled.len() - limit].0;
                actual_time = actual_time.max(window_start + RATE_WINDOW_SECONDS);
            }
            let delay = actual_time - original_time;
            if delay > 0.000_001 {
                report.rate_delayed_notes += 1;
                report.total_rate_delay_seconds += delay;
            }
            scheduled.push((actual_time, *voice));
            previous_time = actual_time;
        }
    }
    scheduled
}

struct PendingOff {
    at: f64,
    sequence: u64,
    channel: u8,
    midi_note: u8,
}

// Reversed ordering so that BinaryHeap works as a min-heap
impl Ord for PendingOff {
    fn cmp(&self, other: &Self) -> Ordering {
        other
            .at
            .total_cmp(&self.at)
            .then_with(|| other.sequence.cmp(&self.sequence))
    }
}

impl PartialOrd for PendingOff {
    fn partial_cmp(&self, other: &Self) -> Option<Ordering> {
        Some(self.cmp(other))
    }
}

impl PartialEq for PendingOff {
    fn eq(&self, other: &Self) -> bool {
        self.cmp(other) == Ordering::Equal
    }
}

impl Eq for PendingOff {}

type ActiveNotes = BTreeMap<(u8, u8), u64>;

fn release_notes_until(
    output: &mut dyn MidiOut,
    clock: &Clock,
    pending: &mut BinaryHeap<PendingOff>,
    active: &mut ActiveNotes,
    deadline: Option<f64>,
) -> Result<()> {
    while let Some(next) = pending.peek() {
        if deadline.is_some_and(|deadline| next.at > deadline) {
            break;
        }
        let release_time = next.at;
        clock.wait_until(release_time)?;
        while pending.peek().is_some_and(|next| next.at <= release_time + 0.000_001) {
            let entry = pending.pop().expect("peek lieferte einen Eintrag");
            let key = (entry.channel, entry.midi_note);
            if active.get(&key) != Some(&entry.sequence) {
                continue;
            }
            send_note_off(output, entry.channel, entry.midi_note)?;
            active.remove(&key);
        }
    }
    Ok(())
}

fn perform(
    output: &mut dyn MidiOut,
    scheduled: &[(f64, Voice)],
    note_duration_seconds: f64,
    active: &mut ActiveNotes,
    report: &mut PlaybackReport,
) -> Result<()> {
    let clock = Clock::new();
    let started_at = clock.now();
    let mut pending = BinaryHeap::new();
    let mut sequence = 0u64;
    let mut timeline_shift = 0.0;
    let mut current_program: Option<u8> = None;

    let mut index = 0;
    while index < scheduled.len() {
        let at_seconds = scheduled[index].0;
        let group_start = index;
        while index < scheduled.len() && scheduled[index].0 == at_seconds {
            index += 1;
        }
        let voices = &scheduled[group_start..index];

        let mut target_time = started_at + at_seconds + timeline_shift;
        release_notes_until(output, &clock, &mut pending, active, Some(target_time))?;
        let now = clock.now();
        let lag = now - target_time;
        if lag > MAXIMUM_SCHEDULER_LAG_SECONDS {
            timeline_shift += lag;
            target_time = now;
        }
        clock.wait_until(target_time)?;

        // Group by program, keeping the order of first appearance
        let mut by_program: Vec<(u8, Vec<Voice>)> = Vec::new();
        for (_, voice) in voices {
            match by_program.iter_mut().find(|(program, _)| *program == voice.program) {
                Some((_, group)) => group.push(*voice),
                None => by_program.push((voice.program, vec![*voice])),
            }
        }
        for (program, program_voices) in &by_program {
            if current_program != Some(*program) {
                send_program_change(output, program_voices[0].channel, *program)?;
                current_program = Some(*program);
            }
            for voice in program_voices {
                let key = (voice.channel, voice.midi_note);
                if active.contains_key(&key) {
                    send_note_off(output, voice.channel, voice.midi_note)?;
                }
                send_note_on(output, voice.channel, voice.midi_note, voice.velocity)?;
                sequence += 1;
                active.insert(key, sequence);
                pending.push(PendingOff {
                    at: target_time + note_duration_seconds,
                    sequence,
                    channel: voice.channel,
                    midi_note: voice.midi_note,
                });
                report.sent_notes += 1;
            }
        }
    }

    release_notes_until(output, &clock, &mut pending, active, None)
}

/// Plays one song. Even on errors or Ctrl+C, all notes are released
/// and all channels are reset
pub fn play_song(
    song: &Song,
    output: &mut dyn MidiOut,
    note_duration_seconds: f64,
    maximum_notes_per_second: Option<usize>,
) -> Result<PlaybackReport> {
    let mut report = PlaybackReport::default();
    let events = build_song_events(song, &mut report)?;
    let scheduled = schedule_events(&events, maximum_notes_per_second, &mut report);
    let mut active = ActiveNotes::new();

    let result = perform(output, &scheduled, note_duration_seconds, &mut active, &mut report);

    for &(channel, midi_note) in active.keys() {
        let _ = send_note_off(output, channel, midi_note);
    }
    for channel in 0..16 {
        let _ = send_control_change(output, channel, ALL_NOTES_OFF, 0);
        let _ = send_control_change(output, channel, ALL_SOUND_OFF, 0);
    }
    result.map(|()| report)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::nbs::{Layer, LayerStatus, Note};

    #[test]
    fn rate_limit_spreads_notes() {
        let voice = Voice { midi_note: 60, channel: 0, program: 0, velocity: 100 };
        let events = vec![Event { time: 0.0, voices: vec![voice, voice, voice] }];
        let mut report = PlaybackReport::default();
        let scheduled = schedule_events(&events, Some(2), &mut report);
        let times: Vec<f64> = scheduled.iter().map(|(time, _)| *time).collect();
        assert_eq!(times, vec![0.0, 0.0, RATE_WINDOW_SECONDS]);
        assert_eq!(report.rate_delayed_notes, 1);

        let mut report = PlaybackReport::default();
        let unlimited = schedule_events(&events, None, &mut report);
        assert!(unlimited.iter().all(|(time, _)| *time == 0.0));
        assert_eq!(report.rate_delayed_notes, 0);
    }

    struct Recorder(Vec<Vec<u8>>);

    impl MidiOut for Recorder {
        fn send(&mut self, message: &[u8]) -> Result<()> {
            self.0.push(message.to_vec());
            Ok(())
        }
    }

    #[test]
    fn plays_and_resets() {
        let note = |tick, key| Note {
            tick,
            layer: 0,
            instrument: 0,
            key,
            velocity: 100,
            panning: 0,
            pitch: 0,
        };
        let song = Song {
            version: 5,
            vanilla_instrument_count: 16,
            tempo: 100.0,
            notes: vec![note(0, 39), note(1, 41)],
            layers: vec![Layer { volume: 100, status: LayerStatus::Normal }],
            custom_instruments: Vec::new(),
        };
        let mut recorder = Recorder(Vec::new());
        let report = play_song(&song, &mut recorder, 0.001, Some(78)).unwrap();
        assert_eq!(report.sent_notes, 2);
        assert_eq!(
            &recorder.0[..5],
            &[
                vec![0xC0, 0],
                vec![0x90, 60, 127],
                vec![0x80, 60, 0],
                vec![0x90, 62, 127],
                vec![0x80, 62, 0],
            ]
        );
        assert_eq!(recorder.0.len(), 5 + 32);
    }
}
