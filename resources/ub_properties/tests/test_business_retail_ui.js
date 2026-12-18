// F4 DOM-only test of customer checkout, receipt, and owner sales view.
const assert=require('node:assert/strict'),fs=require('fs'),vm=require('vm');
class El{
 constructor(tag='div'){this.tagName=tag.toUpperCase();this.children=[];this.hidden=false;this.textContent='';this.value='';}
 append(...nodes){for(const n of nodes){n.parent=this;this.children.push(n);}}
 replaceChildren(...nodes){this.children=[];this.append(...nodes);}
 addEventListener(n,f){this[n]=f;}
 setAttribute(){}
 querySelector(tag){return this.children.find(e=>e.tagName===tag.toUpperCase())||null;}
 remove(){if(this.parent)this.parent.children=this.parent.children.filter(x=>x!==this);}
 reportValidity(){return true;}
}
const elements=new Map(),document={createElement:t=>new El(t),getElementById:id=>{if(!elements.has(id))elements.set(id,new El());return elements.get(id)}};
const events={},window={addEventListener:(n,f)=>events[n]=f},calls=[];
const base={business:true,kind:'property',id:1,label:'Mini market',typeLabel:'Market',registration:'UB-BIZ-000001',price:65000,companyCount:1,companyMax:3,playerLevel:8,minLevel:8,locked:false,rent:0,near:true,owned:true,owner:false,statePrice:39000,businessOpen:true,retailSupported:true};
let snap={id:1,label:base.label,revision:4,open:true,blocked:false,bank:1000,taxRate:.05,
 products:[{sku:'water',label:'Voda',stock:10,priceCents:300,maximum:10,rp:false,available:true},{sku:'juice',label:'Sok',stock:0,priceCents:500,maximum:10,available:true}],receipts:[]};
const owner={id:1,registration:base.registration,revision:4,open:true,locked:false,near:true,pending:false,balance:30,bank:5000,profit:30,expenses:0,revenue:30,capitalIn:0,capitalOut:0,maximumBalance:1000000,maximumTransfer:100000,prices:[],history:[],retail:{receipts:1,units:10,taxes:2,turnover:30,rows:[{id:21,item_label:'Voda',quantity:10,subtotal:30,tax:2,total:32,status:'complete'}]}};
owner.npc={supported:true,enabled:true,onlineCap:375,offlineCap:75,sales:2,units:4,revenue:44,taxes:2,offlineRevenue:12,rows:[{id:5,item_label:'Sok',quantity:2,subtotal:12,tax:1,owner_online:0}]};
const fetch=async(url,opts)=>{
 const route=url.split('/').pop(),body=JSON.parse(opts.body);calls.push({route,body});
 let r={ok:true,snapshot:route==='estateBusiness'?owner:snap};
 if(route==='retailAction'){
  const d=body.data;assert.equal(d.revision,4);
  if(body.action==='prepare') {
   assert.equal(d.sku,'water');assert.equal(d.quantity,10);assert.equal(d.priceCents,300);
   return {json:async()=>({ok:true,quote:{token:'q',label:'Voda',quantity:10,unitCents:300,subtotal:30,tax:2,total:32}})};
  }
  assert.equal(body.action,'confirm');assert.equal(d.token,'q');
  snap={...snap,bank:968,products:[{...snap.products[0],stock:0},snap.products[1]],receipts:[{id:21,item_label:'Voda',quantity:10,subtotal:30,tax:2,total:32,status:'complete'}]};
  r={ok:true,snapshot:snap,receipt:{id:21,total:32},message:'Kupljeno: 10 × Voda za $32.'};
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
 open({...base,near:false});assert(button('Otvori trgovinu').disabled);
 open({...base,businessOpen:false});assert(button('Otvori trgovinu').disabled);
 open(base);assert(button('Otvori trgovinu')&&!button('Upravljaj firmom'));await click('Otvori trgovinu');
 assert(all().filter(e=>e.tagName==='BUTTON'&&e.textContent==='Kupi')[1].disabled);
 await click('Kupi');await fill(10);assert(all().some(e=>e.textContent==='Za naplatu: $32'));
 await click('Potvrdi kupovinu');assert(all().filter(e=>e.tagName==='BUTTON'&&e.textContent==='Kupi').every(e=>e.disabled));
 assert(document.getElementById('estate-message').textContent.includes('Račun #21'));
 assert(all().some(e=>e.textContent.includes('#21 · Voda')));
 await click('‹ Informacije');
 open({...base,owner:true});assert(!button('Otvori trgovinu'));await click('Upravljaj firmom');await click('Prodaja');
 assert(all().some(e=>e.textContent==='$30')&&all().some(e=>e.textContent==='$2'));
 assert(all().some(e=>e.textContent==='NPC kupci'));
 assert(all().some(e=>e.textContent==='$375')&&all().some(e=>e.textContent==='$75'));
 assert(all().some(e=>e.textContent==='Vlasnik offline')&&all().some(e=>e.textContent.includes('NPC #5')));
 assert(!calls.some(c=>c.route.toLowerCase().includes('npc')),'NPC view must not expose a mutation route');
 console.log('F4/F5 mocked retail NUI: visitor-only purchase, remote/closed guard, price/qty quote, tax receipt, sold-out and owner sales totals passed');
})().catch(e=>{console.error(e);process.exitCode=1});
