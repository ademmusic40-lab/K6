'use strict';
const $=id=>document.getElementById(id);
let quote=null, timer=null, progressStart=0, audio=null, closing=false;
const panel=$('panel'), quantity=$('quantity'), range=$('range');
const money=n=>'$'+Number(n).toLocaleString('en-US',{maximumFractionDigits:2});
const post=async (name,data={})=>{
 try { const response=await fetch('https://'+GetParentResourceName()+'/'+name,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(data)});return await response.json(); }
 catch {return {ok:false,message:'Server trenutno ne odgovara.'};}
};
function stopSound(){if(audio){try{audio.close();}catch{} audio=null;}}
function sound(kind){
 stopSound();
 try{
  audio=new (window.AudioContext||window.webkitAudioContext)();
  const gain=audio.createGain(); gain.gain.value=0.035; gain.connect(audio.destination);
  if(kind==='electric'){
   const osc=audio.createOscillator();osc.type='sine';osc.frequency.value=100;osc.connect(gain);osc.start();
  }else{
   const buffer=audio.createBuffer(1,audio.sampleRate*2,audio.sampleRate);
   const channel=buffer.getChannelData(0);for(let i=0;i<channel.length;i++)channel[i]=(Math.random()*2-1)*.45;
   const src=audio.createBufferSource();src.buffer=buffer;src.loop=true;
   const filter=audio.createBiquadFilter();filter.type='lowpass';filter.frequency.value=650;src.connect(filter);filter.connect(gain);src.start();
  }
  audio.resume().catch(()=>{});
 }catch{stopSound();}
}
function clear(){if(timer){clearInterval(timer);timer=null;}stopSound();closing=false;}
function calculate(){
 if(!quote)return;
 const raw=Number(quantity.value);const n=Math.round(raw*10)/10;
 const valid=Number.isFinite(raw)&&raw>=.1&&raw<=quote.max&&Math.abs(n-raw)<.00001;
 $('start').disabled=!valid;
 if(valid)range.value=String(n);
 $('total').textContent=valid?money(Math.ceil(Math.round(n*10)*quote.price/1000)):'—';
 $('time').textContent=valid?Math.max(4,Math.ceil(n/quote.rate))+' s':'—';
}
function open(q){
 clear();quote=q;panel.hidden=false;$('selection').hidden=false;$('progress').hidden=true;$('error').textContent='';
 $('start').disabled=false;$('close').disabled=false;$('cancel').disabled=false;
 $('heading').textContent=q.mode==='can'?'Dopuna kanistera':q.mode==='transfer'?'Prenos u vozilo':q.kind==='electric'?'Punjenje vozila':'Točenje goriva';
 $('station').textContent=q.station;$('fuelkind').textContent=q.label;
 $('tankvalue').textContent=q.current.toFixed(1)+' / '+q.capacity+' '+q.unit;
 $('tankbar').style.width=Math.min(100,100*q.current/q.capacity)+'%';
 $('price').textContent=money(q.price/100)+' / '+q.unit;
 $('stock').textContent=q.stock.toFixed(1)+' '+q.unit;
 $('maxlabel').textContent='Maks. '+q.max.toFixed(1)+' '+q.unit;
 quantity.max=String(q.max);range.max=String(q.max);quantity.value=String(Math.min(q.max,10));range.value=quantity.value;calculate();
}
quantity.addEventListener('input',calculate);
range.addEventListener('input',()=>{quantity.value=range.value;calculate();});
$('max').onclick=()=>{quantity.value=String(quote.max);calculate();};
$('start').onclick=async()=>{
 if(!quote||$('start').disabled)return;
 $('start').disabled=true;$('close').disabled=true;$('error').textContent='';
 const result=await post('start',{units:Number(quantity.value)});
 if(!result.ok){$('error').textContent=result.message||'Dopuna nije dostupna.';$('close').disabled=false;calculate();}
};
async function close(){
 if(closing||$('close').disabled)return;
 closing=true;const result=await post('close');
 if(!result.ok){closing=false;$('error').textContent=result.message||'Sačekaj potvrdu.';}
}
$('close').onclick=close;$('cancel').onclick=close;
document.addEventListener('keydown',e=>{if(e.key==='Escape'&&!panel.hidden)close();});
window.addEventListener('message',e=>{
 const m=e.data;if(!m||typeof m.action!=='string')return;
 if(m.action==='open')open(m.quote);
 if(m.action==='hide'){clear();quote=null;panel.hidden=true;}
 if(m.action==='progress'){
  clear();$('selection').hidden=true;$('progress').hidden=false;$('close').disabled=false;
  $('progressname').textContent='Dopuna u toku';$('progressamount').textContent=m.data.units.toFixed(1)+' '+m.unit;
  $('bill').textContent=money(m.data.amount);$('status').textContent='Ne pomjeraj vozilo. Naplata slijedi nakon potvrde servera.';$('cancel').disabled=false;
  progressStart=performance.now();$('progressbar').style.width='0%';$('flow').textContent='0.0 '+m.unit;
  sound(m.data.kind);
  timer=setInterval(()=>{
   const fraction=Math.min(1,(performance.now()-progressStart)/(m.data.seconds*1000));
   $('progressbar').style.width=(fraction*100)+'%';$('flow').textContent=(fraction*m.data.units).toFixed(1)+' '+m.unit;
   if(fraction>=1){$('status').textContent='Čekanje potvrde servera…';stopSound();clearInterval(timer);timer=null;}
  },100);
 }
 if(m.action==='cancelling'){$('cancel').disabled=true;$('close').disabled=true;$('status').textContent='Čekanje potvrde prekida…';stopSound();}
 if(m.action==='hud'){
  $('hud').hidden=!m.visible;
  if(m.visible){$('hudlabel').textContent=m.kind==='electric'?'BATERIJA':'GORIVO';$('hudvalue').textContent=m.percent+'%';$('hudbar').style.width=Math.max(0,Math.min(100,m.percent))+'%';$('hudbar').className=m.percent===0?'empty':m.percent<=15?'low':'';}
 }
});
