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
create_logs="$(cat $config|head -n7|tail -n1|awk '{print $2}')"
debug_mode="$(cat $config|head -n9|tail -n1|awk '{print $2}')"
debug_screen="$(cat $config|head -n10|tail -n1|awk '{print $2}')"
cloud_prefix="$(cat $config|head -n12|tail -n1|awk '{print $2}')"
proxy_type="$(cat $config|head -n13|tail -n1|awk '{print $2}')"
server_ip="$(cat $config|head -n15|tail -n1|awk '{print $2}')"
enable_bedrock="$(cat $config|head -n18|tail -n1|awk '{print $2}')"
template_pfad="$(cat $config|head -n17|tail -n1|awk '{print $2}')"
#
screen_name="$(cat $config|head -n23|tail -n1|awk '{print $2}')"
online_server="$(cat $config|head -n24|tail -n1|awk '{print $2}')"
server_pfad="$(cat $config|head -n25|tail -n1|awk '{print $2}')"
memory="$(cat $config|head -n26|tail -n1|awk '{print $2}')"
plugin_reset="$(cat $config|head -n27|tail -n1|awk '{print $2}')"
server_counter_local="$(cat $config|head -n28|tail -n1|awk '{print $2}')"
server_port="$(cat $config|head -n29|tail -n1|awk '{print $2}')"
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
  debugMessage  "${*}"
}
#
function rMessage() {
  logMessage "${*}"
  redMessage "${*}"
  debugMessage  "${*}"
}
################################################################################
      function logMessage() {
        if [[ "$create_logs" == "true" ]]; then
          echo -e "$(date "+%T")-$cloud_prefix: $screen_name: ${*} " >>$log_verz/latestlog.txt
          #screen -S $cloud_prefix -p 0 -X stuff "$(date "+%T"): ${*}^M"
        fi
      }
################################################################################
function debugMessage() {
  if [[ "$debug_mode" == "true" ]]; then
    #screen -S $cloud_prefix -p 0 -X stuff "say $(date "+%T")-$cloud_prefix: ${*} ^M"
    screen -S $debug_screen -p 0 -X stuff "say $(date "+%T")-$cloud_prefix: ${*} ^M"
  fi
}
################################################################################
#
server_counter=0
while [[ true ]]; do
############# Server Count Check #############
    if [[ "$server_counter" == "$server_counter_local"  ]]; then
      break
    fi
############# Server Online Check #############
  Message "$server_counter_local-$screen_name servers should be started."
    if [[ "$online_server" == "true" ]]; then
        echo "" #keine Antwort = Server existiert!
      else
        break
        rmessage "Server $screen_name-$server_counter was not started"
    fi
############# Server Screen Online Check #############
    if ! screen -ls $screen_name-$server_counter >/dev/null 2>&1; then
      rMessage "The server $screen_name-$server_counter is offline"
      serverstart=true
    else
      Message "Server $screen_name-$server_counter already running "
      serverstart=false
    #  break
    fi


############# Plugin Reset #############
if [[ "$serverstart" == "true" ]]; then
    if [[ "$plugin_reset" == "true" ]]; then
      if [ -e $server_pfad/$screen_name/$screen_name-$server_counter/plugins ]; then
        rm -r $server_pfad/$screen_name/$screen_name-$server_counter/plugins
        rm -r $server_pfad/$screen_name/$screen_name-$server_counter/config.yml
        rm -r $server_pfad/$screen_name/$screen_name-$server_counter/server-icon.png
      fi
      #rMessage "$screen_name-$server_counter: loading plugins and addons"
        mkdir $server_pfad/$screen_name/$screen_name-$server_counter/plugins
          cp -r $template_pfad/$screen_name/plugins/* $server_pfad/$screen_name/$screen_name-$server_counter/plugins
          cp -r $template_pfad/$screen_name/config.yml $server_pfad/$screen_name/$screen_name-$server_counter/
          cp -r $template_pfad/$screen_name/server-icon.png $server_pfad/$screen_name/$screen_name-$server_counter/
    else
      rMessage "$screen_name-$server_counter: plugins and addons reset canceld"
    fi     
fi
############# Server Laden #############
if [[ "$serverstart" == "true" ]]; then
    if [ -e $server_pfad/$screen_name ]; then
      Message "$screen_name-$server_counter: starting..."
    else
      rMessage "Proxy directory tree is created"
      mkdir $server_pfad/$screen_name
      rMessage "Directory tree has been created"
    fi
          if [[ -e $server_pfad/$screen_name/$screen_name-$server_counter ]]; then
            echo ""
          else
            mkdir $server_pfad/$screen_name/$screen_name-$server_counter
            cp -r $template_pfad/$screen_name/*.* $server_pfad/$screen_name/$screen_name-$server_counter
          fi



fi


if [[ "$serverstart" == "true" ]]; then
  cd $server_pfad/$screen_name/$screen_name-$server_counter
    screen -S $screen_name-$server_counter -U -m -d java -Xms1G -Xmx$memory -Duser.timezone=UTC+02:00 -XX:+UseG1GC -XX:MaxGCPauseMillis=50 -XX:+UnlockExperimentalVMOptions -XX:G1NewSizePercent=30 -XX:G1MaxNewSizePercent=40 -XX:G1HeapRegionSize=16M -XX:+ParallelRefProcEnabled -Dfile.encoding=UTF-8 -jar $proxy_type nogui
      cd $main_verz

fi
server_counter=$((server_counter+1))
server_port=$((server_port+1))

done

rMessage "Additional $screen_name-servers will not start."
