# 0.2.11 – Abgleich mit Original-Demo

Referenz: `https://github.com/tennis-schiri/tennilo-score/blob/eb83b921bd366ae591d3161516f023f213c8e846/prototype/index.html`.
Umsetzungsrahmen: `native/IMPLEMENTATION.md` im selben Commit. Einzige bewusst verschobene Benutzerfunktion: Matchanlage / Konfigurationsassistent auf der Watch. Lokale App-Integration: Punktfelder zusätzlich auf dem iPhone, Verbindungsdiagnose, Wartebildschirm, sichere Displayränder, keine Druckanimation.

## Lokale Prüfungen
- Swift-Parser (kein SDK-Typecheck): iPhone-/Watch-Views und DemoConnectivity.
- JavaScript-Syntax und Mock-Tests: Demo-Projektion, strukturierte TB-Werte, Matchanlage-Gate, Setup-Zurück, Ergebnis, Sprachwechsel, vorhandene Punkte-Weiterleitung und Menü-Selektoren.
- 16 bestehende MatchCore-Smokechecks. MatchCore ist nicht die produktive Demo-Engine; kein Ersatz für reale JavaScript-Matchtests.
- Projektdatei plutil-Lint, IDs und Embed-Watch-Buildphase unverändert. ZIP-Inhalt geprüft.

## Gerätetest – noch offen
1. Beide Targets separat aktualisieren, Apps nicht löschen. Version 0.2.11 (31). iPhone erster Start online. Menü > Watch-Verbindung: Originalrevision eb83b921 prüfen.
2. Auf Watch ohne angelegtes Match Wartebildschirm; Match ausschließlich am iPhone anlegen. Einzel, Doppel, Mixed und 1/3/5 Sätze vergleichen.
3. Beide Aufschlag- und Doppel-Aufstellungsdialoge, Rückschlagpositionen und Zurück-Schritt; 40:40/AD/No-Ad, TB/MTB, Satz-/Matchball, Seitenwechsel, Pause und Matchende einschließlich Aufgabe mit Demo vergleichen.
4. Punkte/Undo auf beiden Geräten, Spielstandkorrektur, Ergebnis schließen, Menünavigation und Sprache. Kein Layoutspringen beim Tippen.
5. iPhone: Originale Einstellungen, Matchübersicht, Statistik, Verlauf, Archiv und Board im Querformat; nach Beenden Wiederherstellung und bestehendes Archiv prüfen.
6. Verbindungsunterbrechung, Reihenfolge gepufferter Punkte/Undo, Wiederverbindung. Vollständig eigenständige Offline-Zählung auf Watch bleibt offen.
7. Physischer Sichttest auf Series 9 41 mm: Farben, Schrift, Abstände und Punktflächen gegen Original. Automatische Watch-Aktualisierung noch nicht gelöst.
