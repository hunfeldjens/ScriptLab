#!/bin/bash
#Code by Jens Hunfeld - Lehrling
#Version 1.1.0
#Parameter
main_verz=`pwd`
config_file=../../config.yml
#gloab config
backup_enabled=$(awk '/^Backups:/ {found=1} found && /Activate:/ {sub(/.*Activate: */, ""); print; exit}' "$config_file")
maintenance=$(awk '/^Maintenance:/ {found=1} found && /Activate:/ {sub(/.*Activate: */, ""); print; exit}' "$config_file")
server_ip_backend=$(awk '/^global-config:/ {found=1} found && /backend-server-ip:/ {sub(/.*backend-server-ip: */, ""); print; exit}' "$config_file")
system_prefix=$(awk '/^global-config:/ {found=1} found && /system-prefix:/ {sub(/.*system-prefix: */, ""); print; exit}' "$config_file")

#server configuration
server_name=$(awk '/^Server:/ {found=1} found && /RoyalVillage-server:/ {in_royalvillage=1} in_royalvillage && /name:/ {gsub(/.*name: */, ""); print; exit}' "$config_file")
server_online=$(awk '/^Server:/ {found=1} found && /RoyalVillage-server:/ {in_royalvillage=1} in_royalvillage && /online:/ {gsub(/.*online: */, ""); print; exit}' "$config_file")
server_memory=$(awk '/^Server:/ {found=1} found && /RoyalVillage-server:/ {in_royalvillage=1} in_royalvillage && /memory:/ {gsub(/.*memory: */, ""); print; exit}' "$config_file")
server_path=$(awk '/^Server:/ {found=1} found && /RoyalVillage-server:/ {in_royalvillage=1} in_royalvillage && /path:/ {gsub(/.*path: */, ""); print; exit}' "$config_file")
server_port=$(awk '/^Server:/ {found=1} found && /RoyalVillage-server:/ {in_royalvillage=1} in_royalvillage && /port:/ {gsub(/.*port: */, ""); print; exit}' "$config_file")
server_quantity=$(awk '/^Server:/ {found=1} found && /RoyalVillage-server:/ {in_royalvillage=1} in_royalvillage && /quantity:/ {gsub(/.*quantity: */, ""); print; exit}' "$config_file")
server_player_max=$(awk '/^Server:/ {found=1} found && /RoyalVillage-server:/ {in_royalvillage=1} in_royalvillage && /max-player:/ {gsub(/.*max-player: */, ""); print; exit}' "$config_file")
server_jar=$(awk '/^Server:/ {found=1} found && /RoyalVillage-server:/ {in_royalvillage=1} in_royalvillage && /server-jar:/ {gsub(/.*server-jar: */, ""); print; exit}' "$config_file")
server_proxy=$(awk '/^Server:/ {found=1} found && /RoyalVillage-server:/ {in_royalvillage=1} in_royalvillage && /Proxy:/ {gsub(/.*Proxy: */, ""); print; exit}' "$config_file")


#server.properties
enable_query=$(awk '/^Server:/ {found=1} found && /RoyalVillage-server:/ {in_royalvillage=1} in_royalvillage && /enable-query:/ {gsub(/.*enable-query: */, ""); print; exit}' "$config_file")
enable_rcon=$(awk '/^Server:/ {found=1} found && /RoyalVillage-server:/ {in_royalvillage=1} in_royalvillage && /enable-rcon:/ {gsub(/.*enable-rcon: */, ""); print; exit}' "$config_file")
rcon_port=$(awk '/^Server:/ {found=1} found && /RoyalVillage-server:/ {in_royalvillage=1} in_royalvillage && /rcon-port:/ {gsub(/.*rcon-port: */, ""); print; exit}' "$config_file")
rcon_passwd=$(awk '/^Server:/ {found=1} found && /RoyalVillage-server:/ {in_royalvillage=1} in_royalvillage && /rcon-password:/ {gsub(/.*rcon-password: */, ""); print; exit}' "$config_file")


function rMessage() {
   echo -e "$(date "+%T") $system_prefix: \\033[31;1m${*}\\033[0m"
}
function yMessage() {
   echo -e "$(date "+%T") $system_prefix: \\033[33;1m${*}\\033[0m"
}
function gMessage() {
    echo -e "$(date "+%T") $system_prefix: \\033[32;1m${*}\\033[0m"
}
debug_mode=$(awk '/^debug:/ {found=1} found && /Activate:/ {sub(/.*Activate: */, ""); print; exit}' "$config_file")
debug_screen=$(awk '/^debug:/ {found=1} found && /debug-screen:/ {sub(/.*debug-screen: */, ""); print; exit}' "$config_file")
if [[ "$debug_mode" == "true" ]]; then
  function debugMessage() {
    screen -S "$debug_screen" -p 0 -X stuff "say $(date "+%T")-$system_prefix: ${*} ^M"
  }
fi
create_logs=$(awk '/^Logs:/ {found=1} found && /create-logs:/ {sub(/.*create-logs: */, ""); print; exit}' "$config_file")
log_path=$(awk '/^Logs:/ {found=1} found && /path:/ {sub(/.*path: */, ""); print; exit}' "$config_file")
function logMessage() {
    if [[ "$create_logs" == "true" ]]; then
        echo -e "$(date "+%T")-$system_prefix: ${*}" >> "$log_path/$(date "+%d.%m.%Y")/latestlog.txt"
    fi
}
function Message() {
  logMessage "${*}"
  gMessage "${*}"
  if [[ "$debug_mode" == "true" ]]; then
      debugMessage "${*}"
  fi
}
function errorMessage() {
  logMessage "${*}"
  rMessage "${*}"
  if [[ "$debug_mode" == "true" ]]; then
      debugMessage "${*}"
  fi
}
function infoMessage() {
  logMessage "${*}"
  yMessage "${*}"
  if [[ "$debug_mode" == "true" ]]; then
      debugMessage "${*}"
  fi
}
if [[ "$create_logs" == "true" ]]; then
    if [ ! -d "$log_path" ]; then
        mkdir -p "$log_path"
        Message "Log directory created: $log_path"
        system_restart=true
    fi
    daily_log_dir="$log_path/$(date "+%d.%m.%Y")"
    if [ ! -d "$daily_log_dir" ]; then
        mkdir "$daily_log_dir"
        Message "Daily log directory created: $daily_log_dir"
    fi
    if [ -f "$daily_log_dir/latestlog.txt" ]; then
        echo "" >> $log_path/$(date "+%d.%m.%Y")/latestlog.txt
    fi
fi
#start skript ###########
Message "$server_quantity $server_name's servers should be started!"
server_counter=0



while [ true ]; do
#
if [ "$server_quantity" == "0" ]; then
  errorMessage "Info: The server count is set to 0 in the configuration. Therefore, no $server_name servers will be started!"
    break
fi

if ! screen -ls $server_name-$server_counter >/dev/null 2>&1; then #screen check
      serverstart=true
    else
      Message "Server $server_name-$server_quantity already running "
      serverstart=false
      Message "No additional $server_name servers are being started."
      break
    fi

if [ "$server_counter" == "$server_quantity" ]; then
  Message "All $server_name server have been started."
  break
else
  Message "Server $server_name-$server_counter is starting"
fi


if [[ "$serverstart" == "true" ]]; then
    if [ -e $server_path/$server_name-$server_counter ]; then
      Message "Directory found, server is being created/loaded and started!"
    else
      mkdir $server_path/$server_name-$server_counter
      infoMessage "Directory $server_path/$server_name-$server_counter has been created"
    fi
fi
      if [ "$serverstart" == "true" ]; then # general reset
          if [ -e $server_path/$server_name-$server_counter/logs ]; then
            rm -r $server_path/$server_name-$server_counter/logs
          fi

          if [ -e $server_path/$server_name-$server_counter/crash-reports ]; then
            rm -r $server_path/$server_name-$server_counter/crash-reports
          fi

          if [ -f $server_path/$server_name-$server_counter/server.properties ]; then
            rm -r $server_path/$server_name-$server_counter/server.properties
            infoMessage "all properties data was deleted"
          fi
      fi

if [ "$serverstart" == "true" ]; then
    if [ -e $server_path/$server_name-$server_counter ]; then
        Message "$server_name-$server_counter: starting ..."
    else
      errorMessage "$server_name The directory tree is created"
      mkdir $server_pfad/$server_name-$server_counter
      cp $template_path/$server_name/* $server_pfad/$server_name-$server_counter/
        infoMessage "Directory tree has been created"
    fi
#Check Proxy verbund
        if [ "$server_proxy" == "true" ]; then
            server_proxy_local=false
            server_ip_local=0.0.0.0
        else
            serrver_proxy_local=true
            server_ip_local=$server_ip_backend
        fi
        echo "eula=true" >>$server_path/$server_name-$server_counter/eula.txt
        echo "enable-command-block=false" >>$server_path/$server_name-$server_counter/server.properties
        echo "gamemode=survival" >>$server_path/$server_name-$server_counter/server.properties
        echo "generate-structures=true" >>$server_path/$server_name-$server_counter/server.properties
        echo "max-players=$server_player_max" >>$server_path/$server_name-$server_counter/server.properties
        echo "online-mode=$server_proxy_local" >>$server_path/$server_name-$server_counter/server.properties
        echo "server-ip=0.0.0.0" >>$server_path/$server_name-$server_counter/server.properties
        echo "server-port=$server_port" >>$server_path/$server_name-$server_counter/server.properties
        echo "op-permission-level=1" >>$server_path/$server_name-$server_counter/server.properties
        echo "enable-query=$enable_query" >>$server_path/$server_name-$server_counter/server.properties
        echo "enable-rcon=$enable_rcon" >>$server_path/$server_name-$server_counter/server.properties
        echo "rcon.port=$rcon_port" >>$server_path/$server_name-$server_counter/server.properties
        echo "rcon.password="$rcon_passwd >>$server_path/$server_name-$server_counter/server.properties
        echo "level-name=world" >>$server_path/$server_name-$server_counter/server.properties
        echo "enable-status=false" >>$server_path/$server_name-$server_counter/server.properties
        echo "enable-jmx-monitoring=true" >>$server_path/$server_name-$server_counter/server.properties
        echo "debug=$debug_mode" >>$server_path/$server_name-$server_counter/server.properties
        echo "white-list=$maintenance" >>$server_path/$server_name-$server_counter/server.properties
        echo "spawn-protection=0" >>$server_path/$server_name-$server_counter/server.properties
        echo "function-permission-level=2" >>$server_path/$server_name-$server_counter/server.properties
        echo "enforce-secure-profile=false" >>$server_path/$server_name-$server_counter/server.properties
        echo "allow-nether=true" >>$server_path/$server_name-$server_counter/server.properties
        echo "difficulty=hard" >>$server_path/$server_name-$server_counter/server.properties
        echo "level-seed=-2810624573127595066" >>$server_path/$server_name-$server_counter/server.properties
        echo "rate-limit=0" >>$server_path/$server_name-$server_counter/server.properties
        echo "simulation-distance=10" >>$server_path/$server_name-$server_counter/server.properties
        echo "view-distance=10" >>$server_path/$server_name-$server_counter/server.properties
        echo "max-chained-neighbor-updates=10000" >>$server_path/$server_name-$server_counter/server.properties
        echo "accepts-transfers=true" >>$server_path/$server_name-$server_counter/server.properties
fi

if [[ "$serverstart" == "true" ]]; then
  if [[ "$create_logs" == "true" ]]; then
    cd $server_path/$server_name-$server_counter
      screen -S $server_name-$server_counter -U -m -d java -server -Xms2G -Xmx$server_memory -XX:+HeapDumpOnOutOfMemoryError -XX:HeapDumpPath=$log_path -XX:+UseG1GC -XX:MaxGCPauseMillis=50 -XX:+UnlockExperimentalVMOptions -XX:G1NewSizePercent=30 -XX:G1MaxNewSizePercent=40 -XX:G1HeapRegionSize=16M -XX:+ParallelRefProcEnabled -XX:+DisableExplicitGC -Dfile.encoding=UTF-8 -Duser.timezone=Europe/Berlin -Duser.timezone=UTC+02:00 -jar $server_jar nogui
        cd $main_verz
        infoMessage "Server $server_name-$server_counter is starting with memory logging enabled for troubleshooting!"
  else
    cd $server_path/$server_name-$server_counter
      screen -S $server_name-$server_counter -U -m -d java -server -Xms2G -Xmx$server_memory -XX:+UseG1GC -XX:MaxGCPauseMillis=50 -XX:+UnlockExperimentalVMOptions -XX:G1NewSizePercent=30 -XX:G1MaxNewSizePercent=40 -XX:G1HeapRegionSize=16M -XX:+ParallelRefProcEnabled -XX:+DisableExplicitGC -Dfile.encoding=UTF-8 -Duser.timezone=Europe/Berlin -Duser.timezone=UTC+02:00 -jar $server_jar nogui
        cd $main_verz
        infoMessage "Server is starting with memory logging disabled for troubleshooting!"
  fi
fi
server_counter=$((server_counter+1))
server_port=$((server_port+1))
done

