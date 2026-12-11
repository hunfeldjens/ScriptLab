use std::env;
use std::ffi::OsString;
use std::path::PathBuf;

use clap::Parser;

use flunar_piano::Result;

const VIRTUAL_MIDI_PORT: &str = "Flunar Piano MIDI";
const MAXIMUM_CONNECT_WAIT_SECONDS: f64 = 2.0;
const MAXIMUM_SUPPORTED_NOTES_PER_SECOND: i64 = 120;

#[derive(Parser, Debug)]
#[command(
    name = "flunar-piano",
    version,
    about = "Plays Open NBS files reliably through a virtual MIDI port",
    allow_negative_numbers = true
)]
pub struct Arguments {
    /// Path or file name of an .nbs file
    pub file: Option<PathBuf>,

    /// Keep playing random files from the songs folder (also -random)
    #[arg(long = "random")]
    pub random_playback: bool,

    /// Folder for -random and for file names without a path
    /// (default: songs next to the executable, otherwise ./songs)
    #[arg(long)]
    pub songs_dir: Option<PathBuf>,

    /// Name of the virtual MIDI output
    #[arg(long, default_value = VIRTUAL_MIDI_PORT)]
    pub port_name: String,

    /// Time Brave gets to connect after the MIDI port is created, at most 2 seconds
    #[arg(long, default_value_t = 1.5)]
    pub connect_wait: f64,

    /// Duration of a key press in milliseconds
    #[arg(long, default_value_t = 30.0)]
    pub note_duration_ms: f64,

    /// Maximum MIDI note rate, should stay just below the server limit;
    /// 0 = unlimited (careful: may exceed the server limit)
    #[arg(long, default_value_t = 78)]
    pub max_notes_per_second: i64,

    /// List all files found in the songs folder
    #[arg(long = "list")]
    pub list_songs: bool,
}

pub fn parse_arguments() -> Arguments {
    let given_arguments = env::args_os();
    // The Python original also accepted "-random" with a single dash
    let arguments = given_arguments.map(|argument| {
        if argument == "-random" {
            OsString::from("--random")
        } else {
            argument
        }
    });
    Arguments::parse_from(arguments)
}

pub fn validate_arguments(arguments: &Arguments) -> Result<()> {
    if !arguments.connect_wait.is_finite() {
        return Err("--connect-wait muss eine Zahl sein".into());
    }
    if !(0.0..=MAXIMUM_CONNECT_WAIT_SECONDS).contains(&arguments.connect_wait) {
        return Err("--connect-wait muss zwischen 0 und 2 Sekunden liegen".into());
    }
    if !arguments.note_duration_ms.is_finite() || arguments.note_duration_ms <= 0.0 {
        return Err("--note-duration-ms muss größer als 0 sein".into());
    }
    if arguments.note_duration_ms > 250.0 {
        return Err("--note-duration-ms darf höchstens 250 sein".into());
    }
    if !(0..=MAXIMUM_SUPPORTED_NOTES_PER_SECOND).contains(&arguments.max_notes_per_second) {
        return Err("--max-notes-per-second muss zwischen 0 (unbegrenzt) und 120 liegen".into());
    }
    let port_name = &arguments.port_name;
    if port_name.trim().is_empty() || port_name.chars().count() > 80 {
        return Err("--port-name muss zwischen 1 und 80 Zeichen enthalten".into());
    }
    if port_name.chars().any(|character| (character as u32) < 32) {
        return Err("--port-name enthält ungültige Steuerzeichen".into());
    }
    Ok(())
}
