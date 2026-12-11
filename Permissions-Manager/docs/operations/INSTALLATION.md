# Rechte-Manager – Installation

## Voraussetzungen

Benötigt werden Bash, GNU `find`, `flock`, POSIX-ACL-Werkzeuge, Python 3 und PyYAML. Auf Debian 13 werden die zusätzlich relevanten Pakete so bereitgestellt:

```bash
sudo apt update
sudo apt install acl python3-yaml
```

Vor der Installation werden das Dienstkonto, die Servicegruppe und alle vorgesehenen Zielpfade geprüft:

```bash
getent passwd <DIENSTKONTO>
getent group <SERVICE-GRUPPE>
test -d /srv/example/services/simplecloud
test -d /srv/example/services/bauserver
python3 -c 'import yaml; print(yaml.__version__)'
```

## Programmdateien installieren

Die ausführbaren Bestandteile werden zunächst in ein temporäres Verzeichnis übertragen. Anschließend werden ausschließlich Programm, YAML-Konfiguration, Bibliothek und Cronvorlage unter `/srv/example/permissions-manager` installiert. Lokale Markdown-Dokumente werden nicht auf den Server kopiert:

```bash
sudo install -d -o root -g root -m 0700 \
  /srv/example/permissions-manager \
  /srv/example/permissions-manager/config \
  /srv/example/permissions-manager/cron \
  /srv/example/permissions-manager/lib

sudo install -o root -g root -m 0700 \
  <QUELLVERZEICHNIS>/permissions-manager.sh \
  /srv/example/permissions-manager/permissions-manager.sh

sudo install -o root -g root -m 0700 \
  <QUELLVERZEICHNIS>/lib/config_reader.py \
  /srv/example/permissions-manager/lib/config_reader.py

sudo install -o root -g root -m 0600 \
  <QUELLVERZEICHNIS>/config/config.yml \
  /srv/example/permissions-manager/config/config.yml

sudo install -o root -g root -m 0600 \
  <QUELLVERZEICHNIS>/cron/flunar-permissions-manager \
  /srv/example/permissions-manager/cron/flunar-permissions-manager
```

## Konfiguration einsetzen

Die produktive Konfiguration liegt unter:

```text
/srv/example/permissions-manager/config/config.yml
```

Sie enthält eine enge Allowlist und die beiden aktuellen Ziele. Vor jeder Aktivierung werden Syntax, Abhängigkeiten, Benutzer, Gruppen und Pfade geprüft:

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh --check
sudo /srv/example/permissions-manager/permissions-manager.sh --list
```

## Erste vollständige Normalisierung

Vor dem automatischen Betrieb wird einmal die gesamte Zielstruktur normalisiert:

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh --full
```

Der Befehl muss mit Exitcode `0` enden. Die Tageslogdatei muss für jedes aktivierte Ziel eine Erfolgsmeldung enthalten.

## Cronjob in der zentralen Root-Crontab eintragen

```bash
sudo crontab -e
```

Folgende beiden Zeilen werden genau einmal am Ende eingetragen:

```cron
# Rechte-Manager: gemeinsame Dienstverzeichnisse jede Minute korrigieren
*/1 * * * * /srv/example/permissions-manager/permissions-manager.sh --run >/dev/null 2>&1
```

Danach prüfen:

```bash
sudo crontab -l
sudo crontab -l | grep -F \
  '/srv/example/permissions-manager/permissions-manager.sh --run'

sudo systemctl enable --now cron.service
sudo systemctl status cron.service --no-pager
```

Die Root-Crontab enthält kein Benutzerfeld. Deshalb steht zwischen dem Zeitplan
und dem Programmpfad kein zusätzliches `root`. Ein Reload von `cron.service` ist
nicht erforderlich.

## Migration vom früheren Watcher

Vor der Ablösung werden die alten Dateien und die Root-Crontab in einem nur für `root` lesbaren Sicherungsverzeichnis abgelegt. Erst nach erfolgreichem `--full`-Lauf wird die alte Einheit deaktiviert:

```bash
sudo systemctl disable --now \
  flunar-service-permissions-watch.service

sudo systemctl daemon-reload
```

Die früheren Dateien unter `/usr/local/sbin` und `/etc/systemd/system` dürfen erst entfernt beziehungsweise in die Sicherung verschoben werden, wenn der neue Manager erfolgreich geprüft wurde. Der alte systemd-Watcher und der neue Cronjob dürfen nicht dauerhaft gleichzeitig betrieben werden.

## Installationsabnahme

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh --check
sudo /srv/example/permissions-manager/permissions-manager.sh --list
sudo /srv/example/permissions-manager/permissions-manager.sh --run

sudo stat -c '%U:%G %a %n' \
  /srv/example/permissions-manager \
  /srv/example/permissions-manager/permissions-manager.sh \
  /srv/example/permissions-manager/config/config.yml

sudo crontab -l

sudo getfacl -cp /srv/example/services/simplecloud
sudo getfacl -cp /srv/example/services/bauserver
```

Zusätzlich wird nach einem echten Minutentermin geprüft, ob ein neuer Eintrag mit aktuellem Zeitstempel im Tageslog vorhanden ist.
