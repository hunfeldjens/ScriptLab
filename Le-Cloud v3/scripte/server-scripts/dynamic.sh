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
create_logs="$(cat $config|head -n7|tail -n1|awk '{print $2}')"
debug_mode="$(cat $config|head -n9|tail -n1|awk '{print $2}')"
debug_screen="$(cat $config|head -n10|tail -n1|awk '{print $2}')"
cloud_prefix="$(cat $config|head -n12|tail -n1|awk '{print $2}')"
dynamic_start="$(cat $config|head -n114|tail -n1|awk '{print $2}')"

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
        fi
      }
################################################################################
if [[ "$debug_mode" == "true" ]]; then
      function debugMessage() {
          #screen -S $cloud_prefix -p 0 -X stuff "say $(date "+%T")-$cloud_prefix: ${*} ^M"
          screen -S $debug_screen -p 0 -X stuff "say $(date "+%T")-$cloud_prefix: ${*} ^M"
      }
    fi
######################################
Message "Dynamic servers are loading"

# server-script loader
directory="$main_verz/dynamicserver"

# Check if the directory exists
Message "Check server data"
if [ ! -d "$directory" ]; then
  rMessage "The $directory directory does not exist"
  rMessage "No dynamic server data found"
  exit 1
else
    Message "loading dynamic server data...."
fi

# Check if the directory contains shell scripts
if [ -z "$(ls -A "$directory"/*.sh 2>/dev/null)" ]; then
  rMessage "No scripts found in $directory directory"
  rMessage "Dynamic Server start aborted. No scripts found."
  exit 1
fi

# Loop over all .sh files in the directory
#Attention!!! The breaks must remain in place so that the server is not overloaded.
for script in "$directory"/*.sh; do
  if [ -f "$script" ]; then
    chmod +x "$script"
    Message "starting $script"
      cd $directory
        sleep 1
          "$script"
            sleep 5
              cd ../../
  else
    rMessage "$script is not a cloud extension or regular file."
  fi
done

