const assert=require('assert'),fs=require('fs'),vm=require('vm');
const elements=new Map(), handlers={},calls=[],cssVars={};
class Node {
  constructor(id=''){this.id=id;this.children=[];this.dataset={};this.style={};this._classes=new Set(['hidden']);this.attributes={};this.innerHTML='';this.textContent='';this.value='';this.classList={
    add:c=>this._classes.add(c),remove:c=>this._classes.delete(c),contains:c=>this._classes.has(c),
    toggle:(c,v)=>{const on=v===undefined?!this._classes.has(c):v;if(on)this._classes.add(c);else this._classes.delete(c);return on;}
  };}
  setAttribute(k,v){this.attributes[k]=v;}
  appendChild(el){this.children.push(el);if(el.id)elements.set('#'+el.id,el);}
  querySelector(q){return find(this.id+' '+q);}
}
function find(s){if(!elements.has(s))elements.set(s,new Node(s));return elements.get(s);}
const ctx={
 document:{querySelector:find,querySelectorAll:()=>[],createElement:()=>new Node,documentElement:{style:{setProperty:(k,v)=>cssVars[k]=v}},addEventListener(){}},
 window:{addEventListener(n,f){handlers[n]=f;}},
 fetch:(url,opts)=>{calls.push({url,body:JSON.parse(opts.body)});return Promise.resolve({});},GetParentResourceName:()=> 'ub_hud'
};
const js=fs.readFileSync('resources/ub_hud/ui/app.js','utf8');
const html=fs.readFileSync('resources/ub_hud/ui/index.html','utf8');
vm.runInNewContext(js,ctx);
const send=m=>handlers.message({data:m});
const base={moneyVisible:false,armor:0,hunger:81,thirst:25,cash:1000,bank:2000,level:8,job:'Drvosječa',respect:25,reqRespect:30,wanted:1,jail:0,turf:null};
send({type:'hud',data:base});
assert.deepEqual(find('#status').children.map(n=>n.id),['st_hunger','st_thirst','st_armor']);
assert(find('#st_hunger').innerHTML.includes('<svg'));
assert(find('#st_thirst').innerHTML.includes('<svg'));
assert(!find('#st_hunger').innerHTML.includes('GLAD'));
assert(find('#finance').classList.contains('hidden'));
assert(find('#alerts').innerHTML.includes('AKTIVNA POTJERA'));
assert(!find('#topright').classList.contains('hidden'));
send({type:'moneyVisibility',show:true});assert(!find('#finance').classList.contains('hidden'));
send({type:'hud',data:{...base,moneyVisible:false}});assert(find('#finance').classList.contains('hidden'));
assert(!html.includes('fuelTxt')&&!html.includes('engTxt')&&!html.includes('engFlag')&&!html.includes('GORIVO')&&!html.includes('MOTOR'));
for(const [v,c] of [[100,'green'],[75.1,'green'],[75,'yellow'],[50.1,'yellow'],[50,'orange'],[25.1,'orange'],[25,'red'],[0,'red'],[-55,'red'],[155,'green']]){
 send({type:'hud',data:{...base,veh:{fuel:v,eng:v,speed:72,belt:true}}});
 assert.equal(find('#engGauge').dataset.condition,c);
 assert.equal(find('#fuelGauge').dataset.condition,c);
 assert.equal(find('#fuelBar').style.width,Math.max(0,Math.min(100,v))+'%');
}
send({type:'hud',data:{...base,veh:{fuel:52,eng:99,speed:56,engineFault:true,fuelKind:'electric',beltApplicable:false}}});
assert.equal(find('#engGauge').dataset.condition,'red');assert(find('#fuelIcon').innerHTML.includes('<rect'));
assert(find('#beltFlag').classList.contains('hidden'));
send({type:'hud',data:{...base,veh:{fuel:100,eng:100,speed:16,conditionApplicable:false,beltApplicable:false}}});
assert(find('#vehicle .vehicle-indicators').classList.contains('hidden'));
send({type:'hud',data:base});assert(find('#vehicle').classList.contains('hidden'));
send({type:'hudSettings',data:{moneyScale:45,needsScale:70,vehicleScale:50,scale:1,moneyMode:'temporary'}});
assert.equal(cssVars['--money-s'],.45);assert.equal(cssVars['--needs-s'],.7);assert.equal(cssVars['--vehicle-s'],.5);
send({type:'hudSettings',data:{moneyScale:60,needsScale:100,vehicleScale:40,scale:1.5,moneyMode:'always'}});
assert.equal(cssVars['--money-s'],.9);assert.equal(cssVars['--needs-s'],1.5);assert.equal(cssVars['--vehicle-s'],.6);
send({type:'open',panel:'hudSettings',data:{moneyScale:45,needsScale:70,vehicleScale:50,scale:1,moneyMode:'temporary'}});
assert(find('#modal').classList.contains('hud-settings-open'));assert(find('#modalBody').innerHTML.includes('Na tipku · 10 sekundi'));
assert(find('#modalBody').innerHTML.includes('data-hud-option="moneyScale"'));
find('#hud-moneyMode').value='always';find('#hud-moneyMode').onchange();
assert.deepEqual(calls.at(-1).body,{key:'moneyMode',value:'always'});
find('#hudReset').onclick();assert.deepEqual(calls.at(-1).body,{key:'reset'});assert.equal(cssVars['--money-s'],.45);
send({type:'close'});assert(!find('#modal').classList.contains('hud-settings-open'));
send({type:'hideHud'});assert(find('#topright').classList.contains('hidden')&&find('#status').classList.contains('hidden'));
console.log('K3.2 HUD NUI: food/bottle/shield, no HP/vehicle percentages, all threshold boundaries, fuel icons, fault, alerts independent, settings controls and hide verified');
