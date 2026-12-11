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
                                screen -S $screen_name -p 0 -X stuff "$(date "+%T"): Proxy-Manager --> ${*}^M"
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

##################################  Config creator) ##################################
        if [ -e proxy-manager ]; then
          CloudMessage "Verzeichnis proxy-manager wird geladen"
          else
            mkdir proxy-manager
        fi
                         #################### CONFIG.YML ####################
                          if check_file proxy-manager/config.yml; then
                            CloudMessage "proxymanager/config.yml wird geladen"
                          else
                              echo "##### config.yml ##### Le-Cloud 2.0 #####">>proxy-manager/config.yml
                              echo "#">>proxy-manager/config.yml
                              echo "wartung: false">>proxy-manager/config.yml
                              echo "max-ram: 5G">>proxy-manager/config.yml
                              echo "screen-name: Proxy">>proxy-manager/config.yml
                              echo "proxy-anzahl: 1">>proxy-manager/config.yml
                              echo "jar-name: BungeeCord.jar">>proxy-manager/config.yml
                              echo "Proxy-Verz: /home/example/server/Proxys/Proxy-1">>proxy-manager/config.yml
                            exit
                          fi
##################################  Config create end ##################################

wartung="$(cat proxy-manager/config.yml|head -n3|tail -n1|awk '{print $2}')"
  max_ram="$(cat proxy-manager/config.yml|head -n4|tail -n1|awk '{print $2}')"
    pscreen_name="$(cat proxy-manager/config.yml|head -n5|tail -n1|awk '{print $2}')"
     Proxy_anzahl="$(cat proxy-manager/config.yml|head -n6|tail -n1|awk '{print $2}')"
      proxy_verz="$(cat proxy-manager/config.yml|head -n8|tail -n1|awk '{print $2}')"
       jar_name="$(cat proxy-manager/config.yml|head -n7|tail -n1|awk '{print $2}')"


Proxy_tmp=1
Proxy_screen=1
Proxy_anzahl=$((Proxy_anzahl+1))

if check_file $proxy_verz/$jar_name; then

                if ! screen -list | grep -q "$pscreen_name-$Proxy_tmp"; then


                  CloudMessage "Proxy-$Proxy_tmp wird gestartet"
                    cd $proxy_verz
                    sed -i -e 's/\r$//' restart.sh
                      bash restart.sh
                      cd $main_verz
                        CloudMessage "Proxy-$Proxy_tmp wurde gestartet"
                          CloudMessage "Screen: $pscreen_name-$Proxy_tmp"




                else
                  CloudMessage "Proxy-$Proxy_tmp connection successful"
                fi
else
  CloudMessage "Config.yml ist fehlerhaft!"
    CloudMessage "Es wurden keine Proxy/s gestartet!"


fi
