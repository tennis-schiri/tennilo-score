# TENNILO Score — Qualitätsprüfung und Baseline

Stand 02.01.2027, geprüfter 1.0-Release-Kandidaten-Commit `4c7da9f813a5b9787b1e564ca4845546ec0ba404`. Reine Dokumentation; kein App-Code, keine Version, kein Deployment verändert.

## Reproduzierbare lokale Prüfung

Aus dem Repository-Stamm, ohne zusätzliche Pakete:

```sh
for f in Tests/*.mjs; do node "$f" || exit 1; done
python3 Tests/InstallPairTests.py
```

Baseline: Node v24.24.0, Python 3.12.16; Quelldateien und Ressourcen anhand der Git-Blob-SHAs des genannten Commits abgeglichen. Die lokale erste Python-Ausführung benötigte zusätzlich die originalen Watch-Icon-Fixtures aus dem Repository; nach deren Übernahme bestanden die unveränderten Tests. Alle sieben Node-Skripte und alle 14 Python-Unit-Tests erfolgreich.

| Prüfbereich | Nachweis | Ergebnis |
| --- | --- | --- |
| Intro, Versionshistorie, lokale PDFs und Demo | `Tests/AppExtrasTests.mjs` | bestanden (statisch) |
| Matcharten, Setup, aktive Match-Schutzregeln, Archivbereitschaft | `Tests/Beta030Tests.mjs` | bestanden (VM/Mock) |
| Einstellungen, UNDO, ungültige/widersprüchliche Änderungen | `Tests/LiveSettingsTests.mjs` | 20 Tests bestanden |
| NK4-Reducer, No-Ad, TB/MTB und Seitenwechsel | `Tests/NK4Tests.mjs` | bestanden (JS/Mock) |
| Native Präsentationsbrücke und Watch-Menü | `Tests/NativePresentationTests.mjs` | bestanden (statisch/Mock) |
| iPhone-Bedienung, Gates, Weiterleitung und Wiederanbindung | `Tests/ReleaseCandidatePhoneTests.mjs` | bestanden (DOM-Mock) |
| Replay: Snapshot, alte Aktionen, falsches Match, Konflikt | `Tests/Replay032Tests.mjs` | bestanden (Mock) |
| Installer: Versionsvergleich, Watch-Icon, Blockade bei Fehler | `Tests/InstallPairTests.py` | 14/14 bestanden (simulierte Installation) |

## Gezielte Abnahme bei Änderungen

| Änderung | Normalfall | Grenz- bzw. Fehlerfälle |
| --- | --- | --- |
| Matchregeln | Normaler Satzabschluss | No-Ad bei 40:40; NK4-TB 3:3 bzw. MTB mit zwei Punkten Vorsprung; Undo nach Regeländerung |
| Watch-Sync | Watch-Punkt erscheint einmal auf iPhone | iPhone gesperrt/außer Reichweite; Neustart mit offenem Journal; Wiederverbindung und doppelte/alte Aktion; Konflikt |
| Layout | Punktestand und Undo auf beiden Geräten | lange Namen; zweistellige TB-Punkte; Querformat, DE/EN; Watch-Standby und Armheben |
| Installation/Release | beide Targets und erwartete Version | altes Watch-Bundle oder fehlendes Icon blockiert; bestehendes Archiv bleibt erhalten |

Für einen wiederkehrenden Fehler: Ausgangszustand mit dem vorhandenen Test belegen, minimalen Fix durchführen, denselben Test wiederholen, betroffene Nachbarfälle prüfen. Bei Laufzeit-/UI-Änderungen früh eine geeignete Testversion anbieten, ohne Veröffentlichungsworkflow auszulösen.

## Nicht durch die Baseline bestätigt

- Kein Swift-Compiler/Xcode in der Linux-Prüfumgebung; `Tests/SmokeTests.swift`, `Tests/Offline032Tests.swift`, historische Swift-Pakettests und native Kompilierung nicht ausgeführt.
- Kein echter WatchConnectivity-, Standby-, Hardware-, Signing-, Archivierungs- oder TestFlight-Test; kein aktueller App-Store-Status verifiziert.
- PDF-Dateien und Einbindung statisch geprüft; kein visueller DE/EN-Seitenvergleich oder Website-Prüfsummenabgleich dieser Baseline.
- Freigaberelevante Gerätetests bleiben in [RELEASE-1.0.md](RELEASE-1.0.md), Design-Abnahme in [DESIGN-GUIDE.md](DESIGN-GUIDE.md), Release-Prozess in [RELEASE-CHECKLIST.md](RELEASE-CHECKLIST.md). Diese Dokumente sind weiterhin maßgeblich; offene Kästchen nicht aufgrund der Mock-Tests abhaken.

Abweichende Aussagen zur Xcode-Cloud-Startbedingung in [XCODE-CLOUD.md](XCODE-CLOUD.md) und Release-Checkliste: tatsächliche Apple-Workflow-Konfiguration vor einem Push auf `main` prüfen. Bis dahin isolierten Branch verwenden. Kein App- oder Website-Release für diese Dokumentationsänderung.
