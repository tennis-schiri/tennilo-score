# TENNILO Score 0.3.0 (Build 39) – Beta Candidate

Basis: 0.2.18. Original-Webreferenz: GitHub commit bcb105f39633a6dd21c58349af12dd2affd41e98, blob a4f41aeae59ca22dd52482e5f4064bc02d8f762f. Keine Website-Änderung. Die tatsächliche iPhone-Oberfläche bleibt WKWebView mit der geprüften Original-Zähllogik; Watch SwiftUI. Keine separate aktive Watch-Zähllogik.

## Neu
- Watch: Neues Match per Schritt-für-Schritt-Assistent, Einzel/Doppel/Mixed, Namen, Geschlecht, Satzformat, Spiele, TB-Ziel, No-Ad, Entscheidungssatz, TB-Seitenwechsel, erstes Aufschlagteam, Zusammenfassung. Mixed-Partner automatisch zugeordnet. Neues Match nur bei ungespieltem/beendetem Match; alte Ergebnisse bleiben im Archiv. iPhone muss erreichbar sein und einen Matchkontext übertragen haben.
- Installer lädt die festgelegte, per Git-Blob-Prüfsumme verifizierte Webreferenz vor dem Build in die iPhone-App. Danach kein Internetdownload für den ersten Start der App nötig; beim Installieren auf dem Mac ist Internet erforderlich. Direktes Öffnen der xcodeproj ohne vorbereitete Ressource nutzt weiter den Laufzeit-Fallback. `Start-TENNILO-Score.command` bereitet die Ressource vor.
- Native Startfreigabe erst nach IndexedDB-Initialisierung und Notfallsicherung; Wiederherstellung nur für leeres Archiv bzw. neueren Stand desselben aktiven Matches. Gleichbleibende WebKit-Datei-URL und Bundle-IDs. Keine Deinstallation.
- Watch überträgt ausstehende Aktionen der Reihe nach (ACK/Reject vor nächster Aktion), prüft ausstehende Hintergrundtransfers, zeigt offene Anzahl; doppelter Eingang während der Verarbeitung wird unterdrückt. Bei unklarer JS-Antwort kein automatisches Wiederholen eines möglicherweise bereits gezählten Punkts, stattdessen Prüfhinweis. Keine Garantie exakt einmal bei Prozessabbruch; weiterhin keine autonome Offline-Zählung auf der Uhr.
- Watch-Icon: bestehendes korrektes dunkles Motiv unverändert; zusätzlich Ausgabe und Speicherung der Icon-Metadaten aus dem tatsächlich gebauten Companion-Bundle. Ursache für helle Darstellung noch nicht bestätigt.

## Automatische Prüfungen in Linux
- Swift-Syntaxprüfung der geänderten Dateien (kein watchOS-/iOS-SDK).
- 7 Gruppen Beta-Brücken-Mocktests (Matchanlage, Regeln, Mixed, Schutz laufender Matches, Startbereitschaft).
- 19 Live-Settings-/Archiv-Brücken-Mocktests; bisherige Native-Presentation-Mocktests.
- 7 Python-Installer-Tests inklusive Download-/Hash-Mock, Versionsprüfung und Teilinstallationen.
- 16 Smoke-Prüfungen des Swift-Zählkerns (nicht der tatsächlich aktiven JS-Zähllogik).
- Shell-Syntaxprüfung. Echte Xcode-Kompilierung, Signierung, WKWebView, WCSession und Displayprüfung nicht möglich.

## Geräte-Abnahme vor Beta 27.12.2026
1. Mac online, beide Geräte verbinden, Installer starten. Versionsabfrage 0.3.0/39 auf beiden Geräten. Sicherstellen, dass bisheriges Match und Archiv noch vorhanden sind.
2. Auf Watch neues Einzel-, Doppel-, Mixed-Match über Assistent anlegen, dabei Zurück/Abbrechen testen. Doppel-/Mixed-Aufschlag- und Rückschlagpositionen auf beiden Geräten prüfen. In laufendem Match mit Punkten muss neue Matchanlage abgelehnt werden.
3. Je Format mehrere Spiele, Einstand/Vorteil/No-Ad, TB 7/10, MTB, Seitenwechsel, Undo, Aufgabe, Ergebnis und Archiv überprüfen; unabhängig mitschreiben.
4. iPhone sperren, Bluetooth/Verbindung trennen, mehrere Punkte und UNDO eingeben, offene Anzahl prüfen. Wiederverbinden; Reihenfolge und Übereinstimmung mit unabhängiger Mitschrift prüfen. Kein unbemerkter doppelter Punkt. Bei Fehlhinweis korrigieren. Watch zeigt offline weiterhin letzten bestätigten Stand.
5. App schließen/neu öffnen; laufendes Match und Archiv wiederherstellen. iPhone nach Installation ohne Internet starten (kein Löschen von Testdaten). Archiv exportieren.
6. Watch-Icon im App-Raster prüfen. Wenn weiterhin hell: Installationsordner `watch-info.plist`, `watch-icon-assets.json` und Geräteversionsausgabe sichern; keine App löschen.
7. Watch-Layout der vorherigen Version (Abstand, Footer, Undo, Zahnrad) und iPhone-Scoreboard im Querformat prüfen. Längerer Akkutest unter Matchbedingungen.

Beta-Freigabe erst nach echter Geräteabnahme; keine Nutzung als alleiniger offizieller Spielstand bis dahin.
