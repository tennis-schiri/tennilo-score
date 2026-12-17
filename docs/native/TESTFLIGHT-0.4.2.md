# Erster TestFlight-Upload · 0.4.2 (48)

## In Xcode
1. ZIP in einen neuen Ordner entpacken. `TENNILOScoreNative.xcodeproj` doppelklicken.
   Alternative: `Start-TENNILO-Score.command` prüft Xcode, SDKs und Dateien, öffnet das Projekt.
2. Unter Xcode → Settings → Accounts (ggf. Apple Accounts) mit dem Apple-Developer-Konto anmelden.
3. Im Projektnavigator das blaue Projekt auswählen. Jeweils Signing & Capabilities der zwei Targets öffnen:
   - TENNILOScore: Automatically manage signing; Team UNKGM2B233; Bundle Identifier de.tennilo.score.
   - TENNILOScoreWatch: gleicher Team-Eintrag; Bundle Identifier de.tennilo.score.watchkitapp.
   Es dürfen keine roten Signing-Fehler stehen.
4. Oben Scheme TENNILOScore auswählen (nicht TENNILOScoreWatch). Ziel: Any iOS Device (arm64).
5. Product → Archive. Die Watch wird als eingebettete App mit archiviert.
6. Im Organizer den neuen Eintrag 0.4.2 (48) prüfen. Validate App, sofern angeboten.
7. Distribute App → App Store Connect. NICHT TestFlight Internal Only, sonst sind externe Tester ausgeschlossen.
8. Upload und Apples Verarbeitung abwarten. Noch keine App Store-Veröffentlichung anstoßen.

## Danach in App Store Connect
- TENNILO Score → TestFlight: Build 0.4.2 (48) auswählen.
- Etwaige Fragen zur Export Compliance wahrheitsgemäß beantworten.
- Zuerst TENNILO Internal; dann mit externen Gruppen und Beta App Review fortfahren.
- Apple prüft den externen Beta-Build; Freigabe und Zeitpunkt sind noch nicht bestätigt.

## Gerätetest
- Beide Apps über TestFlight / Watch-App installieren, ohne bisherige Test-App zu löschen.
- Version 0.4.2 in iPhone und Watch prüfen; neues/korrektes Watch-Icon visuell vergleichen.
- NK4 wählen: feste Regeln, regulärer No-Ad-Vollbildhinweis, Tiebreak und Match-Tiebreak, Seitenwechsel je Satz; siehe TESTPLAN-0.4.0.md und TESTPLAN-0.4.1.md.
- Neuen Matchstart, Offline-Punkte, Wiederverbindung, Rückgängig, Archiv und korrigierten Stand testen.
- Mit Flugmodus den App-Start ohne eine Internetverbindung testen. Neues offizielles App-Archiv beginnt leer, bisherige Test-App bleibt getrennt.

Quellen:
https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/
https://developer.apple.com/documentation/xcode/distribution
https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/
