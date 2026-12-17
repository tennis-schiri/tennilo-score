import fs from 'node:fs';
import vm from 'node:vm';
import assert from 'node:assert/strict';
const src=fs.readFileSync(new URL('../iPhone/PhoneContentView.swift',import.meta.url),'utf8');
const scripts=Object.fromEntries([...src.matchAll(/private static let (\w+) = #"""\n([\s\S]*?)\n"""#/g)].map(m=>[m[1],m[2]]));
assert.ok(scripts.betaJavaScript);
function create(overrides={}){
 const calls=[],fields={};
 for(const id of ['mode','playerA','playerB','partnerA','partnerB','sets','games','tiebreakTarget','deuce','finalset','tbEnds','genderplayerA','genderplayerB','genderpartnerA','genderpartnerB'])fields[id]={value:''};
 const ctx=vm.createContext({document:{getElementById:()=>({querySelector:()=>({})})},window:{TENNILO_NATIVE_ACTION:()=>{calls.push('forward');return 'applied'},TENNILO_NATIVE_PUSH:()=>calls.push('push')},state:{finished:false,awaitingServe:true,pointCount:0,games:[0,0],points:[0,0],completed:[],...overrides},currentMatchId:'old',demoLang:'de',archiveReady:true,archiveUnavailable:false,$:id=>fields[id],tenniloPreparedMatch:null,watchConfigOpen:true,persistCurrentMatch:()=>calls.push('persist'),tenniloCloseLiveEditor:()=>calls.push('close'),modeFields:()=>calls.push('mode'),renderPhoneGenderSelections:()=>calls.push('gender'),syncPhoneToWatch:()=>calls.push('sync'),initConfig:()=>calls.push('config'),fresh:()=>{calls.push('fresh');ctx.currentMatchId='new'},chooseFirstServe:n=>calls.push('serve'+n),switchTab:n=>calls.push(n)});
 vm.runInContext(scripts.betaJavaScript,ctx);
 const draft={mode:'single',names:['Micha','Max'],partners:['A2','B2'],genders:['m','w'],sets:3,games:6,tb:7,deuce:'adv',finalset:'mtb',tbEnds:'6',first:1};
 const apply=(changes={},id='old')=>ctx.window.TENNILO_NATIVE_ACTION({matchID:id,operation:'newMatch:'+JSON.stringify({...draft,...changes})});
 return {ctx,calls,fields,apply};
}
{
 const x=create();assert.equal(x.apply(),'applied');assert.equal(x.fields.playerA.value,'Micha');assert.equal(x.fields.mode.value,'single');assert.equal(x.fields.partnerA.value,'');assert.equal(x.ctx.tenniloPreparedMatch,'new');assert.ok(x.calls.indexOf('persist')<x.calls.indexOf('fresh'));assert.ok(x.calls.includes('serve1'));assert.equal(x.ctx.window.TENNILO_NATIVE_READY(),true);assert.equal(x.ctx.window.TENNILO_NATIVE_BOOT_READY,false);
}
{
 const x=create({finished:true,awaitingServe:false,pointCount:100});assert.equal(x.apply({mode:'mixed',genders:['w','m'],sets:5,games:4,tb:10,deuce:'noad',tbEnds:'144'}),'applied');assert.equal(x.fields.mode.value,'mixed');assert.equal(x.fields.genderpartnerA.value,'m');assert.equal(x.fields.genderpartnerB.value,'w');assert.equal(x.fields.tbEnds.value,'144');assert.equal(x.fields.partnerA.value,'A2');
}
{
 const x=create();assert.equal(x.apply({mode:'double',first:0}),'applied');assert.equal(x.fields.mode.value,'double');assert.ok(x.calls.includes('serve0'));
}
{
 const x=create({awaitingServe:false,pointCount:5});assert.match(x.apply(),/^blocked:/);assert.equal(x.calls.length,0);
}
{
 const x=create({awaitingServe:false,games:[1,0]});assert.match(x.apply(),/^blocked:/);assert.equal(x.calls.length,0);
}
{
 const x=create();for(const d of [{mode:'bad'},{names:['','Max']},{names:['a'.repeat(19),'Max']},{sets:'3'},{games:5},{tb:8},{first:3},{genders:['x','m']},{mode:'double',partners:['','x']},{deuce:'bad'},{finalset:'bad'},{tbEnds:'bad'}])assert.equal(x.apply(d),'blocked');assert.equal(x.calls.length,0);assert.equal(x.apply({},'wrong'),'wrongMatch');assert.equal(x.ctx.window.TENNILO_NATIVE_ACTION({matchID:'old',operation:'pointA'}),'applied');assert.deepEqual(x.calls,['forward']);
}
{
 const x=create();x.ctx.archiveReady=false;assert.equal(x.ctx.window.TENNILO_NATIVE_READY(),false);x.ctx.archiveUnavailable=true;assert.equal(x.ctx.window.TENNILO_NATIVE_READY(),true);
}
{
 const x=create();assert.equal(x.apply({mode:'nk4',sets:5,games:6,tb:10,deuce:'adv',finalset:'set',tbEnds:'144'}),'applied');assert.equal(x.fields.mode.value,'nk4');assert.equal(x.fields.sets.value,'3');assert.equal(x.fields.games.value,'4');assert.equal(x.fields.tiebreakTarget.value,'7');assert.equal(x.fields.deuce.value,'noad');assert.equal(x.fields.finalset.value,'mtb');assert.equal(x.fields.tbEnds.value,'6');
}
console.log('OK: 8 beta groups: singles/doubles/mixed, options, active-match protection, invalid commands, forwarding, archive readiness');
