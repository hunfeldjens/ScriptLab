#!/bin/bash
#Code by Jens Hunfeld - Lehrling
#Version 1.1.0
Tmux_screen_name=Cloud
_temp="/tmp/answer.$$"
PN=`basename "$0"`
dialog 2>$_temp
DVER=`cat $_temp | head -1`
main_verz=`pwd`
config_file=../config.yml
system_prefix=$(awk '/^global-config::/ {found=1} found && /system-prefix:/ {sub(/.*system-prefix: */, ""); print; exit}' "$config_file")
VER=1.1.0
function rMessage() {
   echo -e "$(date "+%T") $system_prefix: \\033[31;1m${*}\\033[0m"
}
function gMessage() {
    echo -e "$(date "+%T") $system_prefix: \\033[32;1m${*}\\033[0m"
}
function yMessage() {
   echo -e "$(date "+%T") $system_prefix: \\033[33;1m${*}\\033[0m"
}
error_exit() {
  local message="$1"
  errorMessage "Error! $message"
  exit 1
}
create_logs=$(awk '/^Logs:/ {found=1} found && /create-logs:/ {sub(/.*create-logs: */, ""); print; exit}' "$config_file")
log_path=$(awk '/^Logs:/ {found=1} found && /path:/ {sub(/.*path: */, ""); print; exit}' "$config_file")
function logMessage() {
    if [[ "$create_logs" == "true" ]]; then
        echo -e "$(date "+%T")-$system_prefix: ${*}" >> "$log_path/$(date "+%d.%m.%Y")/latestlog.txt"
    fi
}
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
debug_mode=$(awk '/^debug:/ {found=1} found && /Activate:/ {sub(/.*Activate: */, ""); print; exit}' "$config_file")
debug_screen=$(awk '/^debug:/ {found=1} found && /debug-screen:/ {sub(/.*debug-screen: */, ""); print; exit}' "$config_file")
if [[ "$debug_mode" == "true" ]]; then
  function debugMessage() {
    screen -S "$debug_screen" -p 0 -X stuff "say $(date "+%T")-$system_prefix: ${*} ^M"
  }
fi
function Message() {
  logMessage "${*}"
  gMessage "${*}"
  if [[ "$debug_mode" == "true" ]]; then
      debugMessage "${*}"
  fi
}
function errorMessage() {
  logMessage "${*}"
  rMessage "${*}"
  if [[ "$debug_mode" == "true" ]]; then
      debugMessage "${*}"
  fi
}
function infoMessage() {
  logMessage "${*}"
  yMessage "${*}"
  if [[ "$debug_mode" == "true" ]]; then
      debugMessage "${*}"
  fi
}
while true; do 
do_all_server_restart() {
    cd $main_verz
        cd ../
            bash cron.sh
    cd $main_verz
}

do_server_maintenance() {
    cd $main_verz
        bash Maintenance.sh
}

do_create_backup() {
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
        dialog --title "Backup Status" --msgbox "A backup already exists for today in $today_backup_dir. Aborting backup process." 8 60
        if [ -e $today_backup_dir ]; then
            dialog --title "Backup Status" --yesno "Do you want to create an additional backup?" 8 60
            response=$?

            if [ $response -eq 0 ]; then
                # Backup-Logik ausführen
                Message "Creating additional backup..."
                clear
                bash $backup_script
            else
                errorMessage "Backup process aborted."
                dialog --title "Backup Status" --msgbox "Backup process aborted." 6 40 --timeout 2
            fi
        else
            # Normal Backup-Logik ausführen
            Message "No existing backup, creating new backup..."
            dialog --title "Backup Status" --msgbox "No existing backup, creating new backup..." 6 40 --timeout 2
        fi

      else
        Message "Starting backup script: $backup_script"
          bash $backup_script
            Message "Automatic Backup created successfully"
            dialog --title "Backup Status" --msgbox "Automatic Backup created successfully" 8 60 --timeout 2
      fi
else
  Message "Backups are not enabled in the configuration."
  dialog --title "Backup Status" --msgbox "Backups are not enabled in the configuration." 8 60 --timeout 2
fi
}

do_console_kill() {
   tmux kill-session
   pkill -f start.sh
}


    dialog --title "Le-Manager- Operating system "\
        --cancel-label "Refresh" \
        --menu "Move using [UP] [DOWN], [Enter] to select" 17 60 10\
        all_aerver_restart "re-start all server"\
        Maintenance "ebable/disable the maintenance mode"\
        create_Backup "Create a backup of the servers"\
        Quit "Exit Operating system" 2>$_temp 2>$_temp
    opt=${?}
    if [ $opt != 0 ]; then rm $_temp; break; fi
    menuitem=`cat $_temp`
    echo "menu=$menuitem"
    case $menuitem in
        all_server_restart) do_all_server_restart;;
        Maintenance) do_server_maintenance;;
        create_Backup) do_create_backup;;
        Quit) do_console_kill; rm $_temp;;
    esac
done
bash cloud_server_verwaltung.sh