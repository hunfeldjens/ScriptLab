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
server_name=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /name:/ {gsub(/.*name: */, ""); print; exit}' "$config_file")
server_online=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /online:/ {gsub(/.*online: */, ""); print; exit}' "$config_file")
server_memory=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /memory:/ {gsub(/.*memory: */, ""); print; exit}' "$config_file")
server_path=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /path:/ {gsub(/.*path: */, ""); print; exit}' "$config_file")
server_port=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /name:/ {gsub(/.*name: */, ""); print; exit}' "$config_file")
server_quantity=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /quantity:/ {gsub(/.*quantity: */, ""); print; exit}' "$config_file")
server_player_max=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /max-player:/ {gsub(/.*max-player: */, ""); print; exit}' "$config_file")
server_jar=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /server-jar:/ {gsub(/.*server-jar: */, ""); print; exit}' "$config_file")
server_priorities=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /priorities:/ {gsub(/.*priorities: */, ""); print; exit}' "$config_file")

#reset configuration
reset_config=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /reset:/ {in_reset=1} in_reset && /config:/ {gsub(/.*config: */, ""); print; exit}' "$config_file")
reset_plugins=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /reset:/ {in_reset=1} in_reset && /plugins:/ {gsub(/.*plugins: */, ""); print; exit}' "$config_file")
template_path=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /reset:/ {in_reset=1} in_reset && /template-path:/ {gsub(/.*template-path: */, ""); print; exit}' "$config_file")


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
while [[ true ]]; do #system while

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
      infoMessage "Directory $server_path/$server_name/$server_name-$server_counter has been created"
    fi
fi

if [ "$serverstart" == "true" ]; then
  if [ "$reset_config" == "true" ]; then
    if [[ -e $server_path/$server_name-$server_counter ]]; then

      if [ -e $server_path/$server_name-$server_counter/plugins ]; then
          mv "$server_path/$server_name-$server_counter/config.yml" /tmp/
      fi
      if [ -f $server_path/$server_name-$server_counter/config.yml ]; then
          mv "$server_path/$server_name-$server_counter/config.yml" /tmp/
      fi
       rm -rf "$server_path/$server_name-$server_counter/*"
         if [ -f /tmp/config.yml ]; then
            mv /tmp/config.yml "$server_path/$server_name-$server_counter/"
            rm -rf /tmp/config.yml
        fi
         if [ -e /tmp/plugins ]; then
            mv /tmp/plugins "$server_path/$server_name-$server_counter/"1
            rm -rf /tmp/plugins
        fi

            if [[ "$debug_mode" == "true" ]]; then
                debugMessage "All contents from the directory $server_path/$server_name-$server_counter have been deleted"
            fi
        sleep 1
          cp -r $template_path/* $server_path/$server_name-$server_counter
          sleep 1
          rm -rf $template_path/$server_name-$server_counter/config.yml
          rm -rf $template_path/$server_name-$server_counter/plugins
          infoMessage "All data has been copied anew from the template for the server $server_name."
    else
      errorMessage "Server could not be created. Please try again."
      errorMessage "No directory or folder found! $server_path/$server_name/$server_name-$server_counter"
      break
    fi
  fi
fi
if [ "$serverstart" == "true" ]; then
  if [ "$reset_config" == "true" ]; then
    if [ -e $server_path/$server_name-$server_counter ]; then
      rm -r $server_path/$server_name-$server_counter/config.yml
      Message "$server_path/$server_name-$server_counter/config.yml was deleted"
        sleep 1
        cp -r $template_path/config.yml $server_path/$server_name-$server_counter/
        Message "Configuration reloaded from template! Server data is being added."
          sleep 1
            if [[ "$debug_mode" == "true" ]]; then
              debugMessage "Server data is being written to the config."
            fi
              bash proxy_config.sh "$server_counter"
              output_file="$server_path/$server_name-$server_counter/config.yml"
              sleep 2
                echo "listeners:" >> $output_file
                echo "- query_port: 25598" >> $output_file
                echo "  motd: '&6play.example.org'" >> $output_file
                echo "  tab_list: GLOBAL_PING" >> $output_file
                echo "  query_enabled: false" >> $output_file
                echo "  proxy_protocol: false" >> $output_file
                echo "  forced_hosts:" >> $output_file
                echo "    blocktownmc.de: FreeBuild" >> $output_file
                echo "    lehrlingmc.de: FreeBuild" >> $output_file
                echo "    Royal-village.de: RoyalVillage" >> $output_file
                echo "  ping_passthrough: false" >> $output_file
                echo "  priorities:" >> $output_file
                echo "  - $server_priorities" >> $output_file
                echo "  bind_local_address: true" >> $output_file
                echo "  host: $server_ip_backend" >> $output_file
                echo "  max_players: $server_player_max" >> $output_file
                echo "  tab_size: 60" >> $output_file
                echo "  force_default_server: true" >> $output_file
                echo "remote_ping_timeout: 5000" >> $output_file
                echo "ip_forward: true" >> $output_file
                echo "network_compression_threshold: 256" >> $output_file
                echo "reject_transfers: false" >> $output_file
                echo "remote_ping_cache: 5000" >> $output_file
                echo "connection_throttle: 4000" >> $output_file
                echo "stats: 325054d6-e26c-4be1-a0b1-767ddd421b63" >> $output_file
                echo "connection_throttle_limit: 5" >> $output_file
                echo "groups:" >> $output_file
                echo "  Lehrling:" >> $output_file
                echo "  - admin" >> $output_file
                echo "prevent_proxy_connections: true" >> $output_file
            Message "The new server entries were successfully added to $output_file!"
    fi
  else
    Message "Config reset is disabled in the config."
  fi
fi
if [ "$serverstart" == "true" ]; then
  if [ "$reset_plugins" == "true" ]; then
    if [ -e $server_path/$server_name-$server_counter/ ]; then
      if [ -e $server_path/$server_name-$server_counter/plugins ]; then
        Message "Plugins folder was deleted!"
        rm -r $server_path/$server_name-$server_counter/plugins
        Message "Plugins folder deleted successfully"
        Message "Plugin folder is being loaded from the template"
          sleep 1
          mkdir $server_path/$server_name-$server_counter/plugins
            cp -r $template_path/plugins/*.* $server_path/$server_name-$server_counter/plugins/
            cp -r $template_path/plugins/* $server_path/$server_name-$server_counter/plugins/
        else
          infoMessage "Directory /home not found or does not exist.$server_path/$server_name-$server_counter/plugins"
            mkdir $server_path/$server_name-$server_counter/plugins
            debugMessage "mkdir $server_path/$server_name-$server_counter/plugins -- Successfully"
              cp -r $template_path/plugins/*.* $server_path/$server_name-$server_counter/plugins/
              cp -r $template_path/plugins/* $server_path/$server_name-$server_counter/plugins/
      fi
    else
      infoMessage "This server or directory does not exist! $server_path/$server_name-$server_counter/"
    fi
  else
    Message "Config reset is disabled in the config."
  fi
fi


if [[ "$serverstart" == "true" ]]; then
  cd $server_path/$server_name-$server_counter
    screen -S $server_name-$server_counter -U -m -d java -Xms1G -Xmx$server_memory -Duser.timezone=UTC+02:00 -XX:+UseG1GC -XX:MaxGCPauseMillis=50 -XX:+UnlockExperimentalVMOptions -XX:G1NewSizePercent=30 -XX:G1MaxNewSizePercent=40 -XX:G1HeapRegionSize=16M -XX:+ParallelRefProcEnabled -Dfile.encoding=UTF-8 -jar $server_jar --nogui
      infoMessage "Server gestartet"
      sleep 5
      cd $main_verz

fi

server_counter=$((server_counter+1))
server_port=$((server_port+1))

done
