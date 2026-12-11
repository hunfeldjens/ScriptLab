#!/bin/bash
#########################
#Author: Jens Hunfeld
#Version: 1.0.0.0
#Webseite: http://hunfeld.eu
#Le-Cloud Server Manager
#########################
######################### Settings #######################
_temp="/tmp/answer.$$"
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
        bash lobby-server.sh
    cd $main_verz
}
do_royalvillage_start() {
    cd $main_verz/server-scripts
        bash RoyalVillage.sh
    cd $main_verz
}
do_freebuild_start() {
    cd $main_verz/server-scripts
        bash freebuild.sh
    cd $main_verz
}
do_bauserver_start() {
    cd $main_verz/server-scripts
        bash bauserver.sh
    cd $main_verz
}

    dialog --title "Le-Manager- Minecraft re-start-system "\
        --cancel-label "Quit" \
        --menu "Move using [UP] [DOWN], [Enter] to select" 17 60 10\
        Proxy "re-start Proxy server"\
        Lobbys "re-start Lobby server"\
        RoyalVillage "re-start RoyalVillage server"\
        FreeBuild "re-start FreeBuild servers"\
        Bauserver "re-start Bauserver" 2>$_temp
        
    opt=${?}
    if [ $opt != 0 ]; then rm $_temp; exit; fi
    menuitem=`cat $_temp`
    echo "menu=$menuitem"
    case $menuitem in
        Proxy) do_proxy_start;;
        Lobbys) do_lobby_start;;
        RoyalVillage) do_royalvillage_start;;
        FreeBuild) do_freebuild_start;;
        Bauserver) do_bauserver_start;;
    esac
done