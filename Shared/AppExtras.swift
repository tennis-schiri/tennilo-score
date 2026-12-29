// TENNILO Score · Native start screen, quick guide and release history.
import SwiftUI

enum ScoreExtrasSheet: String, Identifiable {
    case guide, log
    var id: String { rawValue }
}

struct ScoreStartupContainer<Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showIntro = true
    let content: Content

    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        ZStack {
            content
                .accessibilityHidden(showIntro)
            if showIntro {
                ScoreLaunchIntro(reduceMotion: reduceMotion)
                    .transition(.opacity)
                    .onTapGesture { dismiss() }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel("TENNILO Score")
                    .accessibilityAction { dismiss() }
                    .task {
                        do {
                            try await Task.sleep(nanoseconds: reduceMotion ? 450_000_000 : 1_900_000_000)
                            dismiss()
                        } catch { }
                    }
                    .zIndex(1)
            }
        }
    }

    private func dismiss() {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) { showIntro = false }
    }
}

private struct ScoreLaunchIntro: View {
    let reduceMotion: Bool
    @State private var progress = false
    private let lime = Color(red: 0.76, green: 0.97, blue: 0.31)
    private let cyan = Color(red: 0.38, green: 0.84, blue: 0.96)

    var body: some View {
        GeometryReader { geo in
            let span = min(geo.size.width, geo.size.height)
            ZStack {
                RadialGradient(colors: [
                    Color(red: 0.15, green: 0.27, blue: 0.35),
                    Color(red: 0.06, green: 0.13, blue: 0.20),
                    Color(red: 0.03, green: 0.07, blue: 0.12)
                ], center: .center, startRadius: 0, endRadius: span * 0.85)
                ZStack {
                    Circle().stroke(cyan.opacity(0.13), lineWidth: 1)
                    Circle().stroke(lime.opacity(0.13), lineWidth: 1)
                        .padding(span * 0.075)
                    Circle().fill(lime).frame(width: span * 0.025)
                        .offset(x: span * 0.30, y: -span * 0.30)
                    Circle().fill(cyan).frame(width: span * 0.019)
                        .offset(x: -span * 0.25, y: span * 0.34)
                }
                .frame(width: span * 0.85, height: span * 0.85)
                .rotationEffect(.degrees(progress && !reduceMotion ? 135 : 0))
                .accessibilityHidden(true)
                VStack(spacing: span * 0.06) {
                    Image("IntroBrand")
                        .resizable().scaledToFit()
                        .frame(maxWidth: min(460, geo.size.width * 0.86))
                        .accessibilityHidden(true)
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.13))
                        Capsule().fill(LinearGradient(colors: [lime, cyan], startPoint: .leading, endPoint: .trailing))
                            .frame(width: span * 0.53 * (progress || reduceMotion ? 1 : 0.08))
                    }
                    .frame(width: span * 0.53, height: max(3, span * 0.012))
                    Text("READY · SET · PLAY")
                        .font(.system(size: max(8, min(13, span * 0.056)), weight: .heavy))
                        .tracking(1.7)
                        .foregroundStyle(.white.opacity(0.8))
                }
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.65)) { progress = true }
        }
    }
}

struct ScoreReleaseLogContent: View {
    let english: Bool
    private var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0" }
    private var build: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–" }
    private func word(_ de: String, _ en: String) -> String { english ? en : de }

    // New releases are added at the top; older entries remain visible.
    private var releases: [(String, [String])] {
        [
            ("1.0", [
                word("Punkte und UNDO direkt im Match auf dem iPhone; eine Apple Watch ist optional.", "Score and undo directly on the iPhone match screen; Apple Watch is optional."),
                word("Watch-Punkte bleiben bei gesperrtem iPhone lokal erhalten und werden beim Öffnen der App in Reihenfolge verarbeitet.", "Watch points stay on the Watch while iPhone is locked and are processed in order when the app is opened."),
                word("Kurzanleitungen und Versionslogbuch für den ersten App-Store-Stand aktualisiert.", "Quick guides and version history updated for the first App Store version.")
            ]),
            ("0.4.9", [
                word("Satzpause vor der neuen Doppel-Aufstellung, mit vollständigem Countdown.", "Set break before the new doubles lineup, with full countdown."),
                word("Kurzanleitung auf iPhone und Watch in Deutsch und Englisch aktualisiert.", "Updated German and English quick guides on iPhone and Watch."),
                word("Hinweis zur Watch-Anzeige beim Armheben ergänzt.", "Added instructions for displaying the score on wrist raise."),
                word("Kurzanleitung auf zwei A4-Seiten erweitert; deutsche Begriffe Münzwurf und Einspielen in der App.", "Expanded quick guides to two A4 pages; localized German coin toss and warm-up labels.")
            ]),
            ("0.4.8", [
                word("Aufschlag- und Rückschlagsymbole wechseln auch offline auf die richtige Seite.", "Serve and return icons switch to the correct side even when offline.")
            ]),
            ("0.4.7", [
                word("Tennisschläger statt Badminton-Symbol für den Rückschläger.", "Tennis racket instead of the badminton icon for the receiver.")
            ]),
            ("0.4.6", [
                word("Neues Match startet mit 0:0; vorheriger Spielstand bleibt im Archiv.", "New matches start at 0:0; previous scores remain in the archive."),
                word("Einspielen startet sichtbar mit eigener Uhr und Matchstart-Button.", "Warm-up opens a dedicated clock with a start match button.")
            ]),
            ("0.4.5", [
                word("Optionaler Münzwurf und Einschlaguhr vor Matchstart.", "Optional coin toss and warm-up clock before match start."),
                word("Zeitwarnungen bei Einschlagen, Seitenwechsel und Satzpause.", "Timing alerts during warm-up, changeovers and set breaks."),
                word("Abschaltbare Haptik und roter Nachlauf der Einspieluhr.", "Switchable haptics and red warm-up overtime.")
            ]),
            ("0.4.4", [
                word("Kurzanleitung direkt in der App, auch offline.", "In-app quick guide, available offline."),
                word("Startanimation auf iPhone und Apple Watch.", "Launch animation on iPhone and Apple Watch."),
                word("Versionslogbuch mit Buildnummer.", "Version history with build number."),
                word("Watch-Menütitel und Hinweis zur Synchronisierung korrigiert.", "Fixed Watch menu title wrapping and synchronization notice.")
            ]),
            ("0.4.3", [
                word("Externer TestFlight-Betatest.", "External TestFlight beta testing.")
            ]),
            ("0.4.2", [
                word("TestFlight-Teststand für iPhone und Apple Watch.", "TestFlight build for iPhone and Apple Watch.")
            ]),
            ("0.4.1", [
                word("NK4 als eigene Spielart; klarere Seitenwechsel- und No-Ad-Hinweise.", "Dedicated NK4 match format; clearer changeover and No-Ad notices.")
            ]),
            ("0.3.5", [
                word("Überarbeitetes Watch-App-Icon.", "Updated Watch app icon.")
            ]),
            ("0.3.2", [
                word("Lokales Weiterzählen auf der Watch bei Verbindungsunterbrechung.", "Local scoring on the Watch during connection interruptions.")
            ])
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(word("Installierte Version", "Installed version")).font(.caption).foregroundStyle(.secondary)
                Text("\(version) · Build \(build)").font(.headline)
            }
            ForEach(releases.indices, id: \.self) { index in
                let release = releases[index]
                VStack(alignment: .leading, spacing: 6) {
                    Text("v" + release.0).font(.headline)
                        .foregroundStyle(Color(red: 0.76, green: 0.97, blue: 0.31))
                    ForEach(release.1, id: \.self) { item in
                        Text("• " + item).font(.caption)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Divider()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ScoreWatchGuide: View {
    let english: Bool
    private func word(_ de: String, _ en: String) -> String { english ? en : de }
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("TENNILO Score · v" + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")).foregroundStyle(.secondary)
            Text(word("1. Match vorbereiten", "1. Prepare a match")).font(.headline)
            Text(word("Regeln und Namen am iPhone festlegen oder auf der Watch Zahnrad → Neues Match. Das iPhone muss erreichbar sein.", "Set rules and names on iPhone or tap Watch gear → New match. The iPhone must be reachable."))
            Text(word("2. Münzwurf und Einspielen", "2. Coin toss and warm-up")).font(.headline)
            Text(word("Beides optional. Münzwurf: Aufschlag, Rückschlag oder Platzseite wählen. Einspielen: 5 Minuten, Warnung bei 1:00. Nach Ablauf zählt die Uhr rot weiter. Match starten beendet die Uhr jederzeit.", "Both optional. Coin toss: choose serve, receive or an end. Warm-up: 5 minutes, alert at 1:00. Overtime counts up in red. Start match ends warm-up at any time."))
            Text(word("3. Match starten und zählen", "3. Start and score")).font(.headline)
            Text(word("Ersten Aufschläger wählen, falls noch offen. Im Doppel/Mixed auch die Return-Position bestimmen. Nach jedem Ballwechsel das Feld des Punktgewinners antippen. UNDO korrigiert die letzte Aktion.", "Choose the first server if not already selected. In doubles/mixed, also choose the receiving position. Tap the point winner after each rally. UNDO reverses the last action."))
            Text(word("4. Anzeige und Pausen", "4. Score and breaks")).font(.headline)
            Text(word("Ball = Aufschlag, Schläger = Rückschlag im Doppel/Mixed. Links/rechts aus deiner Sicht. Seitenwechsel 90 s (NK4: 60 s), Satzpause 120 s; Warnung bei 30 s. Satzpause abwarten oder antippen, dann neue Aufstellung wählen. Haptik im Menü abschaltbar.", "Ball = server, racket = receiver in doubles/mixed. Left/right from your perspective. Changeovers 90 s (NK4: 60 s), set breaks 120 s; alert at 30 s. Wait or tap to end a set break, then choose the new lineup. Haptics can be disabled in the menu."))
            Text(word("5. Verbindung und Archiv", "5. Connection and archive")).font(.headline)
            Text(word("Orange Zahl: offene Aktionen. Die Watch zählt lokal weiter. Bei offenen Aktionen iPhone-App öffnen; danach beide Spielstände prüfen. Neues Match beginnt bei 0:0; vorherige Matches bleiben im iPhone-Archiv.", "Orange number: pending actions. Watch scoring continues locally. Open the iPhone app if actions are pending; check both scores after syncing. A new match starts at 0:0; previous matches remain in the iPhone archive."))
            Divider()
            Text(word("6. Anzeige beim Armheben", "6. Show score on wrist raise")).font(.headline)
            Text(word("iPhone: Watch-App > Meine Watch > Allgemein > Zur Uhr zurück > TENNILO Score > Eigene > Nach 1 Stunde. Unter Anzeige & Helligkeit Durch Armheben aktivieren einschalten; Theatermodus aus. App vor dem Match öffnen, nach längerer Inaktivität ggf. erneut öffnen.", "iPhone: Watch app > My Watch > General > Return to Clock > TENNILO Score > Custom > After 1 hour. In Display & Brightness enable Wake on Wrist Raise; turn off Theater Mode. Open the app before play and reopen after extended inactivity."))
            Text(word("Vollständige PDF-Anleitung: iPhone → Zahnrad → Kurzanleitung.", "Complete PDF guide: iPhone → gear → Quick guide.")).foregroundStyle(.secondary)
        }
        .font(.caption)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
