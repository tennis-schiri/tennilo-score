// MW-TNS-NATIVE-2026-4a19d | Copyright (c) 2026 Michael Wiedeck
import Foundation
import Combine
import WatchConnectivity

struct ScoreEnvelope: Codable {
    var matches: [TennisMatch]
    var activeID: UUID?
}

@MainActor final class MatchStore: ObservableObject {
    @Published private(set) var matches: [TennisMatch] = []
    @Published private(set) var activeID: UUID?
    @Published private(set) var connectionLabel = "Verbindung wird geprüft"

    private let fileURL: URL
    private let deviceID: String
    private var bridge: ScoreBridge?

    var activeMatch: TennisMatch? { matches.first { $0.id == activeID } }
    var archivedMatches: [TennisMatch] {
        matches.filter { $0.score.isFinished }.sorted { $0.createdAt > $1.createdAt }
    }

    init() {
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        fileURL = root.appendingPathComponent("tennilo-score-native-test.json")
        deviceID = (UIDeviceIdentifier.value)
        if let data = try? Data(contentsOf: fileURL),
           let stored = try? JSONDecoder().decode(ScoreEnvelope.self, from: data) {
            matches = stored.matches; activeID = stored.activeID
        } else {
            #if os(iOS)
            let match = TennisMatch(settings: TennisSettings())
            matches = [match]; activeID = match.id
            #endif
        }
    }

    func connect() {
        guard bridge == nil else { return }
        let b = ScoreBridge()
        b.onReceive = { [weak self] envelope in
            Task { @MainActor [weak self] in self?.receive(envelope) }
        }
        b.onStatus = { [weak self] label in
            Task { @MainActor [weak self] in self?.connectionLabel = label }
        }
        bridge = b
        b.start()
        b.send(ScoreEnvelope(matches: matches, activeID: activeID))
    }

    func startMatch(playerA: String, playerB: String, bestOfSets: Int, firstServer: Int, noAd: Bool) {
        let match = TennisMatch(settings: TennisSettings(
            playerA: playerA.trimmingCharacters(in: .whitespacesAndNewlines),
            playerB: playerB.trimmingCharacters(in: .whitespacesAndNewlines),
            bestOfSets: bestOfSets, firstServer: firstServer, noAd: noAd))
        matches.append(match); activeID = match.id
        changed()
    }

    func point(_ side: Int) {
        guard let id = activeID, let index = matches.firstIndex(where: { $0.id == id }) else { return }
        matches[index].registerPoint(for: side, deviceID: deviceID)
        changed()
    }

    func undo() {
        guard let id = activeID, let index = matches.firstIndex(where: { $0.id == id }) else { return }
        matches[index].undoLastPoint(deviceID: deviceID)
        changed()
    }

    func selectMatch(_ id: UUID) {
        guard matches.contains(where: { $0.id == id }) else { return }
        activeID = id; changed()
    }

    private func changed() {
        // Neue Wertzuweisung informiert SwiftUI auch bei inneren Struct-Änderungen.
        matches = Array(matches)
        let env = ScoreEnvelope(matches: matches, activeID: activeID)
        save(env)
        bridge?.send(env)
    }

    private func save(_ envelope: ScoreEnvelope) {
        guard let data = try? JSONEncoder().encode(envelope) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private func receive(_ envelope: ScoreEnvelope) {
        var updated = false
        for remote in envelope.matches {
            if let index = matches.firstIndex(where: { $0.id == remote.id }) {
                let count = matches[index].actions.count
                matches[index].mergeActions(from: remote)
                updated = updated || matches[index].actions.count != count
            } else {
                matches.append(remote)
                updated = true
            }
        }
        if let remoteActive = envelope.activeID,
           let remote = matches.first(where: { $0.id == remoteActive }) {
            let local = activeMatch
            if local == nil || (!local!.configuredOnPhone && remote.configuredOnPhone)
                || (remote.configuredOnPhone && remote.createdAt > local!.createdAt) {
                activeID = remote.id
                updated = true
            }
        }
        if updated {
            matches = Array(matches)
            let env = ScoreEnvelope(matches: matches, activeID: activeID)
            save(env)
            // Nach Merge sofort gegenseitigen Stand angleichen, ohne Endlosschleife.
            bridge?.send(env)
        }
    }
}

// Keine geräteübergreifende Kennung erforderlich; nur für deterministische
// Reihenfolge innerhalb des lokalen Ereignisprotokolls.
private enum UIDeviceIdentifier {
    static let value: String = {
        let key = "tennilo-device-id"
        if let old = UserDefaults.standard.string(forKey: key) { return old }
        let created = UUID().uuidString
        UserDefaults.standard.set(created, forKey: key)
        return created
    }()
}

final class ScoreBridge: NSObject, WCSessionDelegate {
    var onReceive: ((ScoreEnvelope) -> Void)?
    var onStatus: ((String) -> Void)?
    private let session = WCSession.default
    private var lastSent: Data?

    func start() {
        guard WCSession.isSupported() else {
            onStatus?("WatchConnectivity nicht verfügbar")
            return
        }
        session.delegate = self
        session.activate()
    }

    func send(_ envelope: ScoreEnvelope) {
        guard let encoded = try? JSONEncoder().encode(envelope) else { return }
        lastSent = encoded
        guard WCSession.isSupported(), session.activationState == .activated else { return }
        do { try session.updateApplicationContext(["score": encoded]) }
        catch { onStatus?("Synchronisierung vorgemerkt") }
        if session.isReachable {
            session.sendMessageData(encoded, replyHandler: nil, errorHandler: { _ in })
        }
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
                 error: Error?) {
        onStatus?(activationState == .activated ? "Synchronisierung bereit" : "Offline")
        if activationState == .activated, let previous = lastSent {
            try? session.updateApplicationContext(["score": previous])
        }
    }

    func session(_ session: WCSession, didReceiveMessageData messageData: Data) { consume(messageData) }
    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        if let data = applicationContext["score"] as? Data { consume(data) }
    }

    private func consume(_ data: Data) {
        guard let envelope = try? JSONDecoder().decode(ScoreEnvelope.self, from: data) else { return }
        onReceive?(envelope)
    }

    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) { }
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    #endif
}
