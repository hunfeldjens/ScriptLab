#!/bin/bash
#########################
#Author: Jens Hunfeld
#Version: 1.0.0.0
# Webseite: http://hunfeld.eu
#Le-Cloud Server Manager
#########################
#Parameter
main_verz=`pwd`
config=../../../cloud.properties
log_verz=../../../logs/$(date "+%d.%m.%Y")
#Getter
maintenance="$(cat $config|head -n4|tail -n1|awk '{print $2}')"
create_logs="$(cat $config|head -n7|tail -n1|awk '{print $2}')"
debug_mode="$(cat $config|head -n9|tail -n1|awk '{print $2}')"
debug_screen="$(cat $config|head -n10|tail -n1|awk '{print $2}')"
cloud_prefix="$(cat $config|head -n12|tail -n1|awk '{print $2}')"
spigot_type="$(cat $config|head -n14|tail -n1|awk '{print $2}')"
server_ip="$(cat $config|head -n15|tail -n1|awk '{print $2}')"
template_pfad="$(cat $config|head -n17|tail -n1|awk '{print $2}')"
#
screen_name="$(cat $config|head -n115|tail -n1|awk '{print $1}')"
online_server="$(cat $config|head -n115|tail -n1|awk '{print $2}')"
server_pfad="$(cat $config|head -n115|tail -n1|awk '{print $3}')"
memory="$(cat $config|head -n115|tail -n1|awk '{print $4}')"
map_reset="$(cat $config|head -n115|tail -n1|awk '{print $5}')"
plugin_reset="$(cat $config|head -n115|tail -n1|awk '{print $5}')"
server_counter_local="$(cat $config|head -n115|tail -n1|awk '{print $6}')"
server_port="$(cat $config|head -n115|tail -n1|awk '{print $7}')"
function check_file {
    [ -f "$1" ]
    return $?
}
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
        fi
      }
################################################################################
if [[ "$debug_mode" == "true" ]]; then
      function debugMessage() {
          #screen -S $cloud_prefix -p 0 -X stuff "say $(date "+%T")-$cloud_prefix: ${*} ^M"
          screen -S $debug_screen -p 0 -X stuff "say $(date "+%T")-$cloud_prefix: ${*} ^M"
      }
    fi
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
############# Eula, Properties, OPlist, Whitelist Reset Reset #############
if [[ "$serverstart" == "true" ]]; then
  if [ -e $server_pfad/$screen_name/$screen_name-$server_counter/eula.txt ]; then
    rm -r $server_pfad/$screen_name/$screen_name-$server_counter/eula.txt
      rMessage "eula.txt was deleted"
    rm -r $server_pfad/$screen_name/$screen_name-$server_counter/ops.json
      rMessage "ops.json was deleted"
    rm -r $server_pfad/$screen_name/$screen_name-$server_counter/permissions.yml
      rMessage "permissions.yml was deleted"
    rm -r $server_pfad/$screen_name/$screen_name-$server_counter/usercache.json
      rMessage "usercache.json was deleted"
    rm -r $server_pfad/$screen_name/$screen_name-$server_counter/whitelist.json
      rMessage "whitelist.json was deleted"
    rm -r $server_pfad/$screen_name/$screen_name-$server_counter/commands.yml
     rMessage "commands.yml was deleted"
  fi
    if [ -e $server_pfad/$screen_name/$screen_name-$server_counter/server.properties ]; then
      rm -r $server_pfad/$screen_name/$screen_name-$server_counter/server.properties
      rMessage "server.properties was deleted"
    fi     
      if [ -e $server_pfad/$screen_name/$screen_name-$server_counter/logs ]; then
        rm -r $server_pfad/$screen_name/$screen_name-$server_counter/logs
          rMessage "logs folder was deleted"
      fi
fi
############# Map Reset #############
if [[ "$serverstart" == "true" ]]; then
    if [[ "$map_reset" == "true" ]]; then
        if [ -e $server_pfad/$screen_name/$screen_name-$server_counter/world ]; then
            rm -r $server_pfad/$screen_name/$screen_name-$server_counter/world
        fi
      rMessage "$screen_name-$server_counter loading world "
      mkdir $server_pfad/$screen_name/$screen_name-$server_counter/world
        cp -r $template_pfad/$screen_name/world/* $server_pfad/$screen_name/$screen_name-$server_counter/world
    else
      rMessage "$screen_name-$server_counter: World reset canceld."
    fi
else
  rMessage "Map Reset Canceld! Server $screen_name-$server_counter already running! "
fi
############# Plugin Reset #############
if [[ "$serverstart" == "true" ]]; then
    if [[ "$plugin_reset" == "true" ]]; then
      if [ -e $server_pfad/$screen_name/$screen_name-$server_counter/plugins ]; then
        rm -r $server_pfad/$screen_name/$screen_name-$server_counter/plugins
        rm -r $server_pfad/$screen_name/$screen_name-$server_counter/bundler
      fi
      rMessage "$screen_name-$server_counter: loading plugins and addons"
        mkdir $server_pfad/$screen_name/$screen_name-$server_counter/plugins
          cp -r $template_pfad/$screen_name/plugins/* $server_pfad/$screen_name/$screen_name-$server_counter/plugins
        mkdir $server_pfad/$screen_name/$screen_name-$server_counter/bundler
          cp -r $template_pfad/$screen_name/bundler/* $server_pfad/$screen_name/$screen_name-$server_counter/bundler
    else
      rMessage "$screen_name-$server_counter: plugins and addons reset canceld"
    fi
else
  rMessage "Plugin Reset Canceld! Server $screen_name-$server_counter already running! "
fi
############# Server Laden #############
if [[ "$serverstart" == "true" ]]; then
    if [ -e $server_pfad/$screen_name ]; then
      Message "$screen_name-$server_counter: starting..."
    else
      rMessage "$screen_name The directory tree is created"
      mkdir $server_pfad/$screen_name
      rMessage "Directory tree has been created"
    fi
          if [[ -e $server_pfad/$screen_name/$screen_name-$server_counter ]]; then
            echo ""
          else
            mkdir $server_pfad/$screen_name/$screen_name-$server_counter
            cp -r $template_pfad/$screen_name/*.* $server_pfad/$screen_name/$screen_name-$server_counter
          fi
              #Server Eula
              echo "eula=true" >>$server_pfad/$screen_name/$screen_name-$server_counter/eula.txt
                #### Server Properties
                echo "enable-command-block=false" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "gamemode=survival" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "generate-structures=false" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "max-players=100" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "online-mode=false" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "server-ip=$server_ip" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "server-port=$server_port" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "op-permission-level=1" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "rcon.password=CHANGE_ME" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "debug=$debug_mode" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "white-list=$maintenance" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "spawn-protection=0" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "enforce-secure-profile=false" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "allow-nether=false" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                #

fi
if [[ "$serverstart" == "true" ]]; then
  cd $server_pfad/$screen_name/$screen_name-$server_counter
    screen -S $screen_name-$server_counter -U -m -d java -server -Xmx$memory -jar $spigot_type
    cd $main_verz

fi
server_counter=$((server_counter+1))
server_port=$((server_port+1))

done
rMessage "Additional $screen_name-servers will not start."
