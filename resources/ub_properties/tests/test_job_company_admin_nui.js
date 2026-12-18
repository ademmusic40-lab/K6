const assert=require('node:assert/strict'),fs=require('fs'),vm=require('vm');
class El {
 constructor(t='div'){this.tagName=t.toUpperCase();this.children=[];this.hidden=true;this.value='';this.textContent='';}
 append(...nodes){for(const n of nodes){n.parent=this;this.children.push(n);}}
 replaceChildren(...nodes){this.children=[];this.append(...nodes);}
 addEventListener(n,f){this[n]=f;}setAttribute(){}
 querySelector(tag){return flatten(this).slice(1).find(e=>tag[0]==='.'?String(e.className||'').split(' ').includes(tag.slice(1)):e.tagName===tag.toUpperCase())||null;}
 remove(){if(this.parent)this.parent.children=this.parent.children.filter(x=>x!==this);}
 reportValidity(){return true;}
}
const flatten=e=>[e,...e.children.flatMap(flatten)],elements=new Map();
const document={createElement:t=>new El(t),getElementById:id=>{if(!elements.has(id))elements.set(id,new El());return elements.get(id);}};
const events={},window={addEventListener:(n,f)=>events[n]=f};
let row={job:'drvosjeca',label:'Pilana',min_level:17,price:385000,share_percent:12,hourly_cap:972,enabled:true,revision:1,mapped:false,defaults:{level:17,price:385000,share:12,cap:972,enabled:true}};
const calls=[];
const fetch=async(url,opt)=>{const route=url.split('/').pop(),d=JSON.parse(opt.body);calls.push({route,d});
 if(route==='jobCompanyAdminAction'){
  assert.equal(d.job,'drvosjeca');
  if(d.action==='configure'){assert.equal(d.data.revision,row.revision);row={...row,min_level:d.data.level,price:d.data.price,share_percent:d.data.share,hourly_cap:d.data.cap,enabled:d.data.enabled,revision:row.revision+1};}
  else if(d.action==='map')row={...row,mapped:true,property_id:9};
  else throw Error(d.action);
  return {json:async()=>({ok:true,rows:[row],message:'Sačuvano'})};
 }
 if(route==='jobCompanyAdminRefresh')return {json:async()=>({ok:true,rows:[row]})};
 assert.equal(route,'jobCompanyAdminClose');events.message({data:{action:'jobCompanyAdminHide'}});return {json:async()=>({ok:true})};
};
vm.runInNewContext(fs.readFileSync('html/estate.js','utf8'),{document,window,GetParentResourceName:()=> 'ub_properties',fetch});
const area=()=>flatten(document.getElementById('estate-view'));
const button=t=>area().find(e=>e.tagName==='BUTTON'&&e.textContent===t);
const tick=()=>new Promise(r=>setImmediate(r));
async function click(t){const b=button(t);assert(b,t);assert(!b.disabled);b.click();await tick();}
(async()=>{
 events.message({data:{action:'jobCompanyAdminOpen',rows:[row]}});assert(!document.getElementById('estate').hidden);
 assert.equal(document.getElementById('estate-title').textContent,'Radna preduzeća');
 const f=area().find(e=>e.tagName==='FORM'),inputs=flatten(f).filter(e=>e.tagName==='INPUT');
 assert.deepEqual(inputs.slice(0,4).map(e=>Number(e.value)),[17,385000,12,972]);
 inputs[0].value='18';inputs[1].value='450000';inputs[2].value='15';inputs[3].value='2000';inputs[4].checked=false;
 f.submit({preventDefault(){}});await tick();
 assert.equal(row.price,450000);assert.equal(row.enabled,false);
 await click('Vrati početne postavke');assert.equal(calls.length,1);await click('Potvrdi');assert.equal(row.price,385000);
 await click('Mapiraj na mojoj lokaciji');await click('Odustani');assert.equal(calls.length,2);
 await click('Mapiraj na mojoj lokaciji');await click('Potvrdi');assert(row.mapped&&!button('Mapiraj na mojoj lokaciji'));
 await click('Osvježi');assert.equal(calls.at(-1).route,'jobCompanyAdminRefresh');
 events.keydown({key:'Escape',preventDefault(){},stopImmediatePropagation(){}});await tick();assert(document.getElementById('estate').hidden);
 console.log('F6 shared estate admin NUI: editable fields, revision, explicit map/reset confirmation and ESC passed');
})().catch(e=>{console.error(e);process.exitCode=1});
