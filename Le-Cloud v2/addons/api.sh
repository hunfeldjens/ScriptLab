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
                                screen -S $screen_name -p 0 -X stuff "$(date "+%T"): ${*}^M"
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
