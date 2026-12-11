#!/usr/bin/env python3

import argparse
import heapq
import math
import os
import sys
import time
from dataclasses import dataclass, field

try:
    import mido
    import pynbs
except ModuleNotFoundError as error:
    print(
        f"Fehlendes Python-Paket '{error.name}'. Installation: pip install mido pynbs python-rtmidi",
        file=sys.stderr,
    )
    raise SystemExit(1)


DEFAULT_PORT = "Midi Through"
DEFAULT_NOTE_DURATION_MILLISECONDS = 35.0
MIDI_NOTE_OFFSET = 21
LOWEST_PIANO_NOTE = 54
HIGHEST_PIANO_NOTE = 78
MAXIMUM_SIMULTANEOUS_VOICES_PER_NOTE = 16

# Die Programmnummern entsprechen exakt der Program-Change-Zuordnung der Piano-Webseite.
NBS_INSTRUMENT_PROGRAMS = {
    0: 0,    # Piano
    1: 32,   # Double Bass
    2: 116,  # Bass Drum
    3: 118,  # Snare
    4: 119,  # Click / Hi-Hat
    5: 24,   # Guitar
    6: 73,   # Flute
    7: 9,    # Bell
    8: 10,   # Chime
    9: 12,   # Xylophone
    10: 11,  # Iron Xylophone
    11: 113, # Cow Bell
    12: 64,  # Didgeridoo
    13: 120, # Bit
    14: 104, # Banjo
    15: 8,   # Pling
}


@dataclass(frozen=True)
class Voice:
    midi_note: int
    program: int
    velocity: int


@dataclass
class PlaybackReport:
    unsupported_instruments: set = field(default_factory=set)
    sent_notes: int = 0
    folded_notes: int = 0
    rounded_pitch_notes: int = 0
    ignored_panning_notes: int = 0
    dropped_voices: int = 0


def parse_arguments():
    parser = argparse.ArgumentParser(
        description="Spielt eine Open-NBS-Datei ueber MIDI auf dem Flunar-Web-Piano ab."
    )
    parser.add_argument("file", nargs="?", help="Pfad zur .nbs-Datei")
    parser.add_argument(
        "--port",
        default=os.environ.get("PIANO_MIDI_PORT", DEFAULT_PORT),
        help="Exakter Name oder eindeutiger Teil des MIDI-Ausgangsports",
    )
    parser.add_argument(
        "--note-duration-ms",
        type=float,
        default=DEFAULT_NOTE_DURATION_MILLISECONDS,
        help="Maximale Dauer eines MIDI-Tastendrucks in Millisekunden (Standard: 35)",
    )
    parser.add_argument(
        "--list-ports",
        action="store_true",
        help="Verfuegbare MIDI-Ausgangsports anzeigen und beenden",
    )
    return parser.parse_args()


def resolve_port(requested_port):
    ports = mido.get_output_names()
    if requested_port in ports:
        return requested_port

    normalized = requested_port.casefold()
    matches = [port for port in ports if normalized in port.casefold()]
    if len(matches) == 1:
        return matches[0]
    if not ports:
        raise RuntimeError("Es wurde kein MIDI-Ausgangsport gefunden.")
    if not matches:
        raise RuntimeError(
            f"MIDI-Port '{requested_port}' wurde nicht gefunden. Verfuegbar: {', '.join(ports)}"
        )
    raise RuntimeError(
        f"MIDI-Port '{requested_port}' ist nicht eindeutig. Treffer: {', '.join(matches)}"
    )


def layer_volumes(song):
    volumes = {}
    for index, layer in enumerate(getattr(song, "layers", ())):
        layer_id = int(getattr(layer, "id", index))
        volumes[layer_id] = clamp(int(getattr(layer, "volume", 100)), 0, 100)
    return volumes


def build_voices(chord, volumes, report):
    voices = []
    for note in chord:
        instrument = int(getattr(note, "instrument", 0))
        program = NBS_INSTRUMENT_PROGRAMS.get(instrument)
        if program is None:
            report.unsupported_instruments.add(instrument)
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
            continue
        velocity = clamp(round(effective_percent * 127.0 / 100.0), 1, 127)
        voices.append(Voice(midi_note, program, velocity))

    return voices


def nearest_semitone(cents):
    semitones = cents / 100.0
    return math.floor(semitones + 0.5) if semitones >= 0.0 else math.ceil(semitones - 0.5)


def fold_midi_note(note):
    while note < LOWEST_PIANO_NOTE:
        note += 12
    while note > HIGHEST_PIANO_NOTE:
        note -= 12
    return note


def play_song(song, output, maximum_note_duration):
    tempo = float(song.header.tempo)
    if not math.isfinite(tempo) or tempo <= 0.0:
        raise ValueError(f"Ungueltiges NBS-Tempo: {tempo}")

    tick_length = 1.0 / tempo
    note_duration = min(maximum_note_duration, tick_length * 0.45)
    note_duration = max(note_duration, 0.001)
    volumes = layer_volumes(song)
    pending_note_offs = []
    active_notes = set()
    report = PlaybackReport()
    sequence = 0
    started_at = time.perf_counter()

    try:
        for tick, chord in song:
            target_time = started_at + int(tick) * tick_length
            release_notes_until(output, pending_note_offs, active_notes, target_time)
            sleep_until(target_time)

            voices_per_note = {}
            note_off_time = max(target_time, time.perf_counter()) + note_duration
            for voice in build_voices(chord, volumes, report):
                channel = voices_per_note.get(voice.midi_note, 0)
                if channel >= MAXIMUM_SIMULTANEOUS_VOICES_PER_NOTE:
                    report.dropped_voices += 1
                    continue
                voices_per_note[voice.midi_note] = channel + 1

                output.send(mido.Message(
                    "program_change",
                    channel=channel,
                    program=voice.program,
                ))
                output.send(mido.Message(
                    "note_on",
                    channel=channel,
                    note=voice.midi_note,
                    velocity=voice.velocity,
                ))
                active_notes.add((channel, voice.midi_note))
                heapq.heappush(
                    pending_note_offs,
                    (note_off_time, sequence, channel, voice.midi_note),
                )
                sequence += 1
                report.sent_notes += 1

        release_notes_until(output, pending_note_offs, active_notes, None)
    finally:
        release_active_notes(output, active_notes)

    print(f"Uebertragene Noten: {report.sent_notes}")
    if report.folded_notes:
        print(f"In den Minecraft-Tonbereich gefaltete Noten: {report.folded_notes}")
    if report.rounded_pitch_notes:
        print(f"Auf Halbtoene gerundete Feinstimmungen: {report.rounded_pitch_notes}")
    if report.ignored_panning_notes:
        print(
            "Hinweis: "
            f"{report.ignored_panning_notes} Panning-Werte wurden ignoriert, "
            "da das Piano seinen Klang raeumlich am registrierten Schild erzeugt."
        )
    if report.unsupported_instruments:
        ids = ", ".join(str(value) for value in sorted(report.unsupported_instruments))
        print(f"Hinweis: Nicht unterstuetzte eigene NBS-Instrumente wurden als Piano gespielt: {ids}")
    if report.dropped_voices:
        print(
            "Warnung: "
            f"{report.dropped_voices} Stimmen ueberschritten das MIDI-Limit von "
            "16 gleichzeitig identischen Tonhoehen."
        )


def release_notes_until(output, pending, active_notes, deadline):
    while pending and (deadline is None or pending[0][0] <= deadline):
        note_off_time, _, channel, midi_note = heapq.heappop(pending)
        sleep_until(note_off_time)
        output.send(mido.Message(
            "note_off",
            channel=channel,
            note=midi_note,
            velocity=0,
        ))
        active_notes.discard((channel, midi_note))


def release_active_notes(output, active_notes):
    for channel, midi_note in tuple(active_notes):
        output.send(mido.Message(
            "note_off",
            channel=channel,
            note=midi_note,
            velocity=0,
        ))
    active_notes.clear()


def sleep_until(deadline):
    while (remaining := deadline - time.perf_counter()) > 0.0:
        time.sleep(remaining)


def clamp(value, minimum, maximum):
    return max(minimum, min(maximum, value))


def main():
    arguments = parse_arguments()
    ports = mido.get_output_names()
    if arguments.list_ports:
        if ports:
            print("\n".join(ports))
        else:
            print("Keine MIDI-Ausgangsports gefunden.")
        return 0

    if not arguments.file:
        raise ValueError("Es wurde keine .nbs-Datei angegeben")

    if not math.isfinite(arguments.note_duration_ms) or arguments.note_duration_ms <= 0.0:
        raise ValueError("--note-duration-ms muss groesser als 0 sein")

    file_path = os.path.abspath(os.path.expanduser(arguments.file))
    if not os.path.isfile(file_path):
        raise FileNotFoundError(f"Datei nicht gefunden: {file_path}")

    port = resolve_port(arguments.port)
    song = pynbs.read(file_path)
    print(f"Datei: {file_path}")
    print(f"Port: {port}")
    print(f"Tempo: {song.header.tempo} Ticks/s")

    with mido.open_output(port) as output:
        play_song(song, output, arguments.note_duration_ms / 1000.0)

    print("Fertig.")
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
