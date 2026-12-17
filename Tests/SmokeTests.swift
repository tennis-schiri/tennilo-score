import Foundation

func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { fatalError(message) }
}

@main enum SmokeTests {
    static func main() {
        var m = TennisMatch(settings: TennisSettings(playerA: "A", playerB: "B", bestOfSets: 1))
        check(m.score.pointLabels == ["0", "0"], "Startpunktstand")
        for _ in 0..<3 { m.registerPoint(for: 0, deviceID: "watch") }
        check(m.score.pointLabels == ["40", "0"], "40:0")
        m.registerPoint(for: 1, deviceID: "watch")
        m.registerPoint(for: 1, deviceID: "watch")
        m.registerPoint(for: 1, deviceID: "watch")
        check(m.score.pointLabels == ["40", "40"], "Einstand")
        m.registerPoint(for: 0, deviceID: "watch")
        check(m.score.pointLabels == ["AD", "40"], "Vorteil")
        m.undoLastPoint(deviceID: "watch")
        check(m.score.pointLabels == ["40", "40"], "UNDO")
        m.registerPoint(for: 0, deviceID: "watch")
        m.registerPoint(for: 0, deviceID: "watch")
        check(m.score.games == [1, 0], "Spiel gewonnen")
        check(m.score.currentServer == 1, "Aufschlagwechsel")

        var full = TennisMatch(settings: TennisSettings(bestOfSets: 1))
        for _ in 0..<6 { for _ in 0..<4 { full.registerPoint(for: 0, deviceID: "watch") } }
        check(full.score.isFinished, "Satz/Match abgeschlossen")
        check(full.score.sets[0] == SetResult(gamesA: 6, gamesB: 0, tieBreakA: nil, tieBreakB: nil), "6:0")

        var tb = TennisMatch(settings: TennisSettings(bestOfSets: 1))
        for _ in 0..<6 {
            for _ in 0..<4 { tb.registerPoint(for: 0, deviceID: "watch") }
            for _ in 0..<4 { tb.registerPoint(for: 1, deviceID: "watch") }
        }
        check(tb.score.tieBreak, "Tiebreak bei 6:6")
        check(tb.score.currentServer == 0, "Tiebreak erster Aufschlag")
        tb.registerPoint(for: 0, deviceID: "watch")
        check(tb.score.currentServer == 1, "Tiebreak zweiter Aufschlag")
        for _ in 0..<6 { tb.registerPoint(for: 0, deviceID: "watch") }
        check(tb.score.isFinished, "Tiebreak gewonnen")
        check(tb.score.sets[0] == SetResult(gamesA: 7, gamesB: 6, tieBreakA: 7, tieBreakB: 0), "7:6 (7:0)")

        let existing = full.actions
        var replica = TennisMatch(settings: full.settings, id: full.id, createdAt: full.createdAt, actions: Array(existing.prefix(3)))
        replica.mergeActions(from: full)
        check(replica.actions.count == existing.count, "Merge ohne Verlust")
        replica.mergeActions(from: full)
        check(replica.actions.count == existing.count, "Merge idempotent")

        print("OK: 16 Prüfungen (Punkte, Einstand, Vorteil, UNDO, Satz, Tiebreak, Aufschlag, Merge)")
    }
}
