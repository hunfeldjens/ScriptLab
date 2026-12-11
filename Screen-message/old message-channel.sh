#!/bin/bash

#!/bin/bash
# Script by Jens H. (Lehrling)
#Webseite http://hunfeld.eu

# Wartungs System


server_name=wom-build
function jumpto
{
    label=$1
    cmd=$(sed -n "/$label:/{:a;n;p;ba};" $0 | grep -v ':$')
    eval "$cmd"
    exit
}

start=${1:-"start"}

function logMessage() {
  echo -e "$(date "+%T")-System: ${*} " >>$verz/install-log.txt
}
function settings() {
  echo -e "${*} " >>$verz/settings.txt
}

function greenMessage() {
  echo -e "\\033[32;1m${*}\\033[0m"
}

function redMessage() {
  echo -e "\\033[35;1m${*}\\033[0m"
}

function cyanMessage() {
  echo -e "\\033[36;1m${*}\\033[0m"
}

function redMessage() {
  echo -e "\\033[31;1m${*}\\033[0m"
}

function yellowMessage() {
  echo -e "\\033[33;1m${*}\\033[0m"
}


greenMessage "1: Wartung anschalten "
greenMessage "2: Custom Message"
read -p "" mt

if [[ "$mt" == "1" ]]; then
  screen -S $server_name -p 0 -X stuff "bc &cWartungsarbeiten in &760 &cSekunden!^M"
    sleep 29
      screen -S $server_name -p 0 -X stuff "bc &cWartungsarbeiten in &730 &cSekunden!^M"
        sleep 19
          screen -S $server_name -p 0 -X stuff "bc &cWartungsarbeiten in &710 &cSekunden!^M"
            sleep 5
          screen -S $server_name -p 0 -X stuff "bc &cWartungsarbeiten in &75 &cSekunden!^M"
            sleep 1
          screen -S $server_name -p 0 -X stuff "bc &cWartungsarbeiten in &74 &cSekunden!^M"
            sleep 1
          screen -S $server_name -p 0 -X stuff "bc &cWartungsarbeiten in &73 &cSekunden!^M"
            sleep 1
          screen -S $server_name -p 0 -X stuff "bc &cWartungsarbeiten in &72 &cSekunden!^M"
            sleep 1
          screen -S $server_name -p 0 -X stuff "bc &cWartungsarbeiten in &71 &cSekunden!^M"
            sleep 1
            screen -S $server_name -p 0 -X stuff "bc &cWartungsarbeiten wurden aktiviert!^M"
              screen -S $server_name -p 0 -X stuff "maintenance^M"

                                  ##### Server die Restartet Wwrden #######
                                  screen -S wom-build -p 0 -X stuff "restart^M"
                                  #screen -S wom-build -p 0 -X stuff "restart^M"
else

if [[ "$mt" == "2" ]]; then
  while
    true
  do
  yellowMessage "Ihre Nachricht"
    read -p "" nachricht
      screen -S $server_name -p 0 -X stuff "bc &7$nachricht.^M"
    done
else
  echo ""

fi


fi
