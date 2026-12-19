import Foundation

@main enum Offline032Tests {
 static func make(sets:Int=3,games:Int=6,tb:Int=7,deuce:String="adv",final:String="mtb",mode:String="single",mixed:Bool=false,ends:String="6") -> DemoSnapshot {
  let c=DemoConfig(mode:mode,mixed:mixed,names:["A","B"],partners:["A2","B2"],sets:sets,games:games,deuce:deuce,tb:tb,finalset:final,tbEnds:ends)
  let s=DemoState(sets:[0,0],completed:[],games:[0,0],points:[0,0],server:0,awaitingServe:false,tb:false,mtb:false,finished:false,winner:nil,pointCount:0,setupPending:false,finishReason:nil,setupCount:0)
  return DemoSnapshot(matchID:"test",config:c,state:s,sentAt:100,presentation:nil,undoStates:[])
 }
 static func act(_ d:inout DemoSnapshot,_ op:String){ precondition(OfflineScore.apply(op,to:&d,at:d.sentAt+1),"failed \(op)") }
 static func game(_ d:inout DemoSnapshot,_ side:Int){ for _ in 0..<4 {act(&d,side==0 ? "pointA":"pointB")} }
 static func main() throws {
  var d=make(); for _ in 0..<3 {act(&d,"pointA");act(&d,"pointB")}; assert(d.state.points == [3,3]); act(&d,"pointA");assert(d.state.points == [4,3]);act(&d,"pointB");assert(d.state.points == [3,3]);act(&d,"pointA");act(&d,"pointA");assert(d.state.games == [1,0] && d.state.server == 1);act(&d,"undo");assert(d.state.points == [4,3] && d.state.games == [0,0]);print("OK deuce, advantage, game, undo")
  var n=make(sets:1,games:4,deuce:"noad");for _ in 0..<3 {act(&n,"pointA");act(&n,"pointB")};act(&n,"pointB");assert(n.state.games == [0,1]);print("OK no-ad")
  var t=make(sets:1,tb:10,ends:"144");for _ in 0..<6 {game(&t,0);game(&t,1)};assert(t.state.tb && t.state.games == [6,6]);act(&t,"pointA");assert(t.state.sideChange == true && OfflineScore.serving(t.state,t.config)==1);for _ in 0..<9 {act(&t,"pointA")};assert(t.state.finished && t.state.completed==[[7,6]] && t.state.completedTB==["0"]);act(&t,"undo");assert(t.state.tb && t.state.points==[9,0]);print("OK 10-point TB, side change, match finish and undo")
  var m=make(games:4);for _ in 0..<4 {game(&m,0)};for _ in 0..<4 {game(&m,1)};assert(m.state.mtb && m.state.sets == [1,1]);for _ in 0..<10 {act(&m,"pointA")};assert(m.state.finished && m.state.completed==[[4,0],[0,4],[10,0]] && m.state.completedTB?.last == "mtb");print("OK short sets and deciding MTB")
  var best5=make(sets:5,games:4,final:"set");for _ in 0..<3 {for _ in 0..<4 {game(&best5,0)}};assert(best5.state.finished && best5.state.sets==[3,0]);print("OK best of five")
  var b=make(mode:"double",mixed:true);b.state.awaitingServe=true;act(&b,"firstServeA");assert(b.state.setupPending);act(&b,"setupChoice1");assert(b.state.setupStage=="return");act(&b,"setupBack");act(&b,"setupChoice0");act(&b,"setupChoice1");assert(b.state.serveOrder==["0:0",nil,"0:1",nil]);game(&b,0);assert(b.state.setupPending && b.state.server==1);act(&b,"setupChoice0");act(&b,"setupChoice1");assert(b.state.serveOrder==["0:0","1:0","0:1","1:1"]);game(&b,1);assert(OfflineScore.serving(b.state,b.config)==0);print("OK doubles/mixed lineups and server rotation")
  let base=make();var predicted=base;var queue:[WatchCommand]=[];for op in ["pointA","pointA","pointB","undo","pointB","pointA","pointA"] {let command=WatchCommand(matchID:base.matchID,operation:op,expected:predicted.state);queue.append(command);precondition(OfflineScore.apply(op,to:&predicted,at:command.createdAt))};let bytes=try JSONEncoder().encode(WatchOfflineJournal(base:base,pending:queue));let restored=try JSONDecoder().decode(WatchOfflineJournal.self,from:bytes);var reloaded=restored.base;for cmd in restored.pending {assert(reloaded.state==cmd.expected);precondition(OfflineScore.apply(cmd.operation,to:&reloaded,at:cmd.createdAt))};assert(reloaded.state==predicted.state);var ackBase=base;precondition(OfflineScore.apply(queue[0].operation,to:&ackBase,at:queue[0].createdAt));for cmd in queue.dropFirst(){precondition(OfflineScore.apply(cmd.operation,to:&ackBase,at:cmd.createdAt))};assert(ackBase.state==predicted.state);print("OK persistent outbox, restart, ACK rebase")
  var k=make(games:4,deuce:"noad");k.config.format="nk4"
  for _ in 0..<3 {act(&k,"pointA");act(&k,"pointB")};act(&k,"pointA");assert(k.state.games == [1,0] && k.state.sideChange == true)
  game(&k,1);assert(k.state.sideChange == false);game(&k,0);game(&k,1);game(&k,0);game(&k,1)
  assert(k.state.tb && k.state.games == [3,3] && k.state.tbFirstServer == 0)
  for _ in 0..<3 {act(&k,"pointA");act(&k,"pointB")};assert(k.state.sideChange == true)
  for _ in 0..<3 {act(&k,"pointA");act(&k,"pointB")};act(&k,"pointA");assert(OfflineScore.setBall(0,k.state,k.config));act(&k,"pointA")
  assert(k.state.completed == [[4,3]] && k.state.completedTB == ["6"] && k.state.server == 1)
  act(&k,"undo");assert(k.state.tb && k.state.points == [7,6]);act(&k,"pointA")
  game(&k,1);assert(k.state.sideChange == true);game(&k,1);assert(k.state.sideChange == false);game(&k,1);game(&k,1)
  assert(k.state.mtb && k.state.completed == [[4,3],[0,4]] && k.state.sideChange == false)
  for _ in 0..<9 {act(&k,"pointA");act(&k,"pointB")};act(&k,"pointA");assert(!k.state.finished);act(&k,"pointA")
  assert(k.state.finished && k.state.completed == [[4,3],[0,4],[11,9]])
  let kRestored=try JSONDecoder().decode(DemoSnapshot.self,from:JSONEncoder().encode(k));assert(kRestored.config.isNK4)
  var k2=make(games:4,deuce:"noad");k2.config.format="nk4";for _ in 0..<2 {game(&k2,0);game(&k2,1)};game(&k2,0);for _ in 0..<3 {act(&k2,"pointA")};assert(OfflineScore.setBall(0,k2.state,k2.config));act(&k2,"pointA");assert(k2.state.completed == [[4,2]])
  var standard=make(games:4);for _ in 0..<3 {game(&standard,0);game(&standard,1)};assert(!standard.state.tb);game(&standard,0);game(&standard,1);assert(standard.state.tb)
  print("OK NK4 3:3 TB, 4:3 and 4:2 sets, MTB 11:9, No-Ad, per-set side change, undo, Codable and standard short set")
  let basePresentation = try JSONDecoder().decode(DemoWatchPresentation.self, from: Data(#"{"phase":"","phaseStyle":"","names":["A","B"],"scores":["0","0"],"leftIcons":["",""],"rightIcons":["",""],"columns":[],"rows":[[],[]],"cellStyles":[[],[]],"clock":"00:00","sideHint":"","english":false,"canUndo":false}"#.utf8))
  // Offline display must keep both icons and change court with every point.
  var roles=make(mode:"double")
  roles.presentation=basePresentation
  roles.state.serveOrder=["0:0","1:0","0:1","1:1"]
  roles.state.receiveDeuce=["0:0","1:0"]
  roles.state.setupCount=2
  act(&roles,"pointA")
  assert(roles.presentation?.leftIcons == ["🎾",""] && roles.presentation?.rightIcons == ["","returnRacket"])
  assert(roles.presentation?.names == ["A","B2"])
  act(&roles,"pointB")
  assert(roles.presentation?.leftIcons == ["","returnRacket"] && roles.presentation?.rightIcons == ["🎾",""])
  assert(roles.presentation?.names == ["A","B"])
  act(&roles,"undo")
  assert(roles.presentation?.rightIcons == ["","returnRacket"])
  roles.state.games=[0,1];roles.state.points=[0,0]
  act(&roles,"pointA")
  assert(roles.presentation?.leftIcons == ["returnRacket",""] && roles.presentation?.rightIcons == ["","🎾"])
  assert(roles.presentation?.names == ["A2","B"])
  var mixedRoles=make(deuce:"noad",mode:"double",mixed:true)
  mixedRoles.config.men=[0,1];mixedRoles.presentation=basePresentation
  mixedRoles.state.serveOrder=["0:0","1:0","0:1","1:1"];mixedRoles.state.receiveDeuce=["0:0","1:0"];mixedRoles.state.setupCount=2
  mixedRoles.state.points=[3,2];act(&mixedRoles,"pointB")
  assert(mixedRoles.presentation?.names == ["A","B2"] && mixedRoles.presentation?.rightIcons == ["🎾","returnRacket"])
  for isNK4 in [false,true] {
      var overlay=make(games:isNK4 ? 4 : 6,deuce:"noad")
      if isNK4 { overlay.config.format="nk4" }
      overlay.presentation=basePresentation
      for _ in 0..<3 {act(&overlay,"pointA");act(&overlay,"pointB")}
      assert(overlay.presentation?.decisionUntil != nil && overlay.presentation?.decisionMessage?.contains("Rückschläger") == true)
      let count=overlay.state.pointCount
      act(&overlay,"dismissDecision");assert(overlay.state.pointCount==count && overlay.presentation?.decisionUntil == nil)
      act(&overlay,"pointA")
      assert(overlay.presentation?.sideHint == "" && overlay.presentation?.phase == "SEITENWECHSEL")
      if isNK4 {assert(overlay.presentation?.restLimit == 60)} else {assert(overlay.presentation?.restLimit == nil)}
      act(&overlay,"dismissRest");assert(overlay.presentation?.restTitle == "SEITENWECHSEL")
  }
  // A set break remains visible for the full two minutes unless explicitly ended.
  var setBreakDouble=make(games:4,deuce:"noad",mode:"double")
  setBreakDouble.presentation=basePresentation
  setBreakDouble.state.games=[3,0];setBreakDouble.state.points=[3,0]
  setBreakDouble.state.serveOrder=["0:0","1:0","0:1","1:1"]
  setBreakDouble.state.receiveDeuce=["0:0","1:0"];setBreakDouble.state.setupCount=2
  act(&setBreakDouble,"pointA")
  assert(setBreakDouble.state.setupPending && setBreakDouble.presentation?.restLimit == 120)
  assert(setBreakDouble.presentation?.restUntil == setBreakDouble.sentAt+120)
  assert(setBreakDouble.presentation?.restTime == "02:00")
  act(&setBreakDouble,"dismissRest")
  assert(setBreakDouble.state.setupPending && setBreakDouble.presentation?.restUntil == nil)
  assert(setBreakDouble.presentation?.setupChoices != nil)
  var pauses=make(games:6,deuce:"noad");pauses.presentation=basePresentation
  game(&pauses,0);game(&pauses,0);game(&pauses,0);assert(pauses.presentation?.restLimit == 90)
  game(&pauses,0);game(&pauses,0);game(&pauses,0);assert(pauses.presentation?.restLimit == 120)
  var nkPauses=make(games:4,deuce:"noad");nkPauses.config.format="nk4";nkPauses.presentation=basePresentation
  game(&nkPauses,0);assert(nkPauses.presentation?.restLimit == 60)
  game(&nkPauses,0);game(&nkPauses,0);game(&nkPauses,0);assert(nkPauses.presentation?.restLimit == 120)
  pauses.presentation?.warmupDeadline=12345
  let timingRoundTrip=try JSONDecoder().decode(DemoSnapshot.self,from:JSONEncoder().encode(pauses));assert(timingRoundTrip.presentation?.warmupDeadline == 12345)
  var draft=WatchNewMatchDraft();draft.mode="nk4";draft.applyNK4Rules();assert(draft.games==4 && draft.sets==3 && draft.deuce=="noad" && draft.tb==7 && draft.tbEnds=="6" && draft.finalset=="mtb")
  var r=make();act(&r,"retireB");assert(r.state.finished && r.state.winner==0);act(&r,"undo");assert(!r.state.finished);print("OK retirement and undo")
 }
}
