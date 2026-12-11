# Flunar-Piano – macOS-NBS-Wiedergabe

Das Skript liest lokale Open-NBS-Dateien und stellt dafür unter macOS den virtuellen CoreMIDI-Ausgang `Flunar Piano MIDI` bereit. Es verändert das Minecraft-Plugin nicht und lädt keine Musikdateien auf den Server.

## Einmalige Installation

```bash
cd "/Users/example/Projects/piano-data"
./music_stable_macos.sh --install
```

Danach Brave vollständig neu öffnen, im Web-Piano auf **MIDI verbinden** klicken und `Flunar Piano MIDI` beziehungsweise alle Geräte auswählen.

Die lokale Umgebung verwendet reproduzierbar `pynbs 1.1.0` und `python-rtmidi 1.5.8`; die Pakete werden ausschließlich in `.venv` dieses Ordners installiert.

## Einzelnes Lied

Eine Datei kann direkt übergeben werden:

```bash
./music_stable_macos.sh "/vollständiger/Pfad/Lied.nbs"
```

Liegt sie im Unterordner `songs`, genügt ihr Dateiname:

```bash
./music_stable_macos.sh "Lied.nbs"
```

## Zufällige Dauerwiedergabe

```bash
./music_stable_macos.sh -random
```

Nach jedem Lied wartet das Skript zufällig zwei bis drei Sekunden und ersetzt anschließend seinen eigenen Prozess vollständig. Dadurch wächst weder der Aufrufstapel noch bleibt Wiedergabezustand aus dem vorherigen Lied erhalten. Das zuletzt gespielte Lied wird nach Möglichkeit nicht sofort wiederholt. Beenden mit `Ctrl+C`.

## Wichtige Optionen

```text
--list                       Dateien im songs-Ordner anzeigen
--max-notes-per-second 78    Reserve unter dem Serverlimit von 80
--note-duration-ms 30        Dauer eines Tastendrucks
--connect-wait 1.5           Wartezeit für Brave, maximal 2 Sekunden
--port-name "Name"           Name des virtuellen MIDI-Ports
--songs-dir "/Pfad"          abweichender Musikordner
```

Die Zeitplanung begrenzt die rollende Notenrate ohne Noten zu löschen. Ist ein Lied schneller als das gesetzte Limit, werden die betroffenen Ereignisse gleichmäßig nach hinten verschoben. Doppelte identische Noten desselben Instruments im gleichen Akkord werden auf die höchste Lautstärke zusammengefasst.
