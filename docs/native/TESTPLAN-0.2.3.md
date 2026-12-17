# TENNILO Score – Geräteabnahme 0.2.3

Datum: 01.12.2026 · Basis: 0.2.2

| Test | Aktion | Erwartung | Ergebnis (vor Ort) |
|:--|:--|:--|:--|
| 1 | Xcode: iPhone-Target bauen | Keine Compiler-/Signing-Fehler | Offen |
| 2 | iPhone-App starten, Match konfigurieren | Vollständige Score-Demo, erste Aufschlägerwahl | Offen |
| 3 | Watch-App starten und ⟳ tippen | Gleiche Spielernamen und Spielstand wie iPhone | Offen |
| 4 | Einen Punkt für A auf Watch | iPhone übernimmt Punkt, Watch zeigt 0 offen | Offen |
| 5 | Einen Punkt für B auf Watch | iPhone übernimmt Punkt, Watch zeigt 0 offen | Offen |
| 6 | Undo auf Watch | iPhone und Watch zeigen alten Stand | Offen |
| 7 | Watch-Verbindung trennen und Punkt auf Watch erfassen | Pending-Anzeige erhöht sich; letzter Stand sichtbar | Offen |
| 8 | Verbindung wiederherstellen, Watch geöffnet | Offener Punkt wird gesendet und nach ACK aus Pending entfernt | Offen |
| 9 | Watch-App neu starten bei offline iPhone | Letzter Stand bleibt sichtbar, Status sagt „nicht erreichbar“ | Offen |
| 10 | iPhone-App: Watch-Button / „Spielstand jetzt senden“ | Status und Zeitstempel sichtbar, Watch erhält neuen Stand | Offen |

**Wichtig:** Nicht parallel auf beiden Geräten punkten. Nicht die bestehende iPhone-App löschen; sonst können WebView-Daten und das lokale Archiv verloren gehen.

**Bei Problemen:** Screenshot von Xcode-Fehler **oder** Status am iPhone und an der Watch, plus Testnummer. Bitte keine Zugangsdaten senden.
