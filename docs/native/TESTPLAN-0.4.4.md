# TENNILO Score 0.4.4 — Testplan

- iPhone und Watch kalt starten: Original-Logo, dunkle Startanimation, automatisches Schließen nach ca. 1,9 Sekunden; alternativ antippen. Bei „Bewegung reduzieren“ kurzer statischer Start. Nach Rückkehr aus Standby keine erneute Startanimation während eines Matches.
- iPhone-Zahnrad: Kurzanleitung und Versionslogbuch in beiden Sprachen. PDF in Flugmodus öffnen, zoomen, Deutsch/Englisch umschalten, über Teilen in Dateien speichern. Die PDFs entsprechen den veröffentlichten A4-Anleitungen des Betastands 0.4.3.
- Watch-Zahnrad: Kurzanleitung und Versionslogbuch offline lesbar, Rückkehr zum Menü bzw. Match über Zurück/Schließen. Auch auf kleinen Displays prüfen.
- Installierte Marketing-Version und tatsächliche Buildnummer auf beiden Geräten (Xcode Cloud kann eigene Nummer vergeben) prüfen.
- Match-Einstellungen auf kleiner Watch: Titel ohne abgeschnittenen letzten Buchstaben. iPhone Live-Verlauf: korrekter Hinweis zur lokalen Speicherung und Synchronisierung.
- Ein begonnenes Match muss nach Öffnen/Schließen aller Ansichten und nach App-Neustart erhalten bleiben. Einzel, Doppel, Mixed, NK4, Tiebreak, UNDO, Archiv und Offline-Wiederverbindung erneut testen.

Automatisierte statische Prüfungen: `node Tests/AppExtrasTests.mjs`. Vollständige JavaScript- und Python-Testreihe ausführen; Xcode-Archivierung und Apple-Gerätetests separat.
