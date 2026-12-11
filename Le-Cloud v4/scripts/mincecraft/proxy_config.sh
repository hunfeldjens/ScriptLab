#!/bin/bash
server_counter="$1"
main_verz=`pwd`
config_file=../../config.yml
server_path=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /path:/ {gsub(/.*path: */, ""); print; exit}' "$config_file")
server_name=$(awk '/^Server:/ {found=1} found && /Proxy-Server:/ {in_proxy=1} in_proxy && /name:/ {gsub(/.*name: */, ""); print; exit}' "$config_file")


output_file="$server_path/$server_name-$server_counter/config.yml"
function gMessage() {
    echo -e "$(date "+%T") $system_prefix: \\033[32;1m${*}\\033[0m"
}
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
}
if [[ ! -f $config_file ]]; then
  Message "The config file $config_file does not exist. Please check the filename and try again."
   exit 1
 fi

   inside_proxy_section=false
   echo "" >> $output_file
   echo "# Added Servers" >> $output_file
   echo "servers:" >> $output_file
     while IFS= read -r line || [[ -n "$line" ]]; do
       if [[ $line =~ ^Proxy-Server: ]]; then
inside_proxy_section=true
continue
       fi
       if [[ $inside_proxy_section == true && $line =~ ^[a-zA-Z_-]+: ]]; then
inside_proxy_section=false
break
       fi
       if [[ $inside_proxy_section == true ]]; then
if [[ $line =~ ^[[:space:]]+([A-Za-z0-9_-]+):[[:space:]]\"([A-Za-z0-9_-]+)\"[[:space:]]\"([0-9]+)\"[[:space:]]\"([^\"]+)\"[[:space:]]\"([a-zA-Z]+)\"[[:space:]]\"([^\"]+)\" ]]; then
  server_name="${BASH_REMATCH[1]}"
  server_port="${BASH_REMATCH[3]}"
  restricted="${BASH_REMATCH[5]}"
  motd="${BASH_REMATCH[6]}"
  motd="${motd//\"/}"
  echo "  $server_name:" >> $output_file
  echo "    address: localhost:$server_port" >> $output_file
  echo "    restricted: $restricted" >> $output_file
  echo "    motd: '$motd'" >> $output_file
fi
       fi
done < "$config_file"