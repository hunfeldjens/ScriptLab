# Rechte-Manager – Übersicht

## Aufgabe

Der Rechte-Manager korrigiert Besitz, Gruppe, Dateimodi, setgid und POSIX-ACLs in ausdrücklich freigegebenen Dienstverzeichnissen. Er verhindert damit, dass Uploads durch persönliche Administrationskonten anschließend nicht durch das technische Dienstkonto oder andere Mitglieder der gemeinsamen Servicegruppe gelesen und bearbeitet werden können.

Der frühere dauerhafte Python-/inotify-Watcher wurde am 5. November 2026 ersetzt. Der aktuelle Aufbau besteht aus einem kontrollierten Shell-Lauf, einer YAML-Konfiguration und einem Cronjob im Abstand von einer Minute.

## Aktueller Aufbau

```text
/srv/example/permissions-manager/
├── permissions-manager.sh
├── config/config.yml
├── cron/flunar-permissions-manager
├── lib/config_reader.py
├── logs/
└── state/
```

Markdown-Dokumente werden entsprechend der Servervorgabe nicht unter `/srv`
abgelegt. Sie verbleiben ausschließlich in der lokalen Systemdokumentation.

Die Programmdateien und die Konfiguration gehören `root:root`. Das Projektverzeichnis hat Modus `0700`, die ausführbaren Dateien `0700` und die Konfiguration `0600`. Nur `root` darf Korrekturläufe ausführen oder die verwalteten Pfade verändern.

## Aktuelle Ziele

```text
/srv/example/services/simplecloud
/srv/example/services/bauserver
```

Beide Ziele werden auf das technische Dienstkonto und die gemeinsame Servicegruppe normalisiert. Weitere Ziele werden ausschließlich in `config/config.yml` ergänzt.

## Zeitplan

```cron
*/1 * * * * /srv/example/permissions-manager/permissions-manager.sh --run >/dev/null 2>&1
```

Der Eintrag liegt in der zentral verwalteten Root-Crontab und wird mit
`sudo crontab -e` bearbeitet. In einer Benutzer-Crontab gibt es kein
zusätzliches Benutzerfeld.

Jeder Lauf verwendet `flock`. Überschneidet sich ein Lauf mit dem nächsten Termin, beendet sich der zweite Prozess mit Exitcode `75`, statt parallel dieselben Verzeichnisse zu verändern.

## Rechteergebnis

- Verzeichnisse: `2770`, Zielbesitzer und Zielgruppe, setgid, keine Rechte für `other`.
- Normale Dateien: `0660`, Zielbesitzer und Zielgruppe, keine Rechte für `other`.
- Bereits ausführbare Dateien: `0770` für Besitzer und Gruppe.
- Optionale `*.sh` direkt im Zielhauptverzeichnis: `0770`.
- Zugriffs-ACLs: Besitzer und Gruppe erhalten `rwX`, `other` erhält keine Rechte.
- Default-ACLs auf Verzeichnissen vererben diese Rechte an neue Inhalte.
- setuid-/setgid-Bits auf regulären Dateien werden entfernt.

## Sicherheitsgrenzen

- Nur absolute, existierende Verzeichnisse innerhalb von `allowed_roots` sind zulässig.
- Das Wurzelverzeichnis `/` ist als erlaubter Root oder Ziel ausgeschlossen.
- Zielverzeichnisse dürfen keine symbolischen Links sein.
- `find -P` folgt keinen Symlinks; `-xdev` überschreitet keine Dateisystemgrenze.
- Symlinks selbst erhalten den Zielbesitzer mit `chown -h`; ihre Ziele werden nicht verändert.
- Spezialdateien wie Sockets, FIFOs und Geräte werden nur protokolliert.
- Unbekannte oder doppelte YAML-Schlüssel führen zu einem Fehler.
- Konfigurationen über 1 MiB werden abgelehnt.
- Passwörter oder andere Secrets gehören nicht in die Konfiguration.

## Schnellprüfung

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh --check
sudo /srv/example/permissions-manager/permissions-manager.sh --list
sudo tail -n 100 /srv/example/permissions-manager/logs/$(date +%F).log
sudo systemctl status cron.service --no-pager
sudo crontab -l
```

Der Manager ist kein systemd-Dienst. Ein Statusaufruf für den früheren `flunar-service-permissions-watch.service` ist deshalb nicht mehr Teil des Betriebs.
