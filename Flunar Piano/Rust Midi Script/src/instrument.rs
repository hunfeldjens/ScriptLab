use crate::nbs::Song;

/// General MIDI program for each vanilla NBS instrument (index = instrument ID)
/// 16 to 19 are the trumpets from format version 6
pub const NBS_INSTRUMENT_PROGRAMS: [u8; 20] =
    [0, 32, 116, 118, 119, 24, 73, 9, 10, 12, 11, 113, 64, 120, 104, 8, 56, 56, 56, 56];

/// MIDI has only 16 channels: the four trumpets share Pling's channel
pub const TRUMPET_CHANNEL: u8 = 15;

/// Name by which Note Block Studio recognizes tempo changes. The note's pitch
/// value is the new tempo in BPM; ticks/s = |pitch| / 15
pub const TEMPO_CHANGER: &str = "Tempo Changer";

/// Channel and program for custom and unknown instruments
pub const FALLBACK_CHANNEL: u8 = 0;
pub const FALLBACK_PROGRAM: u8 = NBS_INSTRUMENT_PROGRAMS[0];

pub enum Instrument {
    /// Vanilla instrument with MIDI channel and GM program
    Vanilla { channel: u8, program: u8 },
    TempoChanger,
    /// Custom or unknown instrument; played as piano
    Unsupported,
}

impl Instrument {
    pub fn classify(song: &Song, id: u8) -> Instrument {
        if id < song.vanilla_instrument_count {
            return match NBS_INSTRUMENT_PROGRAMS.get(usize::from(id)) {
                Some(&program) => {
                    let channel = if id < 16 { id } else { TRUMPET_CHANNEL };
                    Instrument::Vanilla { channel, program }
                }
                None => Instrument::Unsupported,
            };
        }
        let custom_index = usize::from(id - song.vanilla_instrument_count);
        match song.custom_instruments.get(custom_index) {
            Some(custom) if custom.name == TEMPO_CHANGER => Instrument::TempoChanger,
            _ => Instrument::Unsupported,
        }
    }
}
