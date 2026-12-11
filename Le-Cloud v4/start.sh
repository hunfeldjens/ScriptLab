#!/bin/bash
#!/bin/bash
#Code by Jens Hunfeld - Lehrling
#Version 1.1.0
main_verz=`pwd`
config_file="config.yml"
Tmux_screen_name_admin=Le-Manager-Administrator
system_prefix=$(awk '/^global-config:/ {found=1} found && /system-prefix:/ {sub(/.*system-prefix: */, ""); print; exit}' "$config_file")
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
#AUTHORIZED_CALLER_PATH="start.sh"
#PARENT_PID=$PPID
#PARENT_CMD=$(ps -o args= $PARENT_PID)
#if [[ "$PARENT_CMD" != *"$AUTHORIZED_CALLER_PATH"* ]]; then
#    errorMessage "Dieses Skript darf nur von $AUTHORIZED_CALLER_PATH aufgerufen werden."
#    dialog --title "Le-Manager" --msgbox "The system may only be started by the main actor!" 6 40
#    exit 1
#fi
dialog --title "Ingame Name" --inputbox "Please enter your Ingame Name:" 8 40 2> /tmp/ingame_name.txt
if [ $? -eq 0 ]; then
    ingame_name=$(cat /tmp/ingame_name.txt)
    Message "Login as: $ingame_name"
else
  errorMessage "No name entered or dialog cancelled."
  exit
fi
Tmux_screen_name_admin="tmux-$ingame_name"
infoMessage "Tmux-session started with name: $Tmux_screen_name_admin"
rm /tmp/ingame_name.txt
      clear
      Message "╦  ┌─┐  ╔╦╗┌─┐┌┐┌┌─┐┌─┐┌─┐┬─┐"
      Message "║  ├┤───║║║├─┤│││├─┤│ ┬├┤ ├┬┘"
      Message "╩═╝└─┘  ╩ ╩┴ ┴┘└┘┴ ┴└─┘└─┘┴└─ "
      echo ""
      Message "Server-System by Jens Hunfeld Alias Lehrling - Alle Rechte vorbehalten!"
      echo "" && echo "" && echo ""
		tmux new-session -s "$Tmux_screen_name_admin" -d
        sleep 1
        tmux send-keys 'tmux set -g pane-border-status top' C-m
        tmux send-keys 'tmux set -g status-position top' C-m
        tmux send-keys 'tmux set -g status 5' C-m
          sleep 1
          infoMessage "Setting the header."
          tmux send-keys 'tmux set -g status-format[0] ""' C-m
          tmux send-keys 'tmux set -g status-format[1] " ╦  ┌─┐  ╔╦╗┌─┐┌┐┌┌─┐┌─┐┌─┐┬─┐  %H:%M:%S"' C-m
          tmux send-keys 'tmux set -g status-format[2] " ║  ├┤───║║║├─┤│││├─┤│ ┬├┤ ├┬┘  %A %d %B %Y     ---    Server-System by Jens Hunfeld Alias Lehrling - Alle Rechte vorbehalten!"' C-m
          tmux send-keys 'tmux set -g status-format[3] " ╩═╝└─┘  ╩ ╩┴ ┴┘└┘┴ ┴└─┘└─┘┴└─  All Time Forver"' C-m
          tmux send-keys 'clear' C-m
            sleep 1
            infoMessage "Set mouse availability and design language."
            tmux send-keys 'tmux set-option status-style bg=purple,fg=black' C-m
            tmux send-keys 'tmux set -g window-style bg=black,fg=white' C-m
            tmux send-keys 'tmux set -g pane-border-style bg=black,fg=magenta' C-m
            tmux send-keys 'tmux set -g pane-active-border-style bg=magenta,fg=black' C-m
            tmux send-keys 'tmux setw -g mouse on' C-m
            tmux send-keys 'clear' C-m
              infoMessage "Start Operating system."
              tmux select-layout tiled
              tmux send-keys 'printf "\033]2; Operating system \033\\"' C-m
              tmux send-keys 'clear' C-m
              tmux send-keys 'cd scripts' C-m
              tmux send-keys 'bash verpan.sh' C-m
                infoMessage "Start re-start system."
                tmux split-window -v
                tmux select-layout tiled
                tmux send-keys 'printf "\033]2; server re-start \033\\"' C-m
                tmux send-keys 'clear' C-m
                tmux send-keys 'cd scripts' C-m
                tmux send-keys 'bash server_re_start.sh' C-m
                  infoMessage "Start performance monitoring."
                  tmux split-window -v
                  tmux select-layout tiled
                  tmux send-keys 'printf "\033]2; performance \033\\"' C-m
                  tmux send-keys 'clear' C-m
                  tmux send-keys 'btop' C-m
                    sleep 2
                    infoMessage "Start screen session monitoring."
                    tmux split-window -v
                    tmux select-layout tiled
                    tmux send-keys 'printf "\033]2; screen_sessions \033\\"' C-m
                    tmux send-keys 'cd scripts' C-m
                    tmux send-keys 'bash screen-dialog.sh' C-m
		tmux select-pane -t 1; sleep 1; tmux attach -t $Tmux_screen_name_admin
