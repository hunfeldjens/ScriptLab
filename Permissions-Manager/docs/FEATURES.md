# Rechte-Manager – Funktionen

## Funktionen

- Zielverzeichnisse über `config/config.yml` hinzufügen, deaktivieren oder entfernen.
- Unterschiedliche Besitzer und Gruppen pro Ziel.
- Strikte Allowlist erlaubter Wurzelverzeichnisse.
- Regelmäßige Ausführung jede Minute über die Root-Crontab.
- Sperre gegen parallele Läufe.
- Inkrementelle Korrektur eindeutig abweichender Besitzer, Gruppen und Modi.
- Planmäßige vollständige ACL-Neuanwendung, standardmäßig alle 24 Stunden.
- Sofortige vollständige Prüfung nach einer Konfigurationsänderung.
- setgid und Default-ACLs für korrekte Vererbung neuer Uploads.
- Keine Verfolgung symbolischer Links oder fremder Dateisysteme.
- Tageslogs mit konfigurierbarer Aufbewahrung, standardmäßig 30 Tage.
- Gesonderte Prüf- und Auflistungsmodi ohne Dateisystemänderung.

## Konfiguration

```yaml
version: 1

settings:
  log_retention_days: 30
  full_reapply_interval_hours: 24

allowed_roots:
  - /srv/example/services

targets:
  - name: beispiel
    path: /srv/example/services/beispiel
    owner: dienstkonto
    group: servicegruppe
    enabled: true
    top_level_shell_scripts_executable: true
```

Nach jeder Änderung zuerst `--check` und `--list`, anschließend einmal `--full` ausführen.

## Bekannte Grenzen

- Korrekturen erfolgen nicht sofort, sondern spätestens beim nächsten Minutenlauf.
- Die vollständige POSIX-TOCTOU-Vermeidung ist mit rein pfadbasierten Shell-Werkzeugen nicht möglich. Deshalb dürfen nur vertrauenswürdige Administrationskonten in den Zielbäumen schreiben, die YAML-Datei ist ausschließlich für `root` änderbar und Symlinks werden nicht verfolgt.
- Mounts innerhalb eines Zielbaums werden wegen `-xdev` nicht betreten und benötigen einen eigenen Ziel-Eintrag, falls sie bewusst verwaltet werden sollen.
- Spezialdateien wie Sockets, FIFOs und Geräte werden nicht chmod-/ACL-verändert.

