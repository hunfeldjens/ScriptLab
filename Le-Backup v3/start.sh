#!/bin/bash
#Code by Jens Hunfeld - Lehrling
#Version 1.0.0
log_path=$main_verz/logs
main_verz=`pwd`
config_file=$main_verz/config.yml
system_prefix=$(grep -A1 "^global-config:" "$config_file" | grep "system-prefix:" | awk '{print $2}')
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
create_logs=$(grep -A1 "^Logs:" "$config_file" | grep "create-logs:" | awk '{print $2}')
log_path=$(grep -A1 "^Logs:" "$config_file" | grep "path:" | awk '{print $2}')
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
debug_mode=$(grep -A1 "^debug:" "$config_file" | grep "Activate:" | awk '{print $2}')
debug_screen=$(grep -A1 "^debug:" "$config_file" | grep "debug-screen:" | awk '{print $2}')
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



echo "backup_path: $backup_path"
echo "today_backup_dir: $today_backup_dir"
echo "backup_script: $backup_script"
echo "main_verz: $main_verz"


if [[ "$backup_enabled" == "true" ]]; then
  if [ -d "$backup_path" ]; then
    if [ -e "$today_backup_dir" ]; then
      errorMessage "Backup already exists for today in $today_backup_dir. Aborting backup process."
    else
      if [ -f "$backup_script" ]; then
        Message "Starting backup script: $backup_script"
        bash $backup_script
        cd $main_verz
      else
        errorMessage "Backup script $backup_script not found or not executable in $backup_path."
      fi
    fi
    cd "$backup_path" || { errorMessage "Failed to change directory to $backup_path"; exit 1; }
    Message "Switched to backup directory: $backup_path"
  else
    errorMessage "Backup directory $backup_path does not exist."
    echo "$backup_path"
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