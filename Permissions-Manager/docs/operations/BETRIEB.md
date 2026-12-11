# Rechte-Manager – Betrieb

## Betriebsmodell

Der Rechte-Manager läuft nicht dauerhaft. `cron` startet jede Minute einen kurzen, idempotenten Prüflauf. Standardmäßig werden nur eindeutig abweichende Besitzer, Gruppen und Modi korrigiert. Nach einer Konfigurationsänderung, bei fehlendem Zustandswert oder spätestens nach dem in YAML festgelegten Intervall erfolgt automatisch eine vollständige ACL-Neuanwendung.

## Status prüfen

```bash
sudo systemctl status cron.service --no-pager
sudo systemctl is-active cron.service
sudo systemctl is-enabled cron.service
sudo crontab -l
sudo crontab -l | grep -F \
  '/srv/example/permissions-manager/permissions-manager.sh --run'
```

Der alte systemd-Watcher muss nicht mehr existieren:

```bash
sudo systemctl is-active flunar-service-permissions-watch.service
sudo systemctl is-enabled flunar-service-permissions-watch.service
```

Der erwartete Zustand ist `inactive` beziehungsweise `not-found`.

## Konfiguration und Ziele prüfen

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh --check
sudo /srv/example/permissions-manager/permissions-manager.sh --list
```

`--check` verändert keine Dateirechte. `--list` zeigt aktive und deaktivierte Ziele mit Pfad, Besitzer, Gruppe und der Shellskript-Option.

## Manuelle Läufe

Regulären Lauf wie über Cron starten:

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh --run
```

Vollständige Neuprüfung aller Besitz-, Modus- und ACL-Regeln erzwingen:

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh --full
```

`--full` wird nach einer größeren manuellen Migration, nach dem Einfügen eines neuen Zielbaums oder nach der Änderung von Benutzer-/Gruppenzuordnungen verwendet. Für normale Uploads genügt `--run`.

## Logs

Die Logs liegen nicht im Journal, sondern täglich getrennt im Projekt:

```bash
sudo ls -lah /srv/example/permissions-manager/logs
sudo tail -n 100 \
  /srv/example/permissions-manager/logs/$(date +%F).log
sudo tail -f \
  /srv/example/permissions-manager/logs/$(date +%F).log
```

Die Aufbewahrung wird mit `settings.log_retention_days` gesteuert. Das aktuelle Standardintervall beträgt 30 Tage. Logdateien gehören `root:root` und haben Modus `0600`.

## Sperre und Exitcodes

Der Lock liegt unter:

```text
/run/lock/flunar-permissions-manager.lock
```

| Code | Bedeutung |
| ---: | --- |
| `0` | erfolgreich |
| `1` | Abhängigkeits-, Laufzeit- oder Dateisystemfehler |
| `2` | ungültige YAML-Konfiguration |
| `75` | anderer Lauf hält bereits die Sperre |

Ein einzelner Exitcode `75` bei einem ungewöhnlich langen Vollprüfungslauf ist erwartbar und verhindert Parallelzugriffe. Wiederholte Fehler müssen untersucht werden.

## Rechte prüfen

```bash
sudo getfacl -cp /srv/example/services/simplecloud
sudo getfacl -cp /srv/example/services/bauserver

sudo find -P /srv/example/services/simplecloud -xdev \
  \( -type d -o -type f -o -type l \) \
  \( ! -user <DIENSTKONTO> -o ! -group <SERVICE-GRUPPE> \) \
  -print
```

Die gleiche Prüfung wird bei Bedarf für `/srv/example/services/bauserver` wiederholt. Eine leere Ausgabe bedeutet, dass keine Besitzabweichung vorhanden ist.

## Uploadtest

1. Mit einem persönlichen Administrationskonto eine normale Testdatei in einem verwalteten Ziel ablegen.
2. Den nächsten Minutenlauf abwarten oder `--run` ausführen.
3. Besitz, Gruppe, Modus und ACL prüfen.
4. Die Testdatei wieder entfernen.

```bash
sudo stat -c '%U:%G %a %n' <TESTDATEI>
sudo getfacl -cp <TESTDATEI>
```

Erwartet werden Zielbesitzer, Zielgruppe, Modus `0660` für eine normale Datei und keine Rechte für `other`.

## Cron vorübergehend pausieren

Für ein kontrolliertes Wartungsfenster wird ausschließlich die Rechte-Manager-
Zeile mit `sudo crontab -e` auskommentiert. Die beiden Backup-Einträge und alle
anderen Root-Cronjobs bleiben unverändert:

```cron
# */1 * * * * /srv/example/permissions-manager/permissions-manager.sh --run >/dev/null 2>&1
```

Zum Aktivieren wird nur das führende `#` wieder entfernt. Danach einmal
`sudo crontab -l`, `--check` und `--run` ausführen. Das Pausieren ist nur für
kurze, überwachte Wartungsfenster vorgesehen.

## Typische Fehler

- `Python-Modul PyYAML ist nicht installiert`: Paket `python3-yaml` installieren.
- `setfacl` oder `getfacl` fehlt: Paket `acl` installieren.
- Zielpfad existiert nicht: Ziel anlegen oder den YAML-Eintrag deaktivieren beziehungsweise entfernen.
- Ziel liegt außerhalb von `allowed_roots`: Allowlist bewusst erweitern; niemals `/` freigeben.
- Benutzer oder Gruppe existiert nicht: Linux-Konto beziehungsweise Gruppe zuerst korrekt anlegen.
- Exitcode `75`: Ein anderer Lauf ist aktiv; Log und Prozesslaufzeit prüfen, nicht parallel starten.
- Neue Datei wird immer wieder mit restriktivem Modus erzeugt: Einige Anwendungen setzen den Modus bewusst selbst. Der nächste Lauf korrigiert ihn; bei einer notwendigen anwendungsspezifischen Ausnahme muss das Regelmodell bewusst erweitert und dokumentiert werden.

## Aktualisierung des Managers

Vor einem Update werden Projektverzeichnis, Root-Crontab und aktuelle Konfiguration gesichert. Danach werden die neuen Dateien zunächst in einem temporären Pfad mit `bash -n`, Python-Kompilierung und einer Testkonfiguration geprüft. Erst dann werden Programm- und Bibliotheksdateien ersetzt.

Die produktive `config/config.yml`, `logs/` und `state/` werden dabei nicht blind überschrieben. Abschließend folgen:

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh --check
sudo /srv/example/permissions-manager/permissions-manager.sh --list
sudo /srv/example/permissions-manager/permissions-manager.sh --full
```
