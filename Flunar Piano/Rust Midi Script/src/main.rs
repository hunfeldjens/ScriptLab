mod cli;

use std::path::{Path, PathBuf};
use std::process::ExitCode;
use std::sync::atomic::Ordering;

use rand::RngExt;

use cli::Arguments;
use flunar_piano::port::VirtualPort;
use flunar_piano::songs::{
    default_songs_dir, discover_songs, load_song, select_file, select_random_song,
};
use flunar_piano::{nbs, player, report, sleep_interruptible, Error, Result, INTERRUPTED};

const RANDOM_RESTART_MINIMUM_SECONDS: f64 = 2.0;
const RANDOM_RESTART_MAXIMUM_SECONDS: f64 = 3.0;

/// Plays one song. The MIDI port is opened on the first call and reused
/// afterwards, so Brave stays connected between songs
fn play_file(
    path: &Path,
    song: &nbs::Song,
    arguments: &Arguments,
    port: &mut Option<VirtualPort>,
) -> Result<()> {
    println!("Datei: {}", path.display());
    println!("Virtueller MIDI-Port: {}", arguments.port_name);
    // Debug format prints 10.0 instead of 10, matching the Python output
    println!("Tempo: {:?} Ticks/s", song.tempo);
    match arguments.max_notes_per_second {
        0 => println!("Notenlimit: unbegrenzt"),
        limit => println!("Notenlimit: {limit}/s"),
    }

    let output = match port {
        Some(output) => output,
        None => {
            println!("Öffne das Web-Piano in Brave und verbinde den angezeigten MIDI-Port.");
            let output = port.insert(VirtualPort::open(&arguments.port_name)?);
            if arguments.connect_wait > 0.0 {
                println!("Start in {:.1} Sekunden …", arguments.connect_wait);
                sleep_interruptible(arguments.connect_wait)?;
            }
            output
        }
    };
    let report = player::play_song(
        song,
        output,
        arguments.note_duration_ms / 1_000.0,
        usize::try_from(arguments.max_notes_per_second)
            .ok()
            .filter(|limit| *limit > 0),
    )?;
    report::print_report(&report);
    println!("Fertig.");
    Ok(())
}

fn run() -> Result<()> {
    let arguments = cli::parse_arguments();
    cli::validate_arguments(&arguments)?;
    let songs_dir = arguments.songs_dir.clone().unwrap_or_else(default_songs_dir);
    let mut songs = discover_songs(&songs_dir)?;

    if arguments.list_songs {
        if songs.is_empty() {
            println!("Keine .nbs-Dateien gefunden.");
        }
        for song in &songs {
            println!("{}", song.display());
        }
        return Ok(());
    }

    let mut port = None;
    if !arguments.random_playback {
        let Some(file) = &arguments.file else {
            return Err("Gib eine .nbs-Datei an oder starte das Programm mit -random".into());
        };
        let selected = select_file(file, &songs_dir)?;
        let song = load_song(&selected)?;
        return play_file(&selected, &song, &arguments, &mut port);
    }

    let mut previous: Option<PathBuf> = None;
    loop {
        let selected = select_random_song(&songs, previous.as_deref(), &songs_dir)?;
        let name = selected.file_name().unwrap_or_default().to_string_lossy().into_owned();
        match load_song(&selected) {
            // A broken file does not affect the port: Brave stays connected
            Err(error) => eprintln!("Fehler bei '{name}': {error}"),
            Ok(song) => match play_file(&selected, &song, &arguments, &mut port) {
                Ok(()) => {}
                Err(Error::Interrupted) => return Err(Error::Interrupted),
                Err(error) => {
                    eprintln!("Fehler bei '{name}': {error}");
                    // Rebuild the port only after a playback error
                    port = None;
                }
            },
        }
        previous = Some(selected);

        let pause = rand::rng()
            .random_range(RANDOM_RESTART_MINIMUM_SECONDS..=RANDOM_RESTART_MAXIMUM_SECONDS);
        println!("Nächstes zufälliges Lied in ungefähr {pause:.1} Sekunden …");
        sleep_interruptible(pause)?;
        // Rescan so that newly added songs are picked up
        songs = discover_songs(&songs_dir)?;
    }
}

fn main() -> ExitCode {
    // Without a handler, Ctrl+C would leave stuck notes in the web piano
    let _ = ctrlc::set_handler(|| INTERRUPTED.store(true, Ordering::SeqCst));
    match run() {
        Ok(()) => ExitCode::SUCCESS,
        Err(Error::Interrupted) => {
            println!("\nGestoppt.");
            ExitCode::from(130)
        }
        Err(Error::Message(message)) => {
            eprintln!("Fehler: {message}");
            ExitCode::FAILURE
        }
    }
}
