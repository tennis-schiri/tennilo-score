// TENNILO Score · original web demo visual structure, native watchOS adaptation
// Copyright (c) 2026 Michael Wiedeck. All rights reserved.
import SwiftUI
import WatchKit
import Combine

private func hex(_ rgb: UInt32) -> Color {
    Color(.sRGB, red: Double((rgb >> 16) & 255) / 255, green: Double((rgb >> 8) & 255) / 255, blue: Double(rgb & 255) / 255)
}
private let midnight = hex(0x0b1220)
private let lime = hex(0xbcf75c)
private let ice = hex(0x7fd6f8)
private let muted = hex(0xa9b9d0)
// Visual source: prototype/index.html, blob 54c8572643bc0b2dde4d56869229e4d6e4367c4b.
// Apple housing: 287 CSS px minus 2 × (8 border + 7 padding) = 257 CSS px.
private enum DemoLook {
    static let canvasWidth: CGFloat = 257
    static let pointInset: CGFloat = 14
    static let pointGap: CGFloat = 4
    static let pointRadius: CGFloat = 26
    static let pointName: CGFloat = 11
    static let pointScore: CGFloat = 57
    static let ownFill = hex(0x25401d)
    static let ownBorder = hex(0x6a9842)
    static let opponentFill = hex(0x14283c)
    static let opponentBorder = hex(0x344a63)
    static let currentSet = hex(0x25394f)
    static let undoBorder = hex(0xd9ff9a)
}
private let menuGradient = LinearGradient(colors: [hex(0x173147), hex(0x091725)], startPoint: .topLeading, endPoint: .bottomTrailing)

// Do not apply a native pressed-state scale, tint or opacity to the score tiles.
private struct StableScoreButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

struct WatchContentView: View {
    @EnvironmentObject private var link: DemoConnectivity
    @Environment(\.scenePhase) private var scenePhase
    @State private var menuOpen = false
    @State private var english = false
    @State private var dismissedFinish: String? = nil
    @State private var dismissedOverlay: Double? = nil
    @State private var menuPage = "Root"
    @State private var phoneAction: String? = nil
    @State private var retirementTeam: Int? = nil
    @State private var fixGamesA = 0
    @State private var fixGamesB = 0
    @State private var fixPointsA = 0
    @State private var fixPointsB = 0
    @State private var fixServer = 0
    @State private var newDraft = WatchNewMatchDraft()
    @State private var newStep = 0
    @AppStorage("tennilo-timer-haptics") private var hapticsEnabled = true
    @State private var warnedTimers = Set<String>()
    @State private var coinWinner: Int? = nil
    @State private var coinSide: String? = nil
    @State private var liveDraft: LiveMatchSettings?
    @State private var liveDraftMatchID: String?
    private var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.4.9" }
    private func word(_ de: String, _ en: String) -> String { english ? en : de }

    var body: some View {
        ZStack {
            midnight.ignoresSafeArea()
            if let deadline = link.snapshot?.presentation?.warmupDeadline {
                TimelineView(.periodic(from: .now, by: 1)) { timeline in
                    warmupScreen(deadline: deadline, now: timeline.date)
                }
            } else if let data = link.snapshot, data.presentation?.matchPrepared != false {
                GeometryReader { geo in
                    // Experimental 0.3.3: measure the expanded screen instead of
                    // offsetting content out of its interactive safe-area bounds.
                    TimelineView(.periodic(from: .now, by: 1)) { timeline in
                        liveMatch(data, width: geo.size.width, height: geo.size.height, now: timeline.date)
                            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                            .transaction { transaction in
                                transaction.animation = nil
                                transaction.disablesAnimations = true
                            }
                    }
                }.ignoresSafeArea(.container, edges: [.top, .bottom])
                    .allowsHitTesting(!menuOpen)
            } else {
                VStack(spacing: 8) {
                    Image("ScoreMark").resizable().scaledToFit().frame(width: 38, height: 38).clipShape(RoundedRectangle(cornerRadius: 9))
                    Text("TENNILO SCORE").font(.system(size: 13, weight: .black)).tracking(1)
                    Text(word("Match anlegen", "Create a match"))
                        .font(.system(size: 11)).multilineTextAlignment(.center).foregroundStyle(muted)
                    Text(link.status).font(.system(size: 9)).foregroundStyle(ice).multilineTextAlignment(.center)
                    if link.snapshot != nil {
                        Button(word("Neues Match", "New match")) { newDraft = WatchNewMatchDraft(); coinWinner = nil; coinSide = nil; newStep = 0; menuPage = "NewMatch"; menuOpen = true }.tint(lime)
                    }
                    Button(word("Erneut abfragen", "Refresh")) { link.requestSnapshot() }.tint(lime)
                    Button { menuPage = "Root"; menuOpen = true } label: { Image(systemName: "gearshape") }.buttonStyle(.plain)
                }.padding(6)
            }
            if menuOpen { menu.background(midnight.ignoresSafeArea()).zIndex(20) }
        }
        .preferredColorScheme(.dark)
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { now in checkWarnings(now) }
        .alert("TENNILO Score", isPresented: Binding(get: { link.settingsMessage != nil }, set: { if !$0 { link.clearSettingsMessage() } })) {
            Button("OK") { link.clearSettingsMessage() }
        } message: { Text(link.settingsMessage ?? "") }
        .onChange(of: link.snapshot?.matchID) { old, new in
            if old != new { liveDraft = nil; liveDraftMatchID = nil; menuOpen = false; menuPage = "Root"; dismissedFinish = nil; dismissedOverlay = nil }
        }
        .onAppear { if let language = link.snapshot?.presentation?.english { english = language }; link.requestSnapshot() }
        .onChange(of: scenePhase) { _, phase in if phase == .active { link.requestSnapshot() } }
        .onChange(of: link.snapshot?.state.finished) { _, finished in if finished == false { dismissedFinish = nil } }
        .onChange(of: link.snapshot?.presentation?.english) { _, language in if let language { english = language } }
    }

    // Same order as the demo: phase, set table, side-change hint, two score tiles, footer.
    private func liveMatch(_ data: DemoSnapshot, width: CGFloat, height: CGFloat, now: Date) -> some View {
        let s = data.state
        let p = data.presentation
        let scale = width / DemoLook.canvasWidth
        // The system clock already occupies the CSS top inset. Use the remaining
        // safe height for the reference layout; reserve the footer before sizing points.
        let gap: CGFloat = 1.5
        // Fixed slots: neither the side-change message nor a pending command
        // may change the score tile or footer position.
        let topInset: CGFloat = 6
        let topControlsHeight: CGFloat = 24
        let phaseHeight: CGFloat = 20
        let tableHeight: CGFloat = 39
        let footerHeight: CGFloat = 29
        let bottomInset: CGFloat = 12
        let hint = p?.sideHint ?? ""
        let showPending = link.pendingCount > 0 || link.status.contains("nicht erreichbar")
        // Extra breathing room after the set table; subtract it from tile height
        // so the footer and bottom safe-area clearance remain unchanged.
        let scoreToTilesInset: CGFloat = 5
        let gaps = gap * 4 + scoreToTilesInset
        let tileHeight = max(1, height - topInset - topControlsHeight - phaseHeight - tableHeight - footerHeight - bottomInset - gaps)
        let tileWidth = max(1, (width - 2 * max(5, 9 * scale) - DemoLook.pointGap * scale) / 2)
        let phase = p?.phaseStyle.contains("rest") == true && p?.restTime != nil
            ? (p?.restTitle ?? "SEITENWECHSEL").replacingOccurrences(of: "\n", with: " ") + " · " + (restClock(data, now: now) ?? "00:00")
            : p?.phase ?? fallbackPhase(data)
        let phaseText = !hint.isEmpty && !(p?.phaseStyle.contains("rest") ?? false) ? hint : phase
        return ZStack {
            VStack(spacing: gap) {
                HStack(spacing: 4) {
                    Text(clock(data, now: now)).font(.system(size: 11, weight: .semibold)).monospacedDigit().foregroundStyle(hex(0xb5c5d8))
                        .lineLimit(1).minimumScaleFactor(0.65).frame(maxWidth: 49, alignment: .leading)
                    Button { menuPage = "Root"; menuOpen = true } label: {
                        Image(systemName: "gearshape").font(.system(size: 15, weight: .regular)).foregroundStyle(hex(0xbde8ff))
                            .frame(width: 29, height: topControlsHeight).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityLabel(word("Menü", "Menu"))
                }.frame(maxWidth: max(1, width * 0.52 - 18), alignment: .leading)
                    .padding(.leading, 18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: topControlsHeight)
                phaseLabel(phaseText, style: (p?.phaseStyle ?? "") + (restWarning(data, now: now) ? " warning" : ""), scale: scale).frame(height: phaseHeight, alignment: .center)
                setTable(data, scale: scale).frame(height: tableHeight).padding(.horizontal, 12 * scale)
                    .padding(.bottom, scoreToTilesInset)
                HStack(spacing: DemoLook.pointGap * scale) {
                    ForEach(0..<2, id: \.self) { side in
                        pointTile(data, side: side, width: tileWidth, height: tileHeight, scale: scale)
                    }
                }.frame(height: tileHeight)
                HStack(spacing: 9 * scale) {
                    Button { link.press("undo") } label: {
                        HStack(spacing: 3 * scale) {
                            Text("UNDO").font(.system(size: 10, weight: .black)).tracking(0.18)
                        }.foregroundStyle(hex(0x121b08)).frame(width: max(65, 72 * scale), height: 25)
                            .background(lime, in: RoundedRectangle(cornerRadius: 9 * scale))
                            .overlay { RoundedRectangle(cornerRadius: 9 * scale).stroke(DemoLook.undoBorder, lineWidth: scale) }
                            .frame(minWidth: 44, minHeight: footerHeight).contentShape(Rectangle())
                    }.buttonStyle(StableScoreButtonStyle()).disabled(!(p?.canUndo ?? (s.pointCount > 0))).opacity((p?.canUndo ?? (s.pointCount > 0)) ? 1 : 0.4)

                }.frame(maxWidth: .infinity).frame(height: footerHeight)
                    // Status is an overlay, not another layout row. The main controls
                    // stay centered even while acknowledgement is pending.
                    .overlay(alignment: .trailing) {
                        if showPending {
                            Button { link.forceRefresh() } label: {
                                Group {
                                    if link.pendingCount > 0 {
                                        Text(link.pendingCount > 99 ? "99+" : String(link.pendingCount))
                                            .font(.system(size: 8, weight: .heavy)).foregroundStyle(.orange)
                                    } else { Circle().fill(Color.orange).frame(width: 6, height: 6) }
                                }.frame(width: 18, height: footerHeight).contentShape(Rectangle())
                            }.buttonStyle(StableScoreButtonStyle())
                                .accessibilityLabel(link.pendingCount > 0 ? "\(link.pendingCount) " + word("offene Aktionen", "pending actions") : word("Letzten Stand prüfen", "Check last score"))
                                .padding(.trailing, 3)
                        }
                    }
            }.padding(.top, topInset).padding(.bottom, bottomInset)
                .frame(width: width, height: height, alignment: .top)
            Group {
            if p?.restLimit == 120, let until = p?.restUntil, now.timeIntervalSince1970 < until, dismissedOverlay != until {
                overlay(title: p?.restTitle ?? word("SATZPAUSE", "SET BREAK"), detail: word("Pause läuft", "Break in progress"), timer: restClock(data, now: now), colors: [hex(0x14273a), hex(0x0a1725)], command: "dismissRest", until: until, setBreak: true, warning: restWarning(data, now: now))
            } else if s.awaitingServe, let choices = p?.firstServeChoices {
                selection(title: p?.firstServeTitle ?? word("WER SCHLÄGT ZUERST AUF?", "WHO SERVES FIRST?"), subtitle: p?.firstServeDescription ?? word("Zum Starten des Matches auswählen", "Select to start the match"), choices: p?.firstServeNames ?? choices, labels: p?.firstServeLabels ?? [], commands: ["firstServeA", "firstServeB"], setup: false, back: false)
            } else if s.setupPending, let choices = p?.setupChoices {
                selection(title: p?.setupTitle ?? "AUFSTELLUNG", subtitle: p?.setupStep ?? "", choices: p?.setupNames ?? choices, labels: p?.setupLabels ?? [], commands: ["setupChoice0", "setupChoice1"], setup: true, back: p?.setupBackVisible ?? false, perspective: p?.setupPerspective ?? word("Blickrichtung: zum Netz ↑", "Facing the net ↑"))
            } else if s.finished && p?.finishDismissed != true && dismissedFinish != data.matchID {
                finish(data)
            } else if let until = p?.decisionUntil, now.timeIntervalSince1970 < until, dismissedOverlay != until {
                overlay(title: word("ENTSCHEIDUNGSPUNKT", "DECIDING POINT"), detail: p?.decisionMessage ?? "", timer: nil, colors: [hex(0x29415a), hex(0x101c2e)], command: "dismissDecision", until: until)
            } else if let until = p?.restUntil, now.timeIntervalSince1970 < until, dismissedOverlay != until {
                overlay(title: p?.restTitle ?? "SEITENWECHSEL", detail: p?.restTime != nil ? word("Pause läuft", "Break in progress") : "", timer: restClock(data, now: now), colors: [hex(0x14273a), hex(0x0a1725)], command: "dismissRest", until: until)
            }
            }.padding(.top, 30)
        }
    }

    private func phaseLabel(_ phase: String, style: String, scale: CGFloat) -> some View {
        let foreground: Color = style.contains("warning") ? .red : style.contains("matchball") ? hex(0xfff5c1) : style.contains("setball") ? hex(0xd6ff8f) : style.contains("noad") ? hex(0xffe2a1) : style.contains("rest") ? hex(0xbce7ff) : style.contains("deuce") ? hex(0x9fb2c8) : muted
        let background: Color = style.contains("matchball") ? hex(0x74510c) : style.contains("setball") ? hex(0x26391c) : style.contains("noad") ? hex(0x59401b) : style.contains("rest") ? hex(0x183c54) : .clear
        return Text(phase).font(.system(size: 11, weight: style.contains("deuce") ? .bold : .heavy)).tracking(0.15).foregroundStyle(foreground)
            .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity).frame(height: 20).background(background, in: RoundedRectangle(cornerRadius: 7)).padding(.horizontal, 12 * scale)
    }

    private func setTable(_ data: DemoSnapshot, scale: CGFloat) -> some View {
        let p = data.presentation
        let n = min(5, max(1, p?.columns.count ?? data.config.sets))
        // watchSetTable() in the demo uses 23px for normal sets and 41px for TB/MTB.
        let rawWidths = (0..<n).map { i in
            let col = item(p?.columns ?? [], i, fallback: String(i + 1))
            return CGFloat(col.contains("TB") ? 41 : 23) * scale
        }
        let spacing = CGFloat(n >= 5 ? 1 : 3) * scale
        // Preserve the name column even if five sets all have tie-break markers.
        let columnBudget = (DemoLook.canvasWidth - 24 - 48) * scale - CGFloat(n) * spacing
        let compression = min(1, columnBudget / max(1, rawWidths.reduce(0, +)))
        let widths = rawWidths.map { $0 * compression }
        return VStack(spacing: 0) {
            HStack(spacing: spacing) {
                Spacer(minLength: 0)
                ForEach(0..<n, id: \.self) { i in
                    Text(item(p?.columns ?? [], i, fallback: String(i + 1)))
                        .font(.system(size: 10, weight: .heavy)).foregroundStyle(hex(0x8fa6bb))
                        .lineLimit(1).minimumScaleFactor(0.55).frame(width: widths[i])
                }
            }.frame(height: 11)
            ForEach(0..<2, id: \.self) { team in
                HStack(spacing: spacing) {
                    Text(teamName(data.config, team)).font(.system(size: 11, weight: .black)).foregroundStyle(hex(0xaec6da))
                        .lineLimit(1).truncationMode(.tail).frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(0..<n, id: \.self) { i in
                        let val = item(p?.rows.indices.contains(team) == true ? p!.rows[team] : [], i, fallback: fallbackSet(data, team: team, index: i))
                        let style = item(p?.cellStyles.indices.contains(team) == true ? p!.cellStyles[team] : [], i, fallback: i == data.state.completed.count ? "current" : "")
                        let main = item(p?.setMain?.indices.contains(team) == true ? p!.setMain![team] : [], i, fallback: val)
                        let tie = item(p?.setTieBreak?.indices.contains(team) == true ? p!.setTieBreak![team] : [], i, fallback: "")
                        HStack(alignment: .firstTextBaseline, spacing: 1) {
                            Text(main).font(.system(size: CGFloat(n >= 5 ? 11 : 13), weight: .heavy))
                                .foregroundStyle(style == "win" ? hex(0xcaff79) : style == "loss" ? hex(0xffb3aa) : style == "empty" ? hex(0x58718a) : style == "current" ? .white : hex(0xdbe7f3))
                            if !tie.isEmpty { Text(tie).font(.system(size: 9, weight: .black)).foregroundStyle(ice) }
                        }.monospacedDigit().lineLimit(1).minimumScaleFactor(0.65).frame(width: widths[i], height: 14)
                            .background(style == "current" ? DemoLook.currentSet : Color.clear, in: RoundedRectangle(cornerRadius: 4 * scale))
                            .accessibilityLabel(main + (tie.isEmpty ? "" : word(", Tiebreak ", ", tie-break ") + tie))
                    }
                }.frame(height: 14)
            }
        }
    }

    private func pointTile(_ data: DemoSnapshot, side: Int, width: CGFloat, height: CGFloat, scale: CGFloat) -> some View {
        let s = data.state, p = data.presentation
        let name = item(p?.names ?? [], side, fallback: teamName(data.config, side))
        let points = item(p?.scores ?? [], side, fallback: pointText(s, side))
        let radius = DemoLook.pointRadius * scale
        // Match flex-direction:column; justify-content:center in the original CSS.
        // Scale the interior only if a real watch has less available vertical space.
        let innerScale = min(1, max(0.1, height / 70))
        let nameHeight = 22 * innerScale
        let scoreSize = min(48, max(38, DemoLook.pointScore * scale)) * innerScale
        let fill = side == 0 ? DemoLook.ownFill : DemoLook.opponentFill
        let border = side == 0 ? DemoLook.ownBorder : DemoLook.opponentBorder
        return Button { link.press(side == 0 ? "pointA" : "pointB") } label: {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    playerRoleIcon(item(p?.leftIcons ?? [], side, fallback: ""), scale: innerScale)
                    Text(name).font(.system(size: 12 * innerScale, weight: .heavy)).lineLimit(2).minimumScaleFactor(0.65).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                    playerRoleIcon(item(p?.rightIcons ?? [], side, fallback: s.server == side && !s.finished ? "🎾" : ""), scale: innerScale)
                }.frame(height: nameHeight)
                Text(points).contentTransition(.identity).font(.system(size: scoreSize, weight: .black)).monospacedDigit().tracking(-0.07 * scoreSize)
                    .lineLimit(1).minimumScaleFactor(0.55)
                    .frame(height: 48 * innerScale)
            }.padding(.horizontal, 2 * scale).frame(width: width, height: height, alignment: .center)
                .foregroundStyle(.white)
                .background(fill, in: RoundedRectangle(cornerRadius: radius, style: .circular))
                .overlay { RoundedRectangle(cornerRadius: radius, style: .circular).strokeBorder(border, lineWidth: scale) }
                .contentShape(RoundedRectangle(cornerRadius: radius, style: .circular))
        }.buttonStyle(StableScoreButtonStyle()).frame(width: width, height: height).disabled(s.finished || s.awaitingServe || s.setupPending)
            .accessibilityLabel(word("Punkt für ", "Point for ") + name + ", " + points)
    }

    @ViewBuilder private func playerRoleIcon(_ symbol: String, scale: CGFloat) -> some View {
        if symbol == "🏸" || symbol == "returnRacket" {
            Image(systemName: "tennis.racket")
                .resizable().scaledToFit().foregroundStyle(ice)
                .frame(width: 13 * scale, height: 15 * scale)
                .accessibilityLabel(word("Rückschlag", "Return"))
        } else {
            Text(symbol).font(.system(size: 12 * scale)).frame(width: 13 * scale)
        }
    }

    private func selection(title: String, subtitle: String, choices: [String], labels: [String], commands: [String], setup: Bool, back: Bool, perspective: String = "") -> some View {
        VStack(spacing: 5) {
            if setup {
                Text(subtitle).font(.system(size: 10, weight: .heavy)).foregroundStyle(lime).multilineTextAlignment(.center)
            }
            Text(title).font(.system(size: 15, weight: .black)).foregroundStyle(setup ? .white : hex(0xd6f7ff)).multilineTextAlignment(.center).minimumScaleFactor(0.65)
            Text(setup ? perspective : subtitle).font(.system(size: 10)).foregroundStyle(muted).multilineTextAlignment(.center)
            if setup {
                HStack(spacing: 6) { ForEach(0..<min(choices.count, commands.count), id: \.self) { i in selectionButton(choices, labels, commands, index: i, setup: true) } }
                    .frame(maxHeight: .infinity)
                Button { link.press("setupBack") } label: { Text(word("↶ Zurück", "↶ Back")).font(.system(size: 11)).foregroundStyle(hex(0xc9d7e5)).frame(maxWidth: .infinity, minHeight: 25) }
                    .buttonStyle(.plain).opacity(back ? 1 : 0).disabled(!back)
            } else {
                ForEach(0..<min(choices.count, commands.count), id: \.self) { i in selectionButton(choices, labels, commands, index: i, setup: false) }
            }
        }.padding(9).frame(maxWidth: .infinity, maxHeight: .infinity).background(midnight)
    }

    private func selectionButton(_ choices: [String], _ labels: [String], _ commands: [String], index: Int, setup: Bool) -> some View {
        Button { link.press(commands[index]) } label: {
            VStack(spacing: 3) {
                let label = item(labels, index, fallback: "")
                if !label.isEmpty { Text(label).font(.system(size: 9, weight: .heavy)).foregroundStyle(hex(0xc9e6c0)) }
                Text(choices[index]).font(.system(size: 12, weight: .heavy)).lineLimit(3).minimumScaleFactor(0.7).multilineTextAlignment(.center)
            }.foregroundStyle(hex(0xf2f9ff)).padding(4).frame(maxWidth: .infinity, minHeight: 36, maxHeight: setup ? .infinity : nil)
                .background(setup ? hex(0x203b31) : hex(0x203c52), in: RoundedRectangle(cornerRadius: setup ? 13 : 10))
                .overlay { RoundedRectangle(cornerRadius: setup ? 13 : 10).stroke(setup ? hex(0x6b9d64) : ice, lineWidth: 1) }
        }.buttonStyle(StableScoreButtonStyle())
    }

    private func overlay(title: String, detail: String, timer: String?, colors: [Color], command: String, until: Double, setBreak: Bool = false, warning: Bool = false) -> some View {
        Button {
            dismissedOverlay = until
            link.press(command)
        } label: {
            VStack(spacing: 8) {
                Text(title).font(.system(size: 16, weight: .black)).foregroundStyle(timer != nil || command == "dismissRest" ? hex(0xbce7ff) : hex(0xd9ff9a)).multilineTextAlignment(.center)
                if let timer { Text(timer).font(.system(size: 35, weight: .black)).monospacedDigit().foregroundStyle(warning ? Color.red : Color.white) }
                if !detail.isEmpty { Text(detail).font(.system(size: command == "dismissRest" ? 10 : 13, weight: .bold)).foregroundStyle(command == "dismissRest" ? hex(0x8db9d1) : .white).multilineTextAlignment(.center) }
                Text(setBreak ? word("Weiter zum nächsten Satz", "Continue to next set") : word("Zum Schließen tippen", "Tap to dismiss")).font(.system(size: 9)).foregroundStyle(muted)
            }.padding(8).frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
        }.buttonStyle(.plain)
    }

    private func finish(_ data: DemoSnapshot) -> some View {
        Button { dismissedFinish = data.matchID; link.press("dismissFinish") } label: {
            VStack(spacing: 5) {
                Text(word("MATCH BEENDET", "MATCH OVER")).font(.system(size: 10, weight: .black)).foregroundStyle(ice)
                Text(word("🏆 SIEGER", "🏆 WINNER")).font(.system(size: 15, weight: .black)).foregroundStyle(hex(0xd6ff95))
                Text(data.presentation?.finishWinner ?? data.state.winner.map { teamName(data.config, $0) } ?? "–").font(.system(size: 15, weight: .black))
                if let reason = data.presentation?.finishReason, !reason.isEmpty { Text(reason).font(.system(size: 10)) }
                Text(data.presentation?.finishResult ?? data.state.completed.map { "\(value($0, 0)):\(value($0, 1))" }.joined(separator: " ")).font(.system(size: 12, weight: .bold))
                Text(data.presentation?.finishDuration ?? "").font(.system(size: 11, weight: .bold)).foregroundStyle(ice)
                Text(word("Zum Schließen tippen", "Tap to dismiss")).font(.system(size: 9)).foregroundStyle(muted)
            }.multilineTextAlignment(.center).padding(5).frame(maxWidth: .infinity, maxHeight: .infinity).background(menuGradient)
        }.buttonStyle(.plain)
    }

    private var menu: some View {
        ScrollView {
            VStack(spacing: 7) {
                HStack(spacing: 4) {
                    Button { menuBack() } label: { Text("‹").font(.system(size: 20)).frame(width: 29, height: 29) }
                        .buttonStyle(.plain).background(hex(0x234058), in: RoundedRectangle(cornerRadius: 8)).opacity(menuPage == "Root" ? 0 : 1).disabled(menuPage == "Root")
                    Text(menuTitle).font(.system(size: 13, weight: .heavy))
                        .lineLimit(2).minimumScaleFactor(0.65)
                        .multilineTextAlignment(.center).frame(maxWidth: .infinity)
                    Button { menuOpen = false } label: { Text("✕").font(.system(size: 17)).frame(width: 29, height: 29) }
                        .buttonStyle(.plain).background(hex(0x234058), in: RoundedRectangle(cornerRadius: 8))
                }
                menuContent
            }.padding(.horizontal, 8).padding(.bottom, 8)
        }.id(menuPage).frame(maxWidth: .infinity, maxHeight: .infinity).background(menuGradient)
            .alert(phoneAction ?? "", isPresented: Binding(get: { phoneAction != nil }, set: { if !$0 { phoneAction = nil } })) {
                Button("OK") { phoneAction = nil }
            } message: { Text(word("Diese Aktion ist im aktuellen Spielstand nicht möglich.", "This action is unavailable at the current score.")) }
    }

    private var menuTitle: String {
        switch menuPage {
        case "NewMatch": return word("Neues Match", "New match")
        case "LiveSettings": return word("Match-\nEinstellungen", "Match\nsettings")
        case "Correction": return word("Spielstand korrigieren", "Correct score")
        case "Retirement": return word("Aufgabe", "Retirement")
        case "RetirementConfirm": return word("Aufgabe bestätigen", "Confirm retirement")
        case "Legal": return word("Rechtliches", "Legal")
        case "Imprint": return word("Impressum", "Imprint")
        case "Privacy": return word("Datenschutz", "Privacy")
        case "Notice": return word("Testhinweise", "Demo notices")
        case "Guide": return word("Kurzanleitung", "Quick guide")
        case "Versions": return word("Versionslogbuch", "Version history")
        case "About": return word("Über die Demo", "About the demo")
        case "Connection": return word("Verbindungsstatus", "Connection status")
        default: return word("Menü", "Menu")
        }
    }
    private func menuBack() {
        if menuPage == "NewMatch" && newStep > 0 { newStep -= 1; return }
        if ["Imprint", "Privacy", "Notice"].contains(menuPage) { menuPage = "Legal" }
        else if menuPage == "RetirementConfirm" { menuPage = "Retirement" }
        else { menuPage = "Root" }
    }
    @ViewBuilder private var menuContent: some View {
        switch menuPage {
        case "NewMatch":
            newMatchFields
        case "LiveSettings":
            liveSettingsFields
        case "Correction":
            correctionFields
        case "Retirement", "RetirementConfirm":
            retirementFields
        case "Legal":
            menuRow(word("Impressum", "Imprint")) { menuPage = "Imprint" }
            menuRow(word("Datenschutz", "Privacy")) { menuPage = "Privacy" }
            menuRow(word("Testhinweise", "Demo notices")) { menuPage = "Notice" }
        case "Imprint":
            Text(word("Anbieter gemäß § 5 DDG", "Provider pursuant to § 5 DDG")).font(.system(size: 11, weight: .heavy))
            Text("Tennis-Schiri\nMichael Wiedeck\nHauptstraße 129\n15366 Neuenhagen bei Berlin\n" + word("Deutschland", "Germany")).font(.system(size: 11)).foregroundStyle(hex(0xd5e6f0))
            Link(word("Vollständiges Impressum ↗", "Full imprint ↗"), destination: URL(string: english ? "https://tennilo.de/en/imprint.html" : "https://tennilo.de/impressum.html")!).font(.system(size: 11)).foregroundStyle(hex(0xd0fa99))
        case "Privacy":
            Text(word("Matchdaten werden lokal gespeichert und zwischen gekoppeltem iPhone und Watch übertragen. Eine TENNILO-Cloud-Synchronisierung ist nicht Bestandteil dieses Teststands.", "Match data is stored locally and exchanged between the paired iPhone and Watch. TENNILO cloud synchronization is not part of this test build.")).font(.system(size: 11)).foregroundStyle(hex(0xd5e6f0))
            Link(word("Datenschutz bei TENNILO ↗", "TENNILO privacy policy ↗"), destination: URL(string: english ? "https://tennilo.de/en/privacy.html" : "https://tennilo.de/datenschutz.html")!).font(.system(size: 11)).foregroundStyle(hex(0xd0fa99))
        case "Notice":
            Text(word("Native Testversion. Punktstände und Regeln bitte unabhängig prüfen. Nicht als alleinige Anzeige bei offiziellen Matches nutzen.", "Native test build. Verify scores and rules independently. Do not use as the sole record for official matches.")).font(.system(size: 11)).foregroundStyle(hex(0xd5e6f0))
            Text("© 2026 TENNILO · Michael Wiedeck").font(.system(size: 10))
        case "Guide":
            ScoreWatchGuide(english: english)
        case "Versions":
            ScoreReleaseLogContent(english: english)
        case "About":
            Text("TENNILO Score · v\(version)").font(.system(size: 11, weight: .heavy))
            Text(word("Original-Demo-Zähllogik auf dem iPhone. Native Watch-Anzeige.", "Original demo scoring engine on iPhone. Native Watch display.")).font(.system(size: 11)).foregroundStyle(hex(0xd5e6f0))
            menuRow(english ? "DE / EN · EN" : "DE / EN · DE") { link.press(english ? "language:de" : "language:en") }
            Link("tennilo.de ↗", destination: URL(string: "https://tennilo.de")!).font(.system(size: 11)).foregroundStyle(hex(0xd0fa99))
        case "Connection":
            Text(link.status).font(.system(size: 10)).foregroundStyle(ice)
            Text(link.diagnostic).font(.system(size: 9, design: .monospaced)).foregroundStyle(muted)
            if let message = link.lastMessage { Text(message).font(.system(size: 9)).foregroundStyle(.orange) }
            Text(word("Offene Aktionen: ", "Pending actions: ") + String(link.pendingCount)).font(.system(size: 10))
            if link.rejectedCount > 0 { Text(word("Gesicherte Konfliktaktionen: ", "Saved conflicting actions: ") + String(link.rejectedCount)).font(.system(size: 10)).foregroundStyle(.orange) }
            menuRow(word("Spielstand erneut abfragen", "Refresh score")) { link.forceRefresh() }
        default:
            menuRow(word("Neues Match", "New match")) {
                guard let data = link.snapshot, data.state.finished || data.state.awaitingServe || (data.state.pointCount == 0 && data.state.games.allSatisfy { $0 == 0 } && data.state.points.allSatisfy { $0 == 0 } && data.state.completed.isEmpty) else {
                    phoneAction = word("Neues Match", "New match"); return
                }
                newDraft = WatchNewMatchDraft(); coinWinner = nil; coinSide = nil; newStep = 0; menuPage = "NewMatch"
            }
            if let data = link.snapshot, let token = data.presentation?.liveSettingsToken, !data.state.awaitingServe, !data.state.finished {
                menuRow(word("Match-Einstellungen", "Match settings")) {
                    liveDraft = LiveMatchSettings(config: data.config, token: token)
                    liveDraftMatchID = data.matchID
                    menuPage = "LiveSettings"
                }
            }
            menuRow(word("Spielstand korrigieren", "Correct score")) {
                if let s = link.snapshot?.state, !s.awaitingServe, !s.finished, !s.tb, !s.mtb, !s.setupPending {
                    fixGamesA = value(s.games, 0); fixGamesB = value(s.games, 1)
                    fixPointsA = min(4, value(s.points, 0)); fixPointsB = min(4, value(s.points, 1)); fixServer = s.server; menuPage = "Correction"
                } else { phoneAction = word("Spielstand korrigieren", "Correct score") }
            }
            menuRow(word("Aufschlag wechseln", "Change server")) {
                if link.snapshot?.config.mode == "single", link.snapshot?.state.awaitingServe == false, link.snapshot?.state.finished == false { link.press("swapServe"); menuOpen = false }
                else { phoneAction = word("Aufschlag wechseln", "Change server") }
            }
            menuRow(word("Match wegen Aufgabe beenden", "End match by retirement"), danger: true) {
                if let s = link.snapshot?.state, !s.awaitingServe, !s.finished { retirementTeam = nil; menuPage = "Retirement" }
                else { phoneAction = word("Match wegen Aufgabe beenden", "End match by retirement") }
            }
            Toggle(word("Haptik", "Haptics"), isOn: $hapticsEnabled).font(.system(size: 12))
            menuRow(word("Kurzanleitung", "Quick guide")) { menuPage = "Guide" }
            menuRow(word("Versionslogbuch", "Version history")) { menuPage = "Versions" }
            menuRow(word("Rechtliches", "Legal information")) { menuPage = "Legal" }
            menuRow(word("Über die Demo", "About the demo") + " · v" + version) { menuPage = "About" }
            menuRow(word("Verbindungsstatus", "Connection status")) { menuPage = "Connection" }
        }
    }
    private var newMatchSteps: [String] {
        var steps = ["mode", "nameA"]
        if newDraft.mode != "single" && newDraft.mode != "nk4" { steps.append("partnerA") }
        steps.append("nameB")
        if newDraft.mode != "single" && newDraft.mode != "nk4" { steps.append("partnerB") }
        if newDraft.mode == "nk4" { return steps + ["first", "review"] }
        steps += ["sets", "games", "tb", "deuce"]
        if newDraft.sets != 1 { steps.append("final") }
        return steps + ["tbEnds", "first", "review"]
    }
    private var newMatchFields: some View {
        let steps = newMatchSteps
        let index = min(newStep, steps.count - 1)
        let step = steps[index]
        return VStack(alignment: .leading, spacing: 7) {
            Text(word("SCHRITT", "STEP") + " \(index + 1) / \(steps.count)")
                .font(.system(size: 10, weight: .heavy)).foregroundStyle(lime)
            ProgressView(value: Double(index + 1), total: Double(steps.count)).tint(lime)
            newMatchStepContent(step)
            if step == "review" {
                menuRow(word("MÜNZWURF", "COIN TOSS") + " · " + word("optional", "optional")) { coinWinner = Int.random(in: 0...1); coinSide = nil; newDraft.coinNote = nil }
                coinChoices
                menuRow(word("EINSPIELEN", "WARM-UP") + " · 5:00 · " + word("optional", "optional")) { sendDraft(warmup: true) }.disabled(link.pendingCount > 0)
                menuRow(word("Match starten", "Start match"), primary: true) { sendDraft(warmup: false) }.disabled(link.pendingCount > 0)
            } else {
                menuRow(word("Weiter", "Next"), primary: true) { newStep = min(index + 1, newMatchSteps.count - 1) }
                    .disabled(!validNewMatchStep(step))
            }
        }.id(step)
    }

    private func sendDraft(warmup: Bool) {
        var draft = newDraft
        draft.applyNK4Rules()
        draft.warmup = warmup
        guard let bytes = try? JSONEncoder().encode(draft), let json = String(data: bytes, encoding: .utf8) else { return }
        if link.press("newMatch:" + json) { menuOpen = false }
    }

    private func recordCoin(first: Int, note: String) {
        newDraft.first = first
        newDraft.coinNote = note
        coinWinner = nil
        coinSide = nil
    }

    @ViewBuilder private var coinChoices: some View {
        if let winner = coinWinner {
            let name = newTeamName(winner)
            let other = newTeamName(1 - winner)
            Text(word("Münzwurf: ", "Coin toss: ") + name).font(.caption).foregroundStyle(lime)
            if let side = coinSide {
                menuRow(other + ": " + word("Aufschlag", "Serve")) {
                    recordCoin(first: 1 - winner, note: name + ": " + side + " · " + other + ": " + word("Aufschlag", "Serve"))
                }
                menuRow(other + ": " + word("Rückschlag", "Receive")) {
                    recordCoin(first: winner, note: name + ": " + side + " · " + other + ": " + word("Rückschlag", "Receive"))
                }
            } else {
                menuRow(word("Aufschlag", "Serve")) { recordCoin(first: winner, note: name + ": " + word("Aufschlag", "Serve")) }
                menuRow(word("Rückschlag", "Receive")) { recordCoin(first: 1 - winner, note: name + ": " + word("Rückschlag", "Receive")) }
                menuRow(word("Linke Platzseite", "Left end")) { coinSide = word("Linke Platzseite", "Left end") }
                menuRow(word("Rechte Platzseite", "Right end")) { coinSide = word("Rechte Platzseite", "Right end") }
            }
            menuRow(word("Überspringen", "Skip")) { coinWinner = nil; coinSide = nil }
        } else if let note = newDraft.coinNote {
            Text(note).font(.caption2).foregroundStyle(ice)
        }
    }

    private func warmupScreen(deadline: Double, now: Date) -> some View {
        let left = Int(ceil(deadline - now.timeIntervalSince1970))
        let seconds = abs(left)
        return VStack(spacing: 8) {
            HStack {
                Text(word("EINSPIELEN", "WARM-UP")).font(.headline)
                Spacer()
                Button { menuPage = "Root"; menuOpen = true } label: { Image(systemName: "gearshape") }.buttonStyle(.plain)
            }
            Text((left < 0 ? "+" : "") + String(format: "%02d:%02d", seconds / 60, seconds % 60))
                .font(.system(size: 38, weight: .black)).monospacedDigit()
                .foregroundStyle(left <= 60 ? Color.red : lime)
            if left <= 0 { Text(word("Zeit überschritten", "Time exceeded")).font(.caption2).foregroundStyle(.red) }
            menuRow(word("Match starten", "Start match"), primary: true) { link.press("startWarmupMatch") }
                .disabled(link.pendingCount > 0)
        }.padding(9)
    }

    private func restWarning(_ data: DemoSnapshot, now: Date) -> Bool {
        guard let start = data.presentation?.restStartedAt, let limit = data.presentation?.restLimit else { return false }
        return Double(limit) - (now.timeIntervalSince1970 - start) <= 30
    }

    private func checkWarnings(_ now: Date) {
        guard let data = link.snapshot, let p = data.presentation else { return }
        let current = now.timeIntervalSince1970
        if let deadline = p.warmupDeadline {
            warnOnce(key: "warm:\(deadline)", left: deadline - current, threshold: 60)
        } else if let start = p.restStartedAt, let limit = p.restLimit, !data.state.finished {
            warnOnce(key: "rest:\(data.matchID):\(start)", left: start + Double(limit) - current, threshold: 30)
        }
    }

    private func warnOnce(key: String, left: Double, threshold: Double) {
        guard left > 0, left <= threshold, !warnedTimers.contains(key) else { return }
        warnedTimers.insert(key)
        if hapticsEnabled { WKInterfaceDevice.current().play(.notification) }
    }

    private func validNewMatchStep(_ step: String) -> Bool {
        let value: String
        switch step {
        case "nameA": value = newDraft.names[0]
        case "nameB": value = newDraft.names[1]
        case "partnerA": value = newDraft.partners[0]
        case "partnerB": value = newDraft.partners[1]
        default: return true
        }
        let name = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return !name.isEmpty && name.utf16.count <= 18
    }
    private func newTeamName(_ side: Int) -> String {
        (newDraft.mode == "single" || newDraft.mode == "nk4") ? newDraft.names[side] : newDraft.names[side] + " / " + newDraft.partners[side]
    }
    @ViewBuilder private func newMatchStepContent(_ step: String) -> some View {
        switch step {
        case "mode":
            liveField(word("Matchart", "Match type")) {
                Picker(word("Matchart", "Match type"), selection: $newDraft.mode) {
                    Text(word("Einzel", "Singles")).tag("single"); Text("NK4").tag("nk4"); Text(word("Doppel", "Doubles")).tag("double"); Text("Mixed").tag("mixed")
                }.labelsHidden().onChange(of: newDraft.mode) { _, _ in newDraft.applyNK4Rules() }
            }
        case "nameA", "nameB":
            let side = step == "nameA" ? 0 : 1
            liveField(word("Spieler", "Player") + (side == 0 ? " A" : " B")) { TextField(word("Name", "Name"), text: $newDraft.names[side]) }
            if newDraft.mode == "mixed" {
                liveField(word("Geschlecht", "Gender")) { Picker("M/W", selection: $newDraft.genders[side]) { Text("M").tag("m"); Text("W").tag("w") }.labelsHidden() }
            }
        case "partnerA", "partnerB":
            let side = step == "partnerA" ? 0 : 1
            liveField(word("Partner", "Partner") + (side == 0 ? " A" : " B")) { TextField(word("Name", "Name"), text: $newDraft.partners[side]) }
            if newDraft.mode == "mixed" {
                Text(word("Geschlecht automatisch: ", "Automatic gender: ") + (newDraft.genders[side] == "m" ? "W" : "M")).font(.system(size: 10)).foregroundStyle(muted)
            }
        case "sets":
            liveField(word("Matchformat", "Match format")) { Picker("Format", selection: $newDraft.sets) { Text(word("1 Satz", "1 set")).tag(1); Text(word("2 Gewinnsätze", "Best of 3")).tag(3); Text(word("3 Gewinnsätze", "Best of 5")).tag(5) }.labelsHidden() }
        case "games":
            liveField(word("Spiele/Satz", "Games/set")) { Picker("Games", selection: $newDraft.games) { Text("4").tag(4); Text("6").tag(6) }.labelsHidden() }
        case "tb":
            liveField("Tiebreak") { Picker("TB", selection: $newDraft.tb) { Text("7").tag(7); Text("10").tag(10) }.labelsHidden() }
        case "deuce":
            liveField(word("Einstand", "Deuce")) { Picker("Deuce", selection: $newDraft.deuce) { Text(word("Vorteil", "Advantage")).tag("adv"); Text("No-Ad").tag("noad") }.labelsHidden() }
        case "final":
            liveField(word("Entscheidungssatz", "Deciding set")) { Picker("Final", selection: $newDraft.finalset) { Text(word("Normaler Satz", "Regular set")).tag("set"); Text("Match-Tiebreak").tag("mtb") }.labelsHidden() }
        case "tbEnds":
            liveField(word("TB-Seitenwechsel", "TB end switches")) { Picker("TB", selection: $newDraft.tbEnds) { Text("6").tag("6"); Text("1–4–4").tag("144") }.labelsHidden() }
        case "first":
            liveField(word("Erster Aufschlag", "First serve")) { Picker("Serve", selection: $newDraft.first) { Text(newTeamName(0)).tag(0); Text(newTeamName(1)).tag(1) }.labelsHidden() }
        default:
            Text(word("Einstellungen prüfen", "Review settings")).font(.system(size: 13, weight: .heavy))
            Text(newTeamName(0) + " / " + newTeamName(1)).font(.system(size: 11, weight: .semibold)).foregroundStyle(ice)
            if newDraft.mode == "nk4" {
                Text(word("NK4 · 2 Gewinnsätze bis 4 · TB bei 3:3 bis 7 · MTB 10", "NK4 · best of 3 · 4 games · TB at 3:3 to 7 · MTB 10")).font(.system(size: 10))
                Text("No-Ad · No-Let · 60 s").font(.system(size: 10))
            } else {
            Text(word("Matchformat", "Match format") + ": \(newDraft.sets) · " + word("Spiele/Satz", "Games/set") + ": \(newDraft.games) · TB: \(newDraft.tb)").font(.system(size: 10))
            Text((newDraft.deuce == "noad" ? "No-Ad" : word("Vorteil", "Advantage")) + (newDraft.sets == 1 ? "" : " · " + (newDraft.finalset == "mtb" ? "MTB" : word("Normaler Satz", "Regular set")))).font(.system(size: 10))
            }
            Text(word("Erster Aufschlag: ", "First serve: ") + newTeamName(newDraft.first)).font(.system(size: 10))
            Text(word("iPhone muss erreichbar sein. Laufende Matches mit Punkten werden nicht überschrieben.", "iPhone must be reachable. Scored matches are not overwritten.")).font(.system(size: 10)).foregroundStyle(muted)
        }
    }
    @ViewBuilder private var liveSettingsFields: some View {
        if let draft = Binding($liveDraft), let data = link.snapshot, liveDraftMatchID == data.matchID {
            VStack(alignment: .leading, spacing: 7) {
                Text(word("Laufendes Match · Spielstand bleibt erhalten", "Current match · score is kept"))
                    .font(.system(size: 10, weight: .heavy)).foregroundStyle(lime)
                Text(word("Spielart", "Match type") + ": " + (data.config.isNK4 ? "NK4" : data.config.mode == "single" ? word("Einzel", "Singles") : data.config.mixed ? "Mixed" : word("Doppel", "Doubles")))
                    .font(.system(size: 11)).foregroundStyle(muted)
                liveField(word("Spieler A", "Player A")) { TextField(word("Spieler A", "Player A"), text: draft.names[0]) }
                if data.config.mode != "single" {
                    liveField(word("Partner A", "Partner A")) { TextField(word("Partner A", "Partner A"), text: draft.partners[0]) }
                }
                liveField(word("Spieler B", "Player B")) { TextField(word("Spieler B", "Player B"), text: draft.names[1]) }
                if data.config.mode != "single" {
                    liveField(word("Partner B", "Partner B")) { TextField(word("Partner B", "Partner B"), text: draft.partners[1]) }
                }
                if data.config.isNK4 {
                    Text(word("NK4-Regeln sind fest vorgegeben.", "NK4 rules are fixed.")).font(.system(size: 10)).foregroundStyle(muted)
                } else {
                liveField(word("Matchformat", "Match format")) {
                    Picker(word("Matchformat", "Match format"), selection: draft.sets) {
                        Text(word("1 Satz", "1 set")).tag(1)
                        Text(word("2 Gewinnsätze", "Best of 3")).tag(3)
                        Text(word("3 Gewinnsätze", "Best of 5")).tag(5)
                    }.labelsHidden()
                }
                liveField(word("Spiele pro Satz", "Games per set")) {
                    Picker(word("Spiele pro Satz", "Games per set"), selection: draft.games) { Text("4").tag(4); Text("6").tag(6) }.labelsHidden()
                }
                liveField(word("Tiebreak", "Tie-break")) {
                    Picker("Tiebreak", selection: draft.tb) { Text(word("Bis 7", "To 7")).tag(7); Text(word("Bis 10", "To 10")).tag(10) }.labelsHidden()
                }
                if draft.wrappedValue.sets != 1 {
                    liveField(word("Entscheidungssatz", "Deciding set")) {
                        Picker(word("Entscheidungssatz", "Deciding set"), selection: draft.finalset) {
                            Text(word("Normaler Satz", "Regular set")).tag("set")
                            Text("Match-Tiebreak · 10").tag("mtb")
                        }.labelsHidden()
                    }
                }
                liveField(word("Bei Einstand", "At deuce")) {
                    Picker(word("Bei Einstand", "At deuce"), selection: draft.deuce) { Text(word("Vorteil", "Advantage")).tag("adv"); Text("No-Ad").tag("noad") }.labelsHidden()
                }
                liveField(word("Tiebreak-Seitenwechsel", "Tie-break end switches")) {
                    Picker(word("Seitenwechsel", "End switches"), selection: draft.tbEnds) { Text(word("Alle 6 Punkte", "Every 6 points")).tag("6"); Text("1–4–4").tag("144") }.labelsHidden()
                }
                }
                Text(word("Regeländerungen sind nur an passenden Spielgrenzen möglich. UNDO kann die letzte Einstellungsänderung zurücknehmen. iPhone muss erreichbar sein.", "Rule changes are allowed only at compatible score boundaries. UNDO can reverse the last settings change. iPhone must be reachable."))
                    .font(.system(size: 10)).foregroundStyle(muted)
                if draft.wrappedValue.token != data.presentation?.liveSettingsToken {
                    Text(word("Spielstand geändert. Bitte Einstellungen erneut öffnen.", "Score changed. Reopen settings.")).font(.system(size: 10)).foregroundStyle(.orange)
                }
                menuRow(word("Änderungen übernehmen", "Apply changes"), primary: true) {
                    guard let current = liveDraft, liveDraftMatchID == link.snapshot?.matchID,
                          let bytes = try? JSONEncoder().encode(current), let json = String(data: bytes, encoding: .utf8) else { return }
                    if link.press("settings:" + json) { liveDraft = nil; liveDraftMatchID = nil; menuOpen = false; menuPage = "Root" }
                }.disabled(draft.wrappedValue.token != data.presentation?.liveSettingsToken || link.pendingCount > 0)
                menuRow(word("Abbrechen", "Cancel")) { liveDraft = nil; liveDraftMatchID = nil; menuPage = "Root" }
            }
        } else {
            Text(word("Kein laufendes Match. Neues Match auf dem iPhone anlegen.", "No active match. Create a new match on iPhone.")).font(.system(size: 11)).foregroundStyle(muted)
        }
    }
    private func liveField<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 10, weight: .heavy)).foregroundStyle(hex(0xafccdc))
            content().font(.system(size: 12)).frame(maxWidth: .infinity)
        }.padding(5).background(hex(0x0f2739), in: RoundedRectangle(cornerRadius: 8))
    }
    private var correctionFields: some View {
        VStack(spacing: 7) {
            HStack { numberField(word("Spiele A", "Games A"), value: $fixGamesA); numberField(word("Spiele B", "Games B"), value: $fixGamesB) }
            HStack { pointField(word("Punkte A", "Points A"), value: $fixPointsA); pointField(word("Punkte B", "Points B"), value: $fixPointsB) }
            Picker(word("Aufschlag", "Server"), selection: $fixServer) { Text("A").tag(0); Text("B").tag(1) }.font(.system(size: 11))
            menuRow(word("Übernehmen", "Apply"), primary: true) {
                link.press("correct:\(fixGamesA):\(fixGamesB):\(fixPointsA):\(fixPointsB):\(fixServer)"); menuOpen = false
            }
            menuRow(word("Abbrechen", "Cancel")) { menuPage = "Root" }
        }
    }
    private func numberField(_ title: String, value: Binding<Int>) -> some View {
        Picker(title, selection: value) { ForEach(0...20, id: \.self) { Text(String($0)).tag($0) } }.font(.system(size: 11))
    }
    private func pointField(_ title: String, value: Binding<Int>) -> some View {
        Picker(title, selection: value) { ForEach(0..<5, id: \.self) { i in Text(["0","15","30","40","AD"][i]).tag(i) } }.font(.system(size: 11))
    }
    @ViewBuilder private var retirementFields: some View {
        if let data = link.snapshot {
            if menuPage == "RetirementConfirm", let team = retirementTeam {
                Text(teamName(data.config, team) + word(" gibt auf?", " is retiring?")).font(.system(size: 12, weight: .bold)).multilineTextAlignment(.center)
                Text(word("Der aktuelle Spielstand bleibt erhalten. Das andere Team gewinnt durch Aufgabe.", "The current score is kept. The other team wins by retirement.")).font(.system(size: 10)).foregroundStyle(muted)
                menuRow(word("Aufgabe bestätigen", "Confirm retirement"), danger: true) { link.press(team == 0 ? "retireA" : "retireB"); menuOpen = false }
                menuRow(word("Zurück zur Auswahl", "Back to selection")) { menuPage = "Retirement" }
            } else {
                Text(word("Wer gibt auf?", "Who is retiring?")).font(.system(size: 11)).foregroundStyle(muted)
                menuRow(teamName(data.config, 0)) { retirementTeam = 0; menuPage = "RetirementConfirm" }
                menuRow(teamName(data.config, 1)) { retirementTeam = 1; menuPage = "RetirementConfirm" }
                Text(word("Der aktuelle Spielstand bleibt erhalten. Das andere Team gewinnt durch Aufgabe.", "The current score is kept. The other team wins by retirement.")).font(.system(size: 10)).foregroundStyle(muted)
            }
        }
    }
    private func menuRow(_ title: String, danger: Bool = false, primary: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack { Text(title).font(.system(size: 11, weight: .heavy)).multilineTextAlignment(.leading); Spacer(minLength: 2); Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold)).foregroundStyle(muted) }
                .foregroundStyle(primary ? hex(0x142017) : hex(0xf5fbff)).padding(8).frame(minHeight: 39).background(primary ? lime : danger ? hex(0x502936) : hex(0x1e3a50), in: RoundedRectangle(cornerRadius: 9))
                .overlay { RoundedRectangle(cornerRadius: 9).stroke(primary ? hex(0xd6ff9f) : danger ? hex(0xa15e6a) : hex(0x476b84), lineWidth: 1) }
        }.buttonStyle(.plain)
    }
    private func item(_ a: [String], _ i: Int, fallback: String) -> String { a.indices.contains(i) ? a[i] : fallback }
    private func value(_ a: [Int], _ i: Int) -> Int { a.indices.contains(i) ? a[i] : 0 }
    private func teamName(_ c: DemoConfig, _ i: Int) -> String { let name = item(c.names, i, fallback: "Team \(i+1)"); return c.mode == "single" ? name : name + " / " + item(c.partners, i, fallback: "") }
    private func fallbackPhase(_ d: DemoSnapshot) -> String { let s = d.state; return s.finished ? "MATCH BEENDET" : s.awaitingServe ? "VORBEREITUNG" : s.mtb ? "MATCH-TIEBREAK" : s.tb ? "TIEBREAK" : "SATZ \(s.completed.count + 1) · SPIEL \(s.games.reduce(0,+) + 1)" }
    private func fallbackSet(_ d: DemoSnapshot, team: Int, index: Int) -> String { if d.state.completed.indices.contains(index) { return String(value(d.state.completed[index], team)) }; if !d.state.finished && index == d.state.completed.count { return String(value(d.state.games, team)) }; return "–" }
    private func pointText(_ s: DemoState, _ team: Int) -> String {
        let p = max(0, value(s.points, team)), other = value(s.points, 1-team)
        if s.finished { return "–" }; if s.tb || s.mtb { return String(p) }; if p >= 3 && other >= 3 { return p > other ? "AD" : "40" }; return ["0","15","30","40"][min(3,p)]
    }
    private func restClock(_ data: DemoSnapshot, now: Date) -> String? {
        guard let p = data.presentation, p.restTime != nil else { return nil }
        guard let start = p.restStartedAt else { return p.restTime }
        let elapsed = max(0, Int(now.timeIntervalSince1970 - start))
        let seconds = p.restLimit.map { max(0, $0 - elapsed) } ?? elapsed
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
    private func clock(_ data: DemoSnapshot, now: Date) -> String {
        guard let text = data.presentation?.clock else { return "–:–" }
        guard !data.state.finished, !data.state.awaitingServe else { return text }
        let parts = text.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return text }
        let elapsed = max(0, Int(now.timeIntervalSince1970 - data.sentAt))
        let seconds = parts[0] * 60 + parts[1] + elapsed
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}
