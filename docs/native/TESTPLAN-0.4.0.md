# TENNILO Score 0.4.0 (46) — NK4-Beta-Testplan

Basis: Xcode-Paket 0.3.6; Regelquelle https://www.nk4tour.com/de/das-ist-nk4/faqs/ und Micha (normaler Tiebreak; nur Einzel; Seitenwechsel je Satz). Kein offizieller Turnierdatenimport; No-Let ist ein Regelhinweis.

## Vor dem Test
- `Beide-Apps-aktualisieren.command` ausführen; beide Geräte müssen 0.4.0 (46) melden.
- Watch-Icon nach Installation visuell prüfen; die 0.3.6-Icon-Prüfung wurde nicht geändert.
- Vorhandene Matches/Archiv müssen erhalten bleiben.
- Neues Match auf iPhone bzw. Watch anlegen: NK4 · Einzel; keine Partner; feste Regeln, nur Namen und erster Aufschläger. Watch-Neuanlage nur bei erreichbarem iPhone.

## Matchfälle (auf beiden Geräten, einschließlich Watch bei iPhone-Standby und offline)
- Bei 40:40 Hinweis auf Wahl des Rückschlägers, nächster Punkt entscheidet immer das Spiel.
- Satz 4:0, 4:1, 4:2 beendet sofort; bei 3:3 beginnt der Tiebreak (nicht bei 4:4).
- Satz-TB 7:5, 8:6; bei 7:6 nicht beendet; 4:3 mit Tiebreak-Punkten im Satzfeld. UNDO nach Satzende stellt TB und Aufschläger wieder her.
- Nach 1:0, 2:1, 3:2 je Satz, auch nach Satzende 4:1 oder 4:3, Wechselhinweis mit 60-Sekunden-Countdown. Nach 1:1, 2:2, 3:3, 4:0, 4:2 kein regulärer Seitenwechsel. Bei 0:0 im zweiten Satz beginnt die Spielsumme neu; bei 1:0 in Satz 2 wieder Wechsel.
- Tiebreak-Wechsel bei 6, 12, 18 ... Punkten, ohne regulären 60-Sekunden-Countdown. Aufschlagfolge 1–2–2 und korrekter erster Aufschläger im folgenden Satz.
- 1:1 Sätze löst MTB aus; 10:8 beendet, 10:9 nicht; 11:9 beendet. Ergebnis und Archiv prüfen. 
- Live-Einstellungen: Namen änderbar, NK4-Regeln nicht. Spielstandkorrektur kann nicht auf einen bereits gewonnenen Satz springen; 3:3 mit 0:0 führt in TB.
- Watch offline ein vollständiges NK4-Match zählen; danach iPhone wieder erreichbar machen, Outbox muss ohne Konflikt abarbeiten und Archiv denselben Endstand zeigen.
- Regression: reguläre 4-Spiele-Sätze haben weiterhin TB bei 4:4; normaler 6-Spiele-Satz bei 6:6; Doppel/Mixed und Vorteil weiterhin nutzbar.

## Automatisierte Tests
Im Paketordner:
```sh
for f in Tests/*.mjs; do node "$f" || exit; done
python3 Tests/InstallPairTests.py
swiftc Shared/DemoConnectivity.swift Shared/OfflineScore.swift Tests/Offline032Tests.swift -o /tmp/tennilo-nk4-tests
/tmp/tennilo-nk4-tests
```
Für den Swift-CLI-Test auf macOS können WatchConnectivity/Combine verfügbar sein; wenn nötig aus einer Linux-Swift-Umgebung testen oder Xcode verwenden. Der Swift-Test wurde hier nicht ausgeführt (kein Swift-Compiler). Alle JS- und Python-Testdateien wurden erfolgreich ausgeführt; kein vollständiger Browser-Render (lokale Chromium-Binärdatei fehlt), kein Xcode- oder Gerätetest. Das Xcode-Paket enthält Quellcode, kein signiertes IPA.
