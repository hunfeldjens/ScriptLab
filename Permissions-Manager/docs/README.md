# Rechte-Manager

## Zweck

Der Rechte-Manager normalisiert Besitz, Gruppe, Modi, setgid und ACLs in ausdrücklich konfigurierten Dienstverzeichnissen. Er ersetzt den früheren dauerhaften Python-/inotify-Watcher durch einen reproduzierbaren Shell-Lauf über Cron.

## Aufbau

```text
/srv/example/permissions-manager/
├── permissions-manager.sh
├── config/config.yml
├── cron/flunar-permissions-manager
├── lib/config_reader.py
├── logs/
└── state/
```

Die Markdown-Dokumente gehören nur zur lokalen Quelle und werden nicht auf dem
Server installiert.

`permissions-manager.sh` ist der einzige betriebliche Einstiegspunkt. `config_reader.py` liest die YAML-Datei mit dem bereits installierten PyYAML sicher ein und lehnt doppelte oder unbekannte Schlüssel ab.

## Ausführung

Cron startet jede Minute:

```bash
/srv/example/permissions-manager/permissions-manager.sh --run
```

Parallelstarts werden mit `flock` verhindert. Ein gesperrter zweiter Lauf endet mit Exitcode `75`.

## Sicherheit

- Die Konfiguration gehört `root` und ist nicht durch Dienstkonten änderbar.
- Nur absolute, vorhandene Verzeichnisse unter `allowed_roots` sind zulässig.
- Zielverzeichnisse dürfen keine symbolischen Links sein.
- Rekursive Suchen verwenden `find -P -xdev` und folgen weder Symlinks noch fremden Mounts.
- Symlinks werden höchstens mit `chown -h` behandelt; Modi und ACLs ihrer Ziele werden nicht verändert.
- Spezialdateien werden protokolliert, aber nicht chmod-/ACL-verändert.
- Kennwörter oder andere Secrets gehören nicht in `config.yml`.

## Installation

Die geprüften Programm-, Konfigurations-, Bibliotheks- und Cronvorlagendateien werden
einzeln unter `/srv/example/permissions-manager` als `root:root` installiert.
Lokale Markdown-Dokumente werden ausgelassen. Programmdateien und
Zustandsverzeichnisse sind nur für `root` schreibbar. Der Minuteneintrag
wird in der zentralen Root-Crontab über `sudo crontab -e` gepflegt.

Vor Aktivierung:

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh --check
sudo /srv/example/permissions-manager/permissions-manager.sh --list
sudo /srv/example/permissions-manager/permissions-manager.sh --full
```

Danach den Cron-Dienst sowie einen manuellen Lauf prüfen.

