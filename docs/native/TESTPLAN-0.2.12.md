# 0.2.12 (Build 32) – gemeinsamer Entwickler-Installer

Grundlage: 0.2.11. Keine Änderung der Matchlogik, UI, Bundle-IDs, Companion-Einbettung, WatchConnectivity oder Demo-Revision. Neu: gemeinsam nutzbare Xcode-Schemes und `Beide-Apps-aktualisieren.command` mit `Tools/install_pair.py`.

## Auf dem Mac
1. ZIP in neuen Ordner entpacken; Projekt öffnen. Falls erforderlich bei beiden Targets dasselbe Personal Team auswählen, Xcode-Account und Geräte in Device Hub prüfen.
2. iPhone und Watch verbinden, entsperren; keinen laufenden Match-Test unterbrechen. Xcode-Debugger gegebenenfalls stoppen.
3. Im Finder `Beide-Apps-aktualisieren.command` öffnen (bei macOS-Warnung nach Prüfung via Kontextmenü > Öffnen). Beide Zielgeräte kontrollieren und bestätigen.
4. Das Script baut das iPhone-Scheme mit Watch-Abhängigkeit, prüft die Bundle-IDs, Versions-/Buildnummern, Companion-Key und Signaturen und installiert die iPhone-App und exakt deren eingebettetes Watch-Bundle über Apples `devicectl`. Es liest danach beide installierten Versionsstände aus. Erfolg erst bei 0.2.12 / 32 auf beiden. Bei Fehler Protokoll im Terminal sichern; keine App löschen.
5. Beide Apps öffnen, Match am iPhone anlegen, Punkt auf Watch, Undo am iPhone, vorhandenes Archiv prüfen. Keine separate Scheme-Installation im Normalfall erforderlich.

## Grenzen
- Ein gewöhnliches Xcode Cmd+R auf dem iPhone löst den neuen Installer nicht aus. Der gemeinsame Installationsbefehl ist für die Entwicklungsphase gedacht, keine App-Store-Update-Funktion.
- Beide Geräte müssen in Xcode verfügbar sein; Signierung, Provisioning, macOS/Xcode, Apple-DeviceCtl und Netzwerk sind Voraussetzung. Falls DeviceCtl auf einem Gerät fehlschlägt oder seine JSON-Felder abweichen, wird kein Gesamterfolg behauptet. Teilinstallation ist möglich, dann erneut ausführen, nicht deinstallieren.
- Kein Xcode oder reales Gerät in der Prüf-Umgebung; echte Builds, Signaturen, Installations- und Versionsabfragen bleiben am Mac zu testen.

## Lokale Tests
- InstallPairTests.py: 5 Mock-Tests, Gerätewahl, Versionsabfrage, gemeinsamer Buildpfad und Installationsreihenfolge, falscher Bundle-Stand vor Installation, alte Watch-Version als Fehler.
- Bash-/Python-Syntax, Swift-Parser, plutil, 16 MatchCore-Smokechecks und JavaScript-Präsentations-Mocktests erfolgreich.
