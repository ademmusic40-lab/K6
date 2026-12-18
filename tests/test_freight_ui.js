const assert=require('assert'); const fs=require('fs');const vm=require('vm');
class Node{
 constructor(){this.children=[];this.dataset={};this.hidden=true;this.listeners={};this.textContent='';}
 append(...el){this.children.push(...el);}
 replaceChildren(...el){this.children=el;}
 addEventListener(n,f){this.listeners[n]=f;}
 get firstChild(){return this.children[0];}
 click(){if(!this.disabled)this.listeners.click?.();}
}
const elements={};const win={};const calls=[];
const ctx={document:{getElementById(id){return elements[id]??=new Node},createElement(){return new Node}},window:{addEventListener(n,f){win[n]=f}},GetParentResourceName:()=> 'ub_jobs',fetch:(url,opts)=>{calls.push({url,value:JSON.parse(opts.body)});return Promise.resolve({})}};
vm.runInNewContext(fs.readFileSync('resources/ub_jobs/wood_audio/freight.js','utf8'),ctx);
const base={route_key:'wood',label:'Balvani',cargo:'wood',quantity:6,payout:350,enabled:1,stock:6,free_qty:100,taken:0};
win.message({data:{action:'freightOpen',data:{remaining:100,routes:[base,{...base,route_key:'ore',stock:1},{...base,route_key:'farm',enabled:0}]}}});
assert.equal(elements.freight.hidden,false);
assert.equal(elements.remaining.textContent,'$100');
assert.equal(elements.routes.children.length,3);
let btn=elements.routes.children[0].children[1].children[2];assert.equal(btn.disabled,false);btn.click();
assert.equal(calls.at(-1).value.name,'Claim');assert.equal(calls.at(-1).value.key,'wood');
assert(elements.routes.children[1].children[1].children[2].disabled);
assert(elements.routes.children[2].children[1].children[2].disabled);
win.message({data:{action:'freightOpen',data:{remaining:100,active:{phase:'pickup',route:'Balvani',qty:6,cargo:'wood',payout:350},routes:[]}}});
assert(elements.routes.hidden);const actions=elements.active.children.at(-1);
actions.children[1].click();assert.equal(calls.at(-1).value.name,'Pickup');
actions.children[0].click();assert.equal(calls.at(-1).value.name,'Pickup');
actions.children[0].click();assert.equal(calls.at(-1).value.name,'Cancel');
win.keydown({key:'Escape'});assert(calls.at(-1).url.endsWith('/freightClose'));
win.message({data:{action:'freightClose'}});assert(elements.freight.hidden);
win.message({data:{action:'freightOpen',data:{remaining:500,routes:[base],npc:{enabled:true,available:15,minPay:280,maxPay:430,cooldown:0}}}});
assert.equal(elements.npc.hidden,false);
const nbtn=elements.npc.children[1].children.at(-1);assert(!nbtn.disabled);nbtn.click();assert.equal(calls.at(-1).value.key,'npc_random');
win.message({data:{action:'freightOpen',data:{remaining:500,routes:[base],npc:{enabled:true,available:15,minPay:280,maxPay:430,cooldown:42}}}});
assert(elements.npc.children[1].children.at(-1).disabled);
win.message({data:{action:'freightOpen',data:{remaining:0,routes:[base],npc:{enabled:true,available:15,minPay:0,maxPay:0,cooldown:0}}}});
assert(elements.npc.children[1].children.at(-1).disabled);
win.message({data:{action:'freightOpen',data:{remaining:500,routes:[],active:{kind:'npc',route:'Pošta',phase:'pickup',qty:1,cargo:'mail',payout:320},npc:{enabled:true,available:14}}}});
assert(elements.npc.hidden&&elements.routes.hidden&&elements.stockTitle.hidden);
assert.equal(elements.active.children[0].textContent,'AKTIVNI NPC UGOVOR');
console.log('F7.1 freight NUI mock: separate NPC assignment, cooldown, shared cap, active state, stock menu, explicit cancel, Escape');
