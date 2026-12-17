# TENNILO Score 0.2.6 – Gerätetest

Basis: 0.2.5, erfolgreich synchronisierender Stand auf iPhone 16 und Apple Watch Series 9. Native Versionsnummer 0.2.6, Build 26, beide Targets.

## Installation
1. ZIP in neuen Ordner entpacken, Xcode-Projekt öffnen.
2. ⌘1 → blaues Projektsymbol → TARGETS → Signing & Capabilities → Personal Team bei beiden Targets.
3. Scheme TENNILOScore → echtes iPhone → ⇧⌘K → ⌘R. Watch-App über das iPhone aktualisieren. Nicht löschen.
4. Device Hub (⇧⌘2), Apps: iPhone 0.2.6 (26). Im iPhone-Menü: „Über die Demo · v0.2.6“; kein überlappender Watch-Button. Watch-Menü ebenfalls v0.2.6 prüfen.

## Abnahme vor dem NTC
- [ ] Spielstand und Satzübersicht erscheinen wie in der Web-Demo; keine abgeschnittenen Bedienelemente.
- [ ] Punkt auf Watch, sofort auf iPhone sichtbar.
- [ ] Punkt auf iPhone, sofort auf Watch sichtbar.
- [ ] Undo auf beiden Geräten einzeln testen; gleicher Spielstand.
- [ ] Spielzeit, Aufschlagseite, Satz-/Matchball, Einstand/Vorteil und TB prüfen.
- [ ] Seitenwechsel-Hinweis und Matchende-Overlay prüfen.
- [ ] Doppel-Aufstellung/Returnposition und No-Ad-Hinweis prüfen.
- [ ] Spielstandkorrektur, Einzel-Aufschlagwechsel und Aufgabe (nur in einem separaten Testmatch).
- [ ] Unterbrechung/Wiederverbindung erst nach regulärer Punktvergabe prüfen; zunächst nur einen offenen Punkt erzeugen.
- [ ] Archiv und vorhandene Matchdaten erhalten.

Einschränkungen: Matchkonfiguration/neues Match auf dem iPhone; rechtliche Detailtexte auf dem iPhone. Watch berechnet offline keine eigenen Punktstände. Keine gleichzeitige Punktvergabe auf beiden Geräten. Sichtprüfung auf echter Watch nötig, kein Anspruch auf pixelidentische Browser-Darstellung.

Lokale Prüfungen erfolgreich: Swift-Syntax, Projektdatei, JS-Syntax, Demo-Projektion und Weiterleitung im Mock, 16 bestehende Logiktests. Die Funktionen auf realen Geräten sind noch zu testen.
