'use strict';
const panel=document.getElementById('freight'),routes=document.getElementById('routes'),active=document.getElementById('active'),npcPanel=document.getElementById('npc'),stockTitle=document.getElementById('stockTitle');
const money=n=>'$'+Math.max(0,Number(n)||0).toLocaleString('en-US');
const unit=c=>c==='petrol'||c==='diesel'?' L':c==='wood'?' balvana':' jedinica';
function post(endpoint,data={}){return fetch('https://'+GetParentResourceName()+'/'+endpoint,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(data)}).catch(()=>{});}
function act(name,key){post('freightAction',{name,key});}
function el(tag,text,cls){const node=document.createElement(tag);if(text!==undefined)node.textContent=text;if(cls)node.className=cls;return node;}
function button(text,click,cls,disabled){const b=el('button',text,cls);b.disabled=!!disabled;b.addEventListener('click',click);return b;}
function render(data){
 document.getElementById('remaining').textContent=money(data.remaining);
 routes.replaceChildren();active.replaceChildren();npcPanel.replaceChildren();active.hidden=!data.active;npcPanel.hidden=true;stockTitle.hidden=!!data.active;
 if(data.active){
  const a=data.active;active.className='card';active.append(el('small',a.kind==='npc'?'AKTIVNI NPC UGOVOR':'AKTIVNI POSLOVNI UGOVOR'),el('h3',a.route),el('p',(a.kind==='npc'?'Zapečaćena pošiljka':a.qty+unit(a.cargo))+' • do '+money(Math.min(Number(a.payout),Number(data.remaining)))+' za payday'),el('p',a.phase==='pickup'?'Spoji dodijeljenu prikolicu na GPS tački.':'Dovezi kompletnu prikolicu do GPS tačke.'));
  const actions=el('div',undefined,'actions');actions.append(button('Otkaži ugovor',()=>{const b=actions.firstChild;if(b.dataset.confirm==='yes')act('Cancel');else{b.dataset.confirm='yes';b.textContent='Potvrdi otkaz bez zarade';}},'danger'),button(a.phase==='pickup'?'Potvrdi preuzimanje':'Potvrdi istovar',()=>act(a.phase==='pickup'?'Pickup':'Deliver'), 'primary'));active.append(actions);
  routes.hidden=true;return;
 }
 routes.hidden=false;
 const npc=data.npc;
 if(npc){
  npcPanel.hidden=false;npcPanel.className='card npc-card';
  const info=el('div'),right=el('div',undefined,'npc-action');
  let reason=!npc.enabled?'NPC ugovori su isključeni':Number(npc.cooldown)>0?'Ponovna dodjela za '+npc.cooldown+' s':Number(data.remaining)<=0?'Dosegnut limit':Number(npc.available)>0?npc.available+' slobodnih ruta':'Nema slobodne prikolice';
  const pay=Number(npc.minPay)===Number(npc.maxPay)?money(npc.maxPay):money(npc.minPay)+'–'+money(npc.maxPay);
  info.append(el('h2','NPC ugovori'),el('p','Nezavisne pošiljke • nasumična ruta'),el('p',reason));
  if(npc.enabled&&Number(npc.available)>0)right.append(el('strong',pay),el('p','Za payday'));
  right.append(button('Dodijeli NPC turu',()=>act('Claim','npc_random'),'primary',!npc.enabled||Number(npc.cooldown)>0||Number(npc.available)<=0||Number(data.remaining)<=0));
  npcPanel.append(info,right);
 }
 for(const r of data.routes||[]){
  const reason=Number(r.enabled)!==1?'Čeka mapiranje':Number(r.taken)?'Prikolica zauzeta':Number(r.stock)<Number(r.quantity)?'Nedovoljno robe':Number(r.free_qty)<Number(r.quantity)?'Odredište puno':Number(data.remaining)<=0?'Dosegnut limit':'Dostupno';
  const card=el('article',undefined,'route card'),info=el('div');info.append(el('h3',r.label),el('p','Teret: '+r.quantity+unit(r.cargo)+' • Dostupno: '+r.stock+unit(r.cargo)),el('p',reason));
  const right=el('div');right.append(el('strong',money(Math.min(Number(r.payout),Number(data.remaining)))),el('p','Za payday'),button('Preuzmi',()=>act('Claim',r.route_key),'primary',reason!=='Dostupno'));
  card.append(info,right);routes.append(card);
 }
}
document.getElementById('close').addEventListener('click',()=>post('freightClose'));
document.getElementById('refresh').addEventListener('click',()=>act('Refresh'));
window.addEventListener('keydown',e=>{if(e.key==='Escape'&&!panel.hidden)post('freightClose');});
window.addEventListener('message',e=>{if(e.data.action==='freightOpen'){render(e.data.data);panel.hidden=false;}else if(e.data.action==='freightClose')panel.hidden=true;});
