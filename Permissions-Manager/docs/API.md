# Rechte-Manager – API

## Öffentliche Schnittstellen

Der Rechte-Manager stellt keine Netzwerk-, HTTP-, Java- oder Plugin-API bereit.

Die stabilen betrieblichen Schnittstellen sind:

- das Kommandozeilenprogramm `permissions-manager.sh`;
- die YAML-Konfiguration `config/config.yml`;
- Exitcodes und Logdateien.

## Exitcodes

| Exitcode | Bedeutung |
| ---: | --- |
| `0` | Prüfung oder Korrekturlauf erfolgreich |
| `1` | Laufzeit-, Abhängigkeits- oder Dateisystemfehler |
| `2` | ungültige YAML-Konfiguration |
| `75` | ein anderer Lauf hält bereits die Sperre |

## Konfigurationsvertrag

`version` muss `1` sein. Unbekannte und doppelte YAML-Schlüssel führen zu einem Fehler. Jeder Zielpfad muss absolut, vorhanden, ein echtes Verzeichnis und innerhalb eines Eintrags aus `allowed_roots` sein.

Je Ziel werden Name, Pfad, Besitzer, Gruppe, Aktivierungsstatus und die optionale Ausführbarkeit von Shellskripten direkt im Zielhauptverzeichnis definiert.

## Logvertrag

Jede Meldung enthält ISO-Zeitstempel, Level und Nachricht. Logs enthalten Zielnamen und Pfade, aber keine Dateiinhalte oder Zugangsdaten. Alte Tageslogs werden entsprechend `log_retention_days` entfernt.

