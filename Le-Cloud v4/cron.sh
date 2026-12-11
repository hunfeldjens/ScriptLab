#!/bin/bash
#Code by Jens Hunfeld - Lehrling
#Version 1.0.0
log_path=$main_verz/logs
main_verz=`pwd`
config_file=$main_verz/config.yml
system_prefix=$(awk '/^global-config::/ {found=1} found && /system-prefix:/ {sub(/.*system-prefix: */, ""); print; exit}' "$config_file")

function rMessage() {
   echo -e "$(date "+%T") $system_prefix: \\033[31;1m${*}\\033[0m"
}
function gMessage() {
    echo -e "$(date "+%T") $system_prefix: \\033[32;1m${*}\\033[0m"
}
error_exit() {
  local message="$1" # Nachricht, die angezeigt werden soll
  errorMessage "Error! $message"
  exit 1
}
# Function for logging messages to a file
create_logs=$(awk '/^Logs:/ {found=1} found && /create-logs:/ {sub(/.*create-logs: */, ""); print; exit}' "$config_file")
log_path=$(awk '/^Logs:/ {found=1} found && /path:/ {sub(/.*path: */, ""); print; exit}' "$config_file")
function logMessage() {
    if [[ "$create_logs" == "true" ]]; then
        echo -e "$(date "+%T")-$system_prefix: ${*}" >> "$log_path/$(date "+%d.%m.%Y")/latestlog.txt"
    fi
}
#section to ensure log directory and daily subdirectory exist
if [[ "$create_logs" == "true" ]]; then
    if [ ! -d "$log_path" ]; then
        mkdir -p "$log_path"
        Message "Log directory created: $log_path"
        system_restart=true
    fi
    daily_log_dir="$log_path/$(date "+%d.%m.%Y")"
    if [ ! -d "$daily_log_dir" ]; then
        mkdir "$daily_log_dir"
        Message "Daily log directory created: $daily_log_dir"
    fi
fi
# Debug configuration
debug_mode=$(awk '/^debug:/ {found=1} found && /Activate:/ {sub(/.*Activate: */, ""); print; exit}' "$config_file")
debug_screen=$(awk '/^debug:/ {found=1} found && /debug-screen:/ {sub(/.*debug-screen: */, ""); print; exit}' "$config_file")
if [[ "$debug_mode" == "true" ]]; then
  function debugMessage() {
    screen -S "$debug_screen" -p 0 -X stuff "say $(date "+%T")-$system_prefix: ${*} ^M"
  }
fi
# Main message function to log and display messages
function Message() {
  logMessage "${*}"
  gMessage "${*}"
  if [[ "$debug_mode" == "true" ]]; then
      debugMessage "${*}"
  fi
}
# Error message function to log and display errors
function errorMessage() {
  logMessage "${*}"
  rMessage "${*}"
  if [[ "$debug_mode" == "true" ]]; then
      debugMessage "${*}"
  fi
}
#crontab starting
if [[ "$system_restart" == "true" ]]; then
  Message "Minecraft server start System"
  Message "Le-Manager. -----   Creator; Jens Hunfeld | Lehrling"
  Message "loading....."
  Message "Prefix changed to $system_prefix"
fi
# Retrieve Backup settings from config
backup_enabled=$(awk '/^Backups:/ {found=1} found && /Activate:/ {sub(/.*Activate: */, ""); print; exit}' "$config_file")
backup_path=$(awk '/^Backups:/ {found=1} found && /code-path:/ {sub(/.*code-path: */, ""); print; exit}' "$config_file")
backup_script=$(awk '/^Backups:/ {found=1} found && /script-name:/ {sub(/.*script-name: */, ""); print; exit}' "$config_file")
backup_save_path=$(awk '/^Backups:/ {found=1} found && /save_path:/ {sub(/.*save_path: */, ""); print; exit}' "$config_file")
today_backup_dir="$backup_save_path/$(date "+%d.%m.%Y")"
if [[ "$backup_enabled" == "true" ]]; then
  Message "Backup system loading..."
  cd $main_verz
    cd $backup_path
      if [ -e $today_backup_dir ]; then
        Message "Backup already exists for today in $today_backup_dir. Aborting backup process."
      else
        Message "Starting backup script: $backup_script"
          bash $backup_script
            Message "Automatic Backup created successfully"
      fi
else
  Message "Backups are not enabled in the configuration."
fi
directory=$(awk '/^global-config:/ {found=1} found && /script-path:/ {sub(/.*script-path: */, ""); print; exit}' "$config_file")
server_scripts_path="$main_verz$directory"
if [ ! -d "$server_scripts_path" ]; then
  errorMessage "The scripts directory $server_scripts_path does not exist."
fi
if [ -z "$(ls -A "$server_scripts_path"/*.sh 2>/dev/null)" ]; then
  errorMessage "No shell scripts found in the $server_scripts_path directory."
fi

for script in "$server_scripts_path"/*.sh; do
  if [ -f "$script" ]; then
    chmod +x "$script"
    Message "Starting $script"
    (
      cd "$server_scripts_path" || exit 1
      "$script"
    )
  else
    errorMessage "No .sh scripts found in the $server_scripts_path directory."
  fi
done
cd "$main_verz"