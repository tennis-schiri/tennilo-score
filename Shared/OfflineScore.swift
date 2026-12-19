import Foundation

// Rule reducer for the current demo state, used by watchOS before transmission.
// Phone remains authoritative for the archive; outbox replay uses the same order.
enum OfflineScore {
    static func supports(_ op: String) -> Bool {
        ["pointA", "pointB", "undo", "firstServeA", "firstServeB", "setupChoice0", "setupChoice1", "setupBack", "dismissRest", "dismissDecision", "dismissFinish", "retireA", "retireB"].contains(op)
    }
    static func serving(_ s: DemoState, _ c: DemoConfig) -> Int {
        if c.mode == "double", let order = s.serveOrder, order.count == 4 {
            let n = s.points.reduce(0,+)
            let index = s.tb ? ((s.tbStart ?? 0) + (n == 0 ? 0 : (n+1)/2)) % 4 : s.games.reduce(0,+) % 4
            if let key = order[index], let team = Int(key.split(separator: ":")[0]), (0...1).contains(team) { return team }
        }
        if s.tb && c.mode != "double" { let first = s.tbFirstServer ?? s.server; return ((s.points.reduce(0,+)+1)/2)%2 == 0 ? first : 1-first }
        return s.server
    }
    static func setup(_ s: inout DemoState, _ c: DemoConfig) {
        if c.mode == "double" && !s.finished && (s.setupCount ?? 0) < 2 && !s.setupPending { s.setupPending = true; s.setupStage = "server"; s.chosenServer = nil }
    }
    static func setWinner(_ w: Int, _ s: inout DemoState, _ c: DemoConfig, loser: Int?) {
        let wasMTB = s.mtb
        s.completed.append(wasMTB ? s.points : s.games)
        var markers = s.completedTB ?? []
        while markers.count < s.completed.count - 1 { markers.append(nil) }
        markers.append(wasMTB ? "mtb" : loser.map(String.init)); s.completedTB = markers
        s.sets[w] += 1
        if s.sets[w] >= c.sets/2+1 { s.finished = true; s.winner = w; s.tb = false; s.mtb = false; return }
        s.games = [0,0]; s.points = [0,0]; s.deuceCount = 0; s.setBallCount = [0,0]; s.tb = false; s.mtb = false; s.tbStart = 0
        s.serveOrder = []; s.receiveDeuce = [nil,nil]; s.setupCount = 0; s.setupPending = false
        if c.finalset == "mtb", c.sets > 1, s.sets == [c.sets/2,c.sets/2] { s.tb = true; s.mtb = true; s.tbFirstServer = s.server }
        setup(&s,c)
    }
    static func gameWinner(_ w: Int, _ s: inout DemoState, _ c: DemoConfig) {
        let old = serving(s,c); s.deuceCount = 0; s.games[w] += 1; s.points = [0,0]; s.server = 1-old
        s.sideChange = s.games.reduce(0,+)%2 == 1
        if s.games[w] >= c.games && (c.isNK4 || s.games[w]-s.games[1-w] >= 2) { setWinner(w,&s,c,loser:nil) }
        else if s.games == [c.games-(c.isNK4 ? 1 : 0),c.games-(c.isNK4 ? 1 : 0)] { s.tb = true; s.tbStart = s.games.reduce(0,+)%4; s.tbFirstServer = 1-old }
        else { setup(&s,c) }
    }
    static func setBall(_ w: Int, _ s: DemoState, _ c: DemoConfig) -> Bool {
        if s.finished { return false }
        let a=s.points[w], b=s.points[1-w]
        if s.tb { return a+1 >= (s.mtb ? 10 : c.tb) && a+1-b >= 2 }
        let game = c.deuce == "noad" ? a >= 3 : a == 4 || (a == 3 && b < 3)
        return game && s.games[w]+1 >= c.games && (c.isNK4 || s.games[w]+1-s.games[1-w] >= 2)
    }
    static func apply(_ op: String, to d: inout DemoSnapshot, at time: Double) -> Bool {
        var s=d.state; let prior=s; let c=d.config; var history=d.undoStates ?? []
        guard s.points.count == 2, s.games.count == 2, s.sets.count == 2, (0...1).contains(s.server), s.completed.allSatisfy({$0.count == 2}), c.names.count == 2, c.partners.count == 2 else { return false }
        // A pre-0.3.2 doubles snapshot lacks serve order. Wait for one full sync.
        if c.mode == "double" && s.setupCount == nil && !s.awaitingServe { return false }
        var dismissed = false, finishDismissed = false
        if op == "undo" {
            guard let previous=history.popLast() else { return false }; s=previous
        } else if op == "firstServeA" || op == "firstServeB" {
            guard s.awaitingServe else { return false }; s.awaitingServe=false; s.server=op == "firstServeA" ? 0 : 1; setup(&s,c)
        } else if op == "setupBack" {
            guard s.setupPending, s.setupStage == "return" else { return false }; s.setupStage="server"; s.chosenServer=nil
        } else if op.hasPrefix("setupChoice") {
            guard s.setupPending, let choice=Int(op.suffix(1)), (0...1).contains(choice) else { return false }
            let team=s.server, receiver=1-team
            if s.setupStage != "return" { s.chosenServer="\(team):\(choice)"; s.setupStage="return" }
            else {
                guard let key=s.chosenServer, let player=Int(key.suffix(1)), (0...1).contains(player) else { return false }
                let other="\(team):\(1-player)"; var order=s.serveOrder ?? []
                if (s.setupCount ?? 0)==0 { order=[key,nil,other,nil] }
                else { guard order.count==4 else { return false }; order[1]=key; order[3]=other }
                s.serveOrder=order; var receive=s.receiveDeuce ?? [nil,nil]; if receive.count != 2 { receive=[nil,nil] }
                receive[receiver]="\(receiver):\(receiver == 0 ? 1-choice : choice)"; s.receiveDeuce=receive
                s.setupCount=(s.setupCount ?? 0)+1; s.setupPending=false
                if s.mtb && s.setupCount == 1 { s.tbStart=0; s.tbFirstServer=team }
            }
        } else if op == "dismissRest" || op == "dismissDecision" { dismissed=true }
        else if op == "dismissFinish" { guard s.finished else { return false }; finishDismissed=true }
        else if op == "retireA" || op == "retireB" { guard !s.finished && !s.awaitingServe else { return false }; history.append(s); s.finished=true; s.winner=op == "retireA" ? 1 : 0; s.finishReason="retirement"; s.setupPending=false }
        else if op == "pointA" || op == "pointB" {
            guard !s.finished && !s.awaitingServe && !s.setupPending else { return false }
            let w=op == "pointA" ? 0 : 1, other=1-w
            history.append(s); s.sideChange=false
            var sb=s.setBallCount ?? [0,0], mb=s.matchBallCount ?? [0,0]
            if sb.count != 2 { sb=[0,0] }; if mb.count != 2 { mb=[0,0] }
            for i in 0...1 where setBall(i,s,c) { sb[i]+=1; if s.sets[i]+1 >= c.sets/2+1 { mb[i]+=1 } }
            s.setBallCount=sb; s.matchBallCount=mb
            let beforeDeuce=s.points == [3,3] && !s.tb && c.deuce != "noad"
            s.pointCount+=1
            if s.tb {
                s.points[w]+=1
                if s.points[w] >= (s.mtb ? 10 : c.tb) && s.points[w]-s.points[other]>=2 {
                    let loser=s.points[other]; if !s.mtb { s.games[w]+=1; s.server=1-(s.tbFirstServer ?? s.server) }
                    setWinner(w,&s,c,loser:loser); s.sideChange = !s.finished
                } else { let n=s.points.reduce(0,+); s.sideChange=c.tbEnds == "144" ? n>=1 && (n-1)%4==0 : n>0 && n%6==0 }
            } else if c.deuce == "noad" { s.points[w]+=1; if s.points[w]>=4 { gameWinner(w,&s,c) } }
            else if s.points[w]==4 { gameWinner(w,&s,c) }
            else if s.points[w]==3 && s.points[other]==4 { s.points[other]=3 }
            else if s.points[w]>=3 && s.points[other]<3 { gameWinner(w,&s,c) }
            else { s.points[w]+=1 }
            if !s.tb && !s.finished && c.deuce != "noad" && s.points == [3,3] && !beforeDeuce { s.deuceCount=(s.deuceCount ?? 0)+1 }
            if s.mtb && c.mode == "double" && !s.finished && s.setupCount == 1 && s.points.reduce(0,+)==1 { s.server=1-(s.tbFirstServer ?? s.server); setup(&s,c) }
        } else { return false }
        d.undoStates=Array(history.suffix(80)); d.state=s
        updatePresentation(&d, prior: prior, operation: op, oldTime: d.sentAt, time: time, dismissed: dismissed, finishDismissed: finishDismissed)
        return true
    }
    static func updatePresentation(_ d: inout DemoSnapshot, prior: DemoState, operation: String, oldTime: Double, time: Double, dismissed: Bool, finishDismissed: Bool) {
        guard var p=d.presentation else { return }; let s=d.state, c=d.config
        let en=p.english, active = !s.finished || s.finishReason == "retirement"
        let label:(String,String)->String = { en ? $1 : $0 }
        let name:(Int)->String = { i in c.mode == "double" ? c.names[i]+" / "+c.partners[i] : c.names[i] }
        let person:(String?)->String? = { key in guard let key, let t=Int(key.prefix(1)), let i=Int(key.suffix(1)), (0...1).contains(t), (0...1).contains(i) else { return nil }; return i==0 ? c.names[t] : c.partners[t] }
        let cols=max(c.sets,s.completed.count+(active ? 1:0),1), markers=s.completedTB ?? []
        p.columns=(0..<cols).map { i in let mark=i<markers.count ? markers[i] : nil; let live=i==s.completed.count && active && s.tb; return String(i+1)+(mark == "mtb" || (live && s.mtb) ? " MTB" : mark != nil || live ? " TB" : "") }
        p.rows=(0...1).map { t in (0..<cols).map { i in i<s.completed.count ? String(s.completed[i][t]) : i==s.completed.count && active ? String(s.mtb ? s.points[t] : s.games[t]) : "–" } }
        p.setMain=p.rows; p.setTieBreak=(0...1).map { t in (0..<cols).map { i in if i<markers.count, i<s.completed.count, let m=markers[i], let n=Int(m) { return String(s.completed[i][t]>s.completed[i][1-t] ? max(c.tb,n+2) : n) }; if i==s.completed.count && active && s.tb && !s.mtb { return String(s.points[t]) }; return "" } }
        p.cellStyles=(0...1).map { t in (0..<cols).map { i in i<s.completed.count ? (s.completed[i][t]>s.completed[i][1-t] ? "win":"loss") : i==s.completed.count && active ? "current":"empty" } }
        // Match the phone's court perspective, including local/offline points.
        p.names=c.names; p.leftIcons=["",""]; p.rightIcons=["",""]
        let server=serving(s,c), receiver=1-server
        let n=s.points.reduce(0,+), deuceCourt=n%2==0
        let noAd=c.deuce=="noad" && !s.tb && s.points == [3,3]
        if !s.finished && !s.awaitingServe && !s.setupPending {
            func place(_ icon: String, _ team: Int, left: Bool) {
                if left { p.leftIcons[team]=icon } else { p.rightIcons[team]=icon }
            }
            place("🎾", server, left: !noAd && (server==0 ? !deuceCourt : deuceCourt))
            if c.mode=="double" {
                var serverKey: String?
                if let order=s.serveOrder, order.count==4 {
                    let slot=s.tb ? ((s.tbStart ?? 0)+(n==0 ? 0:(n+1)/2))%4 : s.games.reduce(0,+)%4
                    serverKey=order[slot]
                    if let serverName=person(serverKey) { p.names[server]=serverName }
                }
                var receiverLeft=true
                if let rec=s.receiveDeuce, rec.count==2, let key=rec[receiver],
                   let deuceIndex=Int(key.suffix(1)), (0...1).contains(deuceIndex) {
                    var index=deuceCourt ? deuceIndex : 1-deuceIndex
                    if noAd && c.mixed, let men=c.men, men.count==2,
                       men.allSatisfy({ (0...1).contains($0) }),
                       let serverKey, let serverIndex=Int(serverKey.suffix(1)) {
                        index=serverIndex==men[server] ? men[receiver] : 1-men[receiver]
                    }
                    p.names[receiver]=person("\(receiver):\(index)") ?? c.names[receiver]
                    receiverLeft=receiver==0 ? index != deuceIndex : index == deuceIndex
                }
                place("returnRacket", receiver, left: receiverLeft)
            }
        }
        p.scores=(0...1).map { i in if s.finished { return "–" }; if s.tb { return String(s.points[i]) }; if s.points[i]==4 { return "AD" }; return ["0","15","30","40"][min(3,max(0,s.points[i]))] }
        p.canUndo = !(d.undoStates ?? []).isEmpty; p.phaseStyle=""; p.sideHint=""
        if s.finished { p.phase=label("MATCH BEENDET","MATCH OVER"); p.finishWinner=s.winner.map(name); p.finishResult=s.completed.map { "\($0[0]):\($0[1])" }.joined(separator:" "); p.finishReason=s.finishReason == "retirement" ? label("Aufgabe","Retirement") : nil; p.finishDismissed=finishDismissed }
        else if s.setupPending { p.phase=label("AUFSTELLUNG FESTLEGEN","SET LINEUP"); let isServer=s.setupStage != "return", t=isServer ? s.server:1-s.server; p.setupTitle=isServer ? label("Aufschläger · Team ","Server · Team ")+(t==0 ? "A":"B") : label("Wer steht LINKS beim Return?","Who receives on the LEFT?"); p.setupStep=label("SATZ ","SET ")+String(s.completed.count+1)+" · "+label("SPIEL ","GAME ")+String((s.setupCount ?? 0)+1)+" · "+(isServer ? "1/2":"2/2"); p.setupNames=[c.names[t],c.partners[t]]; p.setupChoices=p.setupNames; p.setupLabels=isServer ? ["",""]:[label("LINKS","LEFT"),label("LINKS","LEFT")]; p.setupBackVisible = !isServer }
        else if (0...1).contains(where:{setBall($0,s,c) && s.sets[$0]+1>=c.sets/2+1}) { p.phase=label("MATCHBALL","MATCH POINT"); p.phaseStyle="matchball" }
        else if (0...1).contains(where:{setBall($0,s,c)}) { p.phase=label("SATZBALL","SET POINT"); p.phaseStyle="setball" }
        else if s.tb { p.phase=s.mtb ? "MATCH-TIEBREAK":"TIEBREAK" }
        else if s.points == [3,3] { p.phase=c.deuce=="noad" ? label("NO-AD · ENTSCHEIDUNGSPUNKT","NO-AD · DECIDING POINT"):label("EINSTAND","DEUCE"); p.phaseStyle=c.deuce=="noad" ? "noad":"deuce" }
        else { p.phase=label("SATZ ","SET ")+String(s.completed.count+1)+" · "+label("SPIEL ","GAME ")+String(s.games.reduce(0,+)+1) }
        if !s.setupPending { p.setupChoices=nil }; if !s.awaitingServe { p.firstServeChoices=nil }
        let previousPresentation=p
        p.restUntil=nil; p.restTitle=nil; p.restTime=nil; p.restStartedAt=nil; p.restLimit=nil; p.decisionUntil=nil; p.decisionMessage=nil
        if !s.finished && !dismissed && operation.hasPrefix("point") {
            let setEnd = s.completed.count > prior.completed.count
            let side = s.sideChange == true
            if side || setEnd {
                p.restTitle = setEnd ? (side ? label("SEITENWECHSEL + SATZPAUSE","CHANGE ENDS + SET BREAK") : label("SATZPAUSE","SET BREAK")) : label("SEITENWECHSEL","CHANGE ENDS")
                p.restStartedAt=time; p.restUntil=time+3
                if setEnd { p.restLimit=120; p.restTime="02:00"; p.restUntil=time+120 }
                else if side && c.isNK4 && !prior.tb { p.restLimit=60; p.restTime="01:00" }
                else if side && !prior.tb && s.games.reduce(0,+) != 1 { p.restLimit=90; p.restTime="01:30" }
                p.phase=p.restTitle ?? ""; p.phaseStyle="rest"
            }
            if c.deuce == "noad" && !s.tb && !s.setupPending && s.points == [3,3] && prior.points != [3,3] {
                p.decisionMessage = c.mixed ? label("Männer auf Männer · Frauen auf Frauen","Men to men · women to women") : label("Rückschläger entscheidet über die Seite","Receiver chooses the side")
                p.decisionUntil=time+3
            }
        }
        if operation == "dismissRest", previousPresentation.restLimit != 120, let title=previousPresentation.restTitle {
            p.restTitle=title; p.restTime=previousPresentation.restTime; p.restLimit=previousPresentation.restLimit
            p.restStartedAt=previousPresentation.restStartedAt; p.restUntil=time-1
            p.phase=title; p.phaseStyle="rest"
        }
        let parts=p.clock.split(separator:":").compactMap{Int($0)}
        if parts.count==2 { let sec=parts[0]*60+parts[1]+max(0,Int(time-oldTime)); p.clock=String(format:"%02d:%02d",sec/60,sec%60) }
        d.sentAt=time; d.presentation=p
    }
}
