# TENNILO Score 1.0 — Freigabekandidat

Stand: 29.12.2026. Ziel: reguläre iOS-Veröffentlichung, angestrebt Einreichung am 04.01.2027. Noch keine App-Store-Freigabe.

## Umfang

- Native iPhone-App mit integrierter Apple-Watch-App; eine Watch ist optional.
- Einzel, Doppel, Mixed und NK4; konfigurierbare Regeln, TB/MTB, No-Ad, Spielstand und UNDO.
- Bereits enthalten: Münzwurf, Einspieluhr, Pausentimer und Haptik.
- Lokale Watch-Zählung bei Verbindungsunterbrechung; geordnete Übertragung an das iPhone. Sind Aktionen offen, die iPhone-App entsperren und öffnen, dann beide Spielstände prüfen. Nicht gleichzeitig auf beiden Geräten zählen, solange eine Übertragung aussteht.
- Matchstatistiken aus den gezählten Punkten, Verlauf und lokales Archiv.
- Keine neue Pro-Funktion, Werbung, In-App-Käufe oder Cloud-Synchronisierung im Release-Kandidaten.
- Garmin (iPhone-Anbindung zuerst), Android/Wear OS und iPhone Duo folgen später. Keine Aussage über die Zulässigkeit in offiziellen Wettkämpfen ohne Regelklärung.

## Freigaberelevanter Gerätetest

Je Test: verwendete Version/Build aus dem Versionslog notieren, Ergebnis und Abweichung dokumentieren. Freigabe erst bei korrektem Ergebnis.

- [ ] Neues Match ausschließlich am iPhone, ohne gekoppelte Watch bzw. Watch-App geschlossen: Aufschlag wählen, beide Punktfelder und UNDO nutzen, normales Spiel und Satz abschließen; Statistik/Verlauf prüfen.
- [ ] Doppel/Mixed: Aufschläger und Return-Aufstellung, No-Ad, Satzpause vor neuer Aufstellung; Match-Tiebreak und Ergebnis.
- [ ] NK4: kurze Sätze, 3:3-Tiebreak und Satz-/Seitenwechsel überprüfen.
- [ ] Auf der Watch starten und auf der Watch zählen. iPhone sperren, mehrere Punkte plus UNDO auf der Watch; Spielstand lokal korrekt. Anschließend iPhone entsperren und Score öffnen. Offene Aktionen gehen auf null, kein Punkt fehlt oder wird doppelt gezählt.
- [ ] Watch außer Reichweite, lokal weiterzählen, App auf der Watch beenden/neu öffnen (Journal bleibt erhalten), Verbindung wiederherstellen, iPhone öffnen. Beide Spielstände einschließlich UNDO und Verlauf stimmen.
- [ ] iPhone-App während eines Matches beenden, neu öffnen; Match und Archiv wiederhergestellt, kein Datenverlust.
- [ ] Während einer offenen Watch-Übertragung nicht gleichzeitig auf dem iPhone zählen. Bei absichtlich erzeugtem Konflikt: verständliche Meldung, keine stillschweigende Doppelzählung.
- [ ] Optionaler Münzwurf und Einspielen; Aufschlag, 5-Minuten-Uhr, Hinweise und Abbruch/Start.
- [ ] Watch am Handgelenk: App beim Armheben erreichbar, keine blockierende Anzeige; Systemeinstellung „Zur Uhr zurück“ beachten.
- [ ] Versionslog, beide zweitseitigen PDFs und Menü in DE/EN prüfen. App-Icon und Querformat auf echten Geräten kontrollieren.

## App Store Connect — vorbereitete Texte

App-Name: TENNILO Score  
Kategorie: Sport  
Untertitel DE: Dein Tennis-Spielstand  
Untertitel EN: Your tennis score

### Beschreibung DE

Dein Match. Dein Spielstand.

Mit TENNILO Score hältst du den Spielstand deines Tennismatches im Blick — direkt am iPhone oder auf der Apple Watch.

- Einzel, Doppel, Mixed und NK4
- Individuelle Matchregeln, Vorteil oder No-Ad, Tiebreak und Match-Tiebreak
- Punkte per Fingertipp erfassen, letzte Aktion mit UNDO korrigieren
- Aufschlag, Seitenwechsel, Satzpausen und Matchdauer im Blick
- Optionaler Münzwurf und Einspieluhr
- Live-Spielverlauf, punktbasierte Statistiken und lokales Matcharchiv
- Apple Watch optional: Nach der Matchvorbereitung kannst du bei unterbrochener Verbindung auf der Watch lokal weiterzählen und anschließend mit dem iPhone synchronisieren.

TENNILO Score ist in Deutsch und Englisch verfügbar. Für die Matchvorbereitung auf der Apple Watch muss das gekoppelte iPhone erreichbar sein. Prüfe nach Verbindungsunterbrechungen beide Spielstände. Die App ersetzt keine offizielle Spielleitung oder Regelprüfung.

### Description EN

Your match. Your score.

Keep track of your tennis match with TENNILO Score, directly on your iPhone or Apple Watch.

- Singles, doubles, mixed doubles and NK4
- Custom match rules, advantage or no-ad, tie-break and match tie-break
- Tap to award points and undo the last action
- See the server, changeovers, set breaks and match duration
- Optional coin toss and warm-up timer
- Live point-by-point history, point-based statistics and local match archive
- Apple Watch is optional: once a match is prepared, keep scoring locally on the Watch during connection interruptions and sync with iPhone afterwards.

Available in English and German. The paired iPhone must be reachable to prepare a match on Apple Watch. Check both scores after connection interruptions. The app does not replace official officiating or rule verification.

Keywords DE: Tennis,Spielstand,Zähler,Punkte,Match,Doppel,Einzel,Tiebreak,Score,Watch
Keywords EN: tennis,score,scorekeeper,match,points,doubles,singles,tiebreak,watch

Support DE: https://tennilo.de/score/support/  
Support EN: https://tennilo.de/en/score/support/  
Privacy DE: https://tennilo.de/datenschutz.html  
Privacy EN: https://tennilo.de/en/privacy.html

### Review notes (EN)

No login or account is required. The iPhone can score a tennis match without an Apple Watch. Open Settings, choose singles and the match rules, tap Start match, select the first server, then tap either score tile. Use Undo to reverse the last point. For the companion watchOS app, pair and install on an Apple Watch and open the iPhone app before creating the match. After setup, the Watch can project scoring locally without immediate connectivity; open iPhone to sync queued actions. The app includes its scoring resources locally. There are no advertising or in-app purchases in this candidate.

## Verbindliches Preismodell (beschlossen am 17.12.2026)

- Kostenpflichtige App, Einmalzahlung: Einführungspreis **9,99 EUR** in Deutschland für vier Wochen ab tatsächlichem Verkaufsstart; anschließend **14,99 EUR**.
- iPhone, Apple Watch und vollständiger Funktionsumfang inklusive. Kein Abo, keine Werbung, keine In-App-Käufe.
- Betatester erhalten die reguläre Vollversion einschließlich Updates kostenlos über individuelle Apple-App-Promocodes. Nach Freigabe erstellen, zeitnah verteilen; TestFlight selbst ist keine Kauflizenz.
- Manuelle Veröffentlichung zur Launch-Koordination. Preiswechsel erst relativ zum tatsächlichen Veröffentlichungstermin planen.

Apple-Hilfe: [Preise planen](https://developer.apple.com/help/app-store-connect/manage-app-pricing/schedule-price-changes-for-apps), [App-Promocodes](https://developer.apple.com/help/app-store-connect/offer-promo-codes/request-and-manage-promo-codes/).

## Vor Einreichung in App Store Connect (nicht automatisch bestätigt)

- [ ] Release 1.0 anlegen; verarbeiteten Xcode-Cloud-Build auswählen (lokale Projekt-Buildnummer 59; tatsächliche Cloud-Nummer prüfen).
- [ ] Pflichtmetadaten DE/EN, Sport, Screenshots iPhone und passende Watch-Screenshots aktualisieren. Nur tatsächlich enthaltene Funktionen bewerben.
- [ ] Support-/Datenschutzseite prüfen, App Privacy und Altersfragebogen anhand des fertigen Builds ausfüllen; Export-Compliance bestätigen.
- [ ] Preismodell 9,99 EUR (danach 14,99 EUR) umsetzen; bezahlte App, Paid Apps Agreement, Verträge/Steuer/Bankdaten und Länder/Regionen prüfen. Betatester-Promocodes nach Freigabe erzeugen.
- [ ] App Review Notes hinterlegen, echte Gerätetests bestanden, Submit for Review.
- [ ] Veröffentlichung manuell nach Freigabe (Release-Kommunikation erst dann); Website, Store-Links und weitere Plattform-Roadmap nachziehen.

## Tests in der Entwicklungsumgebung

Node-Tests für NK4, Live-Einstellungen, Watch-Replay, Präsentation, App-Extras und iPhone-Bedienung (DOM-Mock) sowie Python-Installertests. Xcode-/watchOS-Kompilierung, tatsächliche WatchConnectivity-Kommunikation, Standby und visuelle iPhone-Prüfung sind damit nicht abgedeckt. Diese gehören zur Freigabeprüfung oben.
