#!/bin/bash
#########################
#Author: Jens Hunfeld
#Version: 1.0.0.0
# Webseite: http://hunfeld.eu
#Le-Cloud Server Manager
#########################
#Parameter
main_verz=`pwd`
config=../../cloud.properties
log_verz=../../logs/$(date "+%d.%m.%Y")
#Getter
maintenance="$(cat $config|head -n4|tail -n1|awk '{print $2}')"
spigot_type="$(cat $config|head -n14|tail -n1|awk '{print $2}')"
server_ip="$(cat $config|head -n15|tail -n1|awk '{print $2}')"
cloud_prefix="$(cat $config|head -n12|tail -n1|awk '{print $2}')"
debug_mode="$(cat $config|head -n9|tail -n1|awk '{print $2}')"
debug_screen="$(cat $config|head -n10|tail -n1|awk '{print $2}')"
#
screen_name="$(cat $config|head -n45|tail -n1|awk '{print $2}')"
online_server="$(cat $config|head -n46|tail -n1|awk '{print $2}')"
server_pfad="$(cat $config|head -n47|tail -n1|awk '{print $2}')"
memory="$(cat $config|head -n48|tail -n1|awk '{print $2}')"
server_port="$(cat $config|head -n49|tail -n1|awk '{print $2}')"
function check_file {
    [ -f "$1" ]
    return $?
}
#echo "$create_logs, $create_backups, $debug_mode, $console_output, $cloud_prefix"
#sleep 10
#
################################################################################
#Funktions
function greenMessage() {
  echo -e "$(date "+%T") $cloud_prefix: \\033[32;1m${*}\\033[0m"
}
#
function redMessage() {
  echo -e "$(date "+%T") $cloud_prefix: \\033[35;1m${*}\\033[0m"
}
#
function Message() {
  logMessage "${*}"
  greenMessage "${*}"
  if [[ "$debug_mode" == "true" ]]; then
        debugMessage  "${*}"
      fi
}
#
function rMessage() {
  logMessage "${*}"
  redMessage "${*}"
  if [[ "$debug_mode" == "true" ]]; then
        debugMessage  "${*}"
      fi
}
################################################################################
      function logMessage() {
        if [[ "$create_logs" == "true" ]]; then
          echo -e "$(date "+%T")-$cloud_prefix: $screen_name: ${*} " >>$log_verz/latestlog.txt
          #screen -S $cloud_prefix -p 0 -X stuff "$(date "+%T"): ${*}^M"
        fi
      }
################################################################################
if [[ "$debug_mode" == "true" ]]; then
function debugMessage() {
    #screen -S $cloud_prefix -p 0 -X stuff "say $(date "+%T")-$cloud_prefix: ${*} ^M"
    screen -S $debug_screen -p 0 -X stuff "say $(date "+%T")-$cloud_prefix: ${*} ^M"
    echo ""
}
fi
################################################################################
#

############# Server Online Check #############
    if [[ "$online_server" == "true" ]]; then
        sleep 1 #keine Antwort = Server existiert!
      else
        rMessage "Server $screen_name was deactivated in the Cloud properties!"
        exit
    fi
############# Server Screen Online Check #############
    if ! screen -ls $screen_name >/dev/null 2>&1; then
      rMessage "The server $screen_name is offline"
      serverstart=true
    else
      Message "Server $screen_name already running "
        serverstart=false
          exit
    fi

############# Server Laden #############
if [[ "$serverstart" == "true" ]]; then
      if [ -e $server_pfad/$screen_name ]; then
        Message "$screen_name: starting..."
      else
        rMessage "$screen_name directory not valid."
          exit
      fi
else
  rMessage "Server $screen_name was not started"
    exit
fi


if [[ "$serverstart" == "true" ]]; then
  cd $server_pfad/$screen_name/
  echo "$server_pfad/$screen_name/"
    screen -S $screen_name -U -m -d java -server -Xmx$memory -jar $spigot_type
    cd $main_verz
fi
## Start Check
sleep 10

if [[ "$serverstart" == "true" ]]; then
  if ! screen -ls $screen_name >/dev/null 2>&1; then
    rMessage "Server $screen_name can't startet. Err: 284 "
  else
    Message "Server $screen_name startet succesfully"
  fi

fi
