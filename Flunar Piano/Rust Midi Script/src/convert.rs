//! Conversion of NBS notes into timed MIDI voices

use std::collections::HashMap;

use crate::instrument::{FALLBACK_CHANNEL, FALLBACK_PROGRAM, Instrument};
use crate::nbs::{LayerStatus, Note, Song};
use crate::report::PlaybackReport;
use crate::Result;

pub const MIDI_NOTE_OFFSET: i64 = 21;
pub const LOWEST_PIANO_NOTE: i64 = 54;
pub const HIGHEST_PIANO_NOTE: i64 = 78;
pub const MAXIMUM_SONG_NOTES: usize = 1_000_000;
pub const MAXIMUM_SONG_TICK: u64 = 100_000_000;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Voice {
    pub midi_note: u8,
    pub channel: u8,
    pub program: u8,
    pub velocity: u8,
}

/// All voices that start together at one point in time
#[derive(Debug, Clone, PartialEq)]
pub struct Event {
    pub time: f64,
    pub voices: Vec<Voice>,
}

pub fn nearest_semitone(cents: i64) -> i64 {
    let semitones = cents as f64 / 100.0;
    if semitones >= 0.0 {
        (semitones + 0.5).floor() as i64
    } else {
        (semitones - 0.5).ceil() as i64
    }
}

pub fn fold_midi_note(note: i64) -> i64 {
    if note < LOWEST_PIANO_NOTE {
        LOWEST_PIANO_NOTE + (note - LOWEST_PIANO_NOTE).rem_euclid(12)
    } else if note > HIGHEST_PIANO_NOTE {
        HIGHEST_PIANO_NOTE - (HIGHEST_PIANO_NOTE - note).rem_euclid(12)
    } else {
        note
    }
}

/// Like Note Block Studio: if solo layers exist, only those are heard,
/// otherwise all except the locked ones
fn layer_is_audible(song: &Song, has_solo: bool, layer: u64) -> bool {
    let status = usize::try_from(layer)
        .ok()
        .and_then(|index| song.layers.get(index))
        .map_or(LayerStatus::Normal, |layer| layer.status);
    if has_solo {
        status == LayerStatus::Solo
    } else {
        status != LayerStatus::Locked
    }
}

fn is_valid_tempo(tempo: f64) -> bool {
    tempo.is_finite() && tempo > 0.0 && tempo <= 1_000.0
}

fn build_voice(
    note: &Note,
    channel: u8,
    program: u8,
    song: &Song,
    report: &mut PlaybackReport,
) -> Option<Voice> {
    let cents = i64::from(note.pitch);
    if cents % 100 != 0 {
        report.rounded_pitch_notes += 1;
    }
    let raw_midi_note =
        (i64::from(note.key) + MIDI_NOTE_OFFSET + nearest_semitone(cents)).clamp(0, 127);
    let midi_note = fold_midi_note(raw_midi_note);
    if midi_note != raw_midi_note {
        report.folded_notes += 1;
    }

    if note.panning != 0 {
        report.ignored_panning_notes += 1;
    }

    let note_velocity = i64::from(note.velocity).clamp(0, 100);
    let layer_volume = usize::try_from(note.layer)
        .ok()
        .and_then(|index| song.layers.get(index))
        .map_or(100, |layer| i64::from(layer.volume).clamp(0, 100));
    let effective_percent = note_velocity as f64 * layer_volume as f64 / 100.0;
    if effective_percent <= 0.0 {
        return None;
    }
    // Round half to even, like the Python original
    let velocity = ((effective_percent * 127.0 / 100.0).round_ties_even() as i64).clamp(1, 127);
    Some(Voice {
        midi_note: midi_note as u8,
        channel,
        program,
        velocity: velocity as u8,
    })
}

/// Returns one event for each tick with playable notes
pub fn build_song_events(song: &Song, report: &mut PlaybackReport) -> Result<Vec<Event>> {
    let tempo = song.tempo;
    if !is_valid_tempo(tempo) {
        return Err(format!("Ungültiges NBS-Tempo: {tempo:?}").into());
    }
    let has_solo = song.layers.iter().any(|layer| layer.status == LayerStatus::Solo);
    // Tempo changes split the song into sections with their own tempo
    let mut tick_length = 1.0 / tempo;
    let mut segment_tick = 0u64;
    let mut segment_time = 0.0f64;
    let mut events = Vec::new();
    let mut note_count = 0usize;
    for (tick, chord) in song.chords() {
        if tick > MAXIMUM_SONG_TICK {
            return Err("Die NBS-Datei enthält eine ungültige Tick-Reihenfolge".into());
        }
        let time = segment_time + (tick - segment_tick) as f64 * tick_length;
        let mut new_tempo = None;
        let mut collapsed: HashMap<(u8, u8), Voice> = HashMap::new();
        for note in chord {
            if !layer_is_audible(song, has_solo, note.layer) {
                report.muted_layer_notes += 1;
                continue;
            }
            let (channel, program) = match Instrument::classify(song, note.instrument) {
                Instrument::Vanilla { channel, program } => (channel, program),
                Instrument::TempoChanger => {
                    // Like Note Block Studio: floor(|pitch|) / 15; with several, the last layer wins
                    let changed = f64::from(note.pitch).abs().floor() / 15.0;
                    if is_valid_tempo(changed) {
                        new_tempo = Some(changed);
                    }
                    continue;
                }
                Instrument::Unsupported => {
                    report.unsupported_instruments.insert(note.instrument);
                    (FALLBACK_CHANNEL, FALLBACK_PROGRAM)
                }
            };
            let Some(voice) = build_voice(note, channel, program, song, report) else {
                continue;
            };
            let key = (voice.channel, voice.midi_note);
            match collapsed.get(&key) {
                Some(existing) if voice.velocity <= existing.velocity => {
                    report.collapsed_duplicate_notes += 1;
                }
                existing => {
                    if existing.is_some() {
                        report.collapsed_duplicate_notes += 1;
                    }
                    collapsed.insert(key, voice);
                }
            }
        }
        if let Some(changed) = new_tempo {
            report.tempo_changes += 1;
            segment_tick = tick;
            segment_time = time;
            tick_length = 1.0 / changed;
        }
        if collapsed.is_empty() {
            continue;
        }
        note_count += collapsed.len();
        if note_count > MAXIMUM_SONG_NOTES {
            return Err("Die NBS-Datei enthält zu viele Noten".into());
        }
        let mut voices: Vec<Voice> = collapsed.into_values().collect();
        voices.sort_by_key(|voice| (voice.program, voice.midi_note));
        events.push(Event { time, voices });
    }
    if events.is_empty() {
        return Err("Die NBS-Datei enthält keine spielbaren Noten".into());
    }
    Ok(events)
}

#[cfg(test)]
mod tests {
    use std::collections::BTreeSet;

    use super::*;
    use crate::nbs::{CustomInstrument, Layer};

    #[test]
    fn rounds_semitones_away_from_zero() {
        assert_eq!(nearest_semitone(50), 1);
        assert_eq!(nearest_semitone(49), 0);
        assert_eq!(nearest_semitone(-50), -1);
        assert_eq!(nearest_semitone(-149), -1);
    }

    #[test]
    fn folds_into_piano_range() {
        assert_eq!(fold_midi_note(30), 54);
        assert_eq!(fold_midi_note(90), 78);
        assert_eq!(fold_midi_note(60), 60);
    }

    fn note(tick: u64, layer: u64, instrument: u8, pitch: i16) -> Note {
        Note { tick, layer, instrument, key: 39, velocity: 100, panning: 0, pitch }
    }

    fn song(
        vanilla_instrument_count: u8,
        statuses: &[LayerStatus],
        custom: &[&str],
        notes: Vec<Note>,
    ) -> Song {
        Song {
            version: 5,
            vanilla_instrument_count,
            tempo: 10.0,
            notes,
            layers: statuses.iter().map(|&status| Layer { volume: 100, status }).collect(),
            custom_instruments: custom
                .iter()
                .map(|name| CustomInstrument { name: (*name).to_owned() })
                .collect(),
        }
    }

    fn played_times(song: &Song, report: &mut PlaybackReport) -> Vec<f64> {
        build_song_events(song, report).unwrap().into_iter().map(|event| event.time).collect()
    }

    #[test]
    fn locked_layer_is_silent() {
        use LayerStatus::*;
        let song = song(16, &[Locked, Normal], &[], vec![note(0, 0, 0, 0), note(1, 1, 0, 0)]);
        let mut report = PlaybackReport::default();
        assert_eq!(played_times(&song, &mut report), vec![0.1]);
        assert_eq!(report.muted_layer_notes, 1);
    }

    #[test]
    fn solo_layers_play_alone() {
        use LayerStatus::*;
        let notes = vec![note(0, 0, 0, 0), note(1, 1, 0, 0), note(2, 2, 0, 0), note(3, 5, 0, 0)];
        let song = song(16, &[Normal, Solo, Locked], &[], notes);
        let mut report = PlaybackReport::default();
        assert_eq!(played_times(&song, &mut report), vec![0.1]);
        assert_eq!(report.muted_layer_notes, 3);
    }

    #[test]
    fn tempo_changer_changes_tempo_and_stays_silent() {
        // 10 ticks/s; at tick 2 switch to 600 BPM = 40 ticks/s
        let notes = vec![note(0, 0, 0, 0), note(2, 1, 16, 600), note(4, 0, 0, 0)];
        let song = song(16, &[LayerStatus::Normal; 2], &["Tempo Changer"], notes);
        let mut report = PlaybackReport::default();
        let events = build_song_events(&song, &mut report).unwrap();
        let times: Vec<f64> = events.iter().map(|event| event.time).collect();
        assert_eq!(times, vec![0.0, 0.25]);
        assert!(events.iter().all(|event| event.voices.len() == 1));
        assert_eq!(report.tempo_changes, 1);
        assert!(report.unsupported_instruments.is_empty());
    }

    #[test]
    fn tempo_changer_on_locked_layer_is_ignored() {
        use LayerStatus::*;
        let notes = vec![note(0, 0, 0, 0), note(2, 1, 16, 600), note(4, 0, 0, 0)];
        let song = song(16, &[Normal, Locked], &["Tempo Changer"], notes);
        let mut report = PlaybackReport::default();
        assert_eq!(played_times(&song, &mut report), vec![0.0, 0.4]);
        assert_eq!(report.tempo_changes, 0);
    }

    #[test]
    fn version_6_plays_trumpets() {
        let song = song(20, &[LayerStatus::Normal], &[], vec![note(0, 0, 16, 0), note(1, 0, 19, 0)]);
        let mut report = PlaybackReport::default();
        let events = build_song_events(&song, &mut report).unwrap();
        assert!(events.iter().all(|event| event.voices[0].program == 56));
        assert!(report.unsupported_instruments.is_empty());
    }

    #[test]
    fn id_16_before_version_6_is_a_custom_instrument() {
        let song = song(16, &[LayerStatus::Normal], &["Trommel"], vec![note(0, 0, 16, 0)]);
        let mut report = PlaybackReport::default();
        let events = build_song_events(&song, &mut report).unwrap();
        assert_eq!(events[0].voices[0].program, 0);
        assert_eq!(report.unsupported_instruments, BTreeSet::from([16]));
    }
}
