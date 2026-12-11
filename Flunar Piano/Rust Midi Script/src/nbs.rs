//! Reader for Open Note Block Studio files (.nbs), format versions 0 to 6
//!
//! Behaves like `pynbs.read` (version 1.1.0): all numbers are little-endian,
//! panning is stored offset by 100, tempo in hundredths of ticks per second

use crate::Result;

#[derive(Debug, Clone, PartialEq)]
pub struct Note {
    pub tick: u64,
    pub layer: u64,
    pub instrument: u8,
    pub key: u8,
    pub velocity: u8,
    /// -100 (left) to 100 (right), 0 = center
    pub panning: i32,
    /// Fine tuning in cents
    pub pitch: i16,
}

/// A layer's state, as Note Block Studio stores it from version 4 on
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum LayerStatus {
    #[default]
    Normal,
    /// Locked: Note Block Studio does not play the layer
    Locked,
    /// Solo: if any solo layers exist, only those are heard
    Solo,
}

#[derive(Debug, Clone, PartialEq)]
pub struct Layer {
    pub volume: u8,
    pub status: LayerStatus,
}

#[derive(Debug, Clone, PartialEq)]
pub struct CustomInstrument {
    pub name: String,
}

/// Number of vanilla instruments in files that do not state it (old format)
pub const CLASSIC_VANILLA_INSTRUMENTS: u8 = 16;

#[derive(Debug, Clone, PartialEq)]
pub struct Song {
    pub version: u8,
    /// Custom instruments start at this instrument ID
    /// (16 up to version 5, 20 from version 6 on)
    pub vanilla_instrument_count: u8,
    /// Ticks per second
    pub tempo: f64,
    pub notes: Vec<Note>,
    pub layers: Vec<Layer>,
    pub custom_instruments: Vec<CustomInstrument>,
}

const TRUNCATED: &str = "Die NBS-Datei ist beschädigt oder unvollständig";

struct Reader<'a> {
    data: &'a [u8],
    position: usize,
}

impl<'a> Reader<'a> {
    fn take(&mut self, count: usize) -> Result<&'a [u8]> {
        let end = self
            .position
            .checked_add(count)
            .filter(|end| *end <= self.data.len())
            .ok_or(TRUNCATED)?;
        let bytes = &self.data[self.position..end];
        self.position = end;
        Ok(bytes)
    }

    fn u8(&mut self) -> Result<u8> {
        Ok(self.take(1)?[0])
    }

    fn u16(&mut self) -> Result<u16> {
        let bytes = self.take(2)?;
        Ok(u16::from_le_bytes([bytes[0], bytes[1]]))
    }

    fn i16(&mut self) -> Result<i16> {
        let bytes = self.take(2)?;
        Ok(i16::from_le_bytes([bytes[0], bytes[1]]))
    }

    fn u32(&mut self) -> Result<u32> {
        let bytes = self.take(4)?;
        Ok(u32::from_le_bytes([bytes[0], bytes[1], bytes[2], bytes[3]]))
    }

    fn skip_string(&mut self) -> Result<()> {
        self.string_bytes().map(|_| ())
    }

    fn string(&mut self) -> Result<String> {
        Ok(String::from_utf8_lossy(self.string_bytes()?).into_owned())
    }

    fn string_bytes(&mut self) -> Result<&'a [u8]> {
        let length = usize::try_from(self.u32()?).map_err(|_| TRUNCATED)?;
        self.take(length)
    }

    fn at_end(&self) -> bool {
        self.position >= self.data.len()
    }
}

pub fn parse(data: &[u8]) -> Result<Song> {
    let mut reader = Reader { data, position: 0 };

    // Header
    let classic_length = reader.u16()?;
    let version = if classic_length == 0 { reader.u8()? } else { 0 };
    let vanilla_instrument_count = if version > 0 {
        reader.u8()?
    } else {
        CLASSIC_VANILLA_INSTRUMENTS
    };
    if version >= 3 {
        reader.u16()?; // Song length
    }
    let layer_count = reader.u16()?;
    for _ in 0..4 {
        reader.skip_string()?; // Name, author, original author, description
    }
    let tempo = f64::from(reader.u16()?) / 100.0;
    reader.take(3)?; // Autosave, autosave duration, time signature
    reader.take(5 * 4)?; // Statistics
    reader.skip_string()?; // Source file
    if version >= 4 {
        reader.take(4)?; // Loop on/off, max loop count, loop start
    }

    // Notes
    let mut notes = Vec::new();
    let mut tick: i64 = -1;
    loop {
        let jump = reader.u16()?;
        if jump == 0 {
            break;
        }
        tick += i64::from(jump);
        let mut layer: i64 = -1;
        loop {
            let jump = reader.u16()?;
            if jump == 0 {
                break;
            }
            layer += i64::from(jump);
            let instrument = reader.u8()?;
            let key = reader.u8()?;
            let (velocity, panning, pitch) = if version >= 4 {
                (reader.u8()?, i32::from(reader.u8()?) - 100, reader.i16()?)
            } else {
                (100, 0, 0)
            };
            notes.push(Note {
                tick: tick as u64,
                layer: layer as u64,
                instrument,
                key,
                velocity,
                panning,
                pitch,
            });
        }
    }

    // Layers
    let mut layers = Vec::with_capacity(usize::from(layer_count));
    for _ in 0..layer_count {
        reader.skip_string()?; // Name
        let status = if version >= 4 {
            match reader.u8()? {
                1 => LayerStatus::Locked,
                2 => LayerStatus::Solo,
                _ => LayerStatus::Normal,
            }
        } else {
            LayerStatus::Normal
        };
        let volume = reader.u8()?;
        if version >= 2 {
            reader.u8()?; // Stereo
        }
        layers.push(Layer { volume, status });
    }

    // Custom instruments: only the name is needed (e.g. "Tempo Changer")
    // Older files sometimes omit this section
    let mut custom_instruments = Vec::new();
    if !reader.at_end() {
        let count = reader.u8()?;
        for _ in 0..count {
            let name = reader.string()?;
            reader.skip_string()?; // Sound file
            reader.take(2)?; // Pitch, press key
            custom_instruments.push(CustomInstrument { name });
        }
    }

    Ok(Song {
        version,
        vanilla_instrument_count,
        tempo,
        notes,
        layers,
        custom_instruments,
    })
}

impl Song {
    /// Groups notes by tick (ascending), and by layer within a tick,
    /// exactly like `for tick, chord in song` in pynbs
    pub fn chords(&self) -> Vec<(u64, Vec<&Note>)> {
        let mut sorted: Vec<&Note> = self.notes.iter().collect();
        sorted.sort_by_key(|note| note.tick);
        let mut chords: Vec<(u64, Vec<&Note>)> = Vec::new();
        for note in sorted {
            match chords.last_mut() {
                Some((tick, chord)) if *tick == note.tick => chord.push(note),
                _ => chords.push((note.tick, vec![note])),
            }
        }
        for (_, chord) in &mut chords {
            chord.sort_by_key(|note| note.layer);
        }
        chords
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn string(buffer: &mut Vec<u8>, value: &str) {
        buffer.extend_from_slice(&(value.len() as u32).to_le_bytes());
        buffer.extend_from_slice(value.as_bytes());
    }

    /// Builds a file in the new format (version 4+) with two notes
    /// `layers`: (lock byte, volume) per layer, `custom`: custom instrument names
    fn file(version: u8, vanilla: u8, layers: &[(u8, u8)], custom: &[&str]) -> Vec<u8> {
        let mut data = Vec::new();
        data.extend_from_slice(&0u16.to_le_bytes());
        data.push(version);
        data.push(vanilla);
        data.extend_from_slice(&10u16.to_le_bytes()); // Length
        data.extend_from_slice(&(layers.len() as u16).to_le_bytes());
        for text in ["Name", "Autor", "", ""] {
            string(&mut data, text);
        }
        data.extend_from_slice(&1250u16.to_le_bytes()); // 12.5 ticks/s
        data.extend_from_slice(&[0, 10, 4]);
        data.extend_from_slice(&[0; 20]);
        string(&mut data, "");
        data.extend_from_slice(&[0, 0, 0, 0]);
        // Tick 0, layer 0: piano, key 45, velocity 80, panning center, pitch -50
        data.extend_from_slice(&1u16.to_le_bytes());
        data.extend_from_slice(&1u16.to_le_bytes());
        data.extend_from_slice(&[0, 45, 80, 100]);
        data.extend_from_slice(&(-50i16).to_le_bytes());
        data.extend_from_slice(&0u16.to_le_bytes());
        // Tick 4, layer 1: instrument 3
        data.extend_from_slice(&4u16.to_le_bytes());
        data.extend_from_slice(&2u16.to_le_bytes());
        data.extend_from_slice(&[3, 50, 100, 150]);
        data.extend_from_slice(&0i16.to_le_bytes());
        data.extend_from_slice(&0u16.to_le_bytes());
        data.extend_from_slice(&0u16.to_le_bytes());
        for &(lock, volume) in layers {
            string(&mut data, "");
            data.extend_from_slice(&[lock, volume, 100]);
        }
        data.push(custom.len() as u8);
        for name in custom {
            string(&mut data, name);
            string(&mut data, "");
            data.extend_from_slice(&[45, 0]);
        }
        data
    }

    fn version5_file() -> Vec<u8> {
        file(5, 16, &[(0, 100), (0, 40)], &[])
    }

    #[test]
    fn parses_version_5() {
        let song = parse(&version5_file()).unwrap();
        assert_eq!(song.version, 5);
        assert_eq!(song.vanilla_instrument_count, 16);
        assert_eq!(song.tempo, 12.5);
        assert_eq!(song.layers.len(), 2);
        assert_eq!(song.layers[0].volume, 100);
        assert_eq!(song.layers[1].volume, 40);
        assert_eq!(song.notes.len(), 2);
        assert_eq!(song.notes[0].pitch, -50);
        assert_eq!(song.notes[1].tick, 4);
        assert_eq!(song.notes[1].layer, 1);
        assert_eq!(song.notes[1].panning, 50);
    }

    #[test]
    fn parses_version_6_with_twenty_vanilla_instruments() {
        let song = parse(&file(6, 20, &[(0, 100), (0, 100)], &[])).unwrap();
        assert_eq!(song.version, 6);
        assert_eq!(song.vanilla_instrument_count, 20);
        assert_eq!(song.notes.len(), 2);
    }

    #[test]
    fn classic_format_counts_sixteen_vanilla_instruments() {
        let mut data = Vec::new();
        data.extend_from_slice(&5u16.to_le_bytes()); // Song length != 0: old format
        data.extend_from_slice(&0u16.to_le_bytes()); // no layers
        for _ in 0..4 {
            string(&mut data, "");
        }
        data.extend_from_slice(&1000u16.to_le_bytes());
        data.extend_from_slice(&[0, 10, 4]);
        data.extend_from_slice(&[0; 20]);
        string(&mut data, "");
        data.extend_from_slice(&0u16.to_le_bytes()); // no notes
        let song = parse(&data).unwrap();
        assert_eq!(song.version, 0);
        assert_eq!(song.vanilla_instrument_count, 16);
    }

    #[test]
    fn reads_layer_lock_and_solo() {
        let song = parse(&file(5, 16, &[(1, 100), (2, 100), (0, 100)], &[])).unwrap();
        let statuses: Vec<LayerStatus> = song.layers.iter().map(|layer| layer.status).collect();
        assert_eq!(statuses, vec![LayerStatus::Locked, LayerStatus::Solo, LayerStatus::Normal]);
    }

    #[test]
    fn reads_custom_instrument_names() {
        let song = parse(&file(5, 16, &[(0, 100), (0, 100)], &["Tempo Changer", "Trommel"])).unwrap();
        let names: Vec<&str> = song.custom_instruments.iter().map(|i| i.name.as_str()).collect();
        assert_eq!(names, vec!["Tempo Changer", "Trommel"]);
    }

    #[test]
    fn rejects_truncated_file() {
        let data = version5_file();
        assert!(parse(&data[..data.len() - 6]).is_err());
    }
}
