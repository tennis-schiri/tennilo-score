# TENNILO Score – Xcode Cloud

Das aktuelle iOS/watchOS-Projekt liegt im Repository-Stamm: `TENNILOScoreNative.xcodeproj`.
Der Ordner `native/` ist das ältere Swift-Prototyp-Projekt und wird für den Cloud-Build nicht benutzt.
`prototype/index.html` bleibt die bestehende Web-Demo; der manuelle Website-Workflow bleibt unverändert.

## Erster Workflow

- Repository: tennis-schiri/tennilo-score; Branch: main.
- Project: TENNILOScoreNative.xcodeproj (im Stamm); Scheme: TENNILOScore (shared).
- Environment: aktuelle verfügbare stabile Xcode-Version mit iOS-/watchOS-SDK 26 oder neuer.
- Start: manuell. Keine automatischen Startbedingungen für die Web-Demo.
- Action: Archive, iOS, TENNILOScore, TestFlight and App Store (nicht Internal Only – damit externe Tests möglich bleiben).
- Die watchOS-App ist als Companion eingebettet und wird mit dem iOS-Archiv gebaut.
- Erste Archivierung manuell starten, Resultat prüfen und nur über TestFlight verteilen. Keine automatische App-Store-Veröffentlichung.
- Die vorhandenen Xcode-Cloud-Workflow-Einstellungen liegen bei Apple und werden nicht durch diesen Git-Commit verändert.

## Versionierung und Export Compliance

Der native Stand basiert auf 0.4.2 (48), dessen lokal korrigierte Fassung bereits erfolgreich archiviert, validiert und hochgeladen wurde.
0.4.4 / lokaler Build 50 ergänzt Startanimation, Offline-Kurzanleitung und Versionslogbuch, ohne Änderungen an der Matchlogik. Xcode Cloud vergibt seine eigene Buildnummer.
Unterschiedliche Marketing-Versionen verhindern die Kollision mit 0.4.2 (48).

Beide Targets enthalten `ITSAppUsesNonExemptEncryption = NO` als booleschen Wert in `Shared/AppInfo.plist`.
Die einzige explizite kryptografische API im nativen Code ist Apples CryptoKit SHA-1 zur Prüfung der mitgelieferten HTML-Datei (Hash, keine Verschlüsselung). WatchConnectivity, WebKit und die Systembibliotheken sind Apple-Frameworks. Kein eigenständiger Verschlüsselungsalgorithmus und keine externen Kryptobibliotheken gefunden. Bei Änderungen der Verschlüsselung neu prüfen.
Die finale Info.plist beider Apps und das eingebettete Watch-Bundle im ersten Cloud-Archiv überprüfen.

## Prüfungen

JavaScript- und Python-Tests lokal aus dem Repository-Stamm ausführen:

```sh
for f in Tests/*.mjs; do node "$f" || exit 1; done
python3 Tests/InstallPairTests.py
```

Der erste Cloud-Build bestätigt erst, ob die neue Projektkonfiguration und Apple-Signierung im Cloud-Archiv funktionieren.
Die bereits zur Beta-Prüfung eingereichte Version 0.4.2 (48) bleibt unberührt.
