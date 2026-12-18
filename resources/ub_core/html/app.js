'use strict';
const panel=document.getElementById('dialog'),title=document.getElementById('title'),body=document.getElementById('body'),actions=document.getElementById('actions'),form=document.getElementById('form'),close=document.getElementById('close');
let current=null,fields=[],sent=false,choices=[],selected=-1;
const array=v=>Array.isArray(v)?v:[];
function el(tag,t){const n=document.createElement(tag);if(t!==undefined)n.textContent=String(t).replace(/\*\*/g,'');return n;}
function respond(action,extra={}){if(!current||sent)return;sent=true;fetch('https://'+GetParentResourceName()+'/ubDialogResult',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({id:current.id,action,...extra})}).catch(()=>{sent=false;});}
function button(text,fn,cls){const b=el('button',text);b.type='button';b.className=cls||'';b.addEventListener('click',fn);return b;}
function selectChoice(i,focus=true){
 if(!choices.length)return;
 selected=(i+choices.length)%choices.length;
 choices.forEach((b,j)=>{b.classList?.toggle('ub-selected',j===selected);b.tabIndex=j===selected?0:-1;});
 const b=choices[selected];if(focus){b.focus();b.scrollIntoView?.({block:'nearest'});}
}
function addChoice(b){if(b.disabled)return;b.addEventListener('focus',()=>selectChoice(choices.indexOf(b),false));choices.push(b);}
function render(id,data){
 current={id,data};sent=false;fields=[];choices=[];selected=-1;title.textContent=data.title||'UnitedBalkan';body.replaceChildren();actions.replaceChildren();close.hidden=data.canClose===false;
 if(data.kind==='context'){
  for(const [i,r] of array(data.rows).entries()){
   const b=button('',()=>respond('select',{index:i+1}));b.disabled=!!r.disabled;b.append(el('strong',r.title));
   if(r.description)b.append(el('small',r.description));if(Number.isFinite(r.progress)){const p=el('progress');p.max=100;p.value=r.progress;b.append(p);}body.append(b);addChoice(b);
  }
  if(data.back){const b=button('Nazad',()=>respond('back'));actions.append(b);addChoice(b);}
 }else if(data.kind==='alert'){
  body.append(el('p',data.content));if(data.cancel){const b=button(data.labels?.cancel||'Odustani',()=>respond('cancel'));actions.append(b);addChoice(b);}
  const b=button(data.labels?.confirm||'Potvrdi',()=>respond('confirm'),'primary');actions.append(b);addChoice(b);
 }else if(data.kind==='input'){
  for(const r of array(data.fields)){
   const label=el('label',r.label),input=el(r.type==='select'?'select':'input');
   if(r.type==='select'){
    const empty=el('option','Odaberi');empty.value='';input.append(empty);for(const [i,o] of array(r.options).entries()){const opt=el('option',o.label??o.value);opt.value=String(i+1);if(r.default===o.value)opt.selected=true;input.append(opt);}
   }else{
    input.type=r.type==='slider'?'range':r.type==='number'?'number':r.type==='checkbox'?'checkbox':r.password?'password':'text';
    if(input.type==='checkbox'){label.className='checkbox';input.checked=!!r.default;}
    else{if(r.default!==undefined&&r.default!==null)input.value=r.default;else if(input.type==='range')input.value=r.min??0;}
    if(r.min!==undefined){if(input.type==='text'||input.type==='password')input.minLength=r.min;else input.min=r.min;}
    if(r.max!==undefined){if(input.type==='text'||input.type==='password')input.maxLength=r.max;else input.max=r.max;}
    if(input.type==='number'||input.type==='range')input.step=r.step??1;
    if(r.placeholder)input.placeholder=r.placeholder;
   }
   input.required=!!r.required;label.append(input);if(r.description)label.append(el('small',r.description));body.append(label);fields.push(input);
  }
  if(data.canClose!==false)actions.append(button('Odustani',()=>respond('cancel')));
  const confirm=button('Potvrdi',()=>{},'primary');confirm.type='submit';actions.append(confirm);
 }
 panel.hidden=false;
 requestAnimationFrame(()=>{if(current?.id!==id)return;if(choices.length)selectChoice(0);else if(data.kind==='input'){const first=body.querySelector('input,select')||actions.querySelector('button');first?.focus();}});
}
form.addEventListener('submit',e=>{e.preventDefault();if(current?.data.kind!=='input')return;if(!form.reportValidity())return;respond('submit',{values:fields.map(f=>f.type==='checkbox'?f.checked:f.value)});});
close.addEventListener('click',()=>{if(current?.data.canClose!==false)respond('cancel');});
window.addEventListener('keydown',e=>{
 if(!current)return;
 const d=current.data,k=e.key;
 if(k==='Escape'&&d.canClose!==false){e.preventDefault?.();respond('cancel');return;}
 if(d.kind==='input'||e.altKey||e.ctrlKey||e.metaKey)return;
 if(k==='ArrowUp'||k==='ArrowDown'||d.kind==='alert'&&(k==='ArrowLeft'||k==='ArrowRight')){
  e.preventDefault?.();selectChoice(selected+(k==='ArrowUp'||k==='ArrowLeft'?-1:1));return;
 }
 if(d.kind==='context'&&(k==='Backspace'||k==='ArrowLeft')){e.preventDefault?.();if(d.back)respond('back');else if(d.canClose!==false)respond('cancel');return;}
 if(k==='Enter'&&selected>=0&&!e.repeat){e.preventDefault?.();choices[selected]?.click();}
});
window.addEventListener('message',e=>{const d=e.data;if(d.action==='ubDialogOpen')render(d.id,d.data);else if(d.action==='ubDialogClose'&&current?.id===d.id){current=null;panel.hidden=true;sent=false;}});
