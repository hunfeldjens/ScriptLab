#!/usr/bin/env python3

import argparse
import heapq
import math
import os
import random
import sys
import time
from dataclasses import dataclass, field
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Sequence, Set, Tuple


VIRTUAL_MIDI_PORT = "Flunar Piano MIDI"
DEFAULT_CONNECT_WAIT_SECONDS = 1.5
MAXIMUM_CONNECT_WAIT_SECONDS = 2.0
DEFAULT_NOTE_DURATION_MILLISECONDS = 30.0
DEFAULT_MAXIMUM_NOTES_PER_SECOND = 78
MAXIMUM_SUPPORTED_NOTES_PER_SECOND = 120
RATE_WINDOW_SECONDS = 1.01
MAXIMUM_SCHEDULER_LAG_SECONDS = 0.005
MIDI_NOTE_OFFSET = 21
LOWEST_PIANO_NOTE = 54
HIGHEST_PIANO_NOTE = 78
MAXIMUM_NBS_FILE_BYTES = 16 * 1024 * 1024
MAXIMUM_SONG_FILES = 10_000
MAXIMUM_SONG_NOTES = 1_000_000
MAXIMUM_SONG_TICK = 100_000_000
RANDOM_RESTART_MINIMUM_SECONDS = 2.0
RANDOM_RESTART_MAXIMUM_SECONDS = 3.0
LAST_RANDOM_SONG_ENVIRONMENT = "FLUNAR_PIANO_LAST_RANDOM_SONG"

NBS_INSTRUMENT_PROGRAMS = {
    0: 0,
    1: 32,
    2: 116,
    3: 118,
    4: 119,
    5: 24,
    6: 73,
    7: 9,
    8: 10,
    9: 12,
    10: 11,
    11: 113,
    12: 64,
    13: 120,
    14: 104,
    15: 8,
}

rtmidi = None
pynbs = None


@dataclass(frozen=True)
class Voice:
    midi_note: int
    channel: int
    program: int
    velocity: int


@dataclass(frozen=True)
class ScheduledVoice:
    at_seconds: float
    voice: Voice


@dataclass
class PlaybackReport:
    unsupported_instruments: Set[int] = field(default_factory=set)
    sent_notes: int = 0
    folded_notes: int = 0
    rounded_pitch_notes: int = 0
    ignored_panning_notes: int = 0
    collapsed_duplicate_notes: int = 0
    rate_delayed_notes: int = 0
    total_rate_delay_seconds: float = 0.0


def parse_arguments() -> argparse.Namespace:
    script_directory = Path(__file__).resolve().parent
    parser = argparse.ArgumentParser(
        description="Spielt Open-NBS-Dateien stabil über einen virtuellen macOS-MIDI-Port ab."
    )
    parser.add_argument("file", nargs="?", help="Pfad oder Dateiname einer .nbs-Datei")
    parser.add_argument(
        "-random",
        "--random",
        action="store_true",
        dest="random_playback",
        help="Spielt fortlaufend zufällige Dateien aus dem songs-Ordner",
    )
    parser.add_argument(
        "--songs-dir",
        type=Path,
        default=script_directory / "songs",
        help="Ordner für -random und Dateinamen ohne Pfad",
    )
    parser.add_argument(
        "--port-name",
        default=VIRTUAL_MIDI_PORT,
        help=f"Name des virtuellen MIDI-Ausgangs (Standard: {VIRTUAL_MIDI_PORT})",
    )
    parser.add_argument(
        "--connect-wait",
        type=float,
        default=DEFAULT_CONNECT_WAIT_SECONDS,
        help="Wartezeit für Brave nach dem Erstellen des MIDI-Ports, höchstens 2 Sekunden",
    )
    parser.add_argument(
        "--note-duration-ms",
        type=float,
        default=DEFAULT_NOTE_DURATION_MILLISECONDS,
        help="Dauer eines Tastendrucks in Millisekunden (Standard: 30)",
    )
    parser.add_argument(
        "--max-notes-per-second",
        type=int,
        default=DEFAULT_MAXIMUM_NOTES_PER_SECOND,
        help="Maximale MIDI-Notenrate; sollte knapp unter dem Serverlimit liegen (Standard: 78)",
    )
    parser.add_argument(
        "--list",
        action="store_true",
        dest="list_songs",
        help="Zeigt alle gefundenen Dateien im songs-Ordner an",
    )
    return parser.parse_args()


def load_dependencies() -> None:
    global rtmidi, pynbs
    try:
        import pynbs as loaded_pynbs
        import rtmidi as loaded_rtmidi
    except ModuleNotFoundError as error:
        raise RuntimeError(
            f"Python-Paket '{error.name}' fehlt. Führe zuerst ./music_stable_macos.sh --install aus."
        ) from error
    rtmidi = loaded_rtmidi
    pynbs = loaded_pynbs


def validate_arguments(arguments: argparse.Namespace) -> None:
    if not math.isfinite(arguments.connect_wait):
        raise ValueError("--connect-wait muss eine Zahl sein")
    if arguments.connect_wait < 0.0 or arguments.connect_wait > MAXIMUM_CONNECT_WAIT_SECONDS:
        raise ValueError("--connect-wait muss zwischen 0 und 2 Sekunden liegen")
    if not math.isfinite(arguments.note_duration_ms) or arguments.note_duration_ms <= 0.0:
        raise ValueError("--note-duration-ms muss größer als 0 sein")
    if arguments.note_duration_ms > 250.0:
        raise ValueError("--note-duration-ms darf höchstens 250 sein")
    if not 1 <= arguments.max_notes_per_second <= MAXIMUM_SUPPORTED_NOTES_PER_SECOND:
        raise ValueError("--max-notes-per-second muss zwischen 1 und 120 liegen")
    if not arguments.port_name.strip() or len(arguments.port_name) > 80:
        raise ValueError("--port-name muss zwischen 1 und 80 Zeichen enthalten")
    if any(ord(character) < 32 for character in arguments.port_name):
        raise ValueError("--port-name enthält ungültige Steuerzeichen")


def discover_songs(directory: Path) -> List[Path]:
    resolved_directory = directory.expanduser().resolve()
    if not resolved_directory.is_dir():
        return []
    songs: List[Path] = []
    for root, directories, files in os.walk(resolved_directory, followlinks=False):
        directories[:] = sorted(
            name for name in directories if not name.startswith(".")
        )
        for name in sorted(files):
            if name.startswith(".") or not name.lower().endswith(".nbs"):
                continue
            path = Path(root, name)
            if path.is_file():
                songs.append(path.resolve())
                if len(songs) > MAXIMUM_SONG_FILES:
                    raise ValueError(
                        f"Der songs-Ordner darf höchstens {MAXIMUM_SONG_FILES} NBS-Dateien enthalten"
                    )
    return songs


def select_song(arguments: argparse.Namespace, songs: Sequence[Path]) -> Path:
    if arguments.random_playback:
        if not songs:
            raise FileNotFoundError(
                f"Im Ordner '{arguments.songs_dir.expanduser()}' wurde keine .nbs-Datei gefunden"
            )
        previous = os.environ.get(LAST_RANDOM_SONG_ENVIRONMENT)
        choices = [song for song in songs if str(song) != previous]
        if not choices:
            choices = list(songs)
        return random.SystemRandom().choice(choices)

    if arguments.file is None:
        raise ValueError("Gib eine .nbs-Datei an oder starte das Skript mit -random")

    requested = Path(arguments.file).expanduser()
    candidates = [requested]
    if not requested.is_absolute() and requested.parent == Path("."):
        candidates.append(arguments.songs_dir.expanduser() / requested)
    for candidate in candidates:
        if candidate.is_file():
            return candidate.resolve()
    raise FileNotFoundError(f"NBS-Datei nicht gefunden: {arguments.file}")


def validate_song_file(path: Path) -> None:
    if path.suffix.lower() != ".nbs":
        raise ValueError("Es werden ausschließlich .nbs-Dateien unterstützt")
    size = path.stat().st_size
    if size <= 0:
        raise ValueError("Die NBS-Datei ist leer")
    if size > MAXIMUM_NBS_FILE_BYTES:
        raise ValueError("Die NBS-Datei ist zu groß")


def layer_volumes(song: object) -> Dict[int, int]:
    volumes: Dict[int, int] = {}
    for index, layer in enumerate(getattr(song, "layers", ())):
        layer_id = int(getattr(layer, "id", index))
        volumes[layer_id] = clamp(int(getattr(layer, "volume", 100)), 0, 100)
    return volumes


def build_voice(note: object, volumes: Dict[int, int], report: PlaybackReport) -> Optional[Voice]:
    instrument = int(getattr(note, "instrument", 0))
    program = NBS_INSTRUMENT_PROGRAMS.get(instrument)
    if program is None:
        report.unsupported_instruments.add(instrument)
        instrument = 0
        program = NBS_INSTRUMENT_PROGRAMS[0]

    key = int(getattr(note, "key", 45))
    cents = int(getattr(note, "pitch", 0))
    if cents % 100 != 0:
        report.rounded_pitch_notes += 1
    raw_midi_note = clamp(key + MIDI_NOTE_OFFSET + nearest_semitone(cents), 0, 127)
    midi_note = fold_midi_note(raw_midi_note)
    if midi_note != raw_midi_note:
        report.folded_notes += 1

    if int(getattr(note, "panning", 0)) != 0:
        report.ignored_panning_notes += 1

    note_velocity = clamp(int(getattr(note, "velocity", 100)), 0, 100)
    layer_id = int(getattr(note, "layer", 0))
    effective_percent = note_velocity * volumes.get(layer_id, 100) / 100.0
    if effective_percent <= 0.0:
        return None
    velocity = clamp(round(effective_percent * 127.0 / 100.0), 1, 127)
    return Voice(midi_note, instrument, program, velocity)


def build_song_events(song: object, report: PlaybackReport) -> List[Tuple[float, Tuple[Voice, ...]]]:
    tempo = float(song.header.tempo)
    if not math.isfinite(tempo) or tempo <= 0.0 or tempo > 1_000.0:
        raise ValueError(f"Ungültiges NBS-Tempo: {tempo}")

    tick_length = 1.0 / tempo
    volumes = layer_volumes(song)
    events: List[Tuple[float, Tuple[Voice, ...]]] = []
    note_count = 0
    previous_tick = -1
    for raw_tick, chord in song:
        tick = int(raw_tick)
        if tick < 0 or tick > MAXIMUM_SONG_TICK or tick < previous_tick:
            raise ValueError("Die NBS-Datei enthält eine ungültige Tick-Reihenfolge")
        previous_tick = tick
        collapsed: Dict[Tuple[int, int], Voice] = {}
        for note in chord:
            voice = build_voice(note, volumes, report)
            if voice is None:
                continue
            key = (voice.channel, voice.midi_note)
            existing = collapsed.get(key)
            if existing is None or voice.velocity > existing.velocity:
                if existing is not None:
                    report.collapsed_duplicate_notes += 1
                collapsed[key] = voice
            else:
                report.collapsed_duplicate_notes += 1
        if not collapsed:
            continue
        note_count += len(collapsed)
        if note_count > MAXIMUM_SONG_NOTES:
            raise ValueError("Die NBS-Datei enthält zu viele Noten")
        voices = tuple(sorted(collapsed.values(), key=lambda voice: (voice.program, voice.midi_note)))
        events.append((tick * tick_length, voices))
    if not events:
        raise ValueError("Die NBS-Datei enthält keine spielbaren Noten")
    return events


def schedule_events(
    events: Iterable[Tuple[float, Tuple[Voice, ...]]],
    maximum_notes_per_second: int,
    report: PlaybackReport,
) -> List[ScheduledVoice]:
    scheduled: List[ScheduledVoice] = []
    previous_time = 0.0
    for original_time, voices in events:
        for voice in voices:
            actual_time = max(original_time, previous_time)
            if len(scheduled) >= maximum_notes_per_second:
                actual_time = max(
                    actual_time,
                    scheduled[-maximum_notes_per_second].at_seconds + RATE_WINDOW_SECONDS,
                )
            delay = actual_time - original_time
            if delay > 0.000_001:
                report.rate_delayed_notes += 1
                report.total_rate_delay_seconds += delay
            scheduled.append(ScheduledVoice(actual_time, voice))
            previous_time = actual_time
    return scheduled


def group_scheduled_voices(
    scheduled: Sequence[ScheduledVoice],
) -> Iterable[Tuple[float, List[Voice]]]:
    index = 0
    while index < len(scheduled):
        at_seconds = scheduled[index].at_seconds
        voices: List[Voice] = []
        while index < len(scheduled) and scheduled[index].at_seconds == at_seconds:
            voices.append(scheduled[index].voice)
            index += 1
        yield at_seconds, voices


def play_song(
    song: object,
    output: object,
    note_duration_seconds: float,
    maximum_notes_per_second: int,
) -> PlaybackReport:
    report = PlaybackReport()
    events = build_song_events(song, report)
    scheduled = schedule_events(events, maximum_notes_per_second, report)
    pending_note_offs: List[Tuple[float, int, int, int]] = []
    active_generations: Dict[Tuple[int, int], int] = {}
    sequence = 0
    timeline_shift = 0.0
    started_at = time.perf_counter()
    current_program: Optional[int] = None

    try:
        for at_seconds, voices in group_scheduled_voices(scheduled):
            target_time = started_at + at_seconds + timeline_shift
            release_notes_until(output, pending_note_offs, active_generations, target_time)
            now = time.perf_counter()
            lag = now - target_time
            if lag > MAXIMUM_SCHEDULER_LAG_SECONDS:
                timeline_shift += lag
                target_time = now
            wait_until(target_time)

            by_program: Dict[int, List[Voice]] = {}
            for voice in voices:
                by_program.setdefault(voice.program, []).append(voice)
            for program, program_voices in by_program.items():
                if current_program != program:
                    send_program_change(output, program_voices[0].channel, program)
                    current_program = program
                for voice in program_voices:
                    key = (voice.channel, voice.midi_note)
                    if key in active_generations:
                        send_note_off(output, voice.channel, voice.midi_note)
                    send_note_on(output, voice.channel, voice.midi_note, voice.velocity)
                    sequence += 1
                    active_generations[key] = sequence
                    heapq.heappush(
                        pending_note_offs,
                        (
                            target_time + note_duration_seconds,
                            sequence,
                            voice.channel,
                            voice.midi_note,
                        ),
                    )
                    report.sent_notes += 1

        release_notes_until(output, pending_note_offs, active_generations, None)
    finally:
        release_active_notes(output, active_generations)
        reset_all_channels(output)
    return report


def release_notes_until(
    output: object,
    pending: List[Tuple[float, int, int, int]],
    active_generations: Dict[Tuple[int, int], int],
    deadline: Optional[float],
) -> None:
    while pending and (deadline is None or pending[0][0] <= deadline):
        release_time = pending[0][0]
        wait_until(release_time)
        while pending and pending[0][0] <= release_time + 0.000_001:
            _, generation, channel, midi_note = heapq.heappop(pending)
            key = (channel, midi_note)
            if active_generations.get(key) != generation:
                continue
            send_note_off(output, channel, midi_note)
            active_generations.pop(key, None)


def release_active_notes(output: object, active_generations: Dict[Tuple[int, int], int]) -> None:
    for channel, midi_note in tuple(active_generations):
        send_note_off(output, channel, midi_note)
    active_generations.clear()


def reset_all_channels(output: object) -> None:
    for channel in range(16):
        send_control_change(output, channel, 123, 0)
        send_control_change(output, channel, 120, 0)


def send_note_on(output: object, channel: int, midi_note: int, velocity: int) -> None:
    output.send_message([0x90 | channel, midi_note, velocity])


def send_note_off(output: object, channel: int, midi_note: int) -> None:
    output.send_message([0x80 | channel, midi_note, 0])


def send_program_change(output: object, channel: int, program: int) -> None:
    output.send_message([0xC0 | channel, program])


def send_control_change(output: object, channel: int, control: int, value: int) -> None:
    output.send_message([0xB0 | channel, control, value])


def wait_until(deadline: float) -> None:
    while True:
        remaining = deadline - time.perf_counter()
        if remaining <= 0.0:
            return
        if remaining > 0.004:
            time.sleep(remaining - 0.002)
        elif remaining > 0.000_5:
            time.sleep(remaining / 2.0)


def nearest_semitone(cents: int) -> int:
    semitones = cents / 100.0
    return math.floor(semitones + 0.5) if semitones >= 0.0 else math.ceil(semitones - 0.5)


def fold_midi_note(note: int) -> int:
    while note < LOWEST_PIANO_NOTE:
        note += 12
    while note > HIGHEST_PIANO_NOTE:
        note -= 12
    return note


def clamp(value: int, minimum: int, maximum: int) -> int:
    return max(minimum, min(maximum, value))


def print_report(report: PlaybackReport) -> None:
    print(f"Übertragene Noten: {report.sent_notes}")
    if report.folded_notes:
        print(f"In den Minecraft-Tonbereich gefaltete Noten: {report.folded_notes}")
    if report.rounded_pitch_notes:
        print(f"Auf Halbtöne gerundete Feinstimmungen: {report.rounded_pitch_notes}")
    if report.collapsed_duplicate_notes:
        print(f"Zusammengefasste identische Akkordnoten: {report.collapsed_duplicate_notes}")
    if report.rate_delayed_notes:
        print(
            "Notenrate geschützt: "
            f"{report.rate_delayed_notes} Noten wurden gleichmäßig verzögert "
            f"(kumuliert {report.total_rate_delay_seconds:.2f} s)."
        )
    if report.ignored_panning_notes:
        print(f"Ignorierte NBS-Panningwerte: {report.ignored_panning_notes}")
    if report.unsupported_instruments:
        values = ", ".join(str(value) for value in sorted(report.unsupported_instruments))
        print(f"Eigene NBS-Instrumente wurden als Piano gespielt: {values}")


def play_file(path: Path, arguments: argparse.Namespace) -> None:
    validate_song_file(path)
    load_dependencies()
    song = pynbs.read(str(path))
    print(f"Datei: {path}")
    print(f"Virtueller MIDI-Port: {arguments.port_name}")
    print(f"Tempo: {song.header.tempo} Ticks/s")
    print(f"Notenlimit: {arguments.max_notes_per_second}/s")
    print("Öffne das Web-Piano in Brave und verbinde den angezeigten MIDI-Port.")

    output = rtmidi.MidiOut()
    output.open_virtual_port(arguments.port_name)
    try:
        if arguments.connect_wait > 0.0:
            print(f"Start in {arguments.connect_wait:.1f} Sekunden …")
            time.sleep(arguments.connect_wait)
        report = play_song(
            song,
            output,
            arguments.note_duration_ms / 1_000.0,
            arguments.max_notes_per_second,
        )
    finally:
        output.close_port()
        del output
    print_report(report)
    print("Fertig.")


def restart_random_playback(selected_song: Path, next_connect_wait: float) -> None:
    os.environ[LAST_RANDOM_SONG_ENVIRONMENT] = str(selected_song)
    total_pause = random.SystemRandom().uniform(
        RANDOM_RESTART_MINIMUM_SECONDS,
        RANDOM_RESTART_MAXIMUM_SECONDS,
    )
    restart_pause = max(0.0, total_pause - next_connect_wait)
    print(f"Nächstes zufälliges Lied in ungefähr {total_pause:.1f} Sekunden …")
    time.sleep(restart_pause)
    script = str(Path(__file__).resolve())
    os.execv(sys.executable, [sys.executable, script, *sys.argv[1:]])


def main() -> int:
    arguments = parse_arguments()
    validate_arguments(arguments)
    songs = discover_songs(arguments.songs_dir)
    if arguments.list_songs:
        if not songs:
            print("Keine .nbs-Dateien gefunden.")
            return 0
        for song in songs:
            print(song)
        return 0

    selected_song = select_song(arguments, songs)
    try:
        play_file(selected_song, arguments)
    except KeyboardInterrupt:
        raise
    except Exception as error:
        if not arguments.random_playback:
            raise
        print(
            f"Fehler bei '{selected_song.name}': {type(error).__name__}: {error}",
            file=sys.stderr,
        )
    if arguments.random_playback:
        restart_random_playback(selected_song, arguments.connect_wait)
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except KeyboardInterrupt:
        print("\nGestoppt.")
        raise SystemExit(130)
    except (FileNotFoundError, RuntimeError, ValueError, OSError) as error:
        print(f"Fehler: {error}", file=sys.stderr)
        raise SystemExit(1)
