import fs from 'node:fs';
import vm from 'node:vm';
import assert from 'node:assert/strict';
const src=fs.readFileSync(new URL('../iPhone/PhoneContentView.swift',import.meta.url),'utf8');
const scripts=Object.fromEntries([...src.matchAll(/private static let (\w+) = #"""\n([\s\S]*?)\n"""#/g)].map(m=>[m[1],m[2]]));
for(const [name,source] of Object.entries(scripts)) if(name.endsWith('JavaScript')) new vm.Script(source);
const fields={matchphase:'SATZ 1 · SPIEL 2',nameA:'Micha',nameB:'Max',scoreA:'15',scoreB:'30',iconLeftA:'🎾',iconRightA:'',iconLeftB:'',iconRightB:'',clock:'03:12',sideHint:'↔ SEITENWECHSEL',setupStep:'1/2',setupWatchTitle:'Aufschläger',setupChoice0:'A',setupChoice1:'B',firstServeA:'Micha',firstServeB:'Max'};
const cell=(textContent,style,main=textContent,tie='')=>({textContent,classList:{contains:x=>x==='watch-set-'+style},querySelector:x=>x==='.set-score-main'?{textContent:main}:x==='sup'&&tie?{textContent:tie}:null});
const elements=Object.fromEntries(Object.entries(fields).map(([k,v])=>[k,{textContent:v,className:'phase-default',classList:{contains:()=>false}}]));
elements.setline={querySelectorAll:s=>s==='.watch-set-col'?[cell('1',''),cell('2TB',''),cell('3','')]:[cell('76','win','7','6'),cell('2','current'),cell('–','empty'),cell('64','loss','6','4'),cell('3','current'),cell('–','empty')]};
let forwarded=0,refreshes=0,selected=-1,retired=-1,setup=0,back=0,finish=0,language='de';
elements.setupBack={click:()=>back++};elements.watchFinishOverlay={click:()=>finish++};
const context=vm.createContext({document:{getElementById:id=>elements[id]},state:{awaitingServe:false,setupPending:false,finished:false,rest:null,decisionBanner:null},config:{mode:'single',deuce:'adv'},demoLang:'de',undo:[1],currentMatchId:'match-1',tenniloPreparedMatch:'match-1',tenniloWarmupDeadline:null,setupStage:'server',setDemoLanguage:v=>language=v,window:{TENNILO_NATIVE_ACTION:c=>{forwarded++;return 'applied'},TENNILO_NATIVE_PUSH:()=>refreshes++},chooseFirstServe:n=>selected=n,chooseSetup:n=>setup=n,tenniloEnsureMobileSetup:()=>{},retireMatch:n=>{retired=n;return true},console});
vm.runInContext(scripts.presentationBridgeJavaScript,context);
const data=vm.runInContext('tenniloDemoPresentation()',context);
assert.equal(data.phase,fields.matchphase);assert.equal(data.names[0],'Micha');assert.equal(data.scores[1],'30');assert.equal(data.leftIcons[0],'🎾');assert.equal(data.columns[1],'2TB');assert.equal(data.rows[0][0],'76');assert.equal(data.setMain[0][0],'7');assert.equal(data.setTieBreak[0][0],'6');assert.equal(data.setMain[1][0],'6');assert.equal(data.setTieBreak[1][0],'4');assert.equal(data.matchPrepared,true);assert.equal(data.cellStyles[1][0],'loss');assert.equal(data.clock,'03:12');assert.equal(data.canUndo,true);
assert.equal(context.window.TENNILO_NATIVE_ACTION({matchID:'match-1',operation:'pointA'}),'applied');assert.equal(forwarded,1);
assert.equal(context.window.TENNILO_NATIVE_ACTION({matchID:'wrong',operation:'retireA'}),'wrongMatch');assert.equal(retired,-1);
assert.equal(context.window.TENNILO_NATIVE_ACTION({matchID:'match-1',operation:'firstServeA'}),'blocked');
context.state.awaitingServe=true;assert.equal(context.window.TENNILO_NATIVE_ACTION({matchID:'match-1',operation:'firstServeB'}),'applied');assert.equal(selected,1);assert.equal(refreshes,1);
context.state.awaitingServe=false;assert.equal(context.window.TENNILO_NATIVE_ACTION({matchID:'match-1',operation:'retireB'}),'applied');assert.equal(retired,1);
context.state.awaitingServe=true;context.tenniloPreparedMatch=null;
assert.equal(vm.runInContext('tenniloDemoPresentation().matchPrepared',context),false);
assert.equal(context.window.TENNILO_NATIVE_ACTION({matchID:'match-1',operation:'firstServeA'}),'blocked');
context.state.awaitingServe=false;context.state.setupPending=true;context.setupStage='return';
assert.equal(vm.runInContext('tenniloDemoPresentation().setupBackVisible',context),true);
assert.equal(context.window.TENNILO_NATIVE_ACTION({matchID:'match-1',operation:'setupBack'}),'applied');assert.equal(back,1);
context.setupStage='server';assert.equal(context.window.TENNILO_NATIVE_ACTION({matchID:'match-1',operation:'setupBack'}),'blocked');
context.state.setupPending=false;context.state.finished=true;
assert.equal(context.window.TENNILO_NATIVE_ACTION({matchID:'match-1',operation:'dismissFinish'}),'applied');assert.equal(finish,1);
assert.equal(context.window.TENNILO_NATIVE_ACTION({matchID:'match-1',operation:'language:en'}),'applied');assert.equal(language,'en');
assert.ok(scripts.bridgeJavaScript.includes('source.cloneNode(true)'));
assert.ok(scripts.menuPolishJavaScript.includes('tenniloWatchDiagnostics'));
assert.ok(scripts.menuPolishJavaScript.includes("getElementById('phoneMenu')"));assert.ok(scripts.menuPolishJavaScript.includes('source.click()'));assert.ok(scripts.menuPolishJavaScript.includes('#phone #phoneMenu .wm-about'));
console.log('OK: JS-Syntax, Demo-Projektion, Weiterleitung vorhandener Punkte, Matchanlage-Gate, TB-Zellwerte, Setup-Zurück, Ergebnis, Sprache, Menü-Selektoren im Mock');

assert.ok(scripts.menuPolishJavaScript.includes("getElementById('phoneMenuGear')"));
assert.ok(scripts.menuPolishJavaScript.includes("stroke=\"currentColor\""));
assert.ok(!fs.readFileSync(new URL("../Watch/WatchContentView.swift",import.meta.url),"utf8").includes('Text("⚙")'));

// Native history note must remain accurate in both languages, including after a
// language switch or an original-demo translation/render update.
const note={textContent:'Die Punkte werden lokal auf diesem Gerät gespeichert. Noch keine Synchronisierung mit anderen Geräten.'};
const root={lang:'de'};
const observers=[];
const noteContext=vm.createContext({
 document:{documentElement:root,getElementById:id=>['phone','phoneMenu'].includes(id)?{}:null,
  querySelector:selector=>selector==='#phoneHistoryPane > .note'?note:null},
 MutationObserver:class{
  constructor(callback){this.callback=callback;observers.push(this)}
  observe(){}
 }
});
const noteSetup=scripts.menuPolishJavaScript.split(' const gear=')[0]+'})();';
vm.runInContext(noteSetup,noteContext);
const deNote='Die Punkte werden lokal gespeichert und bei bestehender Verbindung zwischen dem gekoppelten iPhone und der Apple Watch synchronisiert.';
const enNote='Points are stored locally and synchronized between the paired iPhone and Apple Watch when connected.';
assert.equal(note.textContent,deNote);
root.lang='en';observers[0].callback();assert.equal(note.textContent,enNote);
note.textContent='Points are saved locally on this device. No cross-device synchronization yet.';observers[0].callback();assert.equal(note.textContent,enNote);
root.lang='de';observers[0].callback();assert.equal(note.textContent,deNote);
const watchSource=fs.readFileSync(new URL('../Watch/WatchContentView.swift',import.meta.url),'utf8');
assert.ok(watchSource.includes('word("Match-\\nEinstellungen", "Match\\nsettings")'));
assert.match(watchSource,/Text\(menuTitle\)[\s\S]*?\.lineLimit\(2\)\.minimumScaleFactor\(0\.65\)/);
console.log('OK: native bilingual history note, language switching, Watch menu title wrapping');
