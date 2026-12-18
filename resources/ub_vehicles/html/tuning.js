(() => {
const $=id=>document.getElementById(id),panel=$('tuning'),parts=$('tune-parts'),groups=$('tune-groups'),status=$('tune-status'),confirm=$('tune-confirm');
let info=null,categories=[],choices={},group='',quote=null,busy=false,generation=0;
const money=n=>'$'+Number(n||0).toLocaleString('en-US');
function el(tag,txt,cls){const e=document.createElement(tag);if(txt!==undefined)e.textContent=txt;if(cls)e.className=cls;return e}
async function post(name,data={}){const res=await fetch('https://'+GetParentResourceName()+'/'+name,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(data)});return res.json()}
const getOption=(c,n)=>c.options.find(o=>o.value===n);
function invalidate(){quote=null;confirm.hidden=true;confirm.replaceChildren()}
function render(){
 groups.replaceChildren();parts.replaceChildren();
 for(const g of [...new Set(categories.map(c=>c.group))]){
  const b=el('button',g,g===group?'active':'');b.disabled=busy;b.onclick=()=>{group=g;render()};groups.append(b)
 }
 for(const c of categories.filter(c=>c.group===group)){
  const original=Number(info.current?.[c.key]||0),value=Number(choices[c.key]??original);
  const row=el('div',undefined,'tune-part'+(value!==original?' changed':''));
  const labels=el('div');labels.append(el('strong',c.label),el('small',value!==original?'Ugradnja '+money(getOption(c,value)?.price):'Trenutno: '+(getOption(c,original)?.label||'Nedostupno')));
  const select=el('select');select.setAttribute('aria-label',c.label);select.disabled=busy;
  for(const o of c.options){const option=el('option',o.label+(o.value===original?' · ugrađeno':' · '+money(o.price)));option.value=o.value;select.append(option)}
  select.value=String(value);
  select.onchange=async()=>{
   if(busy)return;const next={...choices};const n=Number(select.value);if(n===original)delete next[c.key];else next[c.key]=n;
   if(Object.keys(next).length>12){status.textContent='Najviše 12 dijelova po ugradnji.';render();return;}
   busy=true;const ticket=generation;invalidate();render();
   try{const r=await post('tuningPreview',{changes:next});if(ticket!==generation)return;if(r.ok){choices=next;status.textContent='Pregled ažuriran.'}else status.textContent=r.message||'Dio nije dostupan.'}
   catch(e){if(ticket===generation)status.textContent='Pregled nije potvrđen.'}
   finally{if(ticket===generation){busy=false;render()}}
  };
  row.append(labels,select);parts.append(row)
 }
 const keys=Object.keys(choices);let estimate=0;
 for(const k of keys){const c=categories.find(c=>c.key===k);estimate+=getOption(c,choices[k])?.price||0}
 $('tune-count').textContent=keys.length;$('tune-estimate').textContent=money(estimate);
 $('tune-quote').disabled=busy||keys.length===0;$('tune-close').disabled=busy;$('tune-worker').disabled=busy;
 $('tune-left').disabled=busy;$('tune-right').disabled=busy;
}
function showQuote(q){
 confirm.replaceChildren();confirm.hidden=false;confirm.append(el('strong','Potvrđena cijena '+money(q.amount)));
 const ul=el('ul');for(const x of q.items)ul.append(el('li',x.label+' · '+x.option+' · '+money(x.price)));confirm.append(ul);
 confirm.append(el('p','Ugradnja '+q.duration+' s · servisni interval '+q.serviceKm+' km · potrošnja +'+Math.round((q.fuelMultiplier-1)*100)+'%'));
 if(q.worker)confirm.append(el('p','Mehaničar ID '+q.worker+' · udio '+money(q.share)));
 const pay=el('button','Potvrdi ugradnju i naplatu','primary');
 pay.onclick=async()=>{if(busy||quote!==q)return;busy=true;pay.disabled=true;render();const ticket=generation;
  try{const r=await post('tuningStart',{token:q.token});if(ticket!==generation)return;if(!r.ok){status.textContent=r.message||'Ugradnja odbijena.';invalidate();}}
  catch(e){if(ticket===generation){status.textContent='Nema potvrde servera. Provjeri račun prije ponavljanja.';invalidate();}}
  finally{if(ticket===generation){busy=false;render();}}
 };
 const cancel=el('button','Odustani');cancel.onclick=invalidate;confirm.append(pay,cancel);
}
$('tune-worker').onchange=invalidate;
$('tune-quote').onclick=async()=>{if(busy)return;busy=true;invalidate();render();const ticket=generation;
 try{const r=await post('tuningQuote',{worker:$('tune-worker').checked});if(ticket!==generation)return;if(r.ok){quote=r.quote;showQuote(quote);status.textContent='Cijenu potvrđuje server.'}else status.textContent=r.message||'Ponuda trenutno nije dostupna.'}
 catch(e){if(ticket===generation)status.textContent='Nema odgovora servera.'}
 finally{if(ticket===generation){busy=false;render();}}
};
$('tune-left').onclick=()=>post('tuningRotate',{delta:-25});$('tune-right').onclick=()=>post('tuningRotate',{delta:25});$('tune-close').onclick=()=>{if(!busy)post('tuningClose')};
window.addEventListener('message',({data:d})=>{
 if(d.action==='tuningOpen'){generation++;info=d.info;categories=d.categories||[];choices={};busy=false;group=categories[0]?.group||'';invalidate();$('tune-title').textContent=info.model.toUpperCase()+' · '+info.plate;$('tune-location').textContent=info.shop;$('tune-worker-row').hidden=!info.worker;$('tune-worker').checked=!!info.worker;$('tune-worker-label').textContent='Ugradnja: mehaničar ID '+(info.worker||'');status.textContent='Izaberi dijelove i rotiraj vozilo za pregled.';panel.hidden=false;render()}
 if(d.action==='tuningHide'){generation++;panel.hidden=true;busy=false;info=null;invalidate()}
});
window.addEventListener('keydown',e=>{if(e.key==='Escape'&&!panel.hidden&&!busy){e.preventDefault();e.stopImmediatePropagation();post('tuningClose');}},true);
})();
