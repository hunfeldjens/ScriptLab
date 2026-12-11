//! Finding, choosing and loading .nbs files

use std::env;
use std::ffi::OsString;
use std::fs;
use std::path::{Component, Path, PathBuf};

use rand::seq::IndexedRandom;

use crate::{nbs, Result};

pub const MAXIMUM_NBS_FILE_BYTES: u64 = 16 * 1024 * 1024;
pub const MAXIMUM_SONG_FILES: usize = 10_000;

pub fn expand_user(path: &Path) -> PathBuf {
    let mut components = path.components();
    if let Some(Component::Normal(first)) = components.next()
        && first == "~"
        && let Some(home) = env::var_os("HOME")
    {
        return PathBuf::from(home).join(components.as_path());
    }
    path.to_path_buf()
}

pub fn default_songs_dir() -> PathBuf {
    let beside_executable = env::current_exe()
        .ok()
        .and_then(|executable| executable.canonicalize().ok())
        .and_then(|executable| executable.parent().map(|parent| parent.join("songs")));
    match beside_executable {
        Some(directory) if directory.is_dir() => directory,
        _ => PathBuf::from("songs"),
    }
}

fn is_hidden(name: &OsString) -> bool {
    name.as_encoded_bytes().first() == Some(&b'.')
}

pub fn discover_songs(directory: &Path) -> Result<Vec<PathBuf>> {
    let Ok(resolved) = expand_user(directory).canonicalize() else {
        return Ok(Vec::new());
    };
    let mut songs = Vec::new();
    if resolved.is_dir() {
        walk_songs(&resolved, &mut songs)?;
    }
    Ok(songs)
}

/// Like os.walk(followlinks=False): first a directory's files, then its
/// subdirectories (sorted). Symlinked directories and hidden entries are skipped
fn walk_songs(directory: &Path, songs: &mut Vec<PathBuf>) -> Result<()> {
    let Ok(entries) = fs::read_dir(directory) else {
        return Ok(());
    };
    let mut files = Vec::new();
    let mut directories = Vec::new();
    for entry in entries.flatten() {
        let Ok(file_type) = entry.file_type() else {
            continue;
        };
        let name = entry.file_name();
        if file_type.is_symlink() {
            if !entry.path().is_dir() {
                files.push(name);
            }
        } else if file_type.is_dir() {
            if !is_hidden(&name) {
                directories.push(name);
            }
        } else {
            files.push(name);
        }
    }
    files.sort();
    directories.sort();

    for name in files {
        let is_nbs = name.to_string_lossy().to_lowercase().ends_with(".nbs");
        if is_hidden(&name) || !is_nbs {
            continue;
        }
        let path = directory.join(&name);
        if path.is_file() {
            songs.push(path.canonicalize().unwrap_or(path));
            if songs.len() > MAXIMUM_SONG_FILES {
                return Err(format!(
                    "Der songs-Ordner darf höchstens {MAXIMUM_SONG_FILES} NBS-Dateien enthalten"
                )
                .into());
            }
        }
    }
    for name in directories {
        walk_songs(&directory.join(name), songs)?;
    }
    Ok(())
}

pub fn select_random_song(
    songs: &[PathBuf],
    previous: Option<&Path>,
    songs_dir: &Path,
) -> Result<PathBuf> {
    let choices: Vec<&PathBuf> = songs
        .iter()
        .filter(|song| Some(song.as_path()) != previous)
        .collect();
    let chosen = if choices.is_empty() {
        songs.choose(&mut rand::rng())
    } else {
        choices.choose(&mut rand::rng()).copied()
    };
    chosen.cloned().ok_or_else(|| {
        format!(
            "Im Ordner '{}' wurde keine .nbs-Datei gefunden",
            expand_user(songs_dir).display()
        )
        .into()
    })
}

pub fn select_file(file: &Path, songs_dir: &Path) -> Result<PathBuf> {
    let requested = expand_user(file);
    let mut candidates = vec![requested.clone()];
    let bare_name = requested
        .parent()
        .is_some_and(|parent| parent.as_os_str().is_empty() || parent == Path::new("."));
    if !requested.is_absolute() && bare_name {
        candidates.push(expand_user(songs_dir).join(&requested));
    }
    for candidate in candidates {
        if candidate.is_file() {
            return Ok(candidate.canonicalize()?);
        }
    }
    Err(format!("NBS-Datei nicht gefunden: {}", file.display()).into())
}

fn validate_song_file(path: &Path) -> Result<()> {
    let is_nbs = path
        .extension()
        .is_some_and(|extension| extension.eq_ignore_ascii_case("nbs"));
    if !is_nbs {
        return Err("Es werden ausschließlich .nbs-Dateien unterstützt".into());
    }
    let size = fs::metadata(path)?.len();
    if size == 0 {
        return Err("Die NBS-Datei ist leer".into());
    }
    if size > MAXIMUM_NBS_FILE_BYTES {
        return Err("Die NBS-Datei ist zu groß".into());
    }
    Ok(())
}

pub fn load_song(path: &Path) -> Result<nbs::Song> {
    validate_song_file(path)?;
    nbs::parse(&fs::read(path)?)
}
