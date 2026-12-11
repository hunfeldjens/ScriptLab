#!/bin/bash
#########################
#Author: Jens Hunfeld
#Version: 1.5
#Le-Cloud Database Backup
#########################
main_verz=`pwd`
config_name=/home/example/cloud/backup-system/config.yml
sys_date=$(date "+%d.%m.%Y"); sys_time=$(date "+%T");


function check_file {
    [ -f "$1" ]
    return $?
}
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
          if [ -e $directory_backup/$sys_date/database ]; then
            sleep 0
          else
            greenMessage "Backup directory created."
              mkdir $directory_backup/$sys_date/database
          fi

BACKUP_DIR="/Pfad/zur/Sicherung/"
USER="example_user"


# Passwort vom Benutzer abfragen (Eingabe wird versteckt)
echo "Bitte gib das Root-Passwort ein:"
read -s PASSWORD

# Liste aller Datenbanken abrufen
databases=$(mysql --user=$USER --password=$PASSWORD -e "SHOW DATABASES;" | grep -Ev "(Database|information_schema|performance_schema)")

# Jede Datenbank einzeln sichern
for db in $databases; do
  echo "Sichere Datenbank: $db"
  mysqldump --user=$USER --password=$PASSWORD --routines --triggers --events $db > $directory_backup/$sys_date/database/${db}_backup.sql
done


#Daten wieder in die Datenbank reinladen:
# mysql --user=root --password < /Pfad/zum/Backup/datenbank_backup.sql

#Spezifische Datenbank:
# mysql --user=root --password Datenbankname < /Pfad/zum/Backup/datenbank_backup.sql

#Hinweis: Stelle sicher, dass die Datenbank, in die du das Backup laden möchtest, bereits existiert. Falls sie nicht existiert, kannst du sie vorher erstellen:
# mysql --user=root --password -e "CREATE DATABASE meine_datenbank;"
