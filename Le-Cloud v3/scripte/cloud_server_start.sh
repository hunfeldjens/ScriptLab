#!/bin/bash
#########################
#Author: Jens Hunfeld
#Version: 1.0.0.0
#Webseite: http://hunfeld.eu
#Le-Cloud Server Manager
#########################
######################### Settings #######################
_temp="/tmp/answer.$$"
PN=`basename "$0"`
VER='1.0.0'
dialog 2>$_temp
DVER=`cat $_temp | head -1`
main_verz=`pwd`
######################### System #########################
while true; do 
do_proxy_start() {
    cd $main_verz/server-scripts
        bash proxy.sh
    cd $main_verz
}
do_lobby_start() {
    cd $main_verz/server-scripts
        bash lobby.sh
    cd $main_verz
}
do_citybuild_start() {
    cd $main_verz/server-scripts
        bash citybuild.sh
    cd $main_verz
}
do_freebuild_start() {
    cd $main_verz/server-scripts
        bash freebuild.sh
    cd $main_verz
}
do_privat_freebuild_start() {
    cd $main_verz/server-scripts
        bash freebuild_privat.sh
    cd $main_verz
}
do_farmwelt_start() {
    cd $main_verz/server-scripts
        bash farmwelt.sh
    cd $main_verz
}
do_dynamic_start() {
     cd $main_verz/server-scripts
        bash dynamic.sh
        sleep 10
    cd $main_verz
}
do_bauserver_start() {
    cd $main_verz/server-scripts
        bash bauserver.sh
    cd $main_verz
}

    dialog --backtitle "Le-Cloud- Minecraft Server restart-system" --title "Le-Cloud- Minecraft Server restart-system - V. $VER "\
        --cancel-label "Quit" \
        --menu "Move using [UP] [DOWN], [Enter] to select" 17 60 10\
        Proxy "start all proxy servers"\
        Lobbys "start all Lobby servers"\
        CityBuild "start all City-Build servers"\
        FreeBuild "start all Free-Build servers"\
        Privat_FreeBuild "start privat Free-Build server"\
        Farmwelt "start Farmwelt server"\
        DynamicGS "start Dynamic GameServer"\
        Bauserver "start Bauserver server" 2>$_temp
        
    opt=${?}
    if [ $opt != 0 ]; then rm $_temp; exit; fi
    menuitem=`cat $_temp`
    echo "menu=$menuitem"
    case $menuitem in
        Proxy) do_proxy_start;;
        Lobbys) do_lobby_start;;
        CityBuild) do_citybuild_start;;
        Privat_FreeBuild) do_privat_freebuild_start;;
        FreeBuild) do_freebuild_start;;
        Farmwelt) do_farmwelt_start;;
        DynamicGS) do_dynamic_start;;
        Bauserver) do_bauserver_start;;
    esac
done