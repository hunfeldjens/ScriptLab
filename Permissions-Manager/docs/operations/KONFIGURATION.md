# Rechte-Manager – Konfiguration

## Speicherort

```text
/srv/example/permissions-manager/config/config.yml
```

Die Datei gehört `root:root`, hat Modus `0600` und enthält keine Passwörter. Änderungen werden mit `sudoedit` vorgenommen:

```bash
sudoedit /srv/example/permissions-manager/config/config.yml
```

## Vollständige Struktur

```yaml
version: 1

settings:
  log_retention_days: 30
  full_reapply_interval_hours: 24

allowed_roots:
  - /srv/example/services

targets:
  - name: simplecloud
    path: /srv/example/services/simplecloud
    owner: <DIENSTKONTO>
    group: <SERVICE-GRUPPE>
    enabled: true
    top_level_shell_scripts_executable: true

  - name: bauserver
    path: /srv/example/services/bauserver
    owner: <DIENSTKONTO>
    group: <SERVICE-GRUPPE>
    enabled: true
    top_level_shell_scripts_executable: true
```

## Felder

### `version`

Muss exakt `1` sein. Eine andere Version wird abgelehnt, damit eine neue Konfigurationsstruktur nicht versehentlich mit alter Programmlogik verarbeitet wird.

### `settings.log_retention_days`

Aufbewahrung der Tageslogs in Tagen. Erlaubt sind `1` bis `365`.

### `settings.full_reapply_interval_hours`

Spätestens nach diesem Zeitraum werden sämtliche ACLs in allen aktiven Zielen neu angewendet. Erlaubt sind `1` bis `720` Stunden. Zwischen diesen Vollprüfungen korrigiert der reguläre Lauf eindeutige Besitz- und Modusabweichungen.

### `allowed_roots`

Allowlist der Verzeichnisbäume, unter denen Ziele liegen dürfen. Jeder Eintrag muss absolut, vorhanden, ein echtes Verzeichnis und darf kein Symlink sein. `/` ist verboten. Die Liste ist eine Sicherheitsgrenze und sollte so eng wie möglich bleiben.

### `targets[].name`

Eindeutiger technischer Name. Erlaubt sind Buchstaben, Ziffern, Punkt, Unterstrich und Bindestrich; maximal 64 Zeichen.

### `targets[].path`

Absoluter, vorhandener Zielpfad innerhalb eines `allowed_roots`-Eintrags. Das Ziel darf kein Symlink sein. Doppelte Pfade werden abgelehnt.

### `targets[].owner` und `targets[].group`

Vorhandener Linux-Benutzer und vorhandene Linux-Gruppe, auf die das Ziel normalisiert wird.

### `targets[].enabled`

Mit `true` wird das Ziel verarbeitet. Mit `false` bleibt der Eintrag dokumentiert, wird aber nicht verändert. Mindestens ein Ziel muss aktiviert sein.

### `targets[].top_level_shell_scripts_executable`

Bei `true` erhalten `*.sh` direkt im Hauptverzeichnis des Ziels Ausführungsrechte für Besitzer und Gruppe. Unterverzeichnisse werden von dieser Sonderregel nicht erfasst. Bereits anderweitig ausführbare Dateien bleiben ausführbar und werden für Besitzer und Gruppe auf `0770` normalisiert.

## Ziel hinzufügen

1. Verzeichnis und Elternpfade prüfen.
2. Benutzer und Gruppe prüfen.
3. Sicherstellen, dass der Pfad innerhalb eines bewusst freigegebenen `allowed_roots` liegt.
4. YAML-Eintrag ergänzen.
5. Konfiguration prüfen und Ziele auflisten.
6. Einen vollständigen Lauf ausführen.
7. Uploadtest durchführen.

```bash
getent passwd <ZIELBESITZER>
getent group <ZIELGRUPPE>
sudo test -d /srv/example/services/<NEUES-ZIEL>

sudo /srv/example/permissions-manager/permissions-manager.sh --check
sudo /srv/example/permissions-manager/permissions-manager.sh --list
sudo /srv/example/permissions-manager/permissions-manager.sh --full
```

## Ziel entfernen

Soll ein Verzeichnis nicht mehr verwaltet werden, wird der Eintrag zunächst auf `enabled: false` gesetzt. Nach `--check` und `--list` wird mindestens ein regulärer Cronlauf beobachtet. Erst danach kann der Eintrag vollständig entfernt werden.

Das Entfernen eines YAML-Eintrags setzt bestehende Rechte nicht zurück. Falls andere Endrechte benötigt werden, werden sie separat und bewusst gesetzt.

## Zustandsdateien

```text
/srv/example/permissions-manager/state/config.sha256
/srv/example/permissions-manager/state/last-full-reapply
```

- `config.sha256` speichert den Hash der zuletzt erfolgreich verarbeiteten Konfiguration.
- `last-full-reapply` speichert den Zeitpunkt der letzten erfolgreichen Vollprüfung.

Ändert sich die Konfiguration, erzwingt der nächste `--run` automatisch eine Vollprüfung. Fehlt eine Zustandsdatei, wird sie nach einem erfolgreichen Lauf neu erzeugt. Die Dateien dürfen nicht manuell mit erfundenen Werten befüllt werden.

## Alternative Konfiguration prüfen

```bash
sudo /srv/example/permissions-manager/permissions-manager.sh \
  --check --config /absoluter/pfad/test-config.yml

sudo /srv/example/permissions-manager/permissions-manager.sh \
  --list --config /absoluter/pfad/test-config.yml
```

Ein alternativer `--run` oder `--full` verändert echte Dateirechte und darf nur mit einer isolierten Teststruktur verwendet werden.

## Validierungsregeln

Der YAML-Leser verwendet `SafeLoader` mit zusätzlicher Prüfung auf doppelte Schlüssel. Abgelehnt werden unter anderem:

- unbekannte Schlüssel;
- doppelte Zielnamen oder Zielpfade;
- Steuerzeichen in Textfeldern;
- relative, fehlende oder symbolisch verlinkte Pfade;
- Ziele außerhalb der Allowlist;
- nicht vorhandene Benutzer oder Gruppen;
- falsche Datentypen wie Text statt Boolean;
- Konfigurationen über 1 MiB;
- eine Konfiguration ohne aktives Ziel.

Diese Fehler führen zu Exitcode `2`; es werden dabei keine Rechte verändert.
