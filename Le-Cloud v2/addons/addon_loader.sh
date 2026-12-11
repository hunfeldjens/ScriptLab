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


  sys_verz="$(cat $main_verzeichnis/cloud.properties|head -n3|tail -n1|awk '{print $2}')"
    allow_logs="$(cat $sys_verz/cloud.properties|head -n7|tail -n1|awk '{print $2}')"
      log_verz="$(cat $sys_verz/cloud.properties|head -n8|tail -n1|awk '{print $2}')"
        allow_screen="$(cat $sys_verz/cloud.properties|head -n9|tail -n1|awk '{print $2}')"
          screen_name="$(cat $sys_verz/cloud.properties|head -n10|tail -n1|awk '{print $2}')"
######################  CloudMessage Screen Detect #######################
if [[ "$allow_screen" == "true" ]]; then
  function CloudMessage() {
    screen -S $screen_name -p 0 -X stuff "$(date "+%T"): ${*}^M"
  }
else
  echo ""
fi

#################### Logging Detect ##################
if [[ "$allow_logs" == "true"  ]]; then
  function CloudMessage() {
    echo -e "$(date "+%T")-Le-Cloud: ${*} " >>$log_verz/latestlog.txt
  }
else
  CloudMessage "Logs sind deaktiviert"
fi

############################################################################


if check_file addon.properties; then
  CloudMessage "Addons Werden gesucht"
                ########### Umrechnung ##############
                addon_name_tmp=3
                ##################### While - Anfang ##############
                while [[ true ]]; do
                        if [[ "$addon_name_getter" == "done" ]]; then
                          break
                        else
                          addon_name_getter="$(cat addon.properties|head -$addon_name_tmp|tail -n1|awk '{print $2}')"
                                                      ##################### Error Abfrage - Anfang ##############
                                                      if check_file $addon_name_getter; then
                                                        CloudMessage "$addon_name_getter wurde gefunden und wird gestartet "
                                                          sed -i -e 's/\r$//' $addon_name_getter
                                                            bash $addon_name_getter
                                                          else
                                                                      if [[ "$addon_name_getter" == "done" ]]; then
                                                                        CloudMessage "Addons wurden geladen."
                                                                      else
                                                                        CloudMessage "$addon_name_getter wurde nicht gefunden"
                                                                      fi
                                                      fi
                                                      ##################### Error Abfrage - Ende  ##############
                              addon_name_tmp=$((addon_name_tmp+1))
                        fi
                done
                ##################### While - Ende ##############
    else
      CloudMessage "Error"
      ##################### Properties - Create ##############
        CloudMessage "addons.properties werden erstelt."
        echo "##### addon.propertis ##### Le-Cloud 2.0 #####">>addon.properties
          echo "#">>addon.properties
              echo "Addon-1: name-1.sh">>addon.properties
               echo "Addon-2: name-2.sh">>addon.properties
                echo "done; done #properties ende!">>addon.properties
        ##################### Properties-Create - Done ##############
fi
