#!/usr/bin/env bash

set -Eeuo pipefail

# Hier den Pfad zu deinem privaten age-Schlüssel eintragen.
PRIVATE_KEY="$HOME/Backup-Schluessel/le-backup-identity.txt"

function error() {
  printf 'FEHLER: %s\n' "$1" >&2
  exit 1
}

[[ $# -eq 1 ]] || error "Aufruf: $0 <Backup.tar.zst.age>"
command -v age >/dev/null 2>&1 || error "age fehlt. Installation: brew install age"
command -v zstd >/dev/null 2>&1 || error "zstd fehlt. Installation: brew install zstd"
command -v tar >/dev/null 2>&1 || error "tar fehlt."
[[ -f "$PRIVATE_KEY" ]] || error "Privater Schlüssel fehlt: $PRIVATE_KEY"

ARCHIVE="$1"
[[ -f "$ARCHIVE" ]] || error "Backup-Datei fehlt: $ARCHIVE"
[[ "$ARCHIVE" == *.tar.zst.age ]] || error "Unterstützt werden .tar.zst.age-Dateien."

ARCHIVE_DIRECTORY="$(cd -- "$(dirname -- "$ARCHIVE")" && pwd -P)"
ARCHIVE_NAME="$(basename -- "$ARCHIVE")"
OUTPUT_DIRECTORY="$ARCHIVE_DIRECTORY/${ARCHIVE_NAME%.tar.zst.age}-entpackt"

[[ ! -e "$OUTPUT_DIRECTORY" ]] || error "Zielordner existiert bereits: $OUTPUT_DIRECTORY"
mkdir -- "$OUTPUT_DIRECTORY"

printf 'Entschlüssele und entpacke: %s\n' "$ARCHIVE_NAME"
if ! age --decrypt --identity "$PRIVATE_KEY" "$ARCHIVE" \
  | zstd --decompress --stdout \
  | tar -xf - -C "$OUTPUT_DIRECTORY"; then
  error "Wiederherstellung fehlgeschlagen. Der Zielordner kann unvollständig sein."
fi

printf 'Fertig: %s\n' "$OUTPUT_DIRECTORY"
