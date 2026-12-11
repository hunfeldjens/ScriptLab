#!/bin/bash
#Creator: jens Hunfeld
#Webside: http://hunfeld.eu
main_verzeichnis=../
####################### Getter #######################
main_verz=`pwd`
        #Function Setter
        function greenMessage() {
          echo -e "\\033[32;1m${*}\\033[0m"
        }
                function redMessage() {
                  echo -e "\\033[35;1m${*}\\033[0m"
                }
                        function check_file {
                            [ -f "$1" ]
                            return $?
                        }
##################################  Cloud.Properties Auslesen (API) ##################################
          sys_verz="$(cat $main_verzeichnis/cloud.properties|head -n3|tail -n1|awk '{print $2}')"
            allow_screen="$(cat $sys_verz/cloud.properties|head -n9|tail -n1|awk '{print $2}')"
              screen_name="$(cat $sys_verz/cloud.properties|head -n10|tail -n1|awk '{print $2}')"
               allow_logs="$(cat $sys_verz/cloud.properties|head -n7|tail -n1|awk '{print $2}')"
                 log_verz="$(cat $sys_verz/cloud.properties|head -n8|tail -n1|awk '{print $2}')"
                      	##############  Allow Screeen (CloudMessage) ##############
                            if [[ "$allow_screen" == "true" ]]; then
                              function CloudMessage() {
                                screen -S $screen_name -p 0 -X stuff "$(date "+%T"): Lobby-Manager --> ${*}^M"
                              }
                            else
                              echo ""
                            fi
                                        	##############  Allow Screeen (CloudMessage) ##############
                                        if [[ "$allow_logs" == "true"  ]]; then
                                          function logMessage() {
                                            echo -e "$(date "+%T")-Le-Cloud: ${*} " >>$log_verz/latestlog.txt
                                          }
                                        else
                                          CloudMessage "Logs sind deaktiviert"
                                        fi
##################################  Cloud.Properties Auslesen - Ende (API) ##################################

if [ -e lobby-manager ]; then
  CloudMessage "Verzeichnis lobby-manager wird geladen"
else
  mkdir lobby-manager
fi

if check_file lobby-manager/config.yml; then
  sleep 1
      l_anzahl="$(cat lobby-manager/config.yml|head -n3|tail -n1|awk '{print $2}')"
        l_verzeichnis="$(cat lobby-manager/config.yml|head -n4|tail -n1|awk '{print $2}')"
            tmp_verzeichnis="$(cat lobby-manager/config.yml|head -n5|tail -n1|awk '{print $2}')"
              modie_name="$(cat lobby-manager/config.yml|head -n6|tail -n1|awk '{print $2}')"
else
  CloudMessage "starter.properties werden erstellt"
    echo "#starter.propertis -- Le-Cloud -- Copyright 2018-2020" >>lobby-manager/config.yml
      echo "#" >>lobby-manager/config.yml
        echo "Server-Anzahl= 1" >>lobby-manager/config.yml
          echo "Server-Verzeichniss= $main_verz" >>lobby-manager/config.yml
            echo "Template= $main_verz ">>lobby-manager/config.yml
              echo "Modie-Name= TestServer ">>lobby-manager/config.yml
                      CloudMessage "lobby-manager/config.yml wurden erstellt."
                        CloudMessage "Bitte stellen Sie die config.yml ein & restarten danach die Cloud!"
                          exit
  fi

l_tmp=1
l_screen=1
l_anzahl=$((l_anzahl+1))


###################################### Lobbys ###################################################
while [[ true ]]; do


  if [[ "$l_tmp" == "$l_anzahl" ]]; then
    l_anzahl=$((l_anzahl-1))
      exit
else
                        if [ -e $l_verzeichnis/$modie_name-$l_tmp ]; then

                                                          if ! screen -list | grep -q "$modie_name-$l_tmp"; then
                                                            cd $l_verzeichnis/$modie_name-$l_tmp
                                                              CloudMessage "$modie_name-$l_tmp: wird geladen"
                                                                sed -i -e 's/\r$//' start.sh
                                                                  bash start.sh
                                                                      cd $main_verz
                                                                        CloudMessage "$modie_name-$l_tmp: wurde gestartet"
                                                              else
                                                                CloudMessage "$modie_name-$l_tmp: connection successful"
                                                                CloudMessage "Screen: $modie_name-$l_tmp"
                                                          fi
                        else
                          CloudMessage "$modie_name-$l_tmp wurde nicht gefunden."
                        fi
fi



l_tmp=$((l_tmp+1))
done
exit
