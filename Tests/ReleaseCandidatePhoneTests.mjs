import fs from 'node:fs';
import vm from 'node:vm';
import assert from 'node:assert/strict';
const src=fs.readFileSync(new URL('../iPhone/PhoneContentView.swift',import.meta.url),'utf8');
const menu=src.match(/private static let menuPolishJavaScript = #"""\n([\s\S]*?)\n"""#/)[1];
const phonePoints=menu.slice(menu.indexOf(" const match=document.getElementById('view-match');"),menu.lastIndexOf('})();'));
let points=[0,0], forwarded=[0,0];
const entries={};
function element(id='',hidden=false){
 return {id,hidden,disabled:false,style:{},attrs:{},children:[],
  classList:{contains(c){return c==='hidden'?this.owner.hidden:c==='note'&&id==='note'},owner:{hidden}},
  setAttribute(k,v){this.attrs[k]=v},getAttribute(k){return this.attrs[k]},
  addEventListener(k,fn){this[k+'Listener']=fn},
  appendChild(el){this.children.push(el);el.parent=this},
  insertAdjacentElement(where,el){this.after=el},
  click(){this.clickListener?.()},
  querySelector(q){return q==='.summary'?entries.summary:null}
 };
}
for(const id of ['view-match','summary','phoneUndo','note','pointA','pointB','watchHousing','watchFirstServe','watchSetup','watchConfiguration','watchRestOverlay','watchDecisionOverlay','watchFinishOverlay','tenniloWarmPanel046'])entries[id]=element(id,id.startsWith('watch')&&id!=='watchHousing'||id==='tenniloWarmPanel046');
entries.phoneUndo.nextElementSibling=entries.note;
for(let i=0;i<2;i++){
 const source=entries[i?'pointB':'pointA'];
 source.innerHTML='<span id="name">Name</span>';
 source.querySelector=q=>({textContent:q==='.name'?(i?'B':'A'):String(points[i])});
 source.click=()=>{points[i]++;forwarded[i]++};
}
const root={lang:'de'};
const observers=[];
const ctx=vm.createContext({
 document:{documentElement:root,getElementById:id=>entries[id],createElement:()=>element()},
 MutationObserver:class{constructor(fn){this.fn=fn}observe() {observers.push(this.fn)}}
});
vm.runInContext('(function(){'+phonePoints+'})();',ctx);
const box=entries.summary.after, [a,b]=box.children;
assert.equal(box.id,'tenniloPhonePoints');
assert.equal(box.after,entries.phoneUndo);
assert.equal(entries.note.style.display,'none');
assert.equal(a.attrs['aria-label'],'Punkt für A, 0');
a.click();b.click();a.click();assert.deepEqual(points,[2,1]);
entries.watchSetup.classList.owner.hidden=false;observers[0]();
assert.equal(box.hidden,true);assert.equal(entries.phoneUndo.hidden,true);
a.click();assert.deepEqual(points,[2,1]);
entries.watchSetup.classList.owner.hidden=true;entries.tenniloWarmPanel046.hidden=false;observers[1]();
assert.equal(box.hidden,true);b.click();assert.deepEqual(points,[2,1]);
entries.tenniloWarmPanel046.hidden=true;observers[1]();
entries.watchRestOverlay.classList.owner.hidden=false;observers[0]();
assert.equal(a.disabled,true);a.click();assert.deepEqual(points,[2,1]);
entries.watchRestOverlay.classList.owner.hidden=true;root.lang='en';observers[2]();
assert.equal(a.attrs['aria-label'],'Point for A, 2');
assert.equal(box.hidden,false);assert.equal(entries.phoneUndo.hidden,false);
a.click();assert.deepEqual(forwarded,[3,1]);
assert.match(src,/if phase == \.active \{ host\.applicationBecameActive\(\) \}/);
assert.match(src,/func applicationBecameActive\(\) \{\s*drainCommands\(\)/);
assert.match(src,/guard ready, UIApplication\.shared\.applicationState == \.active,/);
console.log('OK: phone controls (DOM mock), exactly-once forwarding, lineup/warm-up/rest gates, undo placement, localization and foreground replay wiring');
