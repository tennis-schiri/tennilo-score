# TENNILO Score 0.4.4 (lokaler Build 50) — Anleitung, Intro, Versionslogbuch

- Deutsch/Englisch: offline verfügbare A4-PDFs im iPhone-Menü, teilbar über das System; kompakte Anleitung im Watch-Menü.
- Native Startanimation mit dem Original-TENNILO-Score-Logo für beide Geräte.
- Versionshistorie mit tatsächlicher Bundle-Version und Buildnummer. Die zwei zuletzt korrigierten Anzeigeprobleme sind enthalten.
- Keine Änderung am Scoring, Archiv, Bundle-ID oder Original-Web-Demo.
- Gerätetest: `TESTPLAN-0.4.4.md`. Xcode Cloud vergibt seine eigene Buildnummer.

## Frühere Stände

# TENNILO Score 0.4.2 (Build 48) — erster offizieller TestFlight-Kandidat

**Für TestFlight bitte direkt `TENNILOScoreNative.xcodeproj` öffnen.**
Die lokale Entwicklerinstallation `Beide-Apps-aktualisieren.command` ist **nicht** der TestFlight-Weg.

- Apple-Team: `UNKGM2B233`; Automatic Signing für beide Targets.
- iPhone: `de.tennilo.score`; Watch: `de.tennilo.score.watchkitapp`.
- Neue offizielle App-ID: Die frühere Test-App (`de.tennilo.score.test`) bleibt separat installiert; ihr Archiv wird nicht automatisch übernommen.
- Release-Archiv mit Scheme TENNILOScore und eingebetteter Watch-App. Beide Targets 0.4.2 / 48.
- NK4 unverändert aus 0.4.1. Die geprüfte Original-Demo ist fest eingebettet; kein Nachladen von ausführbarem Web-Code beim App-Start.
- Datenschutzmanifest für lokale UserDefaults in beiden Targets ergänzt. Icons unverändert.
- Anleitung: `TESTFLIGHT-0.4.2.md`. Xcode 26+ und iOS-/watchOS-SDK 26+ erforderlich.
- JavaScript- und Python-Tests erfolgreich. Xcode-Archiv, Signierung, Apple-Validierung und Gerätetest müssen am Mac bzw. auf Geräten erfolgen.

Historische Entwicklungsstände (darunter ältere Installationsanweisungen):

# Aktueller Stand: 0.4.1 (Build 47) — NK4 Bedienung

- Spielart direkt **NK4**, neben Einzel, Doppel und Mixed. Alle NK4-Regeln sofort gesetzt; auf dem iPhone werden die beiden anpassbaren Regelbereiche ausgeblendet. Auf der Watch entfallen die betreffenden Wizard-Schritte.
- Zweite Seitenwechselzeile entfernt: nur die bereits vorhandene Statuszeile und der große Wechselhinweis. Countdown bleibt beim Schließen des großen Hinweises erhalten.
- No-Ad-Entscheidungspunkt bei 40:40 auch im regulären Einzel als bestehender großflächiger Hinweis (drei Sekunden bzw. antippen); gilt selbstverständlich auch für NK4. Kein Punkt wird beim Schließen gezählt.
- Zählregeln, Archiv, Icon und Installationsprüfung unverändert. Automatisierte JavaScript- und Python-Installer-Tests erfolgreich, Swift/echte Geräte weiterhin nicht hier prüfbar.
- Mitgelieferter Webstand: Commit `b66186a7ff6cd24086ce1c185b95902f9324cc4a`, Git-Blob `c2936177ce384ab72e784e287440ebf60d9b6912`. Web-Veröffentlichung: https://github.com/tennis-schiri/tennilo-score/actions/workflows/deploy.yml
- Installation: ZIP entpacken, `Beide-Apps-aktualisieren.command` ausführen. Siehe `TESTPLAN-0.4.1.md`.

# 0.4.0 (Build 46) — NK4

- Matchart **NK4 · Einzel** auf iPhone, Apple Watch und in der Web-Demo. Feste Regeln; normale Einzel-, Doppel-, Mixed- und Kurzsatzformate bleiben eigenständig.
- Zwei Gewinnsätze bis vier Spiele, Satz-Tiebreak bei 3:3 bis 7 mit zwei Punkten Vorsprung, entscheidender Match-Tiebreak bis 10 mit zwei Punkten Vorsprung. No-Ad, Rückschläger wählt bei 40:40 die Seite; No-Let als Regelhinweis (die App erfasst Punkte, erkennt keine Netzberührung).
- Seitenwechsel nach ungerader Spielsumme **im jeweiligen Satz**, auch nach 4:1/4:3 am Satzende; 60-Sekunden-Countdown bei regulärem Seitenwechsel; im Tiebreak Wechsel alle sechs Punkte ohne reguläre Wechselpause. Bei geradem Satzende nur Satzpause (bestehende Anzeige).
- NK4-Regeln im laufenden Match gesperrt; Namenskorrekturen bleiben möglich. Der Matchtyp wird in Archiv und Offline-Snapshots gespeichert; ältere Formate bleiben kompatibel.
- Watch-Neuanlage benötigt wie bisher ein erreichbares iPhone; nach dem Start kann die Watch offline weiterzählen. Keine Änderung der Watch-Icon-Dateien oder der Installationsprüfung aus 0.3.6.
- Demo ist bereits als überprüfte Originaldatei im Paket enthalten. Commit `8d63dc91c98d29899f82ec5ea39343d43db657e9`, Git-Blob `2a004e453cf40ca5a4f2b61e75ecfa6c6bc663ee`. Kein Internet nötig, um die mitgelieferte Demo zu laden.
- Mac: ZIP entpacken, `Beide-Apps-aktualisieren.command` starten. Siehe `TESTPLAN-0.4.0.md`. Keine Datenlöschung oder Deinstallation.
- Tests: Node-VM (originale JS-Zählfunktionen und UI-Konfigurations-Mocks), vorhandene Brückentests, Installer-Python-Tests erfolgreich. Vollständiger Browser-Render, Swift/Xcode-Compile, Signing und Gerätetest auf iPhone/Watch sind in dieser Linux-Umgebung nicht bestätigt.

# Aktueller Stand: 0.3.6 (Build 45)

Installer akzeptiert korrekt nachgewiesene Watch-Icons in Assets.car auch ohne separate PNG-Dateien. Pixelvergleich bleibt bei vorhandenen PNGs aktiv; CAR-only bedeutet Strukturprüfung, keine Pixelbestätigung. Keine Änderung des Icons oder der Matchlogik. Siehe `TESTPLAN-0.3.6.md`.

# Aktueller Stand: 0.3.5 (Build 44)

Watch-Icon unveraendert rahmenlos (identische Master-PNG aus 0.3.4), jetzt als einzelnes watchOS-Asset mit versionsspezifischem Namen. Xcode erzeugt die Groessen. Installer prueft SHA-256 der Quelle, Bundle-Zuordnung und Pixel der kompilierten primaeren Icon-PNGs vor Installation. Diagnose dauerhaft unter `~/Library/Logs/TENNILO-Score/`. Keine Deinstallation, keine Bundle-ID-Aenderung. Siehe `TESTPLAN-0.3.5.md`.

# Aktueller Stand: 0.3.4 (Build 43)

Watch-Launcher-Icon ohne Rahmen, aus dem offiziellen dunklen Originalmotiv 05_App_Icon_dunkel.png abgeleitet und fuer die runde Anzeige angepasst. Alle 18 Icon-Groessen erneuert. iPhone-Icon, internes Logo, Layout, Matchlogik, Bundle-IDs und Web-Demo unveraendert. Details: `TESTPLAN-0.3.4.md`.

# Aktueller Stand: 0.3.3 (Build 42)

Experimentelle Watch-Kopfzeile im oberen Safe-Area-Bereich, offizielles dunkles Watch-ScoreMark, explizite Watch-Icon-Zuordnung im Info.plist und Installer-Pruefung. Offline-Zaehlung aus 0.3.2 unveraendert. Details: `TESTPLAN-0.3.3.md`.

# Aktueller Stand: 0.3.2 (Build 41)

Lokale Watch-Zaehlung mit persistenter Warteschlange und bestaetigtem Ruecksynchronisationsstand. Explizite Watch-Icon-Groessen. Details, Teststatus und Grenzen: `TESTPLAN-0.3.2.md`. Installation weiterhin ueber `Beide-Apps-aktualisieren.command`.

---

# Aktueller Stand: 0.3.1 (Build 40)

Watch: Matchdauer und Zahnrad oben links, UNDO unten mittig. Systemuhr bleibt. Offline-Zaehlen bei iPhone-Standby noch offen.

# Aktueller Stand: 0.3.0 (Build 39) – Beta Candidate

Installieren wie bisher mit `Beide-Apps-aktualisieren.command`. Der Mac benötigt beim ersten Build Internet, um die festgelegte Original-Demo zu verifizieren und als Offline-Ressource in die App einzubinden. Danach kann das iPhone ohne Internet starten. Bei direkter Xcode-Nutzung vorher `Start-TENNILO-Score.command` nutzen. Bundle-IDs und Speicherpfade bleiben unverändert.

Neu: Matchanlage auf der Watch als geführter Assistent (Einzel/Doppel/Mixed, Regeln, Aufschlag), geordnete Watch-Aktionsübertragung mit sichtbarer Anzahl offener Aktionen, Startfreigabe nach Archiv-Wiederherstellung, zusätzliche Icon-Diagnose. Die tatsächliche Zähllogik bleibt auf dem iPhone; autonome Offline-Zählung auf der Watch ist noch nicht umgesetzt. Website unverändert. Vollständige Geräteabnahme und Watch-Icon-Ursache offen.

Details und Geräte-Abnahme: `TESTPLAN-0.3.0.md`.

---

# Aktueller Stand: 0.2.18 (Build 38) – Watch-Abstand

Watch: 5 pt zusaetzlicher Abstand zwischen Satztabelle und Punktflaechen. Punktflaechen entsprechend 5 pt niedriger; Footerposition und unterer Rand unveraendert. Keine Aenderung an Matchlogik, Icons oder Web-Demo.

# Aktueller Stand: 0.2.17 (Build 37) – Watch-App-Icon

Watch: offizielles dunkles Rahmenmotiv in eigenem Asset-Set `ScoreWatchIcon`, explizit fuer Debug und Release ausgewaehlt. Der Installer prueft den gebauten Watch-Asset-Katalog und schreibt, soweit verfuegbar, einen Asset-Report. Keine Aenderung der Bundle-IDs, keine Deinstallation. Sichtkontrolle auf der Watch bleibt erforderlich.

# Aktueller Stand: 0.2.16 (Build 36) – Einheitliches Einstellungs-Icon

iPhone: einfarbiges SVG statt Emoji, auch bei gecachter Demo. Watch: natives SF Symbol gearshape statt Emoji. Menufunktion und Matchlogik unveraendert.

# Aktueller Stand: 0.2.15 (Build 35) – App-Icon mit nur einem Rahmen

Das offizielle Rahmenmotiv aus 07_App_Icon_mit_Rahmen.png bleibt erhalten. Der äußere dunkle Rahmen und türkisfarbene Außenbereich wurden für die App-Icon-Dateien entfernt. Der verbleibende Originalrahmen liegt auf durchgehend dunkelblauem Hintergrund. Beide Targets verwenden dieselbe RGB-PNG (1024 × 1024). Watch-Layout und Matchlogik unverändert gegenüber 0.2.14.

# Aktueller Stand: 0.2.14 (Build 34) – Rahmen-App-Icon und Watch-Abstände

Offizielles App-Icon: 07_App_Icon_mit_Rahmen.png, unverändertes Motiv, quadratisch mit minimaler Randverlängerung und auf 1024 px skaliert, für iPhone und Watch. Watch: 6 pt mehr Platz oben zurückgewonnen, 10 pt mehr Abstand unten, UNDO ohne Pfeil. Geräteprüfung offen. Testplan: `TESTPLAN-0.2.14.md`.

# Aktueller Stand: 0.2.13 (Build 33) – Matchsteuerung und laufende Einstellungen

**Installation:** wie bei 0.2.12 beide Targets mit demselben Personal Team konfigurieren, iPhone und Watch verbinden/entsperren und `Beide-Apps-aktualisieren.command` starten. Einmal bauen, beide Geräte aktualisieren und die Versionsstände prüfen. Keine App löschen. Cmd+R allein nutzt den Installer nicht.

**Neu:** Matchanlage ausschließlich auf dem iPhone; Match-Einstellungen auf beiden Geräten für ein laufendes Match, ohne Spielstand/Verlauf zu verwerfen. Regeln werden nur an kompatiblen Spielgrenzen geändert. UNDO kann die letzte Einstellungsänderung zurücknehmen. Native iOS-Bestätigung und JSON-Teilen-Menü für das Demo-Archiv. Das iPhone nutzt weiterhin die Original-Demo, die Uhr native SwiftUI. Original-Live-Design und bestehende Brücke bleiben erhalten. Die unabhängige Offline-Zählung auf der Uhr und vollständige Hardware-Abnahme bleiben offen. Aktueller Testplan: `TESTPLAN-0.2.13.md`.

Ältere Stände und Anleitungen unten sind historisch, nicht als aktuelle Installationsanleitung zu verwenden.

---

# TENNILO Score – Geräteintegration 0.2.2 (17.11.2026)

**Technischer Zwischenstand, noch keine freigegebene Testversion 1.0.** Die bestehende Website/Demo wird nicht verändert.

Dieses Paket baut auf dem bereits erfolgreich kompilierten Xcode-Startpaket auf. Beide App-Targets gehören zur selben TENNILO-Score-iPhone-App mit Watch-Begleiter.

## Was ist neu gegenüber 0.1?

- **iPhone verwendet den echten Demo-Code** aus dem GitHub-Repository (`prototype/index.html`) statt der einfachen Einzel-Match-Demo. Die iPhone-Vorschau wird auf den gesamten Bildschirm angepasst; die simulierte Watch-Vorschau und Website-Kopfzeile entfallen.
- Einstellungen, Doppel/Mixed, Ergebnisansichten, Archiv, Sprachwechsel und Regeln sind dadurch **aus dem bestehenden HTML/JavaScript-Code** erreichbar. Für Aufschlag-/Doppel-Aufstellung gibt es eine iPhone-Bedienmaske, weil die bisherige Variante in der versteckten Watch-Vorschau lag.
- Für die Apple Watch gibt es eine neue, für das kleine Display angepasste native SwiftUI-Oberfläche mit Spielernamen, Sätzen, Punkten, UNDO, Aufschlagmarkierung und Menü.
- Das iPhone überträgt Matchdaten aus der Demo über WatchConnectivity. Aktionen auf der Uhr werden als eindeutige Ereignisse an die vorhandene Zähllogik auf dem iPhone gegeben. Doppelte Zustellung derselben Aktion wird auf dem iPhone abgefangen.
- Das HTML wird **beim ersten Start mit Internetverbindung geladen**, für spätere Starts innerhalb der App gespeichert und anschließend als lokale Datei angezeigt. Die HTML-Demo ist vollständig inklusive eingebetteter Logos.
- Zusätzlich wird bei aktiven Matches ein lokaler Notfall-Snapshot im iPhone-App-Container gesichert, um einen Wiederherstellungsweg zu haben, wenn der WebView-Browserspeicher auf einem Gerät ausfällt.

## So startest du auf dem Mac

1. Das ZIP in einen **neuen** Ordner entpacken, damit der bisher erfolgreich kompilierte Startstand erhalten bleibt.
2. `TENNILO-Score-Native/TENNILOScoreNative.xcodeproj` mit Xcode öffnen.
3. Im iPhone-Target und im Watch-Target unter **Signing & Capabilities → Team** wieder deinen kostenlosen **Personal Team**-Account wählen, falls das neue Projekt ihn nicht automatisch übernimmt.
4. Scheme **TENNILOScore**, Ziel **Michas iPhone 16** wählen.
5. **⌘B** zum Kompilieren, anschließend **▶ Run** zum Installieren. **Für den ersten Start benötigt das iPhone Internet**, damit die App die Original-Demo von GitHub herunterladen kann. Danach wird die Datei innerhalb der App zwischengespeichert.
6. Apple Watch als Ziel bzw. Scheme **TENNILOScoreWatch** wählen und dort ebenfalls installieren.
7. Auf dem iPhone ein Match einstellen und starten; ersten Aufschläger und bei Doppel/Mixed die Aufstellung bestätigen. Die Uhr sollte den Stand übernehmen.
8. Einen Punkt auf der Uhr tippen und prüfen, ob die iPhone-Anzeige sich ändert. Auch UNDO testen.

## Wichtige Einschränkungen – nicht als fertige Beta ausgeben

- Die **iPhone-Demo ist unverändert in ihrer Matchlogik**, aber die native Vollbildanpassung muss auf deinem realen iPhone visuell und funktional abgenommen werden. Einzelne Desktop-Demo-Anzeigen (insbesondere Querformat-Scoreboard) können noch CSS-Anpassungen brauchen.
- Die **Watch ist noch kein vollständiger 1:1-Ersatz** aller Einstellungen/Regeln der simulierten Demo. Das Watch-Menü enthält derzeit Sprache und Hinweise; Match-Einstellungen werden auf dem iPhone vorgenommen.
- **Offline-Punktvergabe auf der Watch** legt Aktionen in eine lokale Warteschlange und sendet sie bei Wiederverbindung. Die Watch-Anzeige berechnet den neuen Spielstand **noch nicht** komplett selbstständig, solange das iPhone nicht erreichbar ist. Offene Punkte werden sichtbar ausgewiesen.
- **Offline-Archiv auf dem iPhone:** Das ursprüngliche HTML verwendet IndexedDB. Bei lokaler `file://`-Darstellung hängt dessen Persistenz von der verwendeten iOS-/WebKit-Version ab. Der native Snapshot schützt aktive Matches zusätzlich, aber ein vollständig belastbares Archiv über alle Sessions muss am Gerät getestet und ggf. in eine native Datenbank übertragen werden.
- Bei gleichzeitiger Bedienung auf Uhr und iPhone kann eine unerwünschte Reihenfolge entstehen. Zunächst **nur auf einem Gerät Punkte vergeben**.
- Ein ungestartetes Match wird auf der Uhr als Vorbereitung angezeigt. Die Wahl des ersten Aufschlägers erfolgt momentan am iPhone.
- Kostenlos signierte Test-Apps laufen typischerweise nach 7 Tagen ab und müssen erneut via Xcode installiert werden.
- Der Xcode-Build dieses **neuen** Standes wurde hier mangels macOS nicht durchgeführt. Swift-Dateien wurden syntaktisch geprüft und die Projektdatei wurde validiert. 16 ältere Logik-Smoke-Tests sind grün; sie prüfen nicht die neue WatchConnectivity-Brücke.

## Datenschutz und Sicherheit

- Kein Entwicklerzertifikat, Passwort oder anderes Secret im Paket.
- Das iPhone lädt die öffentlich zugängliche Demo-Quelldatei von GitHub (Fallback: `https://score.tennilo.de/`). Spiel-/Matchdaten sollen dabei lokal verbleiben; sie werden im App-Container und über WatchConnectivity zwischen deinen gekoppelten Geräten ausgetauscht.
- Bei verlorenem iPhone oder Löschen der App gehen lokale Matchdaten ohne Export/Backup möglicherweise verloren.

## Dateien

- `iPhone/PhoneContentView.swift`: Vollbild-WebView, Download/Cache, iPhone-Setup-Maske und native Brücke zur Demo
- `Shared/DemoConnectivity.swift`: Nachrichtenprotokoll und WatchConnectivity
- `Watch/WatchContentView.swift`: native Watch-Bedienoberfläche
- `Shared/MatchCore.swift`, `Shared/MatchStore.swift`: ursprüngliche technische Grundlage (noch im Projekt, nicht die aktive Demo-Zähllogik)
- `TENNILOScoreNative.xcodeproj`: direkt zu öffnende Projektdatei

**Versionskennzeichen:** MW-TNS-NATIVE-2026-v02 · Copyright (c) 2026 Michael Wiedeck.


## Korrektur 0.2.1: Original-App-Icons

- Die originalen TENNILO Score Icons aus Google Drive sind jetzt für **beide Targets** über `Assets.xcassets/AppIcon.appiconset` eingebunden.
- iPhone: `SC01_App_Icon_2048px_hell.png` (Original).
- Apple Watch: `SC01_Watch_Icon_2048px.png` (Original).
- Die Vorlagen wurden verlustarm auf 1024 × 1024 Pixel verkleinert und nur transparente Randpixel mit einem hellen neutralen Hintergrund aufgefüllt, da Apple für App-Icons deckende Bilder verlangt. An Schriftzug und Motiv wurde nichts geändert.
- In `project.yml` und `TENNILOScoreNative.xcodeproj` wurde `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon` für beide Targets gesetzt.
- Diese Version kann die vorhandene App unter derselben Bundle-ID aktualisieren; Xcode-Projekt-Signierung muss nach dem Öffnen des neuen Ordners gegebenenfalls erneut gewählt werden. Bei Bedarf `Product → Clean Build Folder` ausführen.
- **Kein Website-Update:** Die online veröffentlichte Demo bleibt unverändert.


## Korrektur 0.2.2: Kein Match auf Apple Watch trotz „Verbunden“

- Die Uhr fragt beim Aktivieren, beim Öffnen und über **Erneut abfragen** aktiv den iPhone-Spielstand an.
- Die iPhone-App beantwortet eine solche Anfrage mit dem letzten bekannten Stand und fordert aus der unveränderten lokalen Demo eine frische Momentaufnahme an.
- Die Watch liest außerdem beim Aktivieren den zuletzt bereitgestellten Application Context; der Status „Verbindung bereit“ wird nicht länger als bestätigte Match-Synchronisierung ausgegeben.
- Bereits zwischengespeichertes Demo-HTML wird am **gleichen Dateipfad** um die Refresh-Funktion ergänzt. Dadurch bleibt der WebKit-Speicherort für das Match-Archiv gleich.
- Bei Rückkehr in die iPhone-App wird ebenfalls eine frische Momentaufnahme angestoßen.

**Installation:** ZIP in einen neuen Ordner entpacken, `.xcodeproj` öffnen und in Xcode mit demselben Personal Team auf iPhone **und** Watch installieren (App und Watch-Companion müssen denselben Versionsstand haben). Nicht zuerst die bestehende App löschen, um lokale Match-Daten nicht zu verlieren. Die Demo-Website wurde nicht verändert.

**Hinweis:** Der native Xcode-Build konnte hier nicht auf macOS durchgeführt werden. Swift-Parser, Projektsyntax und eingebettete JS-Patch-Stellen wurden überprüft. Eine tatsächliche erfolgreiche Übertragung muss auf den Geräten getestet werden.

---

## Weiterentwicklung 0.2.3 – vorbereitet am 01.12.2026

**Basis:** Originalpaket `TENNILO-Score-Xcode-0.2.2-Sync-Fix.zip`.
Dieses Update ist **keine Neuentwicklung auf Grundlage von 0.3.x**. Die Original-Icons, iPhone-Demo, Archive, App-IDs, WebView-Cache-Pfad und die Watch-Zähloberfläche bleiben erhalten. Bitte die App **nicht vor dem Update löschen**.

### Änderungen

1. `WCSessionDelegate.sessionReachabilityDidChange` ergänzt: Wird die Verbindung **nach der Aktivierung** wiederhergestellt, fordert die Watch aktiv den Stand an und versucht erneut, noch offene Watch-Punkte zum iPhone zu schicken. In 0.2.2 geschah dies nur beim Aktivieren der Session.
2. Die Watch speichert den **zuletzt empfangenen Matchstand lokal**. Auch nach einem Watch-App-Neustart ohne erreichbares iPhone ist dieser Stand lesbar. Wichtig: Dies ist ein **alter Stand**, keine eigenständige Offline-Punktezählung. Offline-Tipps bleiben bis zur Bestätigung des iPhones offen.
3. Bei Zustellung über mehrere WatchConnectivity-Kanäle ignoriert die Watch einen zeitlich **älteren** Snapshot, damit die Anzeige nach dem Wiederverbinden nicht zurückspringt.
4. Statusanzeigen differenzieren zwischen erreichbarem iPhone, fehlender Verbindung und bestätigtem Stand. „WCSession aktiviert“ allein bedeutet nicht „Match synchronisiert“.
5. Auf dem Watch-Matchbildschirm gibt es jetzt einen **⟳-Button** zum Abrufen des aktuellen Matchstands. Das Menü zeigt den Zeitpunkt der letzten Momentaufnahme und noch offene Aktionen.
6. Auf dem iPhone blendet die lokale App einen **Watch-Button** ein. Dort sieht man Erreichbarkeit/Installation, den Zeitpunkt des letzten Match-Snapshots und kann den Stand erneut senden.
7. Mehrere fast gleichzeitig ausgelöste Snapshot-Anforderungen (Öffnen/Foreground/Session-Aktivierung) werden kurz zusammengefasst, um die Übertragungswarteschlange nicht zu überfluten.
8. Der Xcode-Projektaufbau ist im Vergleich zu 0.2.2 **unverändert**, sodass die App mit den bisherigen Bundle-IDs über die vorhandenen Testinstallationen aktualisiert werden kann.

### Installation zum Test am 01.12.2026

1. ZIP `TENNILO-Score-Xcode-0.2.3-Watch-Reconnect.zip` auf dem Mac **separat** entpacken und `TENNILO-Score-Native/TENNILOScoreNative.xcodeproj` öffnen.
2. iPhone- und Watch-Target in Xcode unter **Signing & Capabilities** auf dasselbe Personal Team setzen. Bundle-IDs `de.tennilo.score.test` und `de.tennilo.score.test.watchkitapp` unverändert lassen.
3. **Zuerst iPhone-Scheme `TENNILOScore` auf dem gekoppelten iPhone bauen/installieren**, danach bei Bedarf das Scheme `TENNILOScoreWatch` direkt auf der Uhr installieren. Die beiden Targets müssen zur selben Version gehören.
4. **iPhone mit Internet starten**, damit die Original-Demo geladen werden kann (bei vorhandener 0.2.2-Installation wird die gespeicherte HTML-Kopie weiterverwendet).
5. Im iPhone ein Einzelmatch starten und den ersten Aufschläger festlegen. Danach auf der Watch öffnen, ⟳ drücken und aktuellen Stand vergleichen.
6. Auf der Uhr mindestens einen Punkt für A, einen für B und einmal Undo auslösen. Auf dem iPhone prüfen, ob alle Änderungen übernommen wurden und die Watch „0 offen“ anzeigt.
7. **Verbindungsprobe:** Watch-App offen lassen, die Bluetooth-/iPhone-Verbindung kurz unterbrechen, auf der Watch genau einen Punkt drücken. Nach Wiederverbindung muss die Aktion auf dem iPhone auftauchen und von „1 offen“ auf „0 offen“ wechseln. Nicht gleichzeitig zusätzlich am iPhone punkten.
8. Watch-App schließen und erneut öffnen. Ohne erreichbares iPhone muss der vorherige Stand sichtbar, aber ausdrücklich als **letzter/älterer Stand** gekennzeichnet sein.

**Bekannte Einschränkungen:** Keine native vollständige Offline-Zähllogik auf der Watch; Verzögerungen unter Hintergrundbedingungen und tatsächliches Verhalten auf echten Geräten sind noch ungetestet. Die Original-Demo wird beim ersten Start aus dem Netz geladen. Die vorhandenen Swift-Tests decken die separate native Kern-Zähllogik ab, nicht die JavaScript-WebView-/WatchConnectivity-Laufzeit. **Hier konnte kein echter iOS/watchOS-Xcode-Build ausgeführt werden.**

**Falls die Watch keine Daten zeigt:** iPhone-App öffnen → **Watch** oben rechts → Status ablesen und **Spielstand jetzt senden** tippen; auf der Uhr **⟳** tippen. Prüfen, ob die Watch-App installiert und das iPhone entsperrt ist. Den Wortlaut des Status oder die erste Xcode-Fehlermeldung notieren.


## Version 0.2.4 – WatchConnect-Diagnose (01.12.2026)

Siehe `TESTPLAN-0.2.4.md`. Verbesserung des nachträglichen App-Installationsstatus, persistente Watch-Requests, sichtbare Diagnose auf dem iPhone.

## 0.2.5 – Companion-Paket und Menü (02.12.2026)

- Basis: 0.2.4. Bundle-IDs, Matchdaten und HTML-Cache bleiben unverändert.
- Im bisherigen Projekt lag der Embed-Watch-Content-Schritt unter PlugIns (13). Diese Testfassung verwendet die in Apples Bundle-Dokumentation beschriebene Watch/-Struktur (16, $(CONTENTS_FOLDER_PATH)/Watch). Für Xcode 26 gibt es widersprüchliche Installationsberichte zu diesem Pfad; der Geräte-Build muss die Variante bestätigen. Nicht beide Verzeichnisse gleichzeitig befüllen.
- Watch-Target ausdrücklich als abhängigen Companion konfiguriert (WKCompanionAppBundleIdentifier, WKRunsIndependentlyOfCompanionApp=NO, SKIP_INSTALL=YES).
- Das iPhone-Diagnosefenster zeigt jetzt zusätzlich den tatsächlich vorhandenen Companion-Pfad und die Companion-ID aus dem eingebetteten Info.plist an. Fehler aus updateApplicationContext werden sichtbar.
- Im Menü steht die installierte Versionsnummer direkt neben „Über die Demo“; Menü und Schließen-Schaltfläche sind von Statusleiste und Bildschirmrand abgesetzt. Der native Watch-Button wird bei geöffnetem Menü ausgeblendet. Die lokale Web-Demo wird per WKUserScript ergänzt, auch bei bestehendem Cache. Keine Änderung der Live-Website.

### Test auf dem Mac
1. Neues ZIP separat entpacken; Xcode öffnen; beide Targets auf dasselbe Personal Team setzen. Bundle-IDs nicht ändern.
2. Scheme TENNILOScore und physisches iPhone auswählen. Product > Clean Build Folder (Umschalt+Cmd+K), dann Cmd+R.
3. Zuerst über die normale Watch-App des iPhones prüfen, ob TENNILO Score installiert oder verfügbar ist. Nicht direkt auf der Uhr mit Xcode installieren, bis die Companion-Erkennung geprüft wurde.
4. TENNILO Score auf iPhone und Watch öffnen, Watch-Dialog fotografieren, Spielstand senden und auf der Watch erneut abfragen.
5. Falls Xcode einen Fehler wie „Foundation extension ... PlugIns directory“ zeigt, nicht die iPhone-App löschen. Die erste vollständige Fehlermeldung sichern. Sie entscheidet über den notwendigen Embed-Pfad des verwendeten SDKs.
6. Optional: im gebauten iPhone-App-Paket den Companion mit `find /Pfad/zu/TENNILOScore.app -name TENNILOScoreWatch.app` und `plutil -p .../Info.plist` kontrollieren.

Prüfstatus: Swift-Syntax, pbxproj-Plist, ZIP-Integrität und 16 bestehende MatchCore-Smoke-Tests lokal geprüft. Kein macOS/Xcode-Build, keine Geräte-Synchronisierung bestätigt. Die Smoke-Tests betreffen den separaten MatchCore, nicht die native Verbindung oder Web-Demo.

## 0.2.6 – Original-DEMO-Design (02.12.2026)

Basis: 0.2.5 Companion-Paket (auf echten Geräten als synchronisierend bestätigt). Originalvorlage: `tennis-schiri/tennilo-score`, `prototype/index.html`, Blob SHA `54c8572643bc0b2dde4d56869229e4d6e4367c4b`, Source-Fingerprint `MW-TNS-2026-98ce4d0a`. Keine Änderung der veröffentlichten Website.

- Native Watch-Ansicht in der tatsächlichen Reihenfolge der Demo: Matchphase, farbige Satzübersicht (inkl. TB/MTB), Seitenwechsel, zwei große Punktfelder mit Spieler-/Aufschlag-/Return-Information, untere Leiste mit UNDO, Spielzeit und Zahnrad. Demo-Farben: #0b1220, #25401d/#6a9842, #14283c/#344a63, #bcf75c.
- Zusätzliche optionale Darstellungsdaten werden direkt aus dem DOM der vorhandenen Demo übertragen: keine zweite Tennis-Zähllogik. Bei einem älteren Snapshot bleibt die Grundanzeige funktionsfähig.
- Aufschlagwahl, Doppel-Aufstellung, Seitenwechsel-/Pausen-/Entscheidungshinweis, Match-Ergebnis und native Menüansichten. Korrektur, Einzel-Aufschlagwechsel und Aufgabe benutzen die vorhandenen Demo-Funktionen; neue Menü-Kommandos sind nur bei erreichbarem iPhone möglich. Match-Konfiguration und neues Match werden weiterhin am iPhone vorgenommen; die Watch verweist dort hin. Rechtliche Detailtexte verbleiben in der Originalansicht am iPhone.
- Die zwei iPhone-Punktfelder verwenden exakt die ursprünglichen Punkt-Button-Handler der Demo. Keine separate iPhone-Zähllogik. Punktvergabe bei laufender Vorbereitung, Pause oder beendetem Match bleibt gesperrt.
- Tatsächliches Smartphone-Menü (`phoneMenu`) korrigiert: Versionsnummer direkt neben „Über die Demo“, mehr Platz am oberen Rand, 44-pt/px-Schließen-Button, Watch-Button bei geöffnetem Menü ausgeblendet. Native Version aus Bundle-Informationen. Cache-Datei und WebKit-Datenpfad bleiben gleich.
- iPhone/Watch-Bundle-IDs, Companion-Einbettung (Watch/), Icons, bestehende Punkt-/Undo-Nachrichten und ACK-Transport bleiben aus 0.2.5 erhalten. Ergänzungen an den Nachrichten sind auf neue UI-Daten und Menü-Aktionen begrenzt.

**Prüfstatus:** Swift-Parser, Xcode-Projektdatei (`plutil`), JavaScript-Syntax, DOM-Projektion und Kommando-Weitergabe (Node-Mock), 16 ältere MatchCore-Tests erfolgreich. Die Mock-Tests ersetzen weder das echte WebKit-DOM noch das WatchConnectivity-Gerätetestverfahren. Kein macOS/Xcode-Build, keine visuelle Watch-Geräteabnahme in dieser Umgebung. Offline-Synchronisierung und neue Menüaktionen müssen am Gerät geprüft werden. Der vollständige Watch-Konfigurationsassistent und alle rechtlichen Unterseiten wurden noch nicht nativ übernommen. Die App verwendet weiterhin die bisherige lokale Web-Demo-Datei und lädt die Demo bei Erstinstallation wie in 0.2.5 aus dem Repository.

**Installation:** Neuen Ordner entpacken; Xcode-Projekt öffnen; beide Targets gleiches Personal Team. iPhone-Scheme wählen, Clean Build Folder (⇧⌘K), Run (⌘R). Watch-App über normale Watch-App installieren/aktualisieren. Bestehende iPhone-App nicht löschen. Vorführung: zuerst synchronisierte Punkte und Undo in beide Richtungen prüfen. 0.2.5 bleibt Rückfallversion.

## 0.2.7 – Watch-Proportionen (02.12.2026)

Basis 0.2.6. Referenz: die beiden Geräte-/Demo-Fotos des 02.12.2026. Nur Darstellung der Watch-Hauptansicht und Versionsnummer geändert. Feste, aus dem verfügbaren Displaybereich berechnete Höhe/Breite der Punktflächen; explizite Top-Ausrichtung; kompakte Satz-/Statuszeilen; großer Spielstand; zentrierte, schmale UNDO-Leiste; sRGB-Farben mit kräftigerem Grün und Blau nach der sichtbaren Demo-Referenz. Systemuhr oben bleibt unangetastet, unterer Rand erhält einen Puffer. Shared/DemoConnectivity.swift, MatchCore.swift, MatchStore.swift und Watch-App-Einstieg unverändert. Kein Eingriff in Companion-Paket/IDs.

Prüfstatus: Swift-Syntax, pbxproj-Plist, JS-Mock und 16 MatchCore-Tests erfolgreich. Keine Xcode-Kompilierung oder Sichtprüfung auf echter Watch in dieser Umgebung. Bitte tatsächliche Proportionen auf Series 9 41 mm und Synchronisation/Undo erneut prüfen. Einschränkungen aus 0.2.6 bestehen fort.

## 0.2.8 – Original-CSS der Watch-Hauptansicht (02.12.2026)

Vorlage: `tennis-schiri/tennilo-score`, `prototype/index.html`, Commit `54c8572643bc0b2dde4d56869229e4d6e4367c4b`. Die frei gewählten Farben und Größen aus 0.2.7 wurden durch die CSS-Werte ersetzt: Hintergrund #0b1220, Team A #25401d / #6a9842, Team B #14283c / #344a63, UNDO #bcf75c / #d9ff9a, aktueller Satz #25394f. Punktfeldradius 26, Schrift 57, Namenszeile 30, gleich breite Icon-Slots 15, Satzspalten 23/41, sichtbare UNDO-Fläche 72×23, jeweils CSS-Referenzeinheiten. Horizontale Skalierung auf die native Displaybreite, vertikale Restflächenberechnung wegen der Systemuhr, etwas größere unsichtbare Touchflächen in der Fußleiste. Abweichungen: native Systemschrift und Safe Area, kein Browser-Gehäuse; keine Aussage über pixelgenaue Wiedergabe ohne Gerätetest. Andere Ansichten noch auf 0.2.7-Stand, außer Versionsnummer. Zählkern, Sync, Bundle-IDs, Companion-Einbettung, iPhone-Funktionen und Datenpfade unverändert. Live-Demo unverändert.

## 0.2.9 – Stabile Punktflächen (02.12.2026)

Basis 0.2.8. Gerätefoto und Video zeigen zu viel Leerraum am oberen Rand und eine kurz aufscheinende Pending-Zeile bei der Punktvergabe. Live-Ansicht um 6 native Punkte nach oben versetzt, ohne die gesamte obere Safe Area aufzugeben; kompakterer Phasenbereich, geringere Zwischenräume. Seitenwechsel-Hinweis in fester Phasenfläche, Pending-/Offline-Status als kleiner orangefarbener Punkt am rechten Rand der Fußleiste (antippbar zur Aktualisierung), keine zusätzlichen Layout-Zeilen. Punktflächen und UNDO mit eigenem ButtonStyle ohne Druckeffekt, Transaktionsanimationen der Live-Ansicht deaktiviert, Punktziffern ohne Content-Transition. Originalfarben aus 0.2.8 unverändert. Verbindung, Befehlswarteschlange, Zähllogik und Einbettung nicht geändert. Ob die 6-Punkte-Verschiebung auf dem konkreten Gerät optimal ist, muss der Gerätetest bestätigen. Keine Xcode-/watchOS-Kompilierung in dieser Umgebung.

## 0.2.10 – Lesbarkeit und Matchsteuerung (02.12.2026)

Basis 0.2.9. Im Gerätefoto sind Phasenanzeige, Satzstand, Spielernamen und Fußleiste zu klein. Mindestgrößen für native Beschriftungen, kompakte feste Satz-/Phasenzeilen, breitere Punktfelder, größerer UNDO und größeres Zahnrad. Keine neue Farbpalette; Original-CSS-Farben bleiben bestehen. Die feste Geometrie und deaktivierten Punktanimationen bleiben erhalten. Match-Einstellungen und Neues Match aus dem Watch-Menü entfernt: Matchanlage am iPhone, Aufschlagwahl/Doppel-Aufstellung und Matchsteuerung auf der Uhr. Bei fehlendem Snapshot Hinweis auf iPhone; noch keine neue Definition eines aktiven Matches oder Änderung der Archiv-/Sync-Logik. Beide Targets Version 0.2.10, Build 30.

Prüfstatus: Swift-Syntax, pbxproj-Plist, JS-Mock und 16 MatchCore-Prüfungen; kein Xcode-Build oder Sichttest auf echter Watch. Automatische Watch-Aktualisierung weiterhin nicht behoben.

## 0.2.11 – Original-Demo als verbindliche Referenz (02.12.2026)

Basis 0.2.10. iPhone lädt beim ersten Start dieser Version den Originalstand `prototype/index.html` aus Commit `eb83b921bd366ae591d3161516f023f213c8e846` (Git-Blob `54c8572643bc0b2dde4d56869229e4d6e4367c4b`) und prüft dessen Git-Blob-SHA. Die Datei-URL des lokalen HTML und der persistente WebKit-Datenspeicher bleiben gleich. Bei fehlendem Internet bleibt die vorhandene Demo-Kopie nutzbar und wird als nicht verifizierte Offline-Kopie ausgewiesen. Watch-Diagnose im originalen iPhone-Menü statt schwebendem Button; originale Aufschlag-, Aufstellungs-, Pausen-, Entscheidungs- und Ergebnisdialoge als DOM-Kopie, Aktionen über die Originalhandler; native Punktfelder nutzen die CSS-Klassen der Demo. Querformat wird beim Öffnen des originalen Scoreboards über UIKit angefordert (Gerätetest offen).

Watch: bestehende Live-Match-Geometrie der 0.2.10 beibehalten, Satzstand/TB getrennt gemäß Original-DOM, erste Aufschlagwahl und Doppel-Aufstellung gemäß Original inklusive Zurück, Menü als Unterseiten mit Zurück/Schließen statt gestapelten System-Sheets. Rechtliche Texte hinsichtlich der nativen Testversion korrigiert, Verbindungsdiagnose und Sprache im Menü. Kein frei wählbares neues Match oder Matchkonfiguration auf der Uhr. Ohne bewusst am iPhone angelegtes bzw. wiederhergestelltes Match zeigt sie den Wartebildschirm. Ergebnis-Schließen und Sprache verwenden zusätzliche Befehle über die bestehende WCSession. Die Punkte-/UNDO-Transportlogik und MatchCore bleiben unverändert. Beide Targets 0.2.11 (31).

**Grenzen:** Native SwiftUI-Nachbildung, kein pixelidentischer Browser auf watchOS. Die ursprüngliche Fachlogik läuft weiterhin im iPhone-WebView; ohne erreichbares iPhone puffert die Watch Punkte/UNDO, zählt aber nicht vollständig autonom. Ein vorbereiteter, noch nicht gestarteter Matchzustand ist wie in der Web-Demo nicht dauerhaft im Archiv gespeichert. Native Geräteprüfung, Archivmigration, Querformat, Menüaktionen, Offline/Wiederverbindung und automatische Watch-Installation noch zu verifizieren. Kein vollständiger Xcode-Build in Linux. Website und Repository unverändert.
