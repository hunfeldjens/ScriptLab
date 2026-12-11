#!/bin/bash
#Creator: jens Hunfeld
#Webside: http://hunfeld.eu

####################### Functions #######################
function check_file {
    [ -f "$1" ]
    return $?
}

function jumpto
{
    label=$1
    cmd=$(sed -n "/$label:/{:a;n;p;ba};" $0 | grep -v ':$')
    eval "$cmd"
    exit
}
####################### Getter #######################
main_verz=`pwd`
loop=0


####################### Checker #######################
start:

if check_file cloud.properties; then
  echo "Suche cloud.properties"
    sys_verz="$(cat cloud.properties|head -n3|tail -n1|awk '{print $2}')"
     loader_verz="$(cat cloud.properties|head -n4|tail -n1|awk '{print $2}')"
      allow_addons="$(cat cloud.properties|head -n5|tail -n1|awk '{print $2}')"
      addons_verz="$(cat cloud.properties|head -n6|tail -n1|awk '{print $2}')"
       allow_logs="$(cat cloud.properties|head -n7|tail -n1|awk '{print $2}')"
        log_verz="$(cat cloud.properties|head -n8|tail -n1|awk '{print $2}')"
          allow_screen="$(cat cloud.properties|head -n9|tail -n1|awk '{print $2}')"
            screen_name="$(cat cloud.properties|head -n10|tail -n1|awk '{print $2}')"
          echo "cloud.propertis wurden gefunden und geladen."
else
  echo "cloud.properties werden erstellt."
    echo "##### cloud.propertis ##### Le-Cloud 2.0 #####">>cloud.properties
      echo "#">>cloud.properties
        echo "system-verz: /home/example">>cloud.properties
         echo "loader: /home/example/server-loader.sh">>cloud.properties
          echo "allow-addons: true">>cloud.properties
           echo "addons-verz: /home/example/addons">>cloud.properties
            echo "allow-logs: true">>cloud.properties
             echo "logs-verz: /home/example/logs">>cloud.properties
              echo "allow-screen: true">>cloud.properties
               echo "screen-name: Le-Cloud">>cloud.properties
                echo "cloud.propertis wurden erstellt."
                 echo "Bitte Starten Sie die Cloud neu."
                  exit
fi

if check_file $loader_verz; then
  echo "loader wurde gefunden"
   loader_if=true
else
  echo "Kein Loader gefunden"
    echo "Bitte tragen sie den Loader in die Cloud.properties ein und starten die Cloud neu."
      exit
fi

if [[ "$allow_logs" == "true" ]]; then

  if [ -e logs ]; then
                if [ -e $log_verz/$(date "+%d.%m.%Y") ]; then
                  echo ""
                else
                  mkdir $log_verz/$(date "+%d.%m.%Y")
                    mv $log_verz/latestlog.txt $log_verz/$(date "+%d.%m.%Y")/latestlog-$(date "+%T").txt
                fi
  else
    mkdir logs
  fi

    function logMessage() {
      echo -e "$(date "+%T")-Le-Cloud: ${*} " >>$log_verz/latestlog.txt
    }
    logMessage "##### cloud.propertis ##### Le-Cloud 2.0 #####"
      logMessage "Creator: Jens Hunfeld"
        logMessage "Webside: http://hunfeld.eu"

                                              if [[ "$loader_if" == "true" ]]; then
                                                logMessage "cloud_loader wurde geladen"
                                              fi
    else
      echo "Logs sind deaktiviert!"
fi

####################### Starter #######################

#Loader-Start
  if [[ "$allow_screen" == "true" ]]; then
sed -i -e 's/\r$//' $loader_verz
 #screen -AmdS $screen_name bash $loader_verz
else
  sed -i -e 's/\r$//' $loader_verz
  # screen -AmdS $screen_name bash $loader_verz
fi


echo "Debug-3"




if [[ "$allow_addons" == "true" ]]; then
  cd $addons_verz
    bash addon_loader.sh
      cd ../
    else
      echo ""
fi

####################### Loop Faction #######################

if [[ "$loop" == "10" ]]; then
  exit
else
  loop=$((loop+1))
    echo -e "\\033[35;1mLoop-Count: $loop \\033[0m"
    sleep 10
    jumpto start
fi
