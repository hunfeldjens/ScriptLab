# flunar-piano

Rust-Port von `music_stable_macos.py`: spielt Open-NBS-Dateien (`.nbs`) über einen
virtuellen MIDIs-Port ab (CoreMIDI unter macOS, ALSA unter Linux).

## Bauen

```sh
cargo build --release
# Ergebnis: target/release/flunar-piano
```

Unter Linux werden die ALSA-Entwicklungsdateien benötigt (`alsa-lib`).
Windows wird nicht unterstützt, da es dort keine virtuellen MIDI-Ports gibt.

## Benutzen

```sh
flunar-piano lied.nbs                # Datei abspielen (Pfad oder Name im songs-Ordner)
flunar-piano -random                 # fortlaufend zufällige Lieder
flunar-piano --list                  # gefundene Lieder anzeigen
flunar-piano lied.nbs --max-notes-per-second 0   # ohne Notenlimit (Standard: 78/s)
flunar-piano --help                  # alle Optionen
```

Der songs-Ordner liegt standardmäßig neben dem Programm (`songs/`), sonst wird
`./songs` verwendet; mit `--songs-dir` lässt er sich festlegen.

## Aufbau

Die Bibliothek (`src/lib.rs`) enthält die gesamte Logik; `src/main.rs` ist nur
die Kommandozeile darum.

| Datei | Aufgabe |
|---|---|
| `main.rs` | Einstieg: ein Lied oder Zufallsmodus abspielen, Strg+C abfangen |
| `cli.rs` | Kommandozeilenoptionen (clap) und ihre Prüfung; gehört nur zum Programm |
| `songs.rs` | `.nbs`-Dateien im songs-Ordner finden, auswählen und laden |
| `nbs.rs` | NBS-Dateien lesen (Formatversionen 0 bis 6) |
| `instrument.rs` | NBS-Instrument → MIDI-Kanal und GM-Programm, Tempo Changer erkennen |
| `convert.rs` | Noten in zeitlich geordnete MIDI-Stimmen umwandeln (Tonbereich, Lautstärke, Ebenen, Tempowechsel) |
| `player.rs` | Notenrate begrenzen und zeitgenau abspielen |
| `midi.rs` | Trait `MidiOut` und die einzelnen MIDI-Nachrichten |
| `port.rs` | virtueller MIDI-Port über midir |
| `report.rs` | Bericht nach jedem Lied |
| `clock.rs` | Zeitbasis und Warten, das auf Strg+C reagiert |
| `error.rs` | gemeinsamer Fehlertyp |

Der Ablauf eines Lieds: `songs` → `nbs` → `convert` (mit `instrument`) →
`player` → `midi`/`port`.

## Testen

```sh
cargo test
cargo clippy --all-targets
```

## Unterschiede zum Python-Skript

- Keine venv und kein `--install` mehr: ein einzelnes Programm.
- Bei `-random` bleibt der MIDI-Port zwischen den Liedern geöffnet, statt das
  Programm neu zu starten. Brave bleibt dadurch verbunden; die Wartezeit
  `--connect-wait` fällt nur beim ersten Lied an (oder nach einem Fehler).
- Fehlermeldungen im Zufallsmodus nennen keinen Python-Ausnahmetyp mehr.
- Gesperrte Ebenen werden wie in Note Block Studio nicht gespielt; gibt es
  Solo-Ebenen, sind nur diese zu hören.
- Tempowechsel („Tempo Changer“-Instrument, Pitch = BPM) werden angewendet
  und nicht mehr als Piano-Töne gespielt.
- NBS-Formatversion 6: Die Trompeten (IDs 16–19) spielen als GM-Trompete auf
  MIDI-Kanal 16 (`TRUMPET_CHANNEL` in `instrument.rs`, 0-basiert: 15), den sie
  sich mit Pling teilen.
  Eigene Instrumente beginnen beim Index, den die Datei angibt.

Für Lieder ohne diese Merkmale verhalten sich Notenumwandlung, Ratenbegrenzung
und Zeitplanung identisch zum Original (gegen 300 zufällige NBS-Dateien
abgeglichen).
