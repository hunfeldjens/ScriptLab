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
spigot_type="$(cat $config|head -n14|tail -n1|awk '{print $2}')"
server_ip="$(cat $config|head -n15|tail -n1|awk '{print $2}')"
template_pfad="$(cat $config|head -n17|tail -n1|awk '{print $2}')"
#
screen_name="$(cat $config|head -n91|tail -n1|awk '{print $2}')"
online_server="$(cat $config|head -n92|tail -n1|awk '{print $2}')"
server_pfad="$(cat $config|head -n93|tail -n1|awk '{print $2}')"
memory="$(cat $config|head -n94|tail -n1|awk '{print $2}')"
map_reset="$(cat $config|head -n95|tail -n1|awk '{print $2}')"
plugin_reset="$(cat $config|head -n96|tail -n1|awk '{print $2}')"
server_counter_local="$(cat $config|head -n98|tail -n1|awk '{print $2}')"
server_port="$(cat $config|head -n97|tail -n1|awk '{print $2}')"
function check_file {
    [ -f "$1" ]
    return $?
}
#sleep 10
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
        rMessage "Server $screen_name was deactivated in the Cloud properties!"
        break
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
          ##### Überprüfung des World Ordners
        if [ -e $server_pfad/$screen_name/$screen_name-$server_counter/world ]; then
            rm -r $server_pfad/$screen_name/$screen_name-$server_counter/world
        fi ##### Überprüfung des World_nether Ordners
        if [ -e $server_pfad/$screen_name/$screen_name-$server_counter/world_nether ]; then
            rm -r $server_pfad/$screen_name/$screen_name-$server_counter/world_nether
        fi ##### Überprüfung des World_the_end Ordners
        if [ -e $server_pfad/$screen_name/$screen_name-$server_counter/world_the_end ]; then
            rm -r $server_pfad/$screen_name/$screen_name-$server_counter/world_the_end
        fi ##### Kopieren aus dem Template
      rMessage "$screen_name-$server_counter The world is created at server start."
      #mkdir $server_pfad/$screen_name/$screen_name-$server_counter/world
        #cp -r $template_pfad/$screen_name/world/* $server_pfad/$screen_name/$screen_name-$server_counter/world
     #mkdir $server_pfad/$screen_name/$screen_name-$server_counter/world_nether
        #cp -r $template_pfad/$screen_name/world_nether/* $server_pfad/$screen_name/$screen_name-$server_counter/world_nether
      #mkdir $server_pfad/$screen_name/$screen_name-$server_counter/world_the_end
        #cp -r $template_pfad/$screen_name/world_the_end/* $server_pfad/$screen_name/$screen_name-$server_counter/world_the_end
    else #### World reset abgebrochen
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
      fi ##### Plugins ordner aus dem Template kopieren
      Message "$screen_name-$server_counter: loading plugins and addons"
        if [ -e $server_pfad/$screen_name/$screen_name-$server_counter/plugins ]; then
          cp -r $template_pfad/$screen_name/plugins/* $server_pfad/$screen_name/$screen_name-$server_counter/plugins
          Message "err id: 5578"
        else ##### Falls kein Ordner mehr da ist, wird ein neuer erstellt.
          mkdir $server_pfad/$screen_name/$screen_name-$server_counter/plugins
            cp -r $template_pfad/$screen_name/plugins/* $server_pfad/$screen_name/$screen_name-$server_counter/plugins
            Message "cp -r $template_pfad/$screen_name/plugins/* $server_pfad/$screen_name/$screen_name-$server_counter/plugins"
            Message "err id: 5579"
        fi
    else
      rMessage "$screen_name-$server_counter: plugins and addons resett canceld"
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
                echo "generate-structures=true" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "max-players=100" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "online-mode=false" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "server-ip=$server_ip" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "server-port=$server_port" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "op-permission-level=1" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "rcon.password=CHANGE_ME" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "debug=$debug_mode" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "white-list=$maintenance" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "spawn-protection=16" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "enforce-secure-profile=false" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "allow-nether=false" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "difficulty=hard" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "level-seed=-2810624573127595066" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "rate-limit=0" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "simulation-distance=5" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "view-distance=10" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                echo "max-chained-neighbor-updates=10000" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties #Erhöhen bei zu vielen redstone einschränkundgen immer in 10000 schritten Maximal 500000
                echo "accepts-transfers=true" >>$server_pfad/$screen_name/$screen_name-$server_counter/server.properties
                #

fi


if [[ "$serverstart" == "true" ]]; then
  cd $server_pfad/$screen_name/$screen_name-$server_counter
    screen -S $screen_name-$server_counter -U -m -d java -server -Xms5G -Xmx$memory -XX:+UseG1GC -XX:MaxGCPauseMillis=150 -XX:+UnlockExperimentalVMOptions -XX:G1NewSizePercent=35 -XX:G1MaxNewSizePercent=45 -XX:G1HeapRegionSize=32M -XX:+ParallelRefProcEnabled -XX:+DisableExplicitGC -XX:+AlwaysPreTouch -XX:+PerfDisableSharedMem -Dfile.encoding=UTF-8 -Duser.timezone=Europe/Berlin -Duser.timezone=UTC+02:00 -jar $spigot_type nogui




        cd $main_verz

fi
server_counter=$((server_counter+1))
server_port=$((server_port+1))

done

rMessage "Additional $screen_name-servers will not start."
