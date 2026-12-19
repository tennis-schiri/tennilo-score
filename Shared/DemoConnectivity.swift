// TENNILO Score · Native-Brücke · MW-TNS-NATIVE-2026
// Copyright (c) 2026 Michael Wiedeck. All rights reserved.
import Foundation
#if canImport(WatchConnectivity)
import Combine
import WatchConnectivity
#endif

struct WatchNewMatchDraft: Codable {
    var mode = "single"
    var names = ["ICH", "GEGNER"]
    var partners = ["Partner A", "Partner B"]
    var genders = ["m", "m"]
    var sets = 3
    var games = 6
    var tb = 7
    var deuce = "adv"
    var finalset = "mtb"
    var tbEnds = "6"
    var first = 0
    var warmup: Bool? = nil
    var coinNote: String? = nil
    mutating func applyNK4Rules() {
        guard mode == "nk4" else { return }
        sets=3; games=4; tb=7; deuce="noad"; finalset="mtb"; tbEnds="6"
    }
}

struct DemoConfig: Codable, Equatable {
    let mode: String
    let mixed: Bool
    let names: [String]
    let partners: [String]
    let sets: Int
    let games: Int
    let deuce: String
    let tb: Int
    let finalset: String?
    let tbEnds: String?
    // Optional for compatibility with prior saved matches and Watch outboxes.
    var format: String? = nil
    var men: [Int]? = nil
    var isNK4: Bool { format == "nk4" }
}

// Editable live settings; the score engine on iPhone validates the entire draft.
struct LiveMatchSettings: Codable, Equatable {
    var token: String
    var names: [String]
    var partners: [String]
    var sets: Int
    var games: Int
    var deuce: String
    var tb: Int
    var finalset: String
    var tbEnds: String

    init(config: DemoConfig, token: String) {
        self.token = token
        names = Array((config.names + ["", ""]).prefix(2))
        partners = Array((config.partners + ["", ""]).prefix(2))
        sets = config.sets; games = config.games; deuce = config.deuce; tb = config.tb
        finalset = config.finalset ?? "mtb"; tbEnds = config.tbEnds ?? "6"
    }
}


struct DemoState: Codable, Equatable {
    var sets: [Int]
    var completed: [[Int]]
    var games: [Int]
    var points: [Int]
    var server: Int
    var awaitingServe: Bool
    var tb: Bool
    var mtb: Bool
    var finished: Bool
    var winner: Int?
    var pointCount: Int
    var setupPending: Bool
    var finishReason: String?
    var tbFirstServer: Int? = nil
    var tbStart: Int? = nil
    var setupCount: Int? = nil
    var serveOrder: [String?]? = nil
    var receiveDeuce: [String?]? = nil
    var completedTB: [String?]? = nil
    var deuceCount: Int? = nil
    var setBallCount: [Int]? = nil
    var matchBallCount: [Int]? = nil
    var setupStage: String? = nil
    var chosenServer: String? = nil
    var sideChange: Bool? = nil
}

// Optional presentation from the real demo, not a second scoring engine.
struct DemoWatchPresentation: Codable, Equatable {
    var phase: String
    var phaseStyle: String
    var names: [String]
    var scores: [String]
    var leftIcons: [String]
    var rightIcons: [String]
    var columns: [String]
    var rows: [[String]]
    var cellStyles: [[String]]
    var setMain: [[String]]?
    var setTieBreak: [[String]]?
    var matchPrepared: Bool?
    var liveSettingsToken: String?
    var setupBackVisible: Bool?
    var setupPerspective: String?
    var setupNames: [String]?
    var setupLabels: [String]?
    var firstServeTitle: String?
    var firstServeDescription: String?
    var firstServeNames: [String]?
    var firstServeLabels: [String]?
    var finishDismissed: Bool?
    var clock: String
    var sideHint: String
    var restTitle: String?
    var restTime: String?
    var restStartedAt: Double?
    var restUntil: Double?
    var restLimit: Int? = nil
    var warmupDeadline: Double? = nil
    var decisionMessage: String?
    var decisionUntil: Double?
    var finishWinner: String?
    var finishResult: String?
    var finishDuration: String?
    var finishReason: String?
    var setupTitle: String?
    var setupStep: String?
    var setupChoices: [String]?
    var firstServeChoices: [String]?
    var english: Bool
    var canUndo: Bool
}

struct DemoSnapshot: Codable, Equatable {
    var matchID: String
    var config: DemoConfig
    var state: DemoState
    var sentAt: Double
    var presentation: DemoWatchPresentation?
    var undoStates: [DemoState]? = nil
}

struct WatchCommand: Codable, Identifiable, Equatable {
    let id: String
    let matchID: String
    let operation: String // pointA, pointB, undo
    let createdAt: Double
    var expected: DemoState? = nil
    var expectedConfig: DemoConfig? = nil
    init(matchID: String, operation: String, expected: DemoState? = nil, expectedConfig: DemoConfig? = nil) {
        id = UUID().uuidString
        self.matchID = matchID
        self.operation = operation
        createdAt = Date().timeIntervalSince1970
        self.expected = expected
        self.expectedConfig = expectedConfig
    }
}

// Persist the authoritative base and ordered outbox together. Never persist a predicted
// score as an authoritative iPhone snapshot.
struct WatchOfflineJournal: Codable {
    var base: DemoSnapshot
    var pending: [WatchCommand]
    var rejected: [WatchCommand] = []
}

#if canImport(WatchConnectivity)
private struct LinkMessage: Codable {
    let type: String
    let snapshot: DemoSnapshot?
    let command: WatchCommand?
    let ackID: String?
    let reason: String?
    init(type: String, snapshot: DemoSnapshot? = nil, command: WatchCommand? = nil, ackID: String? = nil, reason: String? = nil) {
        self.type = type; self.snapshot = snapshot; self.command = command; self.ackID = ackID; self.reason = reason
    }
}

@MainActor final class DemoConnectivity: NSObject, ObservableObject {
    @Published private(set) var snapshot: DemoSnapshot?
    @Published private(set) var pendingCount = 0
    @Published private(set) var rejectedCount = 0
    @Published private(set) var status = "Verbindung wird hergestellt"
    @Published private(set) var lastMessage: String?
    @Published private(set) var settingsMessage: String?
    @Published private(set) var lastSnapshotAt: Date?
    @Published private(set) var lastDeliveryAt: Date?
    // Visible diagnostics instead of an unverified "not installed" conclusion.
    @Published private(set) var diagnostic = "WatchConnectivity wartet auf Aktivierung"
    @Published private(set) var watchContactedAt: Date?

    // In watchOS the last received match is cached independently of the iPhone.
    // This lets the user inspect the last score while the phone is unavailable;
    // The local reducer projects queued score changes immediately.
    private let watchSnapshotKey = "tennilo-native-v023-last-snapshot"
    private var lastRequestAt: Date?
    private var authoritative: DemoSnapshot?
    private var rejected: [WatchCommand] = []
    private let journalKey = "tennilo-native-v032-journal"

    private func renderPending() {
        guard var value = authoritative else { return }
        for command in pending {
            guard command.matchID == value.matchID else { break }
            if command.expected != nil { _ = OfflineScore.apply(command.operation, to: &value, at: command.createdAt) }
        }
        snapshot = value
    }

    private func saveJournal() {
        #if os(watchOS)
        if let base = authoritative,
           let data = try? JSONEncoder().encode(WatchOfflineJournal(base: base, pending: pending, rejected: rejected)) {
            UserDefaults.standard.set(data, forKey: journalKey)
        }
        #endif
    }

    // iPhone belegt diesen Callback; ACK erst nach erfolgreicher Ausführung im Web-Code.
    var onCommand: ((WatchCommand) -> Void)?
    // iPhone kann auf eine Anfrage der Watch einen unveränderten Matchstand erneut publizieren.
    var onSnapshotRequest: (() -> Void)?
    private let session = WCSession.default
    private let pendingKey = "tennilo-native-v02-pending"
    private var pending: [WatchCommand] = []
    private var lastSnapshot: Data?
    private var started = false

    override init() {
        super.init()
        if let data = UserDefaults.standard.data(forKey: pendingKey),
           let saved = try? JSONDecoder().decode([WatchCommand].self, from: data) {
            pending = saved
            pendingCount = saved.count
        }
        #if os(watchOS)
        if let data = UserDefaults.standard.data(forKey: watchSnapshotKey),
           let saved = try? JSONDecoder().decode(DemoSnapshot.self, from: data) {
            authoritative = saved
            snapshot = saved
            lastSnapshotAt = Date(timeIntervalSince1970: saved.sentAt)
            status = "Letzter Spielstand – Verbindung wird geprüft"
        }
        if let data = UserDefaults.standard.data(forKey: journalKey),
           let journal = try? JSONDecoder().decode(WatchOfflineJournal.self, from: data) {
            authoritative = journal.base
            pending = journal.pending
            rejected = journal.rejected
            rejectedCount = rejected.count
            pendingCount = pending.count
            renderPending()
        }
        #endif
    }

    func start() {
        guard !started else { return }
        started = true
        guard WCSession.isSupported() else { status = "WatchConnectivity nicht verfügbar"; return }
        session.delegate = self
        session.activate()
    }

    // Show an honest connection state: WCSession activation alone does not mean
    // the paired watch app is installed, reachable or has received any score.
    private func refreshConnectionStatus() {
        guard WCSession.isSupported(), session.activationState == .activated else {
            status = "WatchConnectivity nicht aktiviert"
            diagnostic = "WCSession-Status: \(session.activationState.rawValue)"
            return
        }
        #if os(iOS)
        diagnostic = "iPhone: aktiviert=ja · gekoppelt=\(session.isPaired ? "ja" : "nein") · Watch installiert=\(session.isWatchAppInstalled ? "ja" : "nein") · direkt erreichbar=\(session.isReachable ? "ja" : "nein")"
        // Verify the actual installed package, not just its Xcode build settings.
        let root = Bundle.main.bundleURL
        let companion = ["Watch", "PlugIns"].compactMap { folder -> String? in
            let app = root.appendingPathComponent(folder).appendingPathComponent("TENNILOScoreWatch.app")
            guard let raw = try? Data(contentsOf: app.appendingPathComponent("Info.plist")),
                  let info = (try? PropertyListSerialization.propertyList(from: raw, options: [], format: nil)) as? [String: Any] else { return nil }
            let id = info["WKCompanionAppBundleIdentifier"] as? String ?? "fehlt"
            return folder + "/: Companion=" + id
        }
        diagnostic += "\nPaket: " + (companion.isEmpty ? "keine eingebettete Watch-App gefunden" : companion.joined(separator: " · "))
        if !session.isPaired {
            status = "Keine Apple Watch gekoppelt"
        } else if let last = watchContactedAt {
            // A real request from the watch is stronger evidence than stale installation metadata.
            status = "Watch meldete sich um " + last.formatted(date: .omitted, time: .standard)
        } else if !session.isWatchAppInstalled {
            status = "Watch-App-Zuordnung noch nicht bestätigt"
        } else if !session.isReachable {
            status = "Watch-App nicht direkt erreichbar – Stand vorgemerkt"
        } else {
            status = snapshot == nil ? "Watch erreichbar – noch kein Match" : "Watch erreichbar – Matchstand bereitgestellt"
        }
        #else
        diagnostic = "Watch: aktiviert=ja · iPhone installiert=\(session.isCompanionAppInstalled ? "ja" : "nein") · iPhone direkt erreichbar=\(session.isReachable ? "ja" : "nein")"
        if !session.isReachable {
            status = snapshot == nil ? "iPhone nicht erreichbar – Matchdaten fehlen" : "iPhone nicht erreichbar – lokale Zählung"
        } else {
            status = snapshot == nil ? "iPhone erreichbar – warte auf Matchdaten" : "iPhone erreichbar – Stand aktualisierbar"
        }
        #endif
    }

    func publish(_ value: DemoSnapshot) {
        #if os(iOS)
        snapshot = value
        lastSnapshotAt = Date(timeIntervalSince1970: value.sentAt)
        let message = LinkMessage(type: "snapshot", snapshot: value)
        if let data = try? JSONEncoder().encode(message) {
            lastSnapshot = data
            send(data, reliable: false)
            refreshConnectionStatus()
        }
        #endif
    }

    // watchOS meldet sich aktiv beim iPhone. Auch nach einer verpassten ersten
    // Übertragung lässt sich dadurch der aktuelle Matchstand nachfordern.
    func requestSnapshot() {
        #if os(watchOS)
        guard WCSession.isSupported(), session.activationState == .activated else {
            status = "Verbindung nicht bereit – Anfrage beim nächsten Start"
            return
        }
        resendPending()
        // onAppear, activation and reachability callbacks can all fire in a row.
        // Deduplicate the request to avoid flooding the WatchConnectivity queue.
        let now = Date()
        if let last = lastRequestAt, now.timeIntervalSince(last) < 1.5 { return }
        lastRequestAt = now
        if snapshot == nil { status = "Frage aktuellen Spielstand am iPhone ab" }
        if let data = try? JSONEncoder().encode(LinkMessage(type: "requestSnapshot")) {
            // Always queue a durable request. A directly "reachable" iPhone
            // may still fail to receive an immediate WatchConnectivity message.
            send(data, reliable: true)
        }
        #endif
    }

    @discardableResult func press(_ operation: String) -> Bool {
        #if os(watchOS)
        guard let id = snapshot?.matchID, !id.isEmpty,
              ["pointA", "pointB", "undo", "firstServeA", "firstServeB", "setupChoice0", "setupChoice1", "setupBack", "dismissFinish", "language:de", "language:en", "dismissRest", "dismissDecision", "swapServe", "retireA", "retireB", "openPhoneSettings", "startWarmupMatch"].contains(operation) || operation.hasPrefix("correct:") || operation.hasPrefix("settings:") || operation.hasPrefix("newMatch:") else { return false }
        let local = OfflineScore.supports(operation) && !(operation == "undo" && (snapshot?.undoStates ?? []).isEmpty)
        if !local && !session.isReachable {
            lastMessage = "Für diese Aktion muss das iPhone erreichbar sein."
            settingsMessage = lastMessage
            return false
        }
        if !local {
            settingsMessage = nil
            guard pending.isEmpty else { settingsMessage = "Bitte zuerst die offenen Aktionen synchronisieren."; return false }
        }
        // A non-local operation must finish before the next local prediction.
        guard !pending.contains(where: { $0.expected == nil }) else { return false }
        guard var next = snapshot else { return false }
        let command = WatchCommand(matchID: id, operation: operation, expected: local ? next.state : nil, expectedConfig: local ? next.config : nil)
        if local && !OfflineScore.apply(operation, to: &next, at: command.createdAt) {
            lastMessage = "Aktion im aktuellen Spielstand nicht möglich."
            return false
        }
        pending.append(command)
        savePending()
        if local { snapshot = next }
        if pending.count == 1 { resendPending() }
        return true
        #else
        return false
        #endif
    }

    func clearSettingsMessage() { settingsMessage = nil }

    func forceRefresh() {
        refreshConnectionStatus()
        #if os(iOS)
        onSnapshotRequest?()
        if let data = lastSnapshot { send(data, reliable: false) }
        #else
        requestSnapshot()
        resendPending()
        #endif
    }

    func acknowledge(_ id: String) {
        #if os(iOS)
        if let data = try? JSONEncoder().encode(LinkMessage(type: "ack", snapshot: snapshot, ackID: id)) {
            send(data, reliable: true)
        }
        #endif
    }

    func reject(_ command: WatchCommand, reason: String? = nil) {
        #if os(iOS)
        if let data = try? JSONEncoder().encode(LinkMessage(type: "reject", command: command, reason: reason)) {
            send(data, reliable: true)
        }
        #endif
    }

    private func savePending() {
        pendingCount = pending.count
        rejectedCount = rejected.count
        saveJournal()
        if let data = try? JSONEncoder().encode(pending) {
            UserDefaults.standard.set(data, forKey: pendingKey)
        }
    }

    private func resendPending() {
        #if os(watchOS)
        // Preserve point/UNDO order even if immediate and durable paths arrive in different order.
        guard let command = pending.first, session.activationState == .activated,
              let data = try? JSONEncoder().encode(LinkMessage(type: "command", command: command)) else { return }
        let alreadyQueued = session.outstandingUserInfoTransfers.contains { transfer in
            guard let bytes = transfer.userInfo["tenniloNative"] as? Data,
                  let msg = try? JSONDecoder().decode(LinkMessage.self, from: bytes) else { return false }
            return msg.command?.id == command.id
        }
        if !alreadyQueued { session.transferUserInfo(["tenniloNative": data]) }
        if session.isReachable { session.sendMessageData(data, replyHandler: nil, errorHandler: nil) }
        #endif
    }

    private func send(_ data: Data, reliable: Bool) {
        guard WCSession.isSupported(), session.activationState == .activated else { return }
        if reliable { session.transferUserInfo(["tenniloNative": data]) }
        if session.isReachable {
            session.sendMessageData(data, replyHandler: nil, errorHandler: { [weak self] error in
                Task { @MainActor [weak self] in
                    self?.lastMessage = "Direktübertragung fehlgeschlagen: \(error.localizedDescription)"
                }
            })
        }
        if !reliable {
            do { try session.updateApplicationContext(["tenniloNative": data]) }
            catch { status = "Synchronisierung ausstehend"; lastMessage = "ApplicationContext: \(error.localizedDescription)" }
        }
    }

    private func receive(_ data: Data) {
        guard let message = try? JSONDecoder().decode(LinkMessage.self, from: data) else { return }
        switch message.type {
        case "snapshot":
            #if os(watchOS)
            if let value = message.snapshot {
                // While a local outbox exists, an ordinary snapshot can include
                // some of its actions. Only the causally paired ACK may advance base.
                guard pending.isEmpty, value.sentAt >= (authoritative?.sentAt ?? 0) else { break }
                authoritative = value
                snapshot = value
                lastSnapshotAt = Date(timeIntervalSince1970: value.sentAt)
                lastDeliveryAt = Date()
                saveJournal()
                if let data = try? JSONEncoder().encode(value) {
                    UserDefaults.standard.set(data, forKey: watchSnapshotKey)
                }
                status = session.isReachable ? "Match synchronisiert" : "Match lokal verfügbar"
            }
            #endif
        case "command":
            #if os(iOS)
            if let command = message.command { onCommand?(command) }
            #endif
        case "requestSnapshot":
            #if os(iOS)
            watchContactedAt = Date()
            refreshConnectionStatus()
            // Zuerst den letzten bekannten Stand, dann im WebView eine frische
            // Momentaufnahme erzwingen. Der iPhone-Bildschirm muss dafür nicht
            // erst durch einen weiteren Punkt geändert werden.
            if let data = lastSnapshot { send(data, reliable: false) }
            onSnapshotRequest?()
            #endif
        case "ack":
            #if os(watchOS)
            if let id = message.ackID, let first = pending.first, first.id == id {
                // The ACK includes the authoritative state after this exact action.
                guard let confirmed = message.snapshot else { requestSnapshot(); break }
                authoritative = confirmed
                pending.removeFirst()
                if pending.contains(where: { $0.matchID != confirmed.matchID }) {
                    rejected.append(contentsOf: pending); pending.removeAll()
                    settingsMessage = "Match gewechselt. Offene Aktionen lokal zur Prüfung gesichert."
                }
                savePending()
                renderPending()
                resendPending()
                if first.operation.hasPrefix("settings:") { settingsMessage = "Match-Einstellungen übernommen." }
                lastDeliveryAt = Date()
                lastMessage = nil
                if pending.isEmpty { lastRequestAt = nil; requestSnapshot() }
            }
            #endif
        case "reject":
            #if os(watchOS)
            if let command = message.command, pending.first?.id == command.id {
                // Do not replay a dependent sequence against a different score.
                rejected.append(contentsOf: pending)
                pending.removeAll()
                savePending()
                renderPending()
                lastMessage = message.reason ?? "Synchronisationskonflikt."
                settingsMessage = (lastMessage ?? "") + " Offene Aktionen lokal gesichert; bitte Spielstand am iPhone prüfen."
                lastRequestAt = nil
                requestSnapshot()
            }
            #endif
        default: break
        }
    }
}

extension DemoConnectivity: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in
            refreshConnectionStatus()
            if let error { lastMessage = "Aktivierung: \(error.localizedDescription)" }
            if activationState == .activated {
                #if os(watchOS)
                // Beim App-Start zuletzt uebermittelten Kontext zuerst lokal einlesen.
                if let cachedData = session.receivedApplicationContext["tenniloNative"] as? Data {
                    receive(cachedData)
                }
                requestSnapshot()
                #elseif os(iOS)
                if let data = lastSnapshot { send(data, reliable: false) }
                onSnapshotRequest?()
                #endif
                resendPending()
            }
        }
    }

    #if os(iOS)
    // Required when the Watch app is installed after the iPhone app started.
    // Without this callback the UI could say "not installed" for the entire session.
    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in
            refreshConnectionStatus()
            if session.isPaired {
                if let data = lastSnapshot { send(data, reliable: false) }
                onSnapshotRequest?()
            }
        }
    }
    #endif

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            refreshConnectionStatus()
            if session.isReachable {
                #if os(watchOS)
                // Crucial for a watch that was offline after WCSession activation:
                // activationDidComplete does not run again on reconnection.
                requestSnapshot()
                resendPending()
                #elseif os(iOS)
                if let data = lastSnapshot { send(data, reliable: false) }
                onSnapshotRequest?()
                #endif
            }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessageData messageData: Data) {
        Task { @MainActor in receive(messageData) }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        if let data = applicationContext["tenniloNative"] as? Data {
            Task { @MainActor in receive(data) }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        if let data = userInfo["tenniloNative"] as? Data {
            Task { @MainActor in receive(data) }
        }
    }

    #if os(iOS)
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) { }
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    #endif
}

#endif
