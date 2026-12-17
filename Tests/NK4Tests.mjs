import fs from 'node:fs';
import vm from 'node:vm';
import assert from 'node:assert/strict';
const html=fs.readFileSync(new URL('../iPhone/DemoResources/index.html',import.meta.url),'utf8');
const src=html.match(/<script>([\s\S]*?)<\/script>/)[1];
new vm.Script(src);
const range=(start,end)=>src.slice(src.indexOf(start),src.indexOf(end,src.indexOf(start)));
const lines=(name)=>{const i=src.indexOf('function '+name+'('); assert(i>=0); const start=src.slice(i); const j=start.indexOf('\n'); if(start.slice(0,j).endsWith('}'))return start.slice(0,j);const k=start.indexOf('\n}');assert(k>0);return start.slice(0,k+2)};
const functions=[
 range('function nk4Mode(', '/* Offline-first match archive.'),
 ...['fresh','chooseFirstServe','snapshot','teamDisplayName','retirementActive','formatRestTime','setRest','showDecisionBanner','renderDecisionBanner','event','historyScore','pointContext','isFinal','currentGame','currentServer','servingTeam','beginNewSet','setWinner','gameWinner','gameWinsWithNextPoint','setBallFor','matchBallFor','phaseLabel','tbChangeEnds','point','displayPoints','applyArchiveConfig','watchModeFields','wwSteps','modeFields','watchCorrectApply'].map(lines)
].join('\n');
// Use the production reducer and UI configuration functions, with a lightweight DOM/timer mock.
const el={};const $=id=>el[id]??={value:'',classList:{classes:new Set(),toggle(k,v){if(v)this.classes.add(k);else this.classes.delete(k)},contains(k){return this.classes.has(k)}},disabled:false,textContent:''};
const ctx=vm.createContext({$,config:null,state:null,undo:[],events:[],started:0,toastTimer:null,restBannerTimer:null,decisionBannerTimer:null,selectedHistorySet:null,watchConfigOpen:false,currentMatchId:'',currentMatchCreatedAt:0,firstServeAt:null,archiveReady:true,archiveEarlyScoring:false,makeMatchId:()=>Math.random().toString(),clone:structuredClone,document:{querySelectorAll:()=>[],querySelector:()=>({classList:{toggle(){}}})},renderPhoneGenderSelections(){},syncPhoneToWatch(){},render(){},renderRest(){},renderDecisionBanner(){},returner:()=>null,note(){},elapsed:()=>'',setTimeout:()=>0,clearTimeout(){},requestSetup(){},closeWatchMenu(){},Date,console});
vm.runInContext(functions,ctx);
function go(mode='nk4',opts={}){Object.assign(el,{});
 for(const [k,v] of Object.entries({mode,sets:'3',games:'6',tiebreakTarget:'7',deuce:'adv',finalset:'mtb',tbEnds:'144',playerA:'Micha',playerB:'Max',partnerA:'A2',partnerB:'B2',genderplayerA:'m',genderplayerB:'w'}))$(k).value=v;
 vm.runInContext('modeFields()',ctx);for(const [k,v] of Object.entries(opts))$(k).value=v;
 vm.runInContext('initConfig();fresh();chooseFirstServe(0)',ctx);
}
function get(){return structuredClone(ctx.state)}
function act(w){vm.runInContext('state.rest=null;state.decisionBanner=null;point('+w+')',ctx)}
function game(w){for(let i=0;i<4;i++)act(w)}
const ball=w=>vm.runInContext('setBallFor('+w+')',ctx);
go();assert.equal(ctx.config.format,'nk4');assert.equal(ctx.config.mode,'single');assert.equal(ctx.config.games,4);assert.equal(ctx.config.deuce,'noad');assert.equal(ctx.config.tb,7);assert.equal(ctx.config.tbEnds,'6');assert.equal($('games').disabled,true);assert.equal($('customMatchFormat').classList.contains('hidden'),true);assert.equal($('customScoringRules').classList.contains('hidden'),true);assert.match(html,/<option value="nk4">NK4<\/option>/);assert.match(html,/class="side-hint hidden" id="sideHint"/);
$('watchMode').value='nk4';vm.runInContext('watchModeFields()',ctx);assert.deepEqual([...vm.runInContext('wwSteps()',ctx)],['mode','nameA','nameB','first','review']);
for(let i=0;i<3;i++){act(0);act(1)}assert.match(get().decisionBanner.message,/Rückschläger entscheidet/);act(0);assert.deepEqual(get().games,[1,0]);assert.equal(get().rest.limit,60);assert.equal(get().sideChange,true);assert.equal(get().server,1);
game(1);assert.equal(get().sideChange,false);game(0);assert.equal(get().sideChange,true);game(1);game(0);game(1);assert.deepEqual(get().games,[3,3]);assert.equal(get().tb,true);assert.equal(get().tbFirstServer,0);assert.equal(get().sideChange,false);
for(let i=0;i<6;i++)act(i%2);assert.equal(get().sideChange,true);assert.equal(get().rest.kind,'side-brief');assert.equal(get().rest.showTimer,false);
for(let i=0;i<3;i++){act(0);act(1)}assert.deepEqual(get().points,[6,6]);act(0);assert.equal(get().tb,true);assert.equal(ball(0),true);act(0);assert.deepEqual(get().completed,[[4,3]]);assert.deepEqual(get().completedTB,[6]);assert.equal(get().server,1);assert.equal(get().sideChange,true);
ctx.state=ctx.undo.pop().state;assert.deepEqual(get().points,[7,6]);assert.equal(get().tb,true);act(0);
game(1);assert.deepEqual(get().games,[0,1]);assert.equal(get().sideChange,true);game(1);assert.equal(get().sideChange,false);game(1);game(1);assert.deepEqual(get().completed,[[4,3],[0,4]]);assert.equal(get().mtb,true);assert.equal(get().sideChange,false);
for(let i=0;i<9;i++){act(0);act(1)}act(0);assert.equal(get().finished,false);act(0);assert.deepEqual(get().completed,[[4,3],[0,4],[11,9]]);assert.equal(get().finished,true);
const saved=structuredClone(ctx.config);go('single',{games:'4'});assert.equal(ctx.config.format,undefined);ctx.saved=saved;vm.runInContext('applyArchiveConfig(saved)',ctx);assert.equal($('mode').value,'nk4');assert.equal($('games').disabled,true);
go();game(0);game(1);game(0);game(1);game(0);for(let i=0;i<3;i++)act(0);assert.equal(ball(0),true);act(0);assert.deepEqual(get().completed,[[4,2]]);assert.equal(get().sideChange,false);
go();for(let i=0;i<4;i++)game(0);assert.deepEqual(get().completed,[[4,0]]);game(0);game(1);game(0);game(0);game(0);assert.deepEqual(get().completed,[[4,0],[4,1]]);assert.equal(get().finished,true);
go('single',{games:'4'});assert.equal($('games').disabled,false);assert.equal($('customMatchFormat').classList.contains('hidden'),false);assert.equal($('customScoringRules').classList.contains('hidden'),false);for(let i=0;i<3;i++){game(0);game(1)}assert.equal(get().tb,false);game(0);assert.equal(get().completed.length,0);game(1);assert.equal(get().tb,true);
console.log('PASS: NK4 production JS reducer + configuration mock; No-Ad, 4:0/4:1/4:2/4:3, 8:6 TB, 11:9 MTB, undo state, serve rotation, set-relative side switches, 60s rest, archive config, normal short sets unchanged');

for(const mode of ['single','nk4']){
 go(mode,{deuce:'noad'});
 for(let i=0;i<3;i++){act(0);act(1)}
 vm.runInContext('renderDecisionBanner()',ctx);
 assert.equal($('watchDecisionOverlay').classList.contains('hidden'),false);
 assert.match($('watchDecisionMessage').textContent,/Rückschläger entscheidet/);
 const n=get().pointCount;vm.runInContext('point(0)',ctx);assert.equal(get().pointCount,n);
 vm.runInContext('state.decisionBanner.largeUntil=Date.now()-1;renderDecisionBanner()',ctx);
 assert.equal($('watchDecisionOverlay').classList.contains('hidden'),true);
 vm.runInContext('point(0)',ctx);assert.deepEqual(get().games,[1,0]);
}
go('single',{deuce:'adv'});for(let i=0;i<3;i++){act(0);act(1)}assert.equal(get().decisionBanner,null);
console.log('PASS: full-screen No-Ad overlay in NK4 and ordinary singles; no overlay in advantage; dismiss without counting a point; NK4 hides rule fields; no second changeover line');
