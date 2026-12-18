// F2 UI routes and display state using a mocked DOM and server; no FiveM/CEF rendering.
const assert=require('node:assert/strict'),fs=require('fs'),vm=require('vm');
class El{
 constructor(tag='div'){this.tagName=tag.toUpperCase();this.children=[];this.hidden=false;this.textContent='';this.value='';}
 append(...nodes){for(const n of nodes){n.parent=this;this.children.push(n);}}
 replaceChildren(...nodes){this.children=[];this.append(...nodes);}
 addEventListener(n,f){this[n]=f;}
 setAttribute(){}
 querySelector(tag){return this.children.find(e=>e.tagName===tag.toUpperCase())||null;}
 remove(){if(this.parent)this.parent.children=this.parent.children.filter(n=>n!==this);}
 reportValidity(){return true;}
}
const elements=new Map(),document={createElement:t=>new El(t),getElementById:id=>{if(!elements.has(id))elements.set(id,new El());return elements.get(id)}};
const events={},window={addEventListener:(n,f)=>events[n]=f},calls=[];
const view={business:true,kind:'property',id:1,label:'Market Mostar',typeLabel:'Market',registration:'UB-BIZ-000001',price:65000,companyCount:1,companyMax:3,playerLevel:8,minLevel:8,locked:true,rent:0,near:true,owned:true,owner:true,statePrice:39000,businessOpen:false,businessBalance:0};
let snap={id:1,registration:view.registration,revision:4,open:false,locked:true,near:true,pending:false,balance:0,bank:5000,profit:0,revenue:0,expenses:0,capitalIn:0,capitalOut:0,maximumBalance:1000000,maximumTransfer:100000,priceVariation:.2,
 prices:[{sku:'water',label:'Voda',priceCents:300,baseCents:300,minCents:240,maxCents:360}],history:[]};
const fetch=async(url,opts)=>{
 const route=url.split('/').pop(),body=JSON.parse(opts.body);calls.push({route,body});
 let r={ok:true,snapshot:snap};
 if(route==='businessAction'){
  const d=body.data;assert.equal(d.revision,4);
  if(body.action==='setOpen'){assert.equal(d.open,true);snap={...snap,open:true,locked:false};}
  if(body.action==='prepare'){assert.equal(d.kind,'capital_in');assert.equal(d.amount,100);r={ok:true,quote:{kind:'capital_in',amount:100,before:0,after:100,token:'unique'}};return {json:async()=>r};}
  if(body.action==='confirm'){assert.equal(d.token,'unique');snap={...snap,balance:100,bank:4900,capitalIn:100,history:[{id:1,kind:'capital_in',amount:100,balance_before:0,balance_after:100,status:'complete'}]};}
  if(body.action==='setPrice'){assert.equal(d.sku,'water');assert.equal(d.priceCents,350);snap={...snap,prices:[{...snap.prices[0],priceCents:350}]};}
  r={ok:true,snapshot:snap};
 }
 return {json:async()=>r};
};
vm.runInNewContext(fs.readFileSync('html/estate.js','utf8'),{document,window,GetParentResourceName:()=> 'ub_properties',fetch});
function open(v){events.message({data:{action:'estateOpen',view:v,items:[],scope:'bizz'}});}
function flatten(e){return [e,...e.children.flatMap(flatten)];}
function all(){return flatten(document.getElementById('estate-view'));}
function button(label){return all().find(e=>e.tagName==='BUTTON'&&e.textContent.startsWith(label));}
async function click(label){const b=button(label);assert(b,label);assert(!b.disabled,label+' disabled');b.click();await new Promise(r=>setImmediate(r));}
async function fill(n){const form=all().find(e=>e.tagName==='FORM');assert(form);const input=flatten(form).find(e=>e.tagName==='INPUT');input.value=String(n);form.submit({preventDefault(){}});await new Promise(r=>setImmediate(r));}
(async()=>{
 open({...view,owner:false});assert(!button('Upravljaj firmom'));
 open(view);await click('Upravljaj firmom');assert(button('Otvori i otključaj'));assert.equal(calls[0].route,'estateBusiness');
 await click('Otvori i otključaj');assert(button('Zatvori i zaključaj'));
 await click('Kasa');await click('Uplati iz banke');await fill(100);await click('Potvrdi transakciju');
 assert(all().some(e=>e.textContent==='$100'));
 await click('Cjenovnik');await click('Uredi');await fill(3.5);assert(all().some(e=>e.textContent==='$3.50'));
 await click('Knjiga');assert(all().some(e=>e.textContent==='Uplata kapitala'));
 await click('‹ Vlasništvo');assert(button('Prodaj državi').disabled);
 // Reopen on another property does not keep the former company management screen.
 open({...view,id:2,owner:false});assert(!button('Kasa'));assert(!button('Upravljaj firmom'));
 console.log('F2 mocked NUI owner access, operating state, capital quote, cents editing, ledger, sale block and selection isolation passed');
})().catch(e=>{console.error(e);process.exitCode=1});
