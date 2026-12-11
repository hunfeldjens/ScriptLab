#!/bin/bash
# Copyright (c) 2020 Hunfeld.eu
# All rights reserved
# Script by Jens H.
#Webseite http://hunfeld.eu
# sed -i -e 's/\r$//'
# Wartungs System

config_name=config.yml
server_name="$(cat $config_name|head -n3|tail -n1|awk '{print $2}')"
proxy_name="$(cat $config_name|head -n4|tail -n1|awk '{print $2}')"
alert_befehl="$(cat $config_name|head -n5|tail -n1|awk '{print $2}')"

wartung="$(cat $config_name|head -n7|tail -n1|awk '{print $2}')"
wartung_restart="$(cat $config_name|head -n8|tail -n1|awk '{print $2}')"

backup_message="$(cat $config_name|head -n10|tail -n1|awk '{print $2}')"



main_verz=`pwd`

function greenMessage() {
  echo -e "\\033[32;1m${*}\\033[0m"
}

function redMessage() {
  echo -e "\\033[35;1m${*}\\033[0m"
}


do_backup() {
  echo "HI"
  if [[ "$backup_message" == "affe" ]]; then
    echo "HI"
    screen -S $server_name -p 0 -X stuff "$alert_befehl &cServer Backup erstellt! ^M"
    screen -S $proxy_name -p 0 -X stuff "$alert_befehl &cServer Backup erstellt! ^M"
  else
    server_name="$(cat $config_name|head -n3|tail -n1|awk '{print $2}')"
    proxy_name="$(cat $config_name|head -n4|tail -n1|awk '{print $2}')"
    alert_befehl="$(cat $config_name|head -n5|tail -n1|awk '{print $2}')"
    echo "$backup_message"
    screen -S wom-build -p 0 -X stuff "$alert_befehl &cServer Backup erstellt! ^M"
    screen -S $proxy_name -p 0 -X stuff "$alert_befehl &cServer Backup erstellt! ^M"
    screen -ls
    echo "$server_name"
    sleep 0
  fi

}

do_wartung() {

  if [[ "$wartung" == "true" ]]; then
    screen -S $server_name -p 0 -X stuff "$alert_befehl &cWartungsarbeiten in &760 &cSekunden!^M"
      sleep 29
        screen -S $server_name -p 0 -X stuff "$alert_befehl &cWartungsarbeiten in &730 &cSekunden!^M"
          sleep 19
            screen -S $server_name -p 0 -X stuff "$alert_befehl &cWartungsarbeiten in &710 &cSekunden!^M"
              sleep 5
            screen -S $server_name -p 0 -X stuff "$alert_befehl &cWartungsarbeiten in &75 &cSekunden!^M"
              sleep 1
            screen -S $server_name -p 0 -X stuff "$alert_befehl &cWartungsarbeiten in &74 &cSekunden!^M"
              sleep 1
            screen -S $server_name -p 0 -X stuff "$alert_befehl &cWartungsarbeiten in &73 &cSekunden!^M"
              sleep 1
            screen -S $server_name -p 0 -X stuff "$alert_befehl &cWartungsarbeiten in &72 &cSekunden!^M"
              sleep 1
            screen -S $server_name -p 0 -X stuff "$alert_befehl &cWartungsarbeiten in &71 &cSekunden!^M"
              sleep 1
              screen -S $server_name -p 0 -X stuff "$alert_befehl &cWartungsarbeiten wurden aktiviert!^M"
                screen -S $proxy_name -p 0 -X stuff "maintenance^M"
                        if [[ "$wartung_restart" == "true" ]]; then

                          screen -S $server_name -p 0 -X stuff "$alert_befehl &cRestart in &75 &cSekunden!^M"
                            sleep 1
                          screen -S $server_name -p 0 -X stuff "$alert_befehl &cRestart in &74 &cSekunden!^M"
                            sleep 1
                          screen -S $server_name -p 0 -X stuff "$alert_befehl &cRestart in &73 &cSekunden!^M"
                            sleep 1
                          screen -S $server_name -p 0 -X stuff "$alert_befehl &cRestart in &72 &cSekunden!^M"
                            sleep 1
                          screen -S $server_name -p 0 -X stuff "$alert_befehl &cRestart in &71 &cSekunden!^M"
                            sleep 1
                            screen -S $server_name -p 0 -X stuff "$alert_befehl &cServer Restart^M"

                          screen -S $server_name -p 0 -X stuff "restart^M"
                        else
                          sleep 0
                        fi
        else
      sleep 0
  fi
}


do_restart() {
  screen -S $server_name -p 0 -X stuff "$alert_befehl &cRestart in &760 &cSekunden!^M"
    sleep 29
      screen -S $server_name -p 0 -X stuff "$alert_befehl &cRestart in &730 &cSekunden!^M"
        sleep 19
          screen -S $server_name -p 0 -X stuff "$alert_befehl &cRestart in &710 &cSekunden!^M"
            sleep 5
          screen -S $server_name -p 0 -X stuff "$alert_befehl &cRestart in &75 &cSekunden!^M"
            sleep 1
          screen -S $server_name -p 0 -X stuff "$alert_befehl &cRestart in &74 &cSekunden!^M"
            sleep 1
          screen -S $server_name -p 0 -X stuff "$alert_befehl &cRestart in &73 &cSekunden!^M"
            sleep 1
          screen -S $server_name -p 0 -X stuff "$alert_befehl &cRestart in &72 &cSekunden!^M"
            sleep 1
          screen -S $server_name -p 0 -X stuff "$alert_befehl &cRestart in &71 &cSekunden!^M"
            sleep 1
            screen -S $server_name -p 0 -X stuff "$alert_befehl &cServer Restart^M"

                                  ##### Server die Restartet Wwrden #######
                                  screen -S $server_name -p 0 -X stuff "restart^M"
                                  #screen -S wom-build -p 0 -X stuff "restart^M"

}



do_status() {
    while
      true
    do
    yellowMessage "Ihre Nachricht"
      read -p "" nachricht
        screen -S $server_name -p 0 -X stuff "$alert_befehl &7$nachricht.^M"
      done

}




case "$1" in
backup)
	shift
	do_backup
	exit $?
	;;
wartung)
	do_wartung
	exit $?
	;;
restart)
	shift
	do_restart
	exit $?
	;;
status)
	do_status
	exit $?
	;;
*)
	echo "Usage: ${0} {backup|wartung|restart|status}"
	exit 2
	;;
esac
