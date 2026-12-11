#!/bin/bash
##########################
# Author: Jens Hunfeld   #
# Nick: Lehrling         #
##########################
function check_file {
    [ -f "$1" ]
    return $?
}
######################### Settings #######################
main_verz=`pwd`
finish_backup_verz=/srv/example/backups
backup_verz=/home
backup_name=Backup
######################### Not change! #######################
sys_time=$(date "+%T"); sys_date=$(date "+%d.%m.%Y");
function Message() {
  echo -e "\\033[32;1m${*}\\033[0m"
}
######################### Check folder #######################
####### Check folder 1
  if [ -e $finish_backup_verz ]; then
    Message "backups folder $finish_backup_verz already exists"
  else
    mkdir $finish_backup_verz
    Message "Folder $finish_backup_verz was created"
    sleep 0.1
  fi
####### Check folder 2
      if [ -e $finish_backup_verz/$sys_date ]; then
        Message "backups folder $sys_date already exists"
      else
        mkdir $finish_backup_verz/$sys_date
        Message "Folder $finish_backup_verz/$sys_date was created"
        sleep 0.1
      fi

######################### Reader #######################
  cd $backup_verz
    ls >>swerdt9856jihuzghf.tmp
      echo "done" >>swerdt9856jihuzghf.tmp
counter=1
  while [[ true ]]; do
    backup_archiv_tmp="$(cat swerdt9856jihuzghf.tmp|head -n$counter|tail -n1|awk '{print $1}')"

        if [[ "$backup_archiv_tmp" == "backups" ]]; then
          sleep 0.01
        elif [[ "$backup_archiv_tmp" == "backup.sh" ]]; then
          sleep 0.01
        elif [[ "$backup_archiv_tmp" == "swerdt9856jihuzghf.tmp" ]]; then
          sleep 0.01
        elif [[ "$backup_archiv_tmp" == "done" ]]; then
          Message "Backup(s) wurden erfolreich erstellt."
            rm swerdt9856jihuzghf.tmp
            break
        else
          zip -r $finish_backup_verz/$sys_date/$sys_time-$backup_name-$backup_archiv_tmp.zip $backup_archiv_tmp 
        fi
counter=$((counter+1))
  done
date_year=$(date "+%Y")
date_month=$(date "+%m")
date_day=$(date "+%d")
date=$(date "+%d.%m.%Y")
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
  date_month=12; fi
Message "The month to be deleted: $date_month"
  Message "Backup from $date_day.$date_month.$date_year was deleted"
    rm -r $finish_backup_verz/$date_day.$date_month.$date_year




