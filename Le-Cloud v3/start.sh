#!/bin/bash
#########################
#Author: Jens Hunfeld
#Version: 1.0.0.0
#Webseite: http://hunfeld.eu
#Le-Cloud Server Manager
#########################
######################### Settings #######################
clear
echo "####################################################"
echo "$(date "+%T")-Le-Cloud: Bitte Ingame Namen Eingeben!"
read Tmux_screen_name
_temp="/tmp/answer.$$"
PN=`basename "$0"`
VER='1.05 alpha'
dialog 2>$_temp
DVER=`cat $_temp | head -1`
main_verz=`pwd`
######################### System #########################
    { for I in $(seq 1 100) ; do
        echo $I
        sleep 0.01
      done
    echo 100; } | dialog --backtitle "Le-Cloud system stating.... please wait...." \
                         --gauge "Le-Cloud starting..." 6 60 0
while true; do 
#Example
do_console() {
		tmux new-session -s "$Tmux_screen_name" -d
		tmux send-keys 'tmux set -g pane-border-status top' C-m
		tmux send-keys 'tmux set -g status-position top' C-m
		tmux send-keys 'tmux set -g status 5' C-m
#
		tmux send-keys 'tmux set -g status-format[0] ""' C-m
		tmux send-keys 'tmux set -g status-format[1] " _    ____    ____ _    ____ _  _ ___     ____ _   _ ____ ___ ____ _  _  %H:%M:%S"' C-m
		tmux send-keys 'tmux set -g status-format[2] " |    |___ __ |    |    |  | |  | |  \    [__   \_/  [__   |  |___ |\/|  %A %d %B %Y     ---    Cloud-System by Jens Hunfeld Alias Lehrling - Alle Rechte vorbehalten!"' C-m
		tmux send-keys 'tmux set -g status-format[3] " |___ |___    |___ |___ |__| |__| |__/    ___]   |   ___]  |  |___ |  |  All Time Forver"' C-m
		tmux send-keys 'tmux set -g status-format[5] ""' C-m
		tmux send-keys 'clear' C-m                                                                
#
		tmux send-keys 'tmux set-option status-style bg=purple,fg=black' C-m
		tmux send-keys 'tmux set -g window-style bg=black,fg=white' C-m
		tmux send-keys 'tmux set -g pane-border-style bg=black,fg=magenta' C-m
		tmux send-keys 'tmux set -g pane-active-border-style bg=magenta,fg=black' C-m
		tmux send-keys 'tmux setw -g mouse on' C-m
		tmux send-keys 'clear' C-m
#


		tmux select-layout tiled
		tmux send-keys 'printf "\033]2; Cloud Overlay \033\\"' C-m
		tmux send-keys 'clear' C-m
        tmux send-keys 'cd scripte' C-m 
        tmux send-keys 'bash cloud_server_verwaltung.sh' C-m
#
		tmux split-window -v
		tmux select-layout tiled
		tmux send-keys 'printf "\033]2; Server Start \033\\"' C-m
		tmux send-keys 'clear' C-m
        tmux send-keys 'cd scripte' C-m 
        tmux send-keys 'bash cloud_server_start.sh' C-m
#
		tmux split-window -v
		tmux select-layout tiled
		tmux send-keys 'printf "\033]2; performance \033\\"' C-m
		tmux send-keys 'clear' C-m
		tmux send-keys 'btop' C-m
#
		tmux split-window -v
		tmux select-layout tiled
		tmux send-keys 'printf "\033]2; screen_sessions \033\\"' C-m
		tmux send-keys 'cd /home/example/cloud/scripte && bash cloud_screen_dialog.sh' C-m
#
		tmux select-pane -t 0
			sleep 1
				tmux attach -t $Tmux_screen_name
}
do_console_kill() {
   tmux kill-session 
}

do_system_reboot() {
   tmux kill-session 
}




    dialog --backtitle "Le-Cloud- Operating system - V. $VER " --title "Verwaltung"\
        --cancel-label "Logout" \
        --menu "Move using [UP] [DOWN], [Enter] to select" 17 60 10\
        Minecraft-Verwaltung "open the minecraft-server administration"\
        Admin-Panel "open the Administrator Panel"\
        Terminal "open the Terminal" 2>$_temp
        
    opt=${?}
    if [ $opt != 0 ]; then rm $_temp; exit; fi
    menuitem=`cat $_temp`
    echo "menu=$menuitem"
    case $menuitem in
        Minecraft-Verwaltung) do_console;;
        admin_panel) do_create_backup;;
        terminal) do_create_backup; rm $_temp;;
    esac
done