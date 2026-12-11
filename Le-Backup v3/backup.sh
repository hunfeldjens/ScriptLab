#!/bin/bash
#########################
#Author: Jens Hunfeld
#Version: 1.0.0.0
#Webseite: http://hunfeld.eu
#Le-Cloud Server Manager
#########################
main_verz=`pwd`
config_name=config.yml
########### start on screen ###########
screen_start="$(cat $config_name|head -n19|tail -n1|awk '{print $4}')"
screen_name="$(cat $config_name|head -n20|tail -n1|awk '{print $3}')"
if [[ "$screen_start" == "true" ]]; then 
  if [ -z "$STY" ]; then exec screen -dm -S $screen_name /bin/bash "$0"; fi
fi
VER='1.02 alpha'
sys_date=$(date "+%d.%m.%Y"); sys_time=$(date "+%T");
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
  ########### config read ###########
  if [ -e $config_name ]; then
    logs_allow="$(cat $config_name|head -n2|tail -n1|awk '{print $3}')"
    backup_allow="$(cat $config_name|head -n5|tail -n3|awk '{print $2}')"
  else
    redMessage "No config found. Please insert the config first."
  fi
  ########### backup directory ###########
  allow_backup="$(cat $config_name|head -n5|tail -n1|awk '{print $3}')"
  directory_backup="$(cat $config_name|head -n6|tail -n1|awk '{print $3}')"
    if [ -e $directory_backup ]; then
      sleep 0
    else
      mkdir $directory_backup
    fi
        if [ -e $directory_backup/$sys_date ]; then
          sleep 0
        else
          greenMessage "Backup directory created."
            mkdir $directory_backup/$sys_date
        fi
          if [ -e $directory_backup/$sys_date/$sys_time ]; then
            sleep 0
          else
            greenMessage "Backup directory created."
              mkdir $directory_backup/$sys_date/$sys_time
          fi  
  ########### Log ###########
  allow_logs="$(cat $config_name|head -n2|tail -n1|awk '{print $3}')"
  directory_logs="$(cat $config_name|head -n3|tail -n1|awk '{print $3}')"
    if [[ "$allow_logs" == "true" ]]; then
      greenMessage "Logs are activated"
      ########### Directory check one  ###########
      if [ -e $directory_logs ] ; then
        sleep 0
      else
        mkdir $directory_logs
      fi
          ########### Directory check two  ###########
          if [ -e $directory_logs/$sys_date ]; then
            sleep 0
          else
            mkdir $directory_logs/$sys_date
          fi
    function logMessage() {
      echo -e "$(date "+%T"):  ${*} " >>$directory_logs/latestlog.txt
      }
    function Message() {
      logMessage "${*}"
      greenMessage "${*}"
      }
    else
      redMessage "Logs are deactivated"
    function Message() {
      greenMessage "${*}"
      }
    fi
  ########### config read and variables settings ###########
  tarbal_code="$(cat $config_name|head -n11|tail -n1|awk '{print $3}')"
  file_name="$(cat $config_name|head -n13|tail -n1|awk '{print $3}')"
    archiv_number=24
    counter=0
  while [[ true ]]; do
  echo "" ; echo "";
    backup_directory_pfad="$(cat $config_name|head -n$archiv_number|tail -n1|awk '{print $2}')"
    backup_directory_name="$(cat $config_name|head -n$archiv_number|tail -n1|awk '{print $1}')"
      if [[ "$backup_directory_name" == "done" ]]; then
        Message "Backup completed successfully"
          break
      fi           
    Message "The $backup_directory_pfad directory is saved under $directory_backup/$sys_date/$sys_time/$file_name-$backup_directory_name"
 ###################### ZIP
  if [[ "$tarbal_code" == "zip" ]]; then
  zip -r $directory_backup/$sys_date/$sys_time/$file_name-$backup_directory_name.zip $backup_directory_pfad >>$directory_logs/$sys_date/$sys_time-$backup_directory_name.txt
  ###################### GZIP
    elif [[ "$tarbal_code" == "gzip" ]]; then
    gzip -r $directory_backup/$sys_date/$sys_time/$file_name-$backup_directory_name.gz $backup_directory_pfad >>$directory_logs/$sys_date/$sys_time-$backup_directory_name.txt
  ###################### TAR
      elif [[ "$tarbal_code" == "cfv" ]]; then
      tar $directory_backup/$sys_date/$sys_time/$file_name-$backup_directory_name.tar $$directory_backup >>$directory_logs/$sys_date/$sys_time-$backup_directory_name.txt
  ###################### TAR.GZ
        elif [[ "$tarbal_code" == "cfvz" ]]; then
        tar $tarbal_code $directory_backup/$sys_date/$sys_time/$file_name-$backup_directory_name.tar.gz $$directory_backup >>$directory_logs/$sys_date/$sys_time-$backup_directory_name.txt
  ###################### BZIP2   
          elif [[ "$tarbal_code" == "bzip2" ]]; then
          bzip2 $directory_backup/$sys_date/$sys_time/$file_name-$backup_directory_name.bzip2 $$directory_backup >>$directory_logs/$sys_date/$sys_time-$backup_directory_name.txt
  ###################### Tar.bz2  
            elif [[ "$tarbal_code" == "-xfvj" ]]; then
            tar $tarbal_code $directory_backup/$sys_date/$sys_time/$file_name-$backup_directory_name.tar.bz2 $$directory_backup >>$directory_logs/$sys_date/$sys_time-$backup_directory_name.txt
  ###################### error
  else
    Message "no supported archiving code found"
  fi
    Message "The backup $file_name-$backup_directory_name was created successfully"
      archiv_number=$((archiv_number+1))
        counter=$((counter+1))
  done
 ###################### Log processing
  if [[ "$directory_logs/$sys_date/$sys_time-$backup_directory_name/system-log.txt" == "$directory_logs/$sys_date/$sys_time-done/system-log.txt" ]]; then
    sleep 0
  else
    cp -r $directory_logs/latestlog.txt $directory_logs/$sys_date/$sys_time-$backup_directory_name/system-log.txt
      rm -r $directory_logs/latestlog.txt
  fi
 ###################### Deleting old backups
date_year=$(date "+%Y")
date_month=$(date "+%m") 
date_day=$(date "+%d")
date=$(date "+%d.%m.%Y");
Message "Current month: $date_month"
if [[ "$date_month" == "01" ]]; then
date_month=12
  elif [[ "$date_month" == "02" ]]; then
  date_month=01
    elif [[ "$date_month" == "03" ]]; then
    date_month=02
      elif [[ "$date_month" == "04" ]]; then
      date_month=03
        elif [[ "$date_month" == "05" ]]; then
        date_month=04
          elif [[ "$date_month" == "06" ]]; then
          date_month=05
            elif [[ "$date_month" == "07" ]]; then
            date_month=06
              elif [[ "$date_month" == "08" ]]; then
              date_month=07
                elif [[ "$date_month" == "09" ]]; then
                date_month=08
                  elif [[ "$date_month" == "10" ]]; then
                  date_month=09
                    elif [[ "$date_month" == "11" ]]; then
                    date_month=10
                      elif [[ "$date_month" == "12" ]]; then
                      date_month=11
else
date_month=$date_month
fi
    if [[ "$date_month" == "00" ]]; then
      date_month=12
    fi
  Message "Month to be deleted: $date_month"
    Message "Backups from $date_day.$date_month.$date_year will be deleted"
  if [ -e $directory_backup/$date_day.$date_month.$date_year ]; then
    rm -r $directory_backup/$date_day.$date_month.$date_year
  fi
 ###################### WebAPI
  allow_WebAPI="$(cat $config_name|head -n15|tail -n1|awk '{print $2}')"
  WebAPI_verz="$(cat $config_name|head -n16|tail -n1|awk '{print $3}')"
  sleeptime="$(cat $config_name|head -n17|tail -n1|awk '{print $3}')"
  if [[ "$allow_WebAPI" == "true" ]]; then
    Message "WebAPI activated!"
      ln $directory_backup/$sys_date/*.* $WebAPI_verz
        Message "Files have been linked"
          Message "Link will be removed in $sleeptime seconds"
          sleep $sleeptime
      rm -r $WebAPI_verz/*.*
    Message "Link has been removed"
  else
    Message "WebAPI is disabled."
  fi
 ###################### Giga
  giga="$(cat $config_name|head -n8|tail -n1|awk '{print $4}')"
    if [[ "$giga" == "true" ]]; then
      if [ -e $directory_backup/giga ]; then
        sleep 0
      else
        mkdir $directory_backup/giga
      fi
    Message "Giga Backup will be created"
      zip -r $directory_backup/giga/$file_name.zip $directory_backup/$sys_date >>Giga-$file_name.txt
        cp -r Giga-$file_name.txt  $directory_logs/$sys_date/Giga-$file_name.txt
          rm -r Giga-$file_name.txt
    else
      redMessage "Giga Backup has not been created"
      Message "Giga Backup has not been created"
    fi



























