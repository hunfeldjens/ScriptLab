#!/bin/bash
#########################
#Author: Jens Hunfeld
#Version: 1.0.0.0
#Webseite: http://hunfeld.eu
#Le-Cloud Server Manager
#########################
######################### Settings #######################
Tmux_screen_name=Cloud
_temp="/tmp/answer.$$"
PN=`basename "$0"`
VER='1.05 alpha'
dialog 2>$_temp
DVER=`cat $_temp | head -1`
main_verz=`pwd`

config=../cloud.properties
log_verz=../logs/$(date "+%d.%m.%Y")
cd $main_verz
maintenance="$(cat $config|head -n4|tail -n1|awk '{print $2}')"
proxy_name="$(cat $config|head -n23|tail -n1|awk '{print $2}')"
alert_befehl="$(cat $config|head -n6|tail -n1|awk '{print $2}')"
cloud_prefix="$(cat $config|head -n12|tail -n1|awk '{print $2}')"
cloud_prefix=System
wartung_restart=true
proxy_screen_name=$proxy_name-0
######################### System #########################
#    { for I in $(seq 1 100) ; do
#        echo $I
#        sleep 0.01
#      done
#    echo 100; } | dialog --backtitle "Le-Cloud Loading.... please wait...." \
#                         --gauge "Le-Cloud Loading..." 6 60 0
while true; do 
do_all_server_restart() {
    cd $main_verz
        cd ../
            bash le-cloud.sh
    cd $main_verz
}

do_server_start() {
    cd $main_verz
        bash cloud_server_start.sh
        sleep 5
}


do_server_wartungsarbeiten() {
    cd $main_verz
        bash cloud_server_wartungsarbeiten.sh
}

do_create_backup() {
    clear
            cd ../backup-system
                bash ./backup.sh
            cd $main_verz
    clear
}

do_console_kill() {
   tmux kill-session 
}


    dialog --backtitle "Le-Cloud- Operating system" --title "Le-Cloud- Operating system - V. $VER "\
        --cancel-label "Refresh" \
        --menu "Move using [UP] [DOWN], [Enter] to select" 17 60 10\
        Cloud_restart "restart the Le-Cloud system"\
        Server_restart "restart the Minecraft servers"\
        Wartungsarbeiten "ebable/disable the maintenance mode"\
        create_Backup "Create a backup of the servers"\
        Quit "Exit Operating system" 2>$_temp 2>$_temp
        
    opt=${?}
    if [ $opt != 0 ]; then rm $_temp; break; fi
    menuitem=`cat $_temp`
    echo "menu=$menuitem"
    case $menuitem in
        Cloud_start) do_all_server_restart;;
        Server_start) do_server_start;;
        Wartungsarbeiten) do_server_wartungsarbeiten;;
        create_Backup) do_create_backup;;
        Quit) do_console_kill; rm $_temp;;
    esac
done
bash cloud_server_verwaltung.sh