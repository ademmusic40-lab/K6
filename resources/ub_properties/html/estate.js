(() => {
const $=id=>document.getElementById(id), root=$('estate'), area=$('estate-view'), list=$('estate-list'), msg=$('estate-message');
let current=null, rows=[], busy=false, generation=0, scope=null, filter='all', management=null, businessTab='overview', depotId=null, shop=null;
let adminMode=false, adminRows=[], adminJob=null, adminSearch='';
async function send(route,data={}){const r=await fetch('https://'+GetParentResourceName()+'/'+route,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(data)});return r.json();}
function make(tag,text,cls){const e=document.createElement(tag);if(text!==undefined)e.textContent=text;if(cls)e.className=cls;return e;}
function btn(label,fn,cls,disabled=false){const b=make('button',label,cls);b.type='button';b.disabled=disabled||busy;b.addEventListener('click',fn);return b;}
function price(n){return '$'+Number(n||0).toLocaleString('en-US');}
function form(title,fields,submit){
 area.querySelector('form')?.remove();const f=make('form');f.append(make('strong',title));const inputs={};
 for(const d of fields){const label=make('label',d.label);const input=document.createElement('input');input.type='number';input.min=d.min;input.max=d.max;input.step=d.step??1;input.required=true;input.value=d.value??'';label.append(input);f.append(label);inputs[d.key]=input;}
 const b=make('button','Potvrdi','primary');b.type='submit';f.append(b,btn('Odustani',()=>f.remove()));f.addEventListener('submit',ev=>{ev.preventDefault();if(!f.reportValidity())return;const data={};for(const [key,input] of Object.entries(inputs))data[key]=Number(input.value);f.remove();submit(data);});area.append(f);
}
async function act(action,data={}){
 if(busy||!current)return;busy=true;const ticket=generation;render();
 try{const r=await send('estateAction',{action,data});if(ticket!==generation)return;
  if(r.view)current=r.view;
  msg.textContent=r.ok?'Zahtjev potvrđen.':r.message||'Zahtjev nije potvrđen.';
  if(r.quote){busy=false;render();const q=r.quote;const label=q.operation==='state'?'Prodaj državi za '+price(q.amount):'Kupi za '+price(q.amount+q.tax)+' (porez '+price(q.tax)+')';const f=make('form');f.append(make('strong',label),btn('Potvrdi transakciju',()=>{f.remove();act('confirm',{token:q.token});},'primary'),btn('Odustani',()=>f.remove()));area.append(f);return;}
 }catch(e){if(ticket===generation)msg.textContent='Nema potvrde servera. Provjeri račun prije ponavljanja.';}
 finally{if(ticket===generation){busy=false;if(!area.querySelector('form'))render();}}
}
function render(){
 if(adminMode){renderAdmin();return;}
 list.replaceChildren();area.replaceChildren();
 const isBusiness=scope==='bizz'||current?.business;
 $('estate-section').textContent=isBusiness?'UNITEDBALKAN / PRIVATNE FIRME':'UNITEDBALKAN / NEKRETNINE';
 $('estate-title').textContent=current?current.label:isBusiness?'Registar firmi':'Moje nekretnine';
 if(scope==='bizz'&&rows.length){
  const select=make('select');select.setAttribute('aria-label','Prikaži firme');
  for(const [value,label] of [['all','Sve dostupne'],['mine','Moje firme'],['sale','Na prodaju']]){const option=make('option',label);option.value=value;select.append(option);}
  select.value=filter;select.disabled=busy;select.onchange=()=>{filter=select.value;render()};list.append(select);
 }
 const visible=scope==='bizz'?rows.filter(a=>filter==='all'||(filter==='mine'&&a.mine)||(filter==='sale'&&a.available)):rows;
 for(const a of visible){
  const b=btn(a.label,()=>send('estateSelect',{kind:a.kind,id:a.id}),'estate-list-item',busy);
  if(a.business){b.append(make('small',a.typeLabel+(a.mine?' · Tvoja firma':a.available?' · '+price(a.price)+' · Lvl '+a.min_level:' · Najam')));}
  list.append(b);
 }
 if(!rows.length)list.append(make('p',current?'Odabrana nekretnina':isBusiness?'Nema registrovanih firmi':'Nema nekretnina'));
 else if(!visible.length)list.append(make('p','Nema firmi u ovoj kategoriji.'));
 if(!current){area.append(make('h2',isBusiness?'Odaberi firmu':'Odaberi nekretninu'),make('p',rows.length?(isBusiness?'Pregledaj ponudu, cijenu i uslove. Kupovina se potvrđuje na lokaciji firme.':'Otvori imovinu iz liste.'):(isBusiness?'Još nema firmi na prodaji ili u tvom vlasništvu.':'Nemaš nekretnina u ovoj kategoriji.')));return;}
 const v=current;if(shop){renderShop();return;}if(management){renderManagement();return;}area.append(make('h2',v.owner?'Upravljanje':v.tenant?'Aktivni najam':'Informacije'));
 const meta=make('div',undefined,'estate-meta');
 const details=v.business?[
 ['Registracija',v.registration],['Djelatnost',v.typeLabel],['Minimalni level',v.minLevel],['Tvoje firme',v.companyCount+' / '+v.companyMax],['Vrijednost',price(v.price)],['Pristup',v.locked?'Zaključano':'Otključano'],['Poslovanje',v.businessOpen?'Otvoreno':'Zatvoreno'],['Najam prostora',v.rent>=10?price(v.rent)+' / payday':'Isključen']
 ]:[['Vrsta',v.type||v.kind],['Vrijednost',price(v.price)],['Pristup',v.locked?'Zaključano':'Otključano'],['Najam',v.rent>=10?price(v.rent)+' / payday':'Isključen']];
 if(v.workCompany){details.push(['Udio od rada',v.workCompany.share+'%'],['Limit prometa od rada / sat',price(v.workCompany.cap)]);}
 if(v.business&&!v.owned&&v.purchaseTotal!=null){details.push(['Porez',price(v.purchaseTax)],['Ukupno za kupovinu',price(v.purchaseTotal)]);}
 for(const [k,val] of details){const item=make('div');item.append(make('small',k),make('div',String(val)));meta.append(item);}area.append(meta);
 if(v.workCompany){area.append(make('p','Radnici koriste javni sistem poslova. Vlasnik prima udio od stvarnog rada drugih igrača, bez smanjenja njihovih plata.','business-note'));}else if(v.business){area.append(make('p',v.owner?'Upravljaj kasom, cijenama i radnim statusom firme.':'Kupovina uključuje vlasništvo nad firmom, ne automatsku zaradu.','business-note'));if(v.rent>=10||v.owner)area.append(make('p','Najam je ugovor za prostor; ne prenosi vlasništvo, kasu ni pravo poslovanja. Prodaja podržanih artikala vrši se na ulazu u otvorenu firmu. Posebne usluge i interijeri slijede kasnije.'));}
 const actions=make('div',undefined,'estate-actions');area.append(actions);
 actions.append(btn('GPS lokacija',()=>send('estateGPS')));
 if(v.business&&v.owned&&!v.owner&&v.retailSupported)actions.append(btn('Otvori trgovinu',()=>retailRequest(),'primary',!v.near||!v.businessOpen||v.pending));
 if(!v.business&&v.near&&v.owned&&(v.kind==='garage'||v.slot!=='bizz'))actions.append(btn(v.kind==='garage'?'Vozila u garaži':'Uđi u objekat',()=>send('estateVisit'),'primary'));
 if(v.owner){
  if(v.business)actions.append(btn('Upravljaj firmom',()=>businessRequest(),'primary'));
  actions.append(btn(v.locked?'Otključaj':'Zaključaj',()=>act('lock'),'primary',v.pending));
  if(v.linked){area.append(make('p','Garaža je vezana za kuću ili stan. Prodaja i najam se uređuju na povezanoj nekretnini.'));actions.append(btn('Otvori povezanu nekretninu',()=>send('estateSelect',{kind:'property',id:v.linkedId})))}
  else{
   actions.append(btn('Prodaj igraču',()=>form('Ponuda za prodaju',[{key:'target',label:'ID kupca',min:1,max:65535},{key:'price',label:'Cijena ($)',min:1,max:v.business?950000:1000000}],d=>act('offer',d)),'',v.pending||v.leased||!v.near||v.saleBlocked));
   actions.append(btn('Prodaj državi · '+price(v.statePrice),()=>act('state'),'danger',v.pending||v.leased||!v.near||v.saleBlocked));
   actions.append(btn('Dozvoli / uredi najam',()=>form('Najam po paydayu',[{key:'price',label:'Cijena ($10–5000; 0 isključuje)',min:0,max:5000,value:v.rent}],d=>act('rentSetting',d)),'',v.pending));
   if(v.rent>=10)actions.append(btn('Zabrani nove najmove',()=>act('rentSetting',{price:0}),'',v.pending));
  }
 }
 if(!v.owned&&!v.linked)actions.append(btn('Kupi · '+price(v.business?v.purchaseTotal:v.price),()=>act('buy'),'primary',!v.near||v.pending||(v.business&&!v.canBuy)));
 if(v.business&&!v.owned){if(v.blockReason)area.append(make('p',v.blockReason));else if(!v.near)area.append(make('p','Idi na lokaciju firme da potvrdiš kupovinu.'));}
 if(v.owned&&!v.owner&&!v.tenant&&!v.linked&&v.rent>=10)actions.append(btn('Iznajmi · '+price(v.rent)+'/payday',()=>form('Potvrdi cijenu najma',[{key:'price',label:'Cijena po paydayu',min:v.rent,max:v.rent,value:v.rent}],d=>act('rent',d)),'primary',v.leased||!v.near||v.pending));
 if(v.tenant)actions.append(btn('Otkaži najam',()=>act('cancelRent'),'danger',v.pending));
 if(v.credit>0)actions.append(btn('Isplati najamninu · '+price(v.credit),()=>act('claim'),'primary'));
 if(v.saleBlocked)area.append(make('p','Prije prodaje zatvori firmu, završi narudžbe i isprazni zalihe i kasu.'));
 if(v.pending)area.append(make('p','Transakcija je na administrativnoj provjeri.'));
 if(v.leased)area.append(make('p','Aktivni najam vrijedi do otkaza stanara; cijena postojećeg ugovora se ne mijenja.'));
 if(!v.near&&v.owner)area.append(make('p','Prodaja i kupovina se potvrđuju na lokaciji objekta.'));
}
function cents(n){return '$'+(Number(n)/100).toFixed(2);}
const ledgerNames={capital_in:'Uplata kapitala',capital_out:'Isplata kapitala',revenue:'Prihod',expense:'Rashod',expense_refund:'Povrat rashoda'};
const ledgerStatus={complete:'Završeno',cancelled:'Otkazano',pending:'Na provjeri',debited:'Na provjeri',reserved:'Na provjeri',debit_review:'Provjera uplate',credit_review:'Provjera isplate'};
async function businessRequest(action,data={}){
 if(busy||!current||!current.owner)return;
 const ticket=generation;const revision=management?.revision;
 busy=true;render();
 try{
  const r=await send(action?'businessAction':'estateBusiness',action?{action,data:{...data,revision}}:{});
  if(ticket!==generation)return;
  if(r.snapshot){
   management=r.snapshot;
   Object.assign(current,{businessOpen:management.open,businessBalance:management.balance,locked:management.locked,near:management.near,pending:management.pending,saleBlocked:management.open||management.balance>0||Boolean(management.supply?.blocked)||Boolean(management.workPending)});
  }
  msg.textContent=r.ok?(r.quote?'Provjeri i potvrdi zahtjev.':r.message||(action?'Promjena potvrđena.':'')):r.message||'Zahtjev nije potvrđen.';
  if(r.quote){
   busy=false;render();const q=r.quote;const f=make('form');
   const supply=q.kind.startsWith('supply_');
   const writeoff=q.kind==='supply_writeoff';
   const heading=supply?q.label+(writeoff?'':' · '+price(q.amount)):(q.kind==='capital_in'?'Banka → firma: ':'Firma → banka: ')+price(q.amount);
   f.append(make('strong',heading),make('p',writeoff?'Zaliha: '+q.before+' → '+q.after:'Kasa: '+price(q.before)+' → '+price(q.after)),
    btn('Potvrdi transakciju',()=>{f.remove();businessRequest(supply?'supplyConfirm':'confirm',{token:q.token});},writeoff?'danger':'primary'),btn('Odustani',()=>{f.remove();msg.textContent='';}));area.append(f);return;
  }
 }catch(e){if(ticket===generation)msg.textContent='Server nije potvrdio zahtjev. Provjeri kasu prije ponavljanja.';}
 finally{if(ticket===generation){busy=false;if(!area.querySelector('form'))render();}}
}
function renderManagement(){
 const v=management;
 const nav=make('div',undefined,'business-nav');
 nav.append(btn('‹ Vlasništvo',()=>{management=null;render();}),btn('Osvježi',()=>businessRequest()));
 area.append(nav,make('h2','Poslovanje firme'),make('p',v.registration+' · '+(v.open?'Otvoreno':'Zatvoreno'),'business-note'));
 const tabs=make('div',undefined,'business-tabs');
 for(const [key,label] of (v.work?[['overview','Pregled'],['cash','Kasa'],['work','Radnici'],['ledger','Knjiga']]:[['overview','Pregled'],['cash','Kasa'],['prices','Cjenovnik'],['stock','Zalihe'],['sales','Prodaja'],['ledger','Knjiga']])){
  tabs.append(btn(label,()=>{businessTab=key;render();},businessTab===key?'primary':''));
 }
 area.append(tabs);
 if(v.pending)area.append(make('p','Firma ima transakciju na administrativnoj provjeri. Nemoj ponavljati uplate ili isplate.','business-alert'));
 function cards(details){const meta=make('div',undefined,'estate-meta');for(const [k,value] of details){const item=make('div');item.append(make('small',k),make('div',String(value)));meta.append(item);}area.append(meta);}
 if(businessTab==='overview'){
  cards([['Poslovna kasa',price(v.balance)],['Profit od poslovanja',price(v.profit)],['Prihodi od prodaje',price(v.revenue)],['Rashodi poslovanja',price(v.expenses)],['Uplaćeni kapital',price(v.capitalIn)],['Isplaćeni kapital',price(v.capitalOut)]]);
  const actions=make('div',undefined,'estate-actions');actions.append(btn(v.open?'Zatvori i zaključaj':'Otvori i otključaj',()=>businessRequest('setOpen',{open:!v.open}),v.open?'danger':'primary',v.pending||(!v.open&&!v.near)));area.append(actions);
  if(!v.near&&!v.open)area.append(make('p','Dođi do firme da je otvoriš.'));
  area.append(make('p',v.work?'Udio od završenih zadataka knjiži se u poslovnu kasu. Zatvaranje pauzira nove provizije, ali ne prekida javne poslove.':'Prihod od stvarnih i NPC kupaca ide u poslovnu kasu. NPC prodaja troši stvarne zalihe.'));
 }else if(businessTab==='cash'){
  cards([['Novac u kasi',price(v.balance)],['Lični bankovni račun',price(v.bank)],['Kapacitet kase',price(v.maximumBalance)],['Limit po transakciji',price(v.maximumTransfer)]]);
  const actions=make('div',undefined,'estate-actions');
  const maxIn=Math.min(v.maximumTransfer,v.maximumBalance-v.balance,v.bank),maxOut=Math.min(v.maximumTransfer,v.balance);
  for(const [kind,name,max] of [['capital_in','Uplati iz banke',maxIn],['capital_out','Isplati na banku',maxOut]]){
   actions.append(btn(name,()=>form(name,[{key:'amount',label:'Iznos ($)',min:1,max}],d=>businessRequest('prepare',{kind,amount:d.amount})),'primary',v.pending||!v.near||max<1));
  }area.append(actions);if(!v.near)area.append(make('p','Uplata i isplata su dostupne na lokaciji firme.'));
 }else if(businessTab==='prices'){
  area.append(make('p','Dozvoljen raspon: ±'+Math.round(v.priceVariation*100)+'% osnovne cijene.'));
  const prices=make('div',undefined,'business-prices');
  for(const p of v.prices||[]){const row=make('div',undefined,'business-price-row');const label=make('div');label.append(make('strong',p.label),make('small',cents(p.minCents)+' – '+cents(p.maxCents)));row.append(label,make('strong',cents(p.priceCents)),btn('Uredi',()=>form(p.label,[{key:'price',label:'Cijena ($)',min:p.minCents/100,max:p.maxCents/100,value:p.priceCents/100,step:.01}],d=>businessRequest('setPrice',{sku:p.sku,priceCents:Math.round(d.price*100)})),'',v.pending),btn('Reset',()=>businessRequest('setPrice',{sku:p.sku,priceCents:p.baseCents}),'',v.pending||p.priceCents===p.baseCents));prices.append(row);}area.append(prices);
 }else if(businessTab==='work'&&v.work){
  const w=v.work;cards([['Radnici (različiti)',w.workers],['Izvršeni zadaci',w.tasks],['Zarada radnika',price(w.workPay)],['Prihod preduzeća',price(w.income)],['Porez državi',price(w.taxes)],['Udio vlasnika',w.share+'%'],['Promet ovog sata',price(w.currentHour)+' / '+price(w.cap)],['Čeka knjiženje',w.pending]]);
  if(!w.enabled)area.append(make('p','Administrator je pauzirao nove provizije.'));
  const book=make('div',undefined,'business-ledger');for(const h of w.rows||[]){const row=make('div',undefined,'business-ledger-row'),label=make('div');label.append(make('strong','Radni zadatak #'+h.id),make('small','Radnik: '+price(h.amount)+' · '+(h.status==='pending'?'Čeka knjiženje':'Knjiženo')),make('small',String(h.created_at||'')));row.append(label,make('strong',price(h.credited)));book.append(row);}area.append(book);
 }else if(businessTab==='stock'){
  renderStock(v);
 }else if(businessTab==='sales'){
  renderSales(v);
  renderNpcSales(v);
 }else{
  const book=make('div',undefined,'business-ledger');for(const h of v.history||[]){const row=make('div',undefined,'business-ledger-row');const label=make('div');label.append(make('strong',ledgerNames[h.kind]||h.kind),make('small','#'+h.id+' · '+String(h.created_at||'')),make('small','Kasa: '+price(h.balance_before)+' → '+price(h.balance_after)));row.append(label,make('strong',price(h.amount)),make('small',ledgerStatus[h.status]||h.status));book.append(row);}area.append(book);
  if(!(v.history||[]).length)area.append(make('p','Nema transakcija za ovo vlasništvo.'));
  else area.append(make('p','Posljednjih 30 zapisa trenutnog vlasništva.'));
 }
}
// F3: ordered stock is visible only after its timed pickup and delivery.
const orderStates={ordered:'Čeka preuzimanje',in_transit:'U transportu',delivered:'Dostavljeno',cancelled:'Otkazano'};
function renderStock(v){
 const supply=v.supply;
 if(!supply){area.append(make('p','Zalihe trenutno nisu dostupne. Osvježi prikaz.'));return;}
 const o=supply.active;
 if(o){
  const card=make('div',undefined,'business-order');card.append(make('small','NARUDŽBA #'+o.id),make('h3',o.label+' × '+o.quantity),make('p',orderStates[o.status]+' · '+o.depot+' · '+price(o.cost)+(o.source==='domestic'?' · Domaća nabavka':'')));
  const steps=make('div',undefined,'business-order-steps');
  steps.append(make('span','✓ Naručeno','done'),make('span',o.status==='in_transit'?'✓ Preuzeto':'2. Preuzimanje',o.status==='in_transit'?'done':''),make('span','3. Istovar'));
  card.append(steps);
  const actions=make('div',undefined,'estate-actions');
  actions.append(btn(o.status==='ordered'?'GPS veleprodaje':'GPS firme',()=>send('supplyGPS')),
   btn(o.status==='ordered'?'Preuzmi robu · 12 s':'Istovari robu · 10 s',()=>businessRequest('supplyStart',{order:o.id,phase:o.status==='ordered'?'pickup':'deliver'}),'primary',v.pending||!(o.status==='ordered'?o.nearPickup:o.nearDelivery)));
  if(o.status==='ordered')actions.append(btn('Otkaži narudžbu',()=>businessRequest('supplyCancel',{order:o.id}),'danger',v.pending||!v.near));
  card.append(actions,make('p',o.status==='ordered'?'Idi pješke do tačke preuzimanja u veleprodaji.':'Vrati se do svoje firme i istovari robu.'));area.append(card);
 }else if((supply.depots||[]).length){
  const depots=supply.depots;
  if(!depots.some(d=>d.id===depotId))depotId=depots[0].id;
  const label=make('label','Veleprodajno skladište');
  const select=make('select');for(const d of depots){const opt=make('option',d.label);opt.value=String(d.id);select.append(opt);}
  select.value=String(depotId);select.disabled=busy;select.onchange=()=>{depotId=Number(select.value);render();};label.append(select);area.append(label);
  if(!v.near)area.append(make('p','Dođi do firme da naručiš ili otpišeš robu.'));
 }else area.append(make('p','Nema dostupnog veleprodajnog skladišta. Administrator mora postaviti lokaciju.','business-note'));
 const grid=make('div',undefined,'business-prices');
 for(const p of supply.stock||[]){
  const line=make('div',undefined,'business-stock-row'),title=make('div');
  title.append(make('strong',p.label),make('small',p.retired?'Artikal povučen iz ponude':cents(p.wholesaleCents)+' / '+p.unit+' · nabavna cijena'),make('small',p.quantity+' / '+p.capacity+' '+p.unit));
  if(p.retailSupported===false&&!p.retired)title.append(make('small','Posebna usluga · prodaja još nije aktivna'));
  const meter=make('progress');meter.max=p.capacity||1;meter.value=p.quantity;title.append(meter);
  const affordable=p.wholesaleCents?Math.floor(v.balance*100/p.wholesaleCents):0,max=Math.min(p.maxOrder,p.capacity-p.quantity,affordable);
  line.append(title,btn(p.domestic?'Uvoz':'Naruči',()=>form('Naruči '+p.label,[{key:'quantity',label:'Količina (maks. '+max+')',min:1,max}],d=>businessRequest('supplyOrder',{sku:p.sku,quantity:d.quantity,depot:depotId})),'primary',v.pending||!v.near||Boolean(o)||!depotId||max<1||p.retired),
   btn('Otpiši',()=>form('Otpis bez povrata novca',[{key:'quantity',label:'Količina za otpis',min:1,max:p.quantity}],d=>businessRequest('supplyWriteoff',{sku:p.sku,quantity:d.quantity})),'danger',v.pending||!v.near||p.quantity<1));
  if(p.domestic&&!p.retired){
   const d=p.domestic,localMax=Math.min(p.maxOrder,p.capacity-p.quantity,d.available,Math.floor(v.balance*100/d.wholesaleCents));
   title.append(make('small','Domaće: '+d.available+' dostupno · '+cents(d.wholesaleCents)+' / '+p.unit));
   line.append(btn('Domaća nabavka',()=>form('Domaća nabavka: '+p.label,[{key:'quantity',label:'Količina (maks. '+localMax+')',min:1,max:localMax}],x=>businessRequest('supplyOrder',{sku:p.sku,quantity:x.quantity,depot:depotId,source:'domestic'})),'primary',v.pending||!v.near||Boolean(o)||!depotId||localMax<1));
  }
  grid.append(line);
 }
 area.append(grid);
 if(!(supply.stock||[]).length)area.append(make('p','Ova djelatnost koristi poseban sistem opreme, flote ili snabdijevanja koji će biti povezan kasnije.'));
 const history=make('div',undefined,'business-ledger');
 if((supply.orders||[]).length)area.append(make('h3','Nedavne narudžbe'));
 for(const r of supply.orders||[]){const row=make('div',undefined,'business-ledger-row'),label=make('div');label.append(make('strong','#'+r.id+' · '+r.item_label+' × '+r.quantity),make('small',r.depot_label+(r.supply_source==='domestic'?' · Domaće':'')));row.append(label,make('strong',price(r.cost)),make('small',orderStates[r.status]||r.status));history.append(row);}area.append(history);
}
// F4 buyer-facing shop and server-owned quote.
const retailStates={reserved:'Rezervisano',debiting:'Provjera naplate',debit_review:'Provjera naplate',paid:'Plaćeno · čeka izdavanje',granting:'Provjera izdavanja',grant_review:'Provjera izdavanja',granted:'Provjera knjiženja',complete:'Završeno',cancelled:'Otkazano'};
async function retailRequest(action,data={}){
 if(busy||!current||current.owner)return;
 const ticket=generation,revision=shop?.revision;busy=true;render();
 try{
  const r=await send(action?'retailAction':'retailView',action?{action,data:{...data,revision}}:{});
  if(ticket!==generation)return;
  if(r.snapshot){shop=r.snapshot;Object.assign(current,{businessOpen:shop.open,pending:shop.blocked});}
  msg.textContent=r.message||(r.ok?'':'Zahtjev nije potvrđen.');
  if(r.quote){
   busy=false;render();const q=r.quote;const f=make('form');
   f.append(make('strong',q.quantity+' × '+q.label),make('p','Roba: '+price(q.subtotal)+' · Porez: '+price(q.tax)),make('h3','Za naplatu: '+price(q.total)),
    btn('Potvrdi kupovinu',()=>{f.remove();retailRequest('confirm',{token:q.token});},'primary'),btn('Odustani',()=>{f.remove();msg.textContent='';}));area.append(f);return;
  }
  if(r.receipt)msg.textContent=(r.message||'Kupovina završena.')+' Račun #'+r.receipt.id;
 }catch(e){if(ticket===generation)msg.textContent='Server nije potvrdio kupovinu. Provjeri banku i inventar prije ponavljanja.';}
 finally{if(ticket===generation){busy=false;if(!area.querySelector('form'))render();}}
}
function renderShop(){
 const s=shop;const nav=make('div',undefined,'business-nav');nav.append(btn('‹ Informacije',()=>{shop=null;render();}),btn('Osvježi ponudu',()=>retailRequest()));area.append(nav);
 area.append(make('h2',s.label),make('p',(s.open?'Otvoreno':'Zatvoreno')+' · Bankovni račun '+price(s.bank),'business-note'));
 if(s.blocked)area.append(make('p','Postoji transakcija na provjeri. Ne pokušavaj ponovo naplatiti isti račun.','business-alert'));
 if(!s.open)area.append(make('p','Firma je zatvorena.'));
 const products=make('div',undefined,'retail-grid');
 for(const p of s.products||[]){
  const card=make('div',undefined,'retail-card');
  card.append(make('strong',p.label),make('h3',cents(p.priceCents)+' / kom'),make('small',p.available?(p.stock>0?'Na zalihi: '+p.stock:'Rasprodano'):'Trenutno nedostupno'));
  if(p.rp)card.append(make('small','RP predmet · opremanje nije aktivno'));
  const max=Math.min(p.maximum,p.stock);
  card.append(btn('Kupi',()=>form('Kupi '+p.label,[{key:'quantity',label:'Količina',min:1,max,value:1}],d=>retailRequest('prepare',{sku:p.sku,quantity:d.quantity,priceCents:p.priceCents})),'primary',s.blocked||!s.open||!p.available||max<1));
  products.append(card);
 }
 area.append(products,make('p','Porez '+Math.round((s.taxRate||0)*100)+'% obračunava server. Cijela faktura je u dolarima.'));
 if((s.receipts||[]).length){area.append(make('h3','Tvoji posljednji računi'));const book=make('div',undefined,'business-ledger');for(const r of s.receipts){const row=make('div',undefined,'business-ledger-row');const label=make('div');label.append(make('strong','#'+r.id+' · '+r.item_label+' × '+r.quantity),make('small',retailStates[r.status]||r.status));row.append(label,make('strong',price(r.total)));book.append(row);}area.append(book);}
}
function renderSales(v){
 area.append(make('h3','Stvarni kupci'));
 const r=v.retail;if(!r){area.append(make('p','Prodaja nije dostupna.'));return;}
 const stats=make('div',undefined,'estate-meta');for(const [k,val] of [['Računi igrača',r.receipts],['Prodane jedinice',r.units],['Promet bez poreza',price(r.turnover)],['Porez državi',price(r.taxes)]]){const card=make('div');card.append(make('small',k),make('div',String(val)));stats.append(card);}area.append(stats);
 if(!(r.rows||[]).length){area.append(make('p','Još nema zabilježenih prodaja.'));return;}
 const book=make('div',undefined,'business-ledger');for(const h of r.rows){const row=make('div',undefined,'business-ledger-row'),label=make('div');label.append(make('strong','#'+h.id+' · '+h.item_label+' × '+h.quantity),make('small',retailStates[h.status]||h.status),make('small','Porez '+price(h.tax)));row.append(label,make('strong',price(h.subtotal)));book.append(row);}area.append(book);
}
function renderNpcSales(v){
 const n=v.npc;if(!n)return;
 area.append(make('h3','NPC kupci'));
 if(!n.supported){area.append(make('p','Ova vrsta firme nema NPC prodaju.'));return;}
 const stats=make('div',undefined,'estate-meta');
 for(const [label,val] of [['NPC promet',price(n.revenue)],['Od toga offline',price(n.offlineRevenue)],['Broj NPC računa',n.sales],['Prodane jedinice',n.units],['Porez državi',price(n.taxes)],['Maksimalno online / sat',price(n.onlineCap)],['Maksimalno offline / sat',price(n.offlineCap)]]){
  const card=make('div');card.append(make('small',label),make('div',String(val)));stats.append(card);
 }
 area.append(stats,make('p',!n.enabled?'NPC prodaja je isključena na serveru.':(!v.open?'Firma je zatvorena. NPC prodaja miruje.':v.pending?'NPC prodaja miruje dok se transakcija ne riješi.':'Do 5 prodaja na sat online, 1 offline. Stvarna zarada ovisi o zalihama, cijenama i potražnji.')));
 if(!(n.rows||[]).length){area.append(make('p','Još nema NPC računa.'));return;}
 const book=make('div',undefined,'business-ledger');
 for(const r of n.rows){const row=make('div',undefined,'business-ledger-row'),label=make('div');label.append(make('strong','NPC #'+r.id+' · '+r.item_label+' × '+r.quantity),make('small',Number(r.owner_online)===1?'Vlasnik online':'Vlasnik offline'),make('small','Porez '+price(r.tax)+' · '+String(r.created_at||'')));row.append(label,make('strong',price(r.subtotal)));book.append(row);}
 area.append(book);
}
// F6 admin configuration uses the identical property panel, controls and status footer.
function renderAdminList(target){
 target.replaceChildren();
 const q=adminSearch.trim().toLowerCase();
 for(const r of adminRows.filter(r=>String(r.label+' '+r.job).toLowerCase().includes(q))){
  const b=btn(r.label,()=>{adminJob=r.job;renderAdmin();},'estate-list-item'+(r.job===adminJob?' selected':''),busy);
  b.append(make('small','Lvl '+r.min_level+' · '+(r.mapped?'Mapirano':'Nije mapirano')));target.append(b);
 }
 if(!target.children.length)target.append(make('p','Nema rezultata.'));
}
async function adminRequest(action,data){
 if(busy||!adminMode)return;
 const ticket=generation;busy=true;render();
 try{
  const r=action==='refresh'?await send('jobCompanyAdminRefresh'):await send('jobCompanyAdminAction',{action,job:adminJob,data});
  if(ticket!==generation)return;
  if(Array.isArray(r.rows)){adminRows=r.rows;if(!adminRows.some(x=>x.job===adminJob))adminJob=adminRows[0]?.job||null;}
  msg.textContent=r.message||(r.ok?'Postavke osvježene.':'Zahtjev nije potvrđen.');
 }catch(e){if(ticket===generation)msg.textContent='Promjena nije potvrđena. Osvježi postavke prije ponavljanja.';}
 finally{if(ticket===generation){busy=false;render();}}
}
function confirmAdmin(text,action,data){
 if(busy)return;area.querySelector('.admin-confirm')?.remove();
 const box=make('div',undefined,'business-order admin-confirm');box.append(make('p',text),btn('Potvrdi',()=>{box.remove();adminRequest(action,data);},'primary'),btn('Odustani',()=>box.remove()));area.append(box);
}
function renderAdmin(){
 list.replaceChildren();area.replaceChildren();
 $('estate-section').textContent='UNITEDBALKAN / ADMINISTRACIJA';
 $('estate-title').textContent='Radna preduzeća';
 const search=make('input');search.type='search';search.placeholder='Pretraži preduzeća';search.value=adminSearch;search.setAttribute('aria-label','Pretraži preduzeća');search.disabled=busy;
 const companies=make('div',undefined,'admin-company-list');
 search.addEventListener('input',()=>{adminSearch=search.value;renderAdminList(companies);});
 list.append(search,companies);renderAdminList(companies);
 const row=adminRows.find(x=>x.job===adminJob);
 if(!row){area.append(make('h2','Odaberi preduzeće'));return;}
 const header=make('div',undefined,'business-nav');header.append(btn('Osvježi',()=>adminRequest('refresh')));area.append(header,make('h2',row.label));
 area.append(make('p',row.mapped?'Mapirano · ID nekretnine '+row.property_id:'Nije mapirano','business-note'));
 const f=make('form',undefined,'admin-config-form'),fields={};
 for(const [key,label,value,min,max] of [
  ['level','Minimalni level kupovine',row.min_level,14,100],['price','Cijena firme ($)',row.price,1,950000],
  ['share','Udio vlasnika (%)',row.share_percent,0,30],['cap','Limit prihoda po satu ($)',row.hourly_cap,0,25000]
 ]){
  const field=make('label',label),input=make('input');input.type='number';input.min=min;input.max=max;input.step=1;input.required=true;input.value=value;input.disabled=busy;field.append(input);f.append(field);fields[key]=input;
 }
 const toggle=make('label',undefined,'admin-toggle'),check=make('input');check.type='checkbox';check.checked=row.enabled===true;check.disabled=busy;toggle.append(check,make('span','Obračun provizije aktivan'));f.append(toggle);
 const save=make('button','Sačuvaj postavke','primary');save.type='submit';save.disabled=busy;f.append(save);
 f.addEventListener('submit',e=>{e.preventDefault();if(busy||!f.reportValidity())return;const data={revision:Number(row.revision),enabled:check.checked};for(const [key,input] of Object.entries(fields))data[key]=Number(input.value);adminRequest('configure',data);});area.append(f);
 const actions=make('div',undefined,'estate-actions');
 if(!row.mapped)actions.append(btn('Mapiraj na mojoj lokaciji',()=>confirmAdmin('Stani pješke kod željenog ulaza. Kreirati preduzeće na trenutnoj lokaciji?','map',{})));
 if(row.defaults)actions.append(btn('Vrati početne postavke',()=>confirmAdmin('Aktivne postavke bit će zamijenjene početnim vrijednostima.','configure',{...row.defaults,revision:Number(row.revision)}),'danger'));
 area.append(actions);
}
window.addEventListener('message',({data:d})=>{if(d.action==='jobCompanyAdminOpen'){generation++;adminMode=true;adminRows=Array.isArray(d.rows)?d.rows:[];adminJob=adminRows[0]?.job||null;adminSearch='';busy=false;msg.textContent='';root.hidden=false;render();}else if(d.action==='jobCompanyAdminHide'){if(adminMode){generation++;adminMode=false;adminRows=[];adminJob=null;busy=false;root.hidden=true;}}else if(d.action==='estateOpen'){generation++;adminMode=false;management=null;shop=null;businessTab='overview';depotId=null;current=d.view||null;rows=d.items||[];if(scope!==d.scope)filter='all';scope=d.scope||null;busy=false;msg.textContent='';root.hidden=false;render();}else if(d.action==='estateHide'){if(adminMode)return;generation++;root.hidden=true;current=null;management=null;shop=null;busy=false;}else if(d.action==='estateWork'){if(adminMode)return;root.hidden=Boolean(d.active);}});
$('estate-close').onclick=()=>{if(!busy){if(adminMode)send('jobCompanyAdminClose');else send('estateClose');}};
window.addEventListener('keydown',e=>{if(e.key==='Escape'&&!root.hidden&&!busy){e.preventDefault();e.stopImmediatePropagation();if(adminMode)send('jobCompanyAdminClose');else send('estateClose');}},true);
})();
