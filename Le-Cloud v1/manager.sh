#!/bin/bash
#########################
#Author: Jens Hunfeld
#Version: 1.0.0.0
# Webseite: http://hunfeld.eu
#Infinity-Time Server Manager
#########################

#Parameter
main_verz=`pwd`
prefix=InfTi-Cloud
prop=properties.yml
debug_screen=Proxy
jumper_end_while=0
jumper_end_while_max=50
main_sh=start.sh

#Function's
function redMessage() {
  echo -e "\\033[35;1m$(date "+%T"): ${*}\\033[0m"
}

function greenMessage() {
  echo -e "\\033[32;1m$(date "+%T"): ${*}\\033[0m"
}

function logMessage() {
  echo -e "$(date "+%T")-$prefix: ${*} " >>logs/latestlog.txt
}

function check_file {
    [ -f "$1" ]
    return $?
}



function goto
{
 local label=$1
 cmd=$(sed -En "/^[[:space:]]*#[[:space:]]*$label:[[:space:]]*#/{:a;n;p;ba};" "$0")
 eval "$cmd"
 exit
}

start=${1:-start}
goto $start
#start:#

#Log Manager
redMessage "Log Manager wird geladen"
      if [[ "$log" == "true" ]]; then

      function logMessage() {
      echo -e "$(date "+%T")-$prefix: ${*} " >>logs/latestlog.txt
      }
        greenMessage "Logs sind Aktiviert"
      else
        function logMessage() {
          sleep 0
      }
          redMessage "Logs sind Deaktiviert"
      fi


#Debug Manager
debug="$(cat $prop|head -n11|tail -n1|awk '{print $2}')"

if [[ "$debug" == "true" ]]; then
  function DebugMessage() {
    screen -S $debug_screen -p 0 -X stuff "$Prefix: &c${*}^M"
  }
 else
   function DebugMessage() {
     sleep 0
   }
fi

#MessageChannel Manager
redMessage "MessageChannel wird geladen"
      function Message() {
        logMessage "${*}"
        greenMessage "${*}"
        DebugMessage  "${*}"
      }

      function rMessage() {
        logMessage "${*}"
        redMessage "${*}"
        DebugMessage  "${*}"
      }
    Message "MessageChannel wurde geladen"



Message "Manager Erfolgreich gestartet..."
Message "properties werden geladen..."
      system_verzeichnis="$(cat $prop|head -n3|tail -n1|awk '{print $2}')"
      auto_Backup="$(cat $prop|head -n4|tail -n1|awk '{print $2}')"
        backup_verzeichnis="$(cat $prop|head -n5|tail -n1|awk '{print $2}')"

      wartung="$(cat $prop|head -n8|tail -n1|awk '{print $2}')"
      log="$(cat $prop|head -n10|tail -n1|awk '{print $2}')"

# manager: #

#Proxy Manager
cd $main_verz
  Message "Lade Proxy Properties"
Proxy_Verzeichnis="$(cat $prop|head -n14|tail -n1|awk '{print $2}')"
Proxy_template="$(cat $prop|head -n15|tail -n1|awk '{print $2}')"
Proxy_plugin_reset="$(cat $prop|head -n16|tail -n1|awk '{print $2}')"
Proxy_auto_start="$(cat $prop|head -n17|tail -n1|awk '{print $2}')"
Proxy_screen_name="$(cat $prop|head -n18|tail -n1|awk '{print $2}')"
proxy_ram="$(cat $prop|head -n16|tail -n19|awk '{print $2}')"
  Message "Proxy Properties erfolgreich geladen!"


  if [[ "$Proxy_auto_start" == "true" ]]; then
            rMessage "Proxy Server werden überprüft"
              if ! screen -list | grep -q "$Proxy_screen_name"; then
                cd $Proxy_Verzeichnis
                rMessage "$Proxy_screen_name Offline!"
                  Message "$Proxy_screen_name wird gestartet!"

                      if [[ "$Proxy_plugin_reset" == "true" ]]; then
                          cd $Proxy_Verzeichnis
                            Message "Plugins werden resettet"
                              rm -r plugins
                                cp -r $Proxy_template/plugins $Proxy_Verzeichnis
                                  Message "Plugins wurden Resettet!"
                      else
                          Message "Plugins werden nicht resettet"
                      fi
                      cd $Proxy_Verzeichnis
                        screen -S $Proxy_screen_name -U -m -d java -Xmx5G -Xms2G -jar $Proxy_Verzeichnis/BungeeCord.jar
                        cd $main_verz
                          Message "Proxy wurde gestartet"
              else
                Message "$Proxy_screen_name läuft!"
              fi
  else
      rMessage "Proxy wurde nicht gestartet!"
fi


#Lobby Manager
cd $main_verz
Lobby_Verzeichnis="$(cat $prop|head -n37|tail -n1|awk '{print $2}')"
Lobby_Count="$(cat $prop|head -n38|tail -n1|awk '{print $2}')"
Lobby_Template="$(cat $prop|head -n39|tail -n1|awk '{print $2}')"
Lobby_plugin_reset="$(cat $prop|head -n40|tail -n1|awk '{print $2}')"
Lobby_world_reset="$(cat $prop|head -n41|tail -n1|awk '{print $2}')"
Lobby_AutoStart="$(cat $prop|head -n42|tail -n1|awk '{print $2}')"
Lobby_ram="$(cat $prop|head -n43|tail -n1|awk '{print $2}')"
Lobby_screen_name="$(cat $prop|head -n44|tail -n1|awk '{print $2}')"

lobby_count_tmp=0
while [[ true ]]; do

        if [[ "$Lobby_AutoStart" == "true" ]]; then
                  if [[ "$lobby_count_tmp" == "$Lobby_Count" ]]; then
                      break
                    else
                      sleep 1
                        rMessage "Lobby Server werden überprüft"
                                if ! screen -list | grep -q "$Lobby_screen_name-$lobby_count_tmp"; then
                                  Message "$lobby_screen_name-$lobby_count_tmp wird gestartet."



                                  ################### World Reset ###################
                                  if [[ "$lobby_world_reset" == "true" ]]; then
                                    cd $Lobby_Verzeichnis/$Lobby_screen_name-$lobby_count_tmp
                                      rMessage "World wird resettet"
                                    rm -r world
                                    cp -r $Lobby_Template/world $Lobby_Verzeichnis/$lobby_screen_name-$lobby_count_tmp
                                  else
                                    Message "World wird nicht resettet"
                                  fi
                                  ################### Plugins Reset ###################
                                  if [[ "$lobby_plugins_reset" == "true" ]]; then
                                    cd $Lobby_Verzeichnis/$Lobby_screen_name-$lobby_count_tmp
                                      rMessage "Plugins werden resettet"
                                    rm -r plugins
                                    cp -r $Lobby_Template/plugins $Lobby_Verzeichnis/$Lobby_screen_name-$lobby_count_tmp
                                  else
                                    Message "Plugins werden nicht resettet"
                                  fi
                                  ################### Logs Reset ###################
                                    cd $Lobby_Verzeichnis/$Lobby_screen_name-$lobby_count_tmp
                                    rm -r logs
                                  rMessage "Die Logs vom Server $Lobby_screen_name-$lobby_count_tmp wurden gelöscht"



          ######### Server Start #########
        screen -S $Lobby_screen_name-$lobby_count_tmp -U -m -d java -Xmx$Lobby_ram -Xms$Lobby_ram -jar $Lobby_Verzeichnis/$Lobby_screen_name-$lobby_count_tmp/spigot.jar

                cd $main_verz
                                else
                                  Message "$Lobby_screen_name-$lobby_count_tmp ist online"
                                fi
                  fi
                    lobby_count_tmp=$((lobby_count_tmp+1))
else
rMessage "Lobby Manager ist deaktiviert."
break
fi
done





jumper_end_while=$((jumper_end_while+1))

if [[ "$jumper_end_while" == "$jumper_end_while_max" ]]; then
  sleep 10
    cd $main_verz
      sed -i -e 's/\r$//' $main_sh
        bash $main_sh
  exit
else
  sleep 5
  Message ""
    jumper_end_while=$((jumper_end_while+1))
      goto manager
fi
