# TENNILO Score 0.4.1 / Build 47

Zählregeln gemäß TESTPLAN-0.4.0.md. Zusätzliche Bedienprüfungen:
- Web/iPhone/Watch: Spielart „NK4“ direkt auswählbar. iPhone zeigt keine Format-/Zählweise-Editoren für NK4; nach Auswahl von Einzel/Doppel/Mixed erscheinen sie wieder. Auf der Watch fragt der NK4-Wizard nur Namen, ersten Aufschlag und Bestätigung ab. Konfiguration 3/4/7/No-Ad/MTB/6.
- Beim Wechsel nur ein Hinweis im Statusbereich (nach dem großen Wechselhinweis), keine zweite Zeile zwischen Tabelle und Punkteflächen. Großen Hinweis antippen: Timer läuft in der bereits vorhandenen Statuszeile weiter; kein Punkt gezählt.
- Bei 40:40 im Einzel, NK4, Doppel bzw. Mixed ohne Vorteil: großer Entscheidungspunkt-Hinweis wie bisher. Nach 3 Sekunden oder Antippen verschwindet er; nächsten Punkt regulär zählen. Im Vorteil-Modus und im Tiebreak kein No-Ad-Overlay.
- Auf der Watch sowohl verbunden als auch offline prüfen; iPhone-Archiv prüfen.
- Webstand ist am Footer „TENNILO Score 0.4.1“ erkennbar, sobald der manuelle Live-Upload beendet ist.
- Automatisiert: Node-VM-Tests inkl. tatsächlicher JS-Reducer-Funktionen und DOM-Mocks sowie Installer-Python-Tests erfolgreich. Vollständige Browserdarstellung, Swift/Xcode-Compile und Gerätetest nicht bestätigt; Swift-Tests ergänzt.
