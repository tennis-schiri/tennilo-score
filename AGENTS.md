# AGENTS.md — TENNILO Score

Entwicklungsstandard 1.1, angepasst an das bestehende iPhone-/Watch-Projekt.

## Arbeitsweise
- Aktuellen Branch, betroffene Dateien, Projektentscheidungen und relevante Tests lesen. Bei komplexen Aufgaben Erfolgskriterien, Risiken und Testplan festlegen; bekannte Fehler zuerst reproduzieren. Kleine, nachvollziehbare Änderungen bevorzugen; keine ungefragten Funktionen, Abhängigkeiten, Preise oder Versionsänderungen.
- Funktionierende Zwischenstände früh prüfen. Bestehende Regeln, Daten und Design bewahren. Bei Hindernissen unabhängige Teile abschließen und fehlende Voraussetzungen nennen.
- Diff und Workflow-Trigger vor Push prüfen. Tests mit lokalen Beispielen, nie mit echten Matchdaten, Konten oder Veröffentlichungen. Keine Zugangsdaten im Repo oder in Logs.
- Zum Abschluss konkrete Änderungen, reproduzierbare Prüfbefehle, Ergebnisse, offene Tests und tatsächlichen Build-/Release-Status angeben. Ein DOM-Mock, eine statische Prüfung oder ein grüner GitHub-Check ersetzt keinen Gerätetest.

## Aktives Projekt und Fachregeln
- Aktives Xcode-Projekt: `TENNILOScoreNative.xcodeproj`; iPhone in `iPhone/`, Watch in `Watch/`, gemeinsame Logik in `Shared/`. `native/` ist historisch und nicht das aktuelle Cloud-Release-Projekt.
- `prototype/index.html` ist die Web-Demo; `iPhone/DemoResources/index.html` die lokale Referenz im App-Bundle. Bei autorisierten Änderungen der Demo die eingebettete Datei und den im bestehenden Installer erwarteten Stand konsistent halten. Keine ausführbaren Web-Ressourcen zur Laufzeit nachladen.
- Fachverhalten und Release-Umfang aus [RELEASE-1.0.md](docs/RELEASE-1.0.md) bzw. dem jeweils aktuell freigegebenen Release-Stand ableiten. Einzel, Doppel/Mixed, NK4, Aufschlag, Seitenwechsel, No-Ad/TB/MTB, Undo, Verlauf, Archiv und DE/EN nicht durch Nebeneffekte verändern. Watch-Offline-Journal, eindeutige Aktionen und Wiederanbindung ohne Punktverlust oder Doppelzählung schützen.
- Bestehendes Design gemäß [DESIGN-GUIDE.md](docs/DESIGN-GUIDE.md): Watch-first, Punktestand und Bedienbarkeit vor Metadaten; Originalmarke und Assets erhalten. Keine ungefragte Änderung an Bundle-IDs, Speicherpfaden oder Datenformaten; keine Deinstallation als Fehlerbehebung.

## Tests
Aus dem Repository-Stamm mit Node und Python:

```sh
for f in Tests/*.mjs; do node "$f" || exit 1; done
python3 Tests/InstallPairTests.py
```

[Prüfmatrix und Baseline](docs/QUALITY-BASELINE.md) ergänzen die bestehende [Release-Checkliste](docs/RELEASE-CHECKLIST.md). Bei Scoring, Offline-Sync, Undo, Archiv oder Layout passende Negativ- und Grenzfälle testen. Swift/Xcode und echtes iPhone-/Watch-Verhalten nur als bestätigt ausweisen, wenn tatsächlich geprüft. Installertests nutzen Mocks; niemals den echten Installer als Test ausführen.

## Release-Grenzen
- Release-Checkliste verbindlich für neue Versionen: beide Sprachen, Watch-Hilfe, A4-PDFs (App/Website identisch), Versions-/Buildstände, Tests und TestFlight. Die aktuelle Release-Checkliste warnt, dass ein Push auf `main` Xcode Cloud startet; das ältere Setup-Dokument beschreibt einen manuellen Start. Bis zur Prüfung der tatsächlichen Apple-Konfiguration auch reine Dokumentationsänderungen auf separatem Branch halten, wenn kein Build beauftragt ist.
- Apple-Archiv, TestFlight, App-Store-Einreichung/Veröffentlichung und manuelles FTPS-Deployment sind getrennte Schritte. Nur ausdrücklich gewünschte Schritte ausführen, anschließend tatsächliches Ergebnis prüfen. Kein Apple- oder Website-Release durch Audit, Test oder Dokumentation.
