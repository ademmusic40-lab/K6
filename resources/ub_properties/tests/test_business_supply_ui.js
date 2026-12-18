// DOM-only test of the stock tab and supply request routing (native progress tested separately).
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
const base={business:true,kind:'property',id:1,label:'Mini market',typeLabel:'Market',registration:'UB-BIZ-000001',price:65000,companyCount:1,companyMax:3,playerLevel:8,minLevel:8,locked:true,rent:0,near:true,owned:true,owner:true,statePrice:39000,businessOpen:false,businessBalance:1000};
let snap={id:1,registration:base.registration,revision:4,open:false,locked:true,near:true,pending:false,balance:1000,bank:5000,profit:0,revenue:0,expenses:0,capitalIn:1000,capitalOut:0,maximumBalance:1000000,maximumTransfer:100000,priceVariation:.2,prices:[],history:[],
 supply:{stock:[{sku:'water',label:'Voda',quantity:0,capacity:300,wholesaleCents:180,maxOrder:100,unit:'kom'}],depots:[{id:1,label:'Skladište LS'}],active:null,orders:[],blocked:false}};
const fetch=async(url,opts)=>{
 const route=url.split('/').pop(),body=JSON.parse(opts.body);calls.push({route,body});
 let r={ok:true,snapshot:snap};
 if(route==='businessAction'){
  const d=body.data;assert.equal(d.revision,4);
  if(body.action==='supplyOrder'){
   assert.equal(d.sku,'water');assert.equal(d.quantity,50);assert.equal(d.depot,1);
   return {json:async()=>({ok:true,quote:{token:'q',kind:'supply_order',label:'Naruči 50 × Voda',amount:90,before:1000,after:910}})};
  }
  if(body.action==='supplyConfirm'){
   assert.equal(d.token,'q');snap={...snap,balance:910,expenses:90,profit:-90,supply:{...snap.supply,active:{id:1,label:'Voda',quantity:50,cost:90,status:'ordered',depot:'Skladište LS',nearPickup:false,nearDelivery:true},blocked:true,orders:[{id:1,status:'ordered',item_label:'Voda',quantity:50,cost:90,depot_label:'Skladište LS'}]}};
  }
  if(body.action==='supplyStart'){
   assert.equal(d.order,1);
   if(d.phase==='pickup')snap={...snap,near:false,supply:{...snap.supply,active:{...snap.supply.active,status:'in_transit',nearPickup:true,nearDelivery:false}}};
   else {assert.equal(d.phase,'deliver');snap={...snap,supply:{...snap.supply,active:null,stock:[{...snap.supply.stock[0],quantity:50}],orders:[{...snap.supply.orders[0],status:'delivered'}]}};}
  }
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
 open(base);await click('Upravljaj firmom');await click('Zalihe');
 assert(button('Naruči')&&!button('Naruči').disabled);assert(button('Otpiši').disabled);
 await click('Naruči');await fill(50);assert(all().some(e=>e.textContent==='Naruči 50 × Voda · $90'));
 await click('Potvrdi transakciju');assert(button('Preuzmi robu').disabled);assert(button('Naruči').disabled);
 await click('GPS veleprodaje');assert.equal(calls.at(-1).route,'supplyGPS');
 snap={...snap,near:false,supply:{...snap.supply,active:{...snap.supply.active,nearPickup:true}}};
 await click('Osvježi');await click('Preuzmi robu');assert(button('Istovari robu').disabled);assert(!button('Otkaži narudžbu'));
 snap={...snap,near:true,supply:{...snap.supply,active:{...snap.supply.active,nearDelivery:true}}};await click('Osvježi');await click('Istovari robu');
 assert(all().some(e=>e.textContent==='50 / 300 kom'));assert(!button('Otpiši').disabled);
 events.message({data:{action:'estateWork',active:true}});assert(document.getElementById('estate').hidden);
 events.message({data:{action:'estateWork',active:false}});assert(!document.getElementById('estate').hidden);
 await click('‹ Vlasništvo');assert(button('Prodaj državi').disabled);
 console.log('F3 mocked stock NUI depot choice, order price, location guards, GPS, pickup/delivery routes and progress visibility passed');
})().catch(e=>{console.error(e);process.exitCode=1});
