// MW-TNS-NATIVE-2026-4a19d | Copyright (c) 2026 Michael Wiedeck
import Foundation

// TENNILO Score — erste native Testbasis (Einzel, Standardsatz, Tiebreak).
// Die erweiterte Regelmatrix aus der Web-Demo wird separat übernommen.
public struct TennisSettings: Codable, Equatable {
    public var playerA: String = "Spieler A"
    public var playerB: String = "Spieler B"
    public var bestOfSets: Int = 3
    public var firstServer: Int = 0
    public var noAd: Bool = false

    public init(playerA: String = "Spieler A", playerB: String = "Spieler B",
                bestOfSets: Int = 3, firstServer: Int = 0, noAd: Bool = false) {
        self.playerA = playerA.isEmpty ? "Spieler A" : playerA
        self.playerB = playerB.isEmpty ? "Spieler B" : playerB
        self.bestOfSets = [1, 3, 5].contains(bestOfSets) ? bestOfSets : 3
        self.firstServer = firstServer == 1 ? 1 : 0
        self.noAd = noAd
    }
}

public struct ScoreAction: Codable, Identifiable, Equatable {
    public enum Kind: String, Codable { case pointA, pointB, undo }
    public var id: UUID
    public var kind: Kind
    public var undoes: UUID?
    public var madeAt: Date
    public var deviceID: String

    public init(kind: Kind, undoes: UUID? = nil, deviceID: String = "device",
                id: UUID = UUID(), madeAt: Date = Date()) {
        self.id = id; self.kind = kind; self.undoes = undoes
        self.deviceID = deviceID; self.madeAt = madeAt
    }
}

public struct SetResult: Codable, Equatable {
    public var gamesA: Int
    public var gamesB: Int
    public var tieBreakA: Int?
    public var tieBreakB: Int?
}

public struct ScoreDisplay: Equatable {
    public var sets: [SetResult] = []
    public var games: [Int] = [0, 0]
    public var rawPoints: [Int] = [0, 0]
    public var tieBreak = false
    public var setsWon: [Int] = [0, 0]
    public var isFinished = false
    public var winner: Int? = nil
    public var currentServer = 0
    public var activePointIDs: [UUID] = []

    public var pointLabels: [String] {
        if isFinished { return ["—", "—"] }
        if tieBreak { return rawPoints.map(String.init) }
        let labels = ["0", "15", "30", "40"]
        if rawPoints[0] >= 3 && rawPoints[1] >= 3 {
            if rawPoints[0] == rawPoints[1] { return ["40", "40"] }
            return rawPoints[0] > rawPoints[1] ? ["AD", "40"] : ["40", "AD"]
        }
        return rawPoints.map { labels[min(3, $0)] }
    }
}

public struct TennisMatch: Codable, Identifiable, Equatable {
    public var id: UUID
    public var createdAt: Date
    public var settings: TennisSettings
    public var actions: [ScoreAction]
    public var configuredOnPhone: Bool

    public init(settings: TennisSettings, id: UUID = UUID(), createdAt: Date = Date(),
                configuredOnPhone: Bool = true, actions: [ScoreAction] = []) {
        self.id = id; self.createdAt = createdAt; self.settings = settings
        self.configuredOnPhone = configuredOnPhone; self.actions = actions
    }

    public mutating func registerPoint(for side: Int, deviceID: String) {
        guard !score.isFinished else { return }
        actions.append(ScoreAction(kind: side == 0 ? .pointA : .pointB, deviceID: deviceID))
    }

    public mutating func undoLastPoint(deviceID: String) {
        guard let last = score.activePointIDs.last else { return }
        actions.append(ScoreAction(kind: .undo, undoes: last, deviceID: deviceID))
    }

    // Ereigniszusammenführung vermeidet Datenverlust beim Wiederverbinden.
    // Bei gleichzeitigem Offline-Punkten auf beiden Geräten bleibt die
    // Chronologie eine Näherung und muss später ausdrücklich geprüft werden.
    public mutating func mergeActions(from other: TennisMatch) {
        guard id == other.id else { return }
        let own = Set(actions.map(\.id))
        actions.append(contentsOf: other.actions.filter { !own.contains($0.id) })
    }

    public var score: ScoreDisplay {
        let sorted = actions.sorted {
            if $0.madeAt != $1.madeAt { return $0.madeAt < $1.madeAt }
            if $0.deviceID != $1.deviceID { return $0.deviceID < $1.deviceID }
            return $0.id.uuidString < $1.id.uuidString
        }
        let removed = Set(sorted.filter { $0.kind == .undo }.compactMap(\.undoes))
        let points = sorted.filter { $0.kind != .undo && !removed.contains($0.id) }

        var s = ScoreDisplay()
        var allGames = 0
        var initialTieBreakServer: Int? = nil
        let requiredSets = settings.bestOfSets / 2 + 1

        for action in points {
            if s.isFinished { break }
            let side = action.kind == .pointA ? 0 : 1
            s.activePointIDs.append(action.id)
            s.rawPoints[side] += 1

            if s.tieBreak {
                let lead = s.rawPoints[side] - s.rawPoints[1 - side]
                if s.rawPoints[side] >= 7 && lead >= 2 {
                    s.games[side] += 1
                    s.sets.append(SetResult(
                        gamesA: s.games[0], gamesB: s.games[1],
                        tieBreakA: s.rawPoints[0], tieBreakB: s.rawPoints[1]))
                    s.setsWon[side] += 1
                    allGames += 1
                    s.rawPoints = [0, 0]; s.games = [0, 0]
                    s.tieBreak = false; initialTieBreakServer = nil
                }
            } else {
                let lead = s.rawPoints[side] - s.rawPoints[1 - side]
                let wonGame = settings.noAd
                    ? (s.rawPoints[side] >= 4)
                    : (s.rawPoints[side] >= 4 && lead >= 2)
                if wonGame {
                    s.rawPoints = [0, 0]
                    s.games[side] += 1
                    allGames += 1
                    let gameLead = s.games[side] - s.games[1 - side]
                    if s.games[side] >= 6 && gameLead >= 2 {
                        s.sets.append(SetResult(gamesA: s.games[0], gamesB: s.games[1]))
                        s.setsWon[side] += 1
                        s.games = [0, 0]
                    } else if s.games == [6, 6] {
                        s.tieBreak = true
                        initialTieBreakServer = (settings.firstServer + allGames) % 2
                    }
                }
            }
            if s.setsWon[side] >= requiredSets {
                s.isFinished = true; s.winner = side
            }
        }
        s.currentServer = (settings.firstServer + allGames) % 2
        if s.tieBreak, let first = initialTieBreakServer {
            s.currentServer = (first + ((s.rawPoints[0] + s.rawPoints[1] + 1) / 2) % 2) % 2
        }
        return s
    }
}
