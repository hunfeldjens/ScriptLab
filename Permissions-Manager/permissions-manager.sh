#!/usr/bin/env bash
set -Eeuo pipefail

umask 0077

readonly SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly CONFIG_READER="${SCRIPT_DIR}/lib/config_reader.py"
readonly LOG_DIR="${SCRIPT_DIR}/logs"
readonly STATE_DIR="${SCRIPT_DIR}/state"
readonly LOCK_FILE="/run/lock/flunar-permissions-manager.lock"

CONFIG_FILE="${SCRIPT_DIR}/config/config.yml"
MODE="run"

usage() {
  cat <<'EOF'
Verwendung:
  permissions-manager.sh [--run|--full|--check|--list] [--config DATEI]

  --run          Regulärer Cron-Lauf; vollständige Prüfung nach Intervall.
  --full         Alle konfigurierten Ziele vollständig normalisieren.
  --check        Abhängigkeiten und Konfiguration prüfen, nichts ändern.
  --list         Konfigurierte Ziele anzeigen, nichts ändern.
  --config DATEI Abweichende Konfigurationsdatei verwenden.
  --help         Diese Hilfe anzeigen.
EOF
}

fail() {
  printf 'FEHLER: %s\n' "$*" >&2
  exit 1
}

while (($# > 0)); do
  case "$1" in
    --run|--full|--check|--list)
      MODE="${1#--}"
      shift
      ;;
    --config)
      (($# >= 2)) || fail "--config benötigt einen Dateipfad."
      CONFIG_FILE="$2"
      shift 2
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      fail "Unbekannte Option: $1"
      ;;
  esac
done

check_dependencies() {
  local command_name
  local -a required_commands=(
    awk bash chown chmod date find flock getfacl id install mv python3 setfacl
    sha256sum stat tee touch wc
  )

  for command_name in "${required_commands[@]}"; do
    command -v "$command_name" >/dev/null 2>&1 \
      || fail "Erforderlicher Befehl fehlt: ${command_name}"
  done

  [[ -x "$CONFIG_READER" ]] || fail "Konfigurationsleser fehlt oder ist nicht ausführbar: ${CONFIG_READER}"
  [[ -f "$CONFIG_FILE" ]] || fail "Konfigurationsdatei fehlt: ${CONFIG_FILE}"
  python3 -c 'import yaml' >/dev/null 2>&1 \
    || fail "Python-Modul PyYAML ist nicht installiert."
}

check_dependencies
python3 "$CONFIG_READER" check "$CONFIG_FILE"

if [[ "$MODE" == "check" ]]; then
  printf 'Konfiguration und Abhängigkeiten sind gültig.\n'
  exit 0
fi

mapfile -t TARGET_RECORDS < <(python3 "$CONFIG_READER" targets "$CONFIG_FILE")

if [[ "$MODE" == "list" ]]; then
  printf '%-8s %-24s %-42s %-18s %-18s %s\n' \
    STATUS NAME PFAD BESITZER GRUPPE TOPLEVEL_SHELL
  for record in "${TARGET_RECORDS[@]}"; do
    IFS=$'\t' read -r enabled name path owner group top_level_shell <<<"$record"
    if [[ "$enabled" == "1" ]]; then
      status="aktiv"
    else
      status="inaktiv"
    fi
    printf '%-8s %-24s %-42s %-18s %-18s %s\n' \
      "$status" "$name" "$path" "$owner" "$group" "$top_level_shell"
  done
  exit 0
fi

((EUID == 0)) || fail "--run und --full müssen als root ausgeführt werden."

install -d -o root -g root -m 0700 "$LOG_DIR" "$STATE_DIR"

IFS=$'\t' read -r LOG_RETENTION_DAYS FULL_REAPPLY_INTERVAL_HOURS \
  < <(python3 "$CONFIG_READER" settings "$CONFIG_FILE")

readonly LOG_FILE="${LOG_DIR}/$(date '+%Y-%m-%d').log"
touch "$LOG_FILE"
chmod 0600 "$LOG_FILE"
chown root:root "$LOG_FILE"

log() {
  local level="$1"
  shift
  printf '%s [%s] %s\n' "$(date --iso-8601=seconds)" "$level" "$*" \
    | tee -a "$LOG_FILE"
}

on_error() {
  local exit_code=$?
  local line_number="$1"
  log ERROR "Lauf in Zeile ${line_number} fehlgeschlagen (Exitcode ${exit_code})."
  exit "$exit_code"
}
trap 'on_error "$LINENO"' ERR

exec 9>"$LOCK_FILE"
if ! flock -n 9; then
  log WARN "Ein anderer Rechte-Lauf ist bereits aktiv; dieser Lauf wird nicht parallel gestartet."
  exit 75
fi

find "$LOG_DIR" -xdev -type f -name '*.log' -mtime "+${LOG_RETENTION_DAYS}" -delete

readonly CONFIG_HASH_FILE="${STATE_DIR}/config.sha256"
readonly LAST_FULL_FILE="${STATE_DIR}/last-full-reapply"
current_config_hash="$(sha256sum "$CONFIG_FILE" | awk '{print $1}')"
stored_config_hash=""
[[ -f "$CONFIG_HASH_FILE" ]] && stored_config_hash="$(<"$CONFIG_HASH_FILE")"

full_required=0
full_reason="regulärer Korrekturlauf"

if [[ "$MODE" == "full" ]]; then
  full_required=1
  full_reason="manuell angeforderte Vollprüfung"
elif [[ "$current_config_hash" != "$stored_config_hash" ]]; then
  full_required=1
  full_reason="geänderte Konfiguration"
elif [[ ! -f "$LAST_FULL_FILE" ]]; then
  full_required=1
  full_reason="fehlender Vollprüfungsstatus"
else
  now_epoch="$(date +%s)"
  last_full_epoch="$(stat -c '%Y' "$LAST_FULL_FILE")"
  full_interval_seconds=$((FULL_REAPPLY_INTERVAL_HOURS * 3600))
  if ((now_epoch - last_full_epoch >= full_interval_seconds)); then
    full_required=1
    full_reason="planmäßige vollständige ACL-Prüfung"
  fi
fi

normalize_all_directories() {
  local path="$1"
  local owner="$2"
  local group="$3"

  find -P "$path" -xdev -type d \
    -exec chmod u+rwx,g+rwx,g+s,o-rwx,u-s,o-t -- {} +
  find -P "$path" -xdev -type d \
    -exec setfacl -m \
      "u::rwx,u:${owner}:rwx,g::rwx,g:${group}:rwx,m::rwx,o::---" -- {} +
  find -P "$path" -xdev -type d \
    -exec setfacl -m \
      "d:u::rwx,d:u:${owner}:rwx,d:g::rwx,d:g:${group}:rwx,d:m::rwx,d:o::---" -- {} +
}

normalize_all_files() {
  local path="$1"
  local owner="$2"
  local group="$3"

  find -P "$path" -xdev -type f ! -perm /0111 \
    -exec chmod u+rw,g+rw,u-x,g-x,o-rwx,u-s,g-s -- {} + \
    -exec setfacl -m \
      "u::rw-,u:${owner}:rw-,g::rw-,g:${group}:rw-,m::rw-,o::---" -- {} +
  find -P "$path" -xdev -type f -perm /0111 \
    -exec chmod u+rwx,g+rwx,o-rwx,u-s,g-s -- {} + \
    -exec setfacl -m \
      "u::rwx,u:${owner}:rwx,g::rwx,g:${group}:rwx,m::rwx,o::---" -- {} +
}

normalize_mismatched_directories() {
  local path="$1"
  local owner="$2"
  local group="$3"

  find -P "$path" -xdev -type d \
    \( ! -user "$owner" -o ! -group "$group" \) \
    -exec chmod u+rwx,g+rwx,g+s,o-rwx,u-s,o-t -- {} +
  find -P "$path" -xdev -type d \
    \( ! -user "$owner" -o ! -group "$group" \) \
    -exec setfacl -m \
      "u::rwx,u:${owner}:rwx,g::rwx,g:${group}:rwx,m::rwx,o::---" -- {} +
  find -P "$path" -xdev -type d \
    \( ! -user "$owner" -o ! -group "$group" \) \
    -exec setfacl -m \
      "d:u::rwx,d:u:${owner}:rwx,d:g::rwx,d:g:${group}:rwx,d:m::rwx,d:o::---" -- {} +
}

normalize_mismatched_files() {
  local path="$1"
  local owner="$2"
  local group="$3"

  find -P "$path" -xdev -type f ! -perm /0111 \
    \( ! -user "$owner" -o ! -group "$group" \) \
    -exec chmod u+rw,g+rw,u-x,g-x,o-rwx,u-s,g-s -- {} + \
    -exec setfacl -m \
      "u::rw-,u:${owner}:rw-,g::rw-,g:${group}:rw-,m::rw-,o::---" -- {} +
  find -P "$path" -xdev -type f -perm /0111 \
    \( ! -user "$owner" -o ! -group "$group" \) \
    -exec chmod u+rwx,g+rwx,o-rwx,u-s,g-s -- {} + \
    -exec setfacl -m \
      "u::rwx,u:${owner}:rwx,g::rwx,g:${group}:rwx,m::rwx,o::---" -- {} +
}

normalize_mismatched_modes() {
  local path="$1"
  local owner="$2"
  local group="$3"

  find -P "$path" -xdev -type d \
    \( ! -perm -2770 -o -perm /0007 -o -perm /5000 \) \
    -exec chmod u+rwx,g+rwx,g+s,o-rwx,u-s,o-t -- {} + \
    -exec setfacl -m \
      "u::rwx,u:${owner}:rwx,g::rwx,g:${group}:rwx,m::rwx,o::---" -- {} + \
    -exec setfacl -m \
      "d:u::rwx,d:u:${owner}:rwx,d:g::rwx,d:g:${group}:rwx,d:m::rwx,d:o::---" -- {} +

  find -P "$path" -xdev -type f ! -perm /0111 \
    \( ! -perm -0660 -o -perm /0007 -o -perm /6000 \) \
    -exec chmod u+rw,g+rw,u-x,g-x,o-rwx,u-s,g-s -- {} + \
    -exec setfacl -m \
      "u::rw-,u:${owner}:rw-,g::rw-,g:${group}:rw-,m::rw-,o::---" -- {} +

  find -P "$path" -xdev -type f -perm /0111 \
    \( ! -perm -0770 -o -perm /0007 -o -perm /6000 \) \
    -exec chmod u+rwx,g+rwx,o-rwx,u-s,g-s -- {} + \
    -exec setfacl -m \
      "u::rwx,u:${owner}:rwx,g::rwx,g:${group}:rwx,m::rwx,o::---" -- {} +
}

normalize_target_full() {
  local path="$1"
  local owner="$2"
  local group="$3"

  normalize_all_directories "$path" "$owner" "$group"
  normalize_all_files "$path" "$owner" "$group"
  find -P "$path" -xdev \( -type d -o -type f -o -type l \) \
    -exec chown -h -- "${owner}:${group}" {} +
}

normalize_target_incremental() {
  local path="$1"
  local owner="$2"
  local group="$3"

  normalize_mismatched_directories "$path" "$owner" "$group"
  normalize_mismatched_files "$path" "$owner" "$group"

  find -P "$path" -xdev \( ! -user "$owner" -o ! -group "$group" \) \
    -exec chown -h -- "${owner}:${group}" {} +

  normalize_mismatched_modes "$path" "$owner" "$group"

  setfacl -m \
    "u::rwx,u:${owner}:rwx,g::rwx,g:${group}:rwx,m::rwx,o::---" \
    "$path"
  setfacl -m \
    "d:u::rwx,d:u:${owner}:rwx,d:g::rwx,d:g:${group}:rwx,d:m::rwx,d:o::---" \
    "$path"
}

log INFO "Rechte-Lauf gestartet (${full_reason})."

processed_targets=0
for record in "${TARGET_RECORDS[@]}"; do
  IFS=$'\t' read -r enabled name path owner group top_level_shell <<<"$record"
  [[ "$enabled" == "1" ]] || continue

  log INFO "Ziel '${name}' wird geprüft: ${path}"

  if ((full_required == 1)); then
    normalize_target_full "$path" "$owner" "$group"
  else
    normalize_target_incremental "$path" "$owner" "$group"
  fi

  if [[ "$top_level_shell" == "1" ]]; then
    find -P "$path" -xdev -maxdepth 1 -type f -name '*.sh' \
      -exec chmod u+x,g+x,o-rwx,u-s,g-s -- {} + \
      -exec setfacl -m \
        "u::rwx,u:${owner}:rwx,g::rwx,g:${group}:rwx,m::rwx,o::---" -- {} +
  fi

  special_count="$(find -P "$path" -xdev \
    ! -type d ! -type f ! -type l -printf '.' | wc -c)"
  if ((special_count > 0)); then
    log WARN "Ziel '${name}' enthält ${special_count} Spezialdatei(en); Modi und ACLs dieser Objekte wurden nicht verändert."
  fi

  log INFO "Ziel '${name}' erfolgreich geprüft."
  ((processed_targets += 1))
done

((processed_targets > 0)) || fail "Es ist kein Ziel aktiviert."

printf '%s\n' "$current_config_hash" >"${CONFIG_HASH_FILE}.tmp"
chmod 0600 "${CONFIG_HASH_FILE}.tmp"
mv -f "${CONFIG_HASH_FILE}.tmp" "$CONFIG_HASH_FILE"

if ((full_required == 1)); then
  touch "${LAST_FULL_FILE}.tmp"
  chmod 0600 "${LAST_FULL_FILE}.tmp"
  mv -f "${LAST_FULL_FILE}.tmp" "$LAST_FULL_FILE"
fi

log INFO "Rechte-Lauf erfolgreich beendet; ${processed_targets} Ziel(e) verarbeitet."

