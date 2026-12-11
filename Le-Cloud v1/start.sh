#!/bin/bash
#########################
#Author: Jens Hunfeld
#Version: 1.0.0.0
# Webseite: http://hunfeld.eu
#Infinity-Time Server Manager
#########################

#Parameter
main_verz=`pwd`
prefix=InfTi-Cloud
prop=properties.yml
manager_screen=false
screen_name_cloud=Cloud

#Function's
function check_file {
    [ -f "$1" ]
    return $?
}

function redMessage() {
  echo -e "\\033[35;1m$(date "+%T"): ${*}\\033[0m"
}

function greenMessage() {
  echo -e "\\033[32;1m$(date "+%T"): ${*}\\033[0m"
}

function jumpto
{
    label=$1
    cmd=$(sed -n "/$label:/{:a;n;p;ba};" $0 | grep -v ':$')
    eval "$cmd"
    exit
}

function logMessage() {
  echo -e "$(date "+%T")-$prefix: ${*} " >>logs/latestlog.txt
}


#Log System
greenMessage "Log System wird überprüft"
#######################################################
if [ -e logs ]; then
              if [ -e logs/$(date "+%d.%m.%Y") ]; then
                redMessage "logs/$(date "+%d.%m.%Y") wurde gefunden!"
              else
                mkdir logs/$(date "+%d.%m.%Y")
                  mv logs/latestlog.txt logs/$(date "+%d.%m.%Y")/latestlog-$(date "+%T").txt
              fi
else
  mkdir logs
fi

#Start Message
clear
greenMessage "$prefix wird gestartet"

greenMessage "InfinityTime-Cloud. -----   Creator; Jens Hunfeld | Lehrling"
    logMessage "InfinityTime-Cloud. -----   Creator; Jens Hunfeld | Lehrling"
greenMessage "InfinityTime-Cloud loading....."
    logMessage "Cloud loading....."
redMessage "InfinityTime-Cloud Prefix changed to InfTi-Cloud"
    logMessage "Prefix changed to InfTi-Cloud"
redMessage ""
greenMessage "$prefix Installation wird geprüft!"
    logMessage "Installation wird geprüft!"


#properties

if check_file properties.yml; then
  greenMessage "Manager wird gestartet..."
    logMessage "Manager wird gestartet..."
      manager="$(cat $prop|head -n6|tail -n1|awk '{print $2}')"
      server_ip="$(cat $prop|head -n7|tail -n1|awk '{print $2}')"

                if [[ "$server_ip" == "0.0.0.0" ]]; then
                  redMessage "Error! IP 0.0.0.0 changed to localhost"
                  server_ip=localhost
                  greenMessage "Server startet mit der IP: $server_ip"
                    logMessage "Server startet mit der IP: $server_ip"
                else
                  greenMessage "Server startet mit der IP: $server_ip"
                    logMessage "Server startet mit der IP: $server_ip"
                fi
      cd $manager
        sed -i -e 's/\r$//' manager.sh

        if [[ "$manager_screen" == "true" ]]; then
          screen -dmS $screen_name_cloud ./manager.sh
        else
          bash manager.sh
        fi

else
  logMessage "Cloud properties werden erstellt!"
    redMessage "Cloud Properties werden erstellt!"

    echo "#cloud.propertis -- $prefix -- Copyright 2019" >>properties.yml
    echo "" >>properties.yml

    echo "System-Verzecihnis= $main_verz" >>properties.yml

    echo "Auto-Backup= false" >>properties.yml
      echo "Backup-Verzeichnis= $main_verz/backups" >>properties.yml
    echo "Cloud-Loader= $main_verz" >>properties.yml
    echo "Server-IP= 0.0.0.0" >>properties.yml
    echo "Wartungsarbeiten= false" >>properties.yml
      echo "Wartungsarbeiten-Count= 60" >>properties.yml
    echo "Logs-erstellen= false" >>properties.yml
    echo "Debug= false" >>properties.yml

    echo "" >>properties.yml

    echo "#Proxy System" >>properties.yml
    echo "Proxy-Verzecihnis= $main_verz" >>properties.yml
    echo "Proxy-Template= $main_verz" >>properties.yml
    echo "Plugins-Reset= false" >>properties.yml
    echo "Auto-Start= false" >>properties.yml
    echo "Screen-Name: Proxy" >>properties.yml
    echo "RAM: 5" >>properties.yml

    echo "" >>properties.yml
    echo "#BauServer Manager" >>properties.yml
    echo "BauServer-Verzecihnis= $main_verz" >>properties.yml
    echo "Auto-Start= false" >>properties.yml
    echo "RAM= 5 (in GB)" >>properties.yml
    echo "Screen-Name: BauServer" >>properties.yml

    echo "" >>properties.yml
    echo "#Event Server" >>properties.yml
    echo "Event-Server-Verzecihnis= $main_verz" >>properties.yml
    echo "Template= $main_verz" >>properties.yml
    echo "Plugin-Reset= false" >>properties.yml
    echo "World-Reset= false" >>properties.yml
    echo "Auto-Start= false" >>properties.yml
    echo "Ram= 2" >>properties.yml
    echo "Screen-Name: Event" >>properties.yml

    echo "" >>properties.yml
    echo "#Lobby Manager" >>properties.yml
    echo "Lobby-Server-Verzecihnis= $main_verz" >>properties.yml
    echo "Anzahl-Lobbys= 1" >>properties.yml
    echo "Template= $main_verz" >>properties.yml
    echo "Plugin-Reset= false" >>properties.yml
    echo "World-Reset= false" >>properties.yml
    echo "Auto-Start= false" >>properties.yml
    echo "Ram= 2" >>properties.yml
    echo "Screen-Name: Lobby" >>properties.yml

    echo "" >>properties.yml
    echo "#Spiel Modie Server" >>properties.yml
    echo "Modie-1= $main_verz (Name = Screen Name)" >>properties.yml
    echo "Modie-2= $main_verz" >>properties.yml
    echo "Modie-3= $main_verz" >>properties.yml
    echo "done" >>properties.yml

    greenMessage "Properties wurden erstellt"
      logMessage "Properties wurden erstellt"
      greenMessage "Bitte Configf einstellen und Cloud neu Starten!"
        exit
fi
