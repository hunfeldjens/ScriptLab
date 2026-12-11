#!/bin/sh

set -eu

SCRIPT_DIR=$(
    CDPATH= cd -- "$(dirname -- "$0")"
    pwd -P
)
VENV_DIR="$SCRIPT_DIR/.venv"
PYTHON="$VENV_DIR/bin/python3"
PLAYER_SCRIPT="$SCRIPT_DIR/music_stable_macos.py"

if [ "${1:-}" = "--install" ]; then
    if [ ! -x "$PYTHON" ]; then
        /usr/bin/python3 -m venv "$VENV_DIR"
    fi
    "$PYTHON" -m pip install --upgrade pip
    if [ -f "$SCRIPT_DIR/requirements.txt" ]; then
        "$PYTHON" -m pip install -r "$SCRIPT_DIR/requirements.txt"
    else
        printf '%s\n' "requirements.txt fehlt; installiere die festgelegten Pakete direkt." >&2
        "$PYTHON" -m pip install 'pynbs==1.1.0' 'python-rtmidi==1.5.8'
    fi
    printf '%s\n' "Installation abgeschlossen."
    exit 0
fi

if [ ! -x "$PYTHON" ]; then
    printf '%s\n' "Die lokale Python-Umgebung fehlt. Führe zuerst aus:" >&2
    printf '  %s --install\n' "$0" >&2
    exit 1
fi

if [ ! -f "$PLAYER_SCRIPT" ]; then
    printf 'Die Wiedergabedatei fehlt: %s\n' "$PLAYER_SCRIPT" >&2
    exit 1
fi

exec "$PYTHON" "$PLAYER_SCRIPT" "$@"
