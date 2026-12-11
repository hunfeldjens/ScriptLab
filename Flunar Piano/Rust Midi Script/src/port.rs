use std::thread;
use std::time::Duration;

use midir::os::unix::VirtualOutput;
use midir::{MidiOutput, MidiOutputConnection};

use crate::midi::MidiOut;
use crate::Result;

/// How often a failed send is retried before the song is aborted
/// midir opens ALSA in non-blocking mode: if the receiver's (Brave's) buffer
/// is briefly full, sending fails even though the port is fine
const SEND_RETRIES: u32 = 20;
const SEND_RETRY_DELAY: Duration = Duration::from_millis(1);

/// A virtual MIDI output (CoreMIDI on macOS, ALSA on Linux)
pub struct VirtualPort {
    connection: MidiOutputConnection,
}

impl VirtualPort {
    pub fn open(port_name: &str) -> Result<Self> {
        let output = MidiOutput::new(port_name)
            .map_err(|error| format!("MIDI-System nicht verfügbar: {error}"))?;
        let connection = output
            .create_virtual(port_name)
            .map_err(|error| format!("Virtueller MIDI-Port konnte nicht erstellt werden: {error}"))?;
        Ok(Self { connection })
    }
}

impl MidiOut for VirtualPort {
    fn send(&mut self, message: &[u8]) -> Result<()> {
        let mut attempt = 0;
        loop {
            match self.connection.send(message) {
                Ok(()) => return Ok(()),
                Err(_) if attempt < SEND_RETRIES => {
                    attempt += 1;
                    thread::sleep(SEND_RETRY_DELAY);
                }
                Err(error) => {
                    return Err(
                        format!("MIDI-Nachricht konnte nicht gesendet werden: {error}").into()
                    );
                }
            }
        }
    }
}
