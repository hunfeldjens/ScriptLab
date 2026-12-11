use crate::Result;

/// Destination of a MIDI data stream
pub trait MidiOut {
    fn send(&mut self, message: &[u8]) -> Result<()>;
}

pub const ALL_SOUND_OFF: u8 = 120;
pub const ALL_NOTES_OFF: u8 = 123;

pub fn send_note_on(output: &mut dyn MidiOut, channel: u8, midi_note: u8, velocity: u8) -> Result<()> {
    output.send(&[0x90 | channel, midi_note, velocity])
}

pub fn send_note_off(output: &mut dyn MidiOut, channel: u8, midi_note: u8) -> Result<()> {
    output.send(&[0x80 | channel, midi_note, 0])
}

pub fn send_program_change(output: &mut dyn MidiOut, channel: u8, program: u8) -> Result<()> {
    output.send(&[0xC0 | channel, program])
}

pub fn send_control_change(output: &mut dyn MidiOut, channel: u8, control: u8, value: u8) -> Result<()> {
    output.send(&[0xB0 | channel, control, value])
}
