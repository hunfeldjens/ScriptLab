#!/bin/bash
#########################
#Author: Jens Hunfeld
#Version: 1.0.0.0
# Webseite: http://hunfeld.eu
#Le-Cloud Server Manager
#########################
#Parameter
main_verz=`pwd`
config=../cloud.properties
log_verz=../logs/$(date "+%d.%m.%Y")
cd $main_verz

maintenance="$(cat $config|head -n4|tail -n1|awk '{print $2}')"
proxy_name="$(cat $config|head -n23|tail -n1|awk '{print $2}')"
alert_befehl="$(cat $config|head -n6|tail -n1|awk '{print $2}')"
cloud_prefix="$(cat $config|head -n12|tail -n1|awk '{print $2}')"
cloud_prefix=System
wartung_restart=false
proxy_screen_name=$proxy_name-0
#debug
#clear
#echo Verzeichnis = $main_verz: 
#echo "maintenance = $maintenance"
#echo "proxy_screen_name = $proxy_screen_name"
#echo "alert_befehl = $alert_befehl "
#echo "screen -S $proxy_screen_name -p 0 -X stuff $alert_befehl &4$cloud_prefix &7» &cLe-Cloud Restart!^M "
#sleep 30


if [[ "$maintenance" == "false" ]]; then
    screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cWartungsarbeiten in &760 &cSekunden!^M"
      sleep 29
        screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cWartungsarbeiten in &730 &cSekunden!^M"
          sleep 19
            screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cWartungsarbeiten in &710 &cSekunden!^M"
              sleep 5
            screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cWartungsarbeiten in &75 &cSekunden!^M"
              sleep 1
            screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cWartungsarbeiten in &74 &cSekunden!^M"
              sleep 1
            screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cWartungsarbeiten in &73 &cSekunden!^M"
              sleep 1
            screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cWartungsarbeiten in &72 &cSekunden!^M"
              sleep 1
            screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cWartungsarbeiten in &71 &cSekunden!^M"
              sleep 1
              screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cWartungsarbeiten wurden aktiviert!^M"
                screen -S $proxy_name -p 0 -X stuff "maintenance Präventive-Maßnahmen^M"
                screen -S $proxy_name -p 0 -X stuff "maintenance motd^M"
                        if [[ "$wartung_restart" == "true" ]]; then

                          screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl  &4$cloud_prefix &7» &cRestart in &75 &cSekunden!^M"
                            sleep 1
                          screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cRestart in &74 &cSekunden!^M"
                            sleep 1
                          screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cRestart in &73 &cSekunden!^M"
                            sleep 1
                          screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cRestart in &72 &cSekunden!^M"
                            sleep 1
                          screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cRestart in &71 &cSekunden!^M"
                            sleep 1
                            screen -S $proxy_screen_name -p 0 -X stuff "$alert_befehl &4$cloud_prefix &7» &cServer Restart^M"

                          screen -S $proxy_screen_name -p 0 -X stuff "end^M"
                        else
                          sleep 0
                        fi
        else
      sleep 0
  fi



