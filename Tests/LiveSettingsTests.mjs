import fs from 'node:fs';
import vm from 'node:vm';
import assert from 'node:assert/strict';
const src=fs.readFileSync(new URL('../iPhone/PhoneContentView.swift',import.meta.url),'utf8');
const script=src.match(/private static let liveSettingsJavaScript = #"""\n([\s\S]*?)\n"""#/)[1];
let tests=0;
function make({config={},state={}}={}){
 const elements={};
 const makeElement=()=>({value:'',hidden:false,disabled:false,textContent:'',classList:{toggle(){},contains(){return false}},addEventListener(){},insertAdjacentElement(){}});
 const $=id=>elements[id]??=makeElement();
 const initial={mode:'single',mixed:false,men:[0,0],names:['Micha','Max'],partners:['Partner','Partner 2'],sets:3,games:6,deuce:'adv',tb:7,finalset:'mtb',tbEnds:'6',...config};
 const initialState={awaitingServe:false,finished:false,setupPending:false,pointCount:9,sets:[0,0],games:[1,1],points:[0,0],completed:[],completedTB:[],server:0,tb:false,mtb:false,...state};
 let renders=0,publishes=0,appliedConfigs=0,forwarded=0;
 const messages=[];const archiveRecords=[{id:'one'},{id:'two'}];
 const ctx=vm.createContext({config:structuredClone(initial),state:structuredClone(initialState),currentMatchId:'match-1',events:[{msg:'point',details:{pointWinner:0}}],undo:[],archiveRecords,demoLang:'de',tenniloLastNativeFingerprint:'before',clone:structuredClone,$,document:{createElement:makeElement,addEventListener(){}},window:{webkit:{messageHandlers:{tenniloScore:{postMessage:m=>messages.push(m)}}},TENNILO_NATIVE_ACTION:()=>{forwarded++;return 'applied'}},console,setInterval(){},confirm:()=>true,closePhoneMenu(){},switchTab(){},phoneMenuClick(){},watchMenuScreen:'Root',applyArchiveConfig(){appliedConfigs++},render(){renders++},tenniloPublishNative(){publishes++},exportArchiveRecord(){},async deleteArchivedMatch(id){if(id==='one')archiveRecords.splice(0,1)},snapshot(){ctx.undo.push({state:structuredClone(ctx.state),eventCount:ctx.events.length})},event(msg){ctx.events.unshift({msg})},undoAction(){const x=ctx.undo.pop();if(x){ctx.state=x.state;ctx.events=ctx.events.slice(ctx.events.length-x.eventCount)}},});
 vm.runInContext(script,ctx);
 const draft=patch=>Object.assign(JSON.parse(JSON.stringify(vm.runInContext('tenniloLiveDraft()',ctx))),patch);
 const apply=patch=>ctx.window.TENNILO_NATIVE_ACTION({matchID:'match-1',operation:'settings:'+JSON.stringify(draft(patch))});
 return {ctx,draft,apply,messages,counts:()=>({renders,publishes,appliedConfigs,forwarded})};
}
function test(name,fn){fn();tests++;console.log('OK:',name)}
const rejected=x=>assert.match(x,/^blocked:/);
test('Name correction preserves match, score, original point history',()=>{
 const x=make();const score=structuredClone(x.ctx.state);const event=x.ctx.events[0];
 assert.equal(x.apply({names:['Micha W.','Max']}),'applied');
 assert.deepEqual(x.ctx.state,score);assert.equal(x.ctx.currentMatchId,'match-1');assert.equal(x.ctx.config.names[0],'Micha W.');assert.equal(x.ctx.events[1],event);assert.equal(x.ctx.undo.length,1);assert.equal(x.counts().publishes,1);
});
test('UNDO restores settings and does not erase the previous point',()=>{
 const x=make();const score=structuredClone(x.ctx.state);x.apply({names:['Micha W.','Max'],deuce:'noad'});x.ctx.undoAction();assert.equal(x.ctx.config.names[0],'Micha');assert.equal(x.ctx.config.deuce,'adv');assert.deepEqual(x.ctx.state,score);assert.equal(x.ctx.events.length,1);
});
test('Previous point snapshots retain their historical rules',()=>{
 const x=make();x.ctx.snapshot();x.apply({deuce:'noad'});x.ctx.undoAction();x.ctx.undoAction();assert.equal(x.ctx.config.deuce,'adv');
});
test('No-Ad at zero score allowed',()=>{const x=make();assert.equal(x.apply({deuce:'noad'}),'applied');});
test('No-Ad rejected inside a game; no mutation or event',()=>{const x=make({state:{points:[3,3]}});const old=JSON.stringify(x.ctx.config);rejected(x.apply({deuce:'noad'}));assert.equal(JSON.stringify(x.ctx.config),old);assert.equal(x.ctx.events.length,1);assert.equal(x.ctx.undo.length,0);});
test('Games per set editable before first played game',()=>{const x=make({state:{games:[0,0],points:[0,0],pointCount:0}});assert.equal(x.apply({games:4}),'applied');assert.equal(x.ctx.config.games,4);});
test('Games per set rejected once a game was scored',()=>{const x=make();rejected(x.apply({games:4}));});
test('Tie-break target changes outside TB, not during or after completed TB',()=>{assert.equal(make().apply({tb:10}),'applied');rejected(make({state:{tb:true,points:[2,1],games:[6,6]}}).apply({tb:10}));rejected(make({state:{completed:[[7,6]],completedTB:[5],sets:[1,0]}}).apply({tb:10}));});
test('Tie-break side switching rejected during TB',()=>{rejected(make({state:{tb:true,games:[6,6]}}).apply({tbEnds:'144'}));assert.equal(make().apply({tbEnds:'144'}),'applied');});
test('Match format can increase if current set remains valid',()=>{assert.equal(make().apply({sets:5}),'applied');});
test('Reducing match format cannot make existing match already finished',()=>{rejected(make({state:{sets:[1,0],completed:[[6,0]],completedTB:[null]}}).apply({sets:1}));});
test('No retroactive conversion of deciding set to/from MTB',()=>{rejected(make({config:{finalset:'set'},state:{sets:[1,1],completed:[[6,0],[0,6]],completedTB:[null,null]}}).apply({finalset:'mtb'}));rejected(make({state:{mtb:true,tb:true,sets:[1,1],completed:[[6,0],[0,6]],completedTB:[null,null]}}).apply({finalset:'set'}));});
test('Stale edit and wrong match rejected',()=>{const x=make();const d=x.draft({deuce:'noad'});x.ctx.state.pointCount++;rejected(x.ctx.window.TENNILO_NATIVE_ACTION({matchID:'match-1',operation:'settings:'+JSON.stringify(d)}));assert.equal(x.ctx.window.TENNILO_NATIVE_ACTION({matchID:'other',operation:'settings:'+JSON.stringify(x.draft({deuce:'noad'}))}),'wrongMatch');});
test('Unprepared, finished and pending lineup states reject edits',()=>{for(const state of [{awaitingServe:true},{finished:true},{setupPending:true}]){const x=make({state});rejected(x.apply({deuce:'noad'}));}});
test('Malformed enum, names, numeric values rejected',()=>{const x=make();for(const d of [{games:5},{sets:'3'},{tb:8},{names:['','Max']},{names:['X'.repeat(19),'Max']},{deuce:'bad'},{tbEnds:'bad'},{finalset:'bad'}])rejected(x.apply(d));});
test('Match type stays fixed even if injected field is provided',()=>{const x=make();assert.equal(x.apply({mode:'double',mixed:true,names:['M','Max']}),'applied');assert.equal(x.ctx.config.mode,'single');assert.equal(x.ctx.config.mixed,false);});
test('NK4 is fixed; name edits remain possible',()=>{const x=make({config:{format:'nk4',games:4,deuce:'noad'}});for(const patch of [{games:6},{sets:5},{tb:10},{deuce:'adv'},{finalset:'set'},{tbEnds:'144'}])rejected(x.apply(patch));assert.equal(x.apply({names:['Micha W.','Max']}),'applied');assert.equal(x.ctx.config.format,'nk4');});
test('Existing point/UNDO commands forwarded unchanged',()=>{const x=make();assert.equal(x.ctx.window.TENNILO_NATIVE_ACTION({matchID:'match-1',operation:'pointA'}),'applied');assert.equal(x.counts().forwarded,1);});
test('Original JSON export schema passed to native share',()=>{const x=make();x.ctx.exportArchiveRecord({id:'one',state:{points:[1,0]}});assert.equal(x.messages[0].type,'exportArchive');assert.equal(x.messages[0].record.format,'TENNILO-Score-Match-v1');assert.equal(x.messages[0].record.id,'one');});
{
 const x=make();await x.ctx.deleteArchivedMatch('two');assert.equal(x.messages.length,0);await x.ctx.deleteArchivedMatch('one');assert.equal(x.messages[0].type,'archiveDeleted');assert.equal(x.messages[0].matchID,'one');tests++;console.log('OK: confirmed archive delete only, no cancelled-delete cleanup');
}
console.log(`OK: ${tests} Live-settings / archive bridge tests`);
