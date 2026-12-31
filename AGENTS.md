# AGENTS.md — Entwicklungsstandard 1.0

## Zusammenarbeit und Umfang
- Lies vor Änderungen die relevanten Projektdateien, aktuellen Branch und bestehenden Entscheidungen. Projektbezogene Ergänzungen unten und spezifischere AGENTS.md-Dateien gelten für ihren Bereich.
- Erfülle den Auftrag vollständig mit kleinen, überprüfbaren Änderungen. Erhalte bestehende Funktionen, Regeln, Design, Datenformate und Schnittstellen, sofern der Auftrag nichts anderes verlangt.
- Plane bei komplexen, riskanten oder mehrstufigen Aufgaben zuerst Änderungen, Risiken und Tests. Unterscheide gesicherte Fakten von Annahmen; weise auf Widersprüche hin. Frage nur bei einer echten Blockade oder einer notwendigen Entscheidung nach.
- Nutze bestehende Tools, Komponenten und Tests zuerst. Neue Abhängigkeiten, große Refactorings und Formatierungsänderungen nur bei begründetem Bedarf. Keine ungefragten Funktions-, Preis-, Marken- oder Versionsänderungen.

## Qualität und Sicherheit
- Prüfe den Diff und den aktuellen Stand vor jedem Commit bzw. PR. Bestehende fremde oder lokale Änderungen erhalten; keine unerwarteten Änderungen überschreiben.
- Führe die passenden vorhandenen Tests aus und prüfe betroffene Grenzfälle. UI: mobil/desktop bzw. native Zielgeräte, relevante Zustände, Lesbarkeit, Bedienbarkeit und reduzierte Bewegung. Reale Geräte- oder Browserprüfung ehrlich von statischen Tests unterscheiden.
- Tests mit Beispieldaten oder isolierten Testdiensten durchführen. Keine echten Buchungen, Nachrichten, Zahlungen oder produktiven Datenänderungen durch Tests auslösen.
- Keine Zugangsdaten, Tokens, private personenbezogene Daten oder Sessiondaten in Code, Git, Logs oder öffentlichen Artefakten. Nur bereits genehmigte Zugänge nutzen; Zugriffsbeschränkungen respektieren.
- Fehler untersuchen und sinnvoll beheben; nicht durch Abschalten von Tests oder Umgehen der Ursache kaschieren. Nicht ausgeführte oder fehlgeschlagene Prüfungen benennen.

## Auslieferung
- Vor einem Push Workflow-Trigger, Branch, Zielumgebung und Seiteneffekte prüfen; bei Unsicherheit einen isolierten Branch verwenden. Produktiv-Deployments, irreversible Aktionen und externe Veröffentlichungen nur entsprechend dem konkreten Auftrag; nie allein zur Demonstration auslösen.
- Nach autorisierter Veröffentlichung Ziel, Ausführungsstatus und tatsächliches Ergebnis prüfen. Ein Commit oder grüner Build ist kein Nachweis einer Live-Aktualisierung.
- Abschluss knapp berichten: Änderungen, Tests/Ergebnisse, offene Punkte und tatsächlicher Deployment-/Release-Status.

## Projektspezifische Ergänzung
### TENNILO Score – iPhone und Apple Watch
- README.md, docs/DESIGN-GUIDE.md, docs/RELEASE-CHECKLIST.md, docs/RELEASE-1.0.md und docs/XCODE-CLOUD.md lesen; aktuelle App-Store-/TestFlight-Statusangaben separat verifizieren.
- Aktives Projekt: TENNILOScoreNative.xcodeproj im Root, Scheme TENNILOScore. native/ ist älterer Prototyp, prototype/index.html die Web-Demo; keine versehentliche Ersetzung. Native iPhone-/Watch-Bedienung priorisieren.
- Zählweise (inkl. No-Ad, TB/MTB, Doppel/Mixed, NK4), Undo, Aufschlagmarker, Seitenwechsel, Offline-Zählung/Sync und bestehende Nutzerpräferenzen nicht ungefragt ändern. Keine Werbung/IAP in 1.0; Versions- und Buildnummern nicht für reine Dokumentationsänderungen erhöhen.
- Design: native Systemtypografie, große Punktetasten, Spielstand dominant, tabellarische Ziffern, Kontrast, DE/EN, kompakte Watch-Auflösung. Regressionen entsprechend den bestehenden Tests/SmokeTests.swift, Tests/Offline032Tests.swift und Tests/InstallPairTests.py sowie den aktuellen nativen Testplänen prüfen; für Xcode-/Geräteprüfungen geeignetes SDK und reale Watch/iPhone-Abnahme nutzen.
- Vor Release Versionslogbuch und Watch-Kurzanleitung in Shared/AppExtras.swift prüfen; beide zweisprachigen A4-PDFs unter iPhone/DemoResources/ mit den Website-PDFs identisch halten: fachlich und visuell abnehmen. Buildnummern aller Targets prüfen.
- Achtung: Release-Checkliste dokumentiert Xcode-Cloud-Start bei main-Push, Apple-Konfiguration liegt außerhalb GitHub. Deshalb reine Dokumentationsänderungen auf separatem Branch halten, bis Startbedingungen bestätigt bzw. ein Build ausdrücklich gewünscht ist. Kein TestFlight-/App-Store-Upload oder Einreichen nur durch AGENTS.md. Web-Demo-Deployment separat manuell.
