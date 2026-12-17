# TENNILO Score 0.2.4 – Watch-Verbindung und Diagnose

**Basis:** originale Version 0.2.3; gleichbleibende iPhone-/Watch-App-IDs, WebView-Datei und Datenbank; kein Löschen der installierten App nötig.

## Fehlerbild vom 01.12.2026
- Apple Watch zeigte TENNILO Score und "iPhone erreichbar – warte auf Matchdaten".
- iPhone zeigte "Watch-App nicht installiert", obwohl die Watch-App offen war.
- Kein Match-Snapshot auf der Watch.

## Korrekturen
1. `sessionWatchStateDidChange` auf dem iPhone erfasst nachträgliche Installation/Kopplungsänderungen und fordert eine neue Snapshot-Übertragung an.
2. Die Watch-Abfrage wird zusätzlich als zuverlässige `transferUserInfo`-Nachricht vorgemerkt, auch bei vermeintlich erreichbarem iPhone. Mehrfache Requests sind weiterhin kurz gedrosselt.
3. Bei tatsächlich empfangenen Watch-Nachrichten wird die Meldung "Watch-App nicht installiert" nicht mehr als sichere Tatsachenbehauptung verwendet.
4. Watch-Menü und iPhone-Watch-Dialog zeigen WCSession-Zustände und Übertragungsfehler. Damit lassen sich falsche App-Zuordnung, fehlende Erreichbarkeit und fehlender Snapshot unterscheiden.
5. "Verbindung prüfen und Spielstand senden" kontrolliert WatchConnectivity und löst den neuen Snapshot aus.

## Installationsschritte (heute Abend)
1. In Xcode dieses Projekt öffnen. Signing & Capabilities: gleiches Personal Team bei TENNILOScore und TENNILOScoreWatch.
2. **Überprüfen:** iPhone `de.tennilo.score.test`, Watch `de.tennilo.score.test.watchkitapp`. Nicht ändern.
3. Scheme TENNILOScore auf echtem iPhone ausführen (⌘R). Watch-App ist im iPhone-Bundle unter *Embed Watch Content* enthalten.
4. In der Watch-App des iPhones unter *Meine Watch* → *Verfügbare Apps* bzw. *Auf Apple Watch installiert* nach TENNILO Score schauen. Watch-Installation ggf. dort starten. Falls bereits installiert: nicht vorab löschen.
5. iPhone und Watch entsperrt und in der Nähe lassen. iPhone-App öffnen, laufendes Match (z.B. Micha gegen Max) auswählen, Watch-Dialog aufrufen, "Verbindung prüfen und Spielstand senden" tippen.
6. Auf der Uhr TENNILO Score öffnen und "Erneut abfragen" drücken.
7. Wenn kein Match erscheint: Screenshot des neuen iPhone-Dialogs mit **Diagnosezeile** und der Watch-Anzeige senden. Keine Codes/Passwörter nötig.
8. Sobald ein Match angezeigt wird: A-Punkt, B-Punkt, Undo und erneute Sync-Probe durchführen.

## Einschränkungen
- `isWatchAppInstalled` bezieht sich auf die dem iPhone-Bundle zugeordnete Watch-App und kann auch bei sichtbarer Uhr-App false liefern, wenn die App-Zuordnung fehlerhaft oder das System noch nicht aktualisiert ist.
- Neue Verbindungskorrektur noch nicht auf realen Apple-Geräten getestet. Xcode ist hier nicht verfügbar; tatsächlicher Build und Pairing müssen am Mac bestätigt werden.
- Originale Demo, Matcharchiv, Icons und Bundle-IDs bleiben unangetastet.
