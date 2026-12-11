# Rechte-Manager – Befehle und Berechtigungen

## Befehle

Konfiguration und Abhängigkeiten prüfen:

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh --check
```

Ziele auflisten:

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh --list
```

Regulären Lauf wie Cron starten:

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh --run
```

Vollständige Normalisierung erzwingen:

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh --full
```

Abweichende Konfiguration prüfen:

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh \
  --check --config /absoluter/pfad/config.yml
```

## Erforderliche Linux-Rechte

`--check` und `--list` verändern nichts. `--run` und `--full` müssen als `root` laufen, weil Besitz und ACLs dienstübergreifend korrigiert werden.

Programm, Bibliothek und Konfiguration gehören `root:root`. Der Cronjob liegt in
der ausschließlich von `root` verwalteten Root-Crontab. Zielbesitzer und
Zielgruppe müssen vor dem Lauf als Linux-Konto beziehungsweise Linux-Gruppe
existieren.

## Ergebnisrechte

- Verzeichnisse: Besitzer und Gruppe aus YAML, Besitzer/Gruppe `rwx`, setgid, keine Rechte für `other`.
- Reguläre Dateien: Besitzer und Gruppe aus YAML, Besitzer/Gruppe mindestens `rw`, keine Rechte für `other`, keine setuid-/setgid-Bits.
- Normale Dateien werden auf `0660` normalisiert. Ist mindestens ein Ausführungsbit vorhanden, wird die Datei für Besitzer und Gruppe ausführbar auf `0770` normalisiert.
- `*.sh` direkt im Zielhauptverzeichnis erhält bei aktivierter Option Besitzer-/Gruppen-Ausführungsrecht.
- Zugriffs- und Default-ACLs gewähren dem Zielbesitzer und der Zielgruppe `rwX`; `other` erhält keine Rechte.

## Cron

```text
*/1 * * * * /srv/example/permissions-manager/permissions-manager.sh --run >/dev/null 2>&1
```

Der Eintrag wird mit `sudo crontab -e` gepflegt. Das Programm schreibt selbst
Tageslogs. Eine parallele Ausführung wird verhindert.

