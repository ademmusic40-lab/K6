// Mock DOM only; actual FiveM NUI rendering remains manual.
const assert=require('node:assert/strict'),fs=require('fs'),vm=require('vm');
class El{
 constructor(tag='div'){this.tagName=tag.toUpperCase();this.children=[];this.hidden=false;this.textContent='';this.value='';}
 append(...nodes){this.children.push(...nodes);}
 replaceChildren(...nodes){this.children=nodes;}
 addEventListener(n,f){this[n]=f;}
 setAttribute(){}
 querySelector(tag){return this.children.find(e=>e.tagName===tag.toUpperCase())||null;}
 remove(){}
}
const elements=new Map(),document={createElement:t=>new El(t),getElementById:id=>{if(!elements.has(id))elements.set(id,new El());return elements.get(id)}};
const events={},window={addEventListener:(n,f)=>events[n]=f};
const sandbox={document,window,GetParentResourceName:()=> 'ub_properties',fetch:async()=>({json:async()=>({ok:true})})};
vm.runInNewContext(fs.readFileSync('html/estate.js','utf8'),sandbox);
const base={business:true,kind:'property',id:1,label:'Market Mostar',typeLabel:'Market',registration:'UB-BIZ-000001',price:65000,companyCount:2,companyMax:3,playerLevel:8,minLevel:8,purchaseTax:3250,purchaseTotal:68250,locked:true,rent:0,near:true,owned:false,canBuy:true};
function open(view,items=[],scope='bizz'){events.message({data:{action:'estateOpen',view,items,scope}})}
function flatten(e){return [e,...e.children.flatMap(flatten)]}
function button(label){return flatten(document.getElementById('estate-view')).find(e=>e.tagName==='BUTTON'&&e.textContent.startsWith(label))}
open(base);
assert.equal(document.getElementById('estate-title').textContent,'Market Mostar');
assert.equal(button('Kupi').textContent,'Kupi · $68,250');assert.equal(button('Kupi').disabled,false);
open({...base,companyCount:3,canBuy:false,blockReason:'Dostignut limit firmi.'});assert.equal(button('Kupi').disabled,true);
open({...base,near:false});assert.equal(button('Kupi').disabled,true);
open({...base,owner:true,owned:true,statePrice:39000});assert(button('Otključaj'));assert(button('Prodaj državi'));assert.equal(button('Uđi'),undefined);
open(null,[{...base,mine:true},{...base,id:2,label:'Trafika',available:true,price:25000}]);
assert.equal(document.getElementById('estate-title').textContent,'Registar firmi');
const filter=document.getElementById('estate-list').children[0];filter.value='mine';filter.onchange();
assert.equal(document.getElementById('estate-list').children.length,2);
console.log('F1 mocked NUI list/filter, total price, limit, local purchase and owner controls passed');
