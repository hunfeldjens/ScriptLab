# Änderungsprotokoll – Rechte-Manager

Neueste Änderungen stehen zuerst.

## 2026-11-05 – Umstellung auf Shell/YAML/Cron

### Ersetzt

- Dauerhaften Python-/pyinotify-Watcher und den fest codierten Bash-Normalisierer entfernt.
- systemd-Einheit `flunar-service-permissions-watch.service` deaktiviert und aus den aktiven Systempfaden verschoben.
- Ereignisgesteuerte Vollnormalisierung durch einen idempotenten Minutenlauf ersetzt.

### Hinzugefügt

- Shell-Einstiegspunkt unter `/srv/example/permissions-manager/permissions-manager.sh`.
- YAML-Konfiguration mit Allowlist und frei ergänzbaren beziehungsweise entfernbaren Zielverzeichnissen.
- Sicherer PyYAML-Leser mit Ablehnung unbekannter und doppelter Schlüssel.
- Modi `--check`, `--list`, `--run` und `--full`.
- `flock`-Sperre gegen parallele Läufe.
- Tägliche Vollprüfung aller ACLs und inkrementelle Minutenkorrektur.
- Tageslogs mit 30 Tagen Aufbewahrung.
- Eintrag in der zentral verwalteten Root-Crontab über `sudo crontab -e`.
- Schutz vor Symlink-Verfolgung und Dateisystemwechseln.

### Verifiziert

- Vollständiger und inkrementeller Lauf in einer isolierten Teststruktur.
- Normale Dateien `0660`, ausführbare Dateien `0770`, Verzeichnisse `2770`.
- Besitzer, Gruppe, Zugriffs-ACLs und Default-ACLs.
- Ein neu hochgeladenes Top-Level-`*.sh` erhielt auch über die erweiterte ACL
  wirksames Gruppen-Ausführungsrecht; der Zugriff wurde mit einem echten
  Gruppenmitglied geprüft.
- Externes Symlink-Ziel blieb unverändert.
- Minütliche Ausführung in der zentralen Root-Crontab erfolgreich geprüft.
- Keine verbleibenden Besitzabweichungen in den beiden produktiven Zielbäumen.

### Sicherung

Die ersetzte Version und die vorherige Root-Crontab wurden unter
`/var/backups/example-permissions/YYYYMMDDTHHMMSS/` rückholbar abgelegt.

## 2026-10-01 – Prüfung nach WARP-/SFTP-Umstellung

- Rechtekorrektur blieb unabhängig vom SSH-/SFTP-Netzwerkzugang aktiv.
- Zielbereiche waren auf `/srv/example/services/simplecloud` und `/srv/example/services/bauserver` begrenzt.
- Der Produktionsbereich `/srv/example` lag außerhalb der damaligen Watcher-Ziele.

## 2026-09-05 – Erstaufbau

- Python-/pyinotify-Watcher als systemd-Dienst eingerichtet.
- Besitzer-, Gruppen-, Modus-, setgid- und ACL-Korrektur automatisiert.
- Zielpfade im Normalisierer fest codiert.
