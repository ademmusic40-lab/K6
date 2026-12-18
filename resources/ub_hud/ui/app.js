const $ = s => document.querySelector(s);
const post = (name, data = {}) =>
  fetch(`https://${GetParentResourceName()}/${name}`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data)
  }).catch(() => {});
const fmt = n => '$' + Math.floor(n || 0).toLocaleString('de-DE');
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

/* ---------------- HUD ---------------- */
const ICONS = {
  food: '<path d="M3 10h18a9 9 0 0 0-18 0ZM3 14h18M4 18h16M3 18c0 2 1 3 3 3h12c2 0 3-1 3-3"/><path d="M8 6h.01M12 5h.01M16 7h.01"/>',
  bottle: '<path d="M9 2h6v4l3 4v10a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2V10l3-4ZM9 6h6M6 12h12M6 17h12"/><path d="M10 2h4"/>',
  shield: '<path d="M12 22s8-4 8-11V5l-8-3-8 3v6c0 7 8 11 8 11Z"/>',
  engine: '<path d="M7 6h9l2 3h3v3h2v6h-3l-2 2H7l-3-4H1v-5h3l3-5Z"/><path d="M10 3v3M7 3h6M1 11V8M23 12V9"/>',
  pump: '<path d="M4 22V4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v18M2 22h16M7 6h6v6H7zM16 14h2a2 2 0 0 1 2 2v2a1.5 1.5 0 0 0 3 0v-7l-4-4M21 9v4h2"/>',
  battery: '<rect x="2" y="7" width="19" height="10" rx="2"/><path d="M21 10h2v4h-2M11 8l-3 5h5l-3 3"/>',
  belt: '<circle cx="9" cy="4" r="2.4"/><path d="M6 8c0-1.5 2-2 3-1l5 5v3l-5 5M8 8l8 8M5 11l-2 8 5 2M19 4l-6 9M17 14l4 3-4 5"/>'
};
const icon = k => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + ICONS[k] + '</svg>';
const percent = v => {
  const n = Number(v);
  return Number.isFinite(n) ? Math.max(0, Math.min(100, n)) : 0;
};
const STATS = [
  { k: 'hunger', icon: 'food', label: 'Glad', c: 'var(--food)' },
  { k: 'thirst', icon: 'bottle', label: 'Žeđ', c: 'var(--water)' },
  { k: 'armor', icon: 'shield', label: 'Štit', c: 'var(--armor)' }
];
const statusEl = $('#status');
STATS.forEach(s => {
  const d = document.createElement('div');
  d.className = 'stat'; d.id = 'st_' + s.k;
  d.setAttribute('aria-label', s.label);
  d.innerHTML = `<div class="top"><span class="stat-icon" style="color:${s.c}">${icon(s.icon)}</span><span class="v">0</span></div><div class="bar"><i style="background:${s.c}"></i></div>`;
  statusEl.appendChild(d);
});
$('#engIcon').innerHTML=icon('engine');
$('#fuelIcon').innerHTML=icon('pump');
$('#beltFlag').innerHTML=icon('belt');
let lastFuelKind='petrol';

function setStat(k, v) {
  const el = $('#st_' + k);
  v = Math.round(percent(v));
  el.querySelector('.v').textContent = v;
  el.querySelector('i').style.width = v + '%';
  el.classList.toggle('low', v <= 15 && k !== 'armor');
}
function condition(v) {
  return v > 75 ? 'green' : v > 50 ? 'yellow' : v > 25 ? 'orange' : 'red';
}
const conditionText={green:'Dobro',yellow:'Srednje',orange:'Nisko',red:'Kritično'};
function setCondition(id, raw, label, fault=false) {
  const value=percent(raw), el=$('#'+id+'Gauge');
  const color=fault ? 'red' : condition(value);
  el.dataset.condition=color;
  const description=label + ': ' + (fault?'Kvar':conditionText[color]);
  el.setAttribute('aria-label',description);
  el.title=description;
  $('#'+id+'Bar').style.width=(fault?Math.min(value,25):value)+'%';
}
const HUD_DEFAULTS={moneyScale:45,needsScale:70,vehicleScale:50,moneyMode:'temporary',scale:1};
let hudSettings={...HUD_DEFAULTS};
function applyHudSettings(data) {
  if (data && typeof data==='object') {
    for (const k of ['moneyScale','needsScale','vehicleScale']) {
      const n=Number(data[k]);if(Number.isFinite(n))hudSettings[k]=Math.max(30,Math.min(120,n));
    }
    if (data.moneyMode==='temporary'||data.moneyMode==='always')hudSettings.moneyMode=data.moneyMode;
    if (Number.isFinite(Number(data.scale)))hudSettings.scale=Math.max(.7,Math.min(1.8,Number(data.scale)));
  }
  const css=document.documentElement.style;
  css.setProperty('--s',hudSettings.scale);
  css.setProperty('--money-s',hudSettings.scale*hudSettings.moneyScale/100);
  css.setProperty('--needs-s',hudSettings.scale*hudSettings.needsScale/100);
  css.setProperty('--vehicle-s',hudSettings.scale*hudSettings.vehicleScale/100);
}
function syncFinance(visible) {
  $('#finance').classList.toggle('hidden',visible!==true);
}

const mmss = s => String(Math.floor(s / 60)).padStart(2, '0') + ':' + String(s % 60).padStart(2, '0');

function renderHud(d) {
  $('#status').classList.remove('hidden');
  $('#topright').classList.remove('hidden');
  syncFinance(d.moneyVisible);
  setStat('armor', d.armor); setStat('hunger', d.hunger); setStat('thirst', d.thirst);
  $('#st_armor').style.display = d.armor > 0 ? '' : 'none';

  $('#cash').textContent = fmt(d.cash);
  $('#bank').textContent = fmt(d.bank);
  $('#level').textContent = 'LVL ' + d.level;
  $('#job').textContent = d.job;
  $('#job').title=d.job;
  const req = Math.max(1, d.reqRespect || 3);
  $('#respectBar').style.width = Math.min(100, (d.respect / req) * 100) + '%';
  $('#respectTxt').textContent = d.respect + ' / ' + req;

  const v = d.veh;
  $('#vehicle').classList.toggle('hidden', !v);
  if (v) {
    $('#speed').textContent = v.speed;
    const indicators=$('#vehicle .vehicle-indicators');
    indicators.classList.toggle('hidden',v.conditionApplicable===false);
    indicators.classList.toggle('no-belt',v.beltApplicable===false);
    const kind=v.fuelKind==='electric'?'electric':'petrol';
    if(kind!==lastFuelKind){$('#fuelIcon').innerHTML=icon(kind==='electric'?'battery':'pump');lastFuelKind=kind;}
    setCondition('fuel',v.fuel,kind==='electric'?'Baterija':'Gorivo');
    setCondition('eng',v.eng,'Motor',v.engineFault===true);
    const belt=$('#beltFlag');belt.classList.toggle('hidden',v.beltApplicable===false);
    belt.dataset.belt=v.belt?'on':'off';belt.title=v.belt?'Pojas vezan':'Pojas nije vezan';
    belt.setAttribute('aria-label',belt.title);
  }

  let a = '';
  if (d.wanted > 0) a += `<div class="alert wanted"><div class="t">AKTIVNA POTJERA — ${d.wanted} ★</div><div class="s">MUP i patrole tragaju za tobom!</div></div>`;
  if (d.turf) {
    const t = d.turf;
    a += `<div class="alert turf"><div class="t">TERITORIJ NAPADNUT: ${esc(t.zoneName)}</div>
      <div class="s">${esc((t.attacker || '').toUpperCase())} <b style="color:#ff7b7b">${t.attScore || 0}</b> &nbsp;vs&nbsp; ${esc((t.defender || '').toUpperCase())} <b style="color:#7bb8ff">${t.defScore || 0}</b></div>
      <div class="s">Preostalo: <b style="color:var(--ok)">${mmss(Math.max(0, t.timeLeft || 0))}</b></div></div>`;
  }
  if (d.jail > 0) a += `<div class="alert jail"><div class="t">ZATVORSKA KAZNA</div><div class="s">Preostalo: ${mmss(d.jail)}</div></div>`;
  $('#alerts').innerHTML = a;
}

function renderTask(t) {
  const el = $('#task');
  if (!t) return el.classList.add('hidden');
  el.classList.remove('hidden');
  $('#taskTitle').textContent = t.title || '';
  $('#taskSub').textContent = t.sub || '';
  const hasBar = typeof t.progress === 'number';
  $('#taskBarWrap').style.display = hasBar ? '' : 'none';
  if (hasBar) $('#taskBar').style.width = t.progress + '%';
  $('#taskExtra').textContent = t.extra || '';
}

/* ---------------- TAB LISTA ---------------- */
function renderScore(show, d) {
  const el = $('#score');
  el.classList.toggle('hidden', !show);
  if (!show || !d) return;
  $('#scoreCount').textContent = d.loading ? 'Učitavanje…' : `Online: ${Number(d.count)||0}`;
  $('#scoreRows').innerHTML = (Array.isArray(d.rows)?d.rows:[]).map(r => {
    const lv = Number.isFinite(r.level) ? String(Math.floor(r.level)) : '—';
    const pg = Number.isFinite(r.ping) && r.ping >= 0 ? Math.floor(r.ping) : null;
    const pc = pg===null?'':pg < 80 ? 'ok' : pg < 160 ? 'mid' : 'bad';
    return `<div class="srow"><span class="id">${Number(r.id)||0}</span><span class="sname">${esc(r.name)}</span><span class="level">${lv}</span><span class="ping ${pc}">${pg===null?'—':pg+' ms'}</span></div>`;
  }).join('');
  $('#scoreFooter').textContent = d.pages>1 ? `Stranica ${d.page}/${d.pages} · točkić miša ili strelice ↑ ↓` : 'Drži TAB za prikaz';
}

/* ---------------- MODAL ---------------- */
function openModal(title, html) {
  $('#modal').classList.remove('hud-settings-open');
  $('#modalTitle').textContent = title;
  $('#modalBody').innerHTML = html;
  $('#modal').classList.remove('hidden');
}
function closeModal() { $('#modal').classList.add('hidden'); $('#modal').classList.remove('hud-settings-open'); }

function hudOptionsMarkup() {
  const range=(key,label,min,max,step,value,suffix)=>`<div class="hud-option"><div class="option-head"><label for="hud-${key}">${label}</label><output id="out-${key}" for="hud-${key}">${value}${suffix}</output></div><input id="hud-${key}" data-hud-option="${key}" type="range" min="${min}" max="${max}" step="${step}" value="${value}"></div>`;
  return `<div class="hud-options">
    <div class="hud-option"><div class="option-head"><label for="hud-moneyMode">Novac i status</label></div>
      <select id="hud-moneyMode"><option value="temporary" ${hudSettings.moneyMode==='temporary'?'selected':''}>Na tipku · 10 sekundi</option><option value="always" ${hudSettings.moneyMode==='always'?'selected':''}>Stalno vidljivo</option></select>
      <small>F7 ili /novac · tipku možeš promijeniti u FiveM postavkama.</small>
    </div>
    ${range('moneyScale','Novac i status',30,120,5,hudSettings.moneyScale,'%')}
    ${range('needsScale','Glad i žeđ',30,120,5,hudSettings.needsScale,'%')}
    ${range('vehicleScale','Vozilo',30,120,5,hudSettings.vehicleScale,'%')}
    ${range('scale','Ukupna skala',70,180,5,Math.round(hudSettings.scale*100),'%')}
    <div class="gnote">Promjene se čuvaju za tvoj klijent. Upozorenja ostaju vidljiva i kad je novac skriven.</div>
    <button class="btn" id="hudReset">Vrati preporučene postavke</button>
  </div>`;
}
function refreshHudControls(){
  for(const k of ['moneyScale','needsScale','vehicleScale','scale']){
    const el=$('#hud-'+k),out=$('#out-'+k);
    if(!el||!out)continue;
    const n=k==='scale'?Math.round(hudSettings.scale*100):hudSettings[k];
    el.value=n;out.textContent=n+'%';
  }
  const mode=$('#hud-moneyMode');if(mode)mode.value=hudSettings.moneyMode;
}
function bindHudOptions(){
  document.querySelectorAll('[data-hud-option]').forEach(el=>{
    const key=el.dataset.hudOption;
    const change=()=>{const v=Number(el.value);applyHudSettings({[key]:key==='scale'?v/100:v});refreshHudControls();};
    el.oninput=change;
    el.onchange=()=>{change();post('hudSettings',{key,value:hudSettings[key]});};
  });
  const mode=$('#hud-moneyMode');if(mode)mode.onchange=()=>{applyHudSettings({moneyMode:mode.value});post('hudSettings',{key:'moneyMode',value:mode.value});};
  const reset=$('#hudReset');if(reset)reset.onclick=()=>{applyHudSettings(HUD_DEFAULTS);refreshHudControls();post('hudSettings',{key:'reset'});};
}
function hudSettingsView(d){
  applyHudSettings(d);
  openModal('POSTAVKE HUD-A',hudOptionsMarkup());
  $('#modal').classList.add('hud-settings-open');
  bindHudOptions();
}

function guideView(d) {
  applyHudSettings(d.hudSettings||{scale:d.scale});
  const tabs = d.tabs;
  let cur = 0;
  const draw = () => {
    const t = tabs[cur];
    let c = `<h2>${esc(t.label)}</h2>`;
    if (t.lines) c += t.lines.map(l => `<div class="gline"><b>${esc(l[0])}</b><span>${esc(l[1])}</span></div>`).join('');
    if (t.note) c += `<div class="gnote">${esc(t.note)}</div>`;
    if (t.kind === 'help') {
      c += `<div class="form"><label>Pitaj Admin / Helper tim</label><input id="askTxt" maxlength="200" placeholder="Upiši svoje pitanje">
        <button class="btn" id="askBtn">Pošalji pitanje</button>
        <label style="margin-top:2vh">Prijavi igrača</label><input id="repId" type="number" min="1" placeholder="ID igrača">
        <input id="repTxt" maxlength="200" placeholder="Razlog prijave"><button class="btn bad" id="repBtn">Pošalji prijavu</button></div>`;
    }
    if (t.kind === 'hud') c += hudOptionsMarkup();
    $('#gc').innerHTML = c;
    document.querySelectorAll('.nav button').forEach((b, i) => b.classList.toggle('act', i === cur));
    const ab = $('#askBtn'); if (ab) ab.onclick = () => { const v = $('#askTxt').value.trim(); if (v) post('ask', { text: v }); };
    const rb = $('#repBtn'); if (rb) rb.onclick = () => { const i = $('#repId').value, v = $('#repTxt').value.trim(); if (i && v) post('report', { id: i, text: v }); };
    if(t.kind==='hud') bindHudOptions();
  };
  openModal('UNITED BALKAN — VODIČ', `<div class="guide"><div class="nav">${tabs.map((t, i) => `<button data-i="${i}">${esc(t.label)}</button>`).join('')}</div><div class="gcontent" id="gc"></div></div>`);
  document.querySelectorAll('.nav button').forEach(b => b.onclick = () => { cur = +b.dataset.i; draw(); });
  draw();
}

function statsView(s) {
  const row = (a, b) => `<div class="r"><span>${a}</span><b>${esc(b)}</b></div>`;
  openModal('LIČNA KARTA', `<div class="stats">
    <div class="scard"><h3>LIČNI PODACI</h3>${row('Ime', s.fullName)}${row('ID', s.serverId)}${row('Level', s.level)}${row('Respekti', s.respect + ' / ' + s.reqRespect)}${row('PayDay', s.paydayMinutes + ' / 30 min')}${row('Brak', s.marriedTo)}</div>
    <div class="scard"><h3>FINANSIJE</h3>${row('Keš', fmt(s.cash))}${row('Banka', fmt(s.bank))}${row('Zlato', s.gold + ' g')}${row('Dijamanti', s.diamonds + ' karata')}${row('Mobitel', s.phoneNumber)}${row('Kredit', s.phoneCredit)}</div>
    <div class="scard"><h3>ORGANIZACIJA I POSAO</h3>${row('Organizacija', s.orgLabel)}${row('Rank', s.orgRank)}${row('Civilni posao', s.civilJob)}${row('Zabrana org.', s.orgBanPaydays + ' PayDay')}</div>
    <div class="scard wide"><h3>IMOVINA</h3>${row('Kuća / Stan / Vikendica', s.houseLabel)}${row('Garaža', s.garageLabel)}${row('Biznis / Pumpa', s.bizLabel)}${row('Vozila (' + s.vehCount + ')', s.vehList)}</div>
  </div>`);
}

function jobsView(d) {
  const cards = d.jobs.map(j => {
    const lock = j.locked || d.level < j.minLevel, cur = d.current === j.key;
    return `<div class="jcard ${lock ? 'lock' : ''} ${cur ? 'cur' : ''}"><div class="jt">${esc(j.label)}</div>
      <div class="jm">Level ${esc(j.minLevel)}+ · ${esc(j.cmd)} · ${esc(j.license || 'Bez dozvole')}</div>
      <div class="jobmetrics"><div>Osnovica<b>${fmt(j.salary)}</b></div><div class="earn">Limit<b>${fmt(j.cap)}</b></div><div>Staž do otkaza<b>${esc(j.quitPaydays)} paydaya</b></div><div>Flota<b>${esc(j.fleetCount || 0)}</b></div></div>
      <button class="btn" data-job="${esc(j.key)}" ${lock || cur ? 'disabled' : ''}>${cur ? 'Trenutni posao' : j.locked ? 'Privremeno nedostupan' : lock ? '🔒 Level ' + j.minLevel : 'Označi bazu'}</button></div>`;
  }).join('');
  const ill = (d.illegalBlocked || d.police) ? `<div class="gnote">${esc(d.illegalBlocked ? (d.illegalReason || 'Ilegalni poslovi nisu dostupni.') : 'MUP-u su ilegalni poslovi zabranjeni.')}</div>` :
    d.illegal.map(i => `<div class="gline"><b>${esc(i.label)}</b><span>${esc(i.desc)} · Level ${esc(i.level)} · Limit ${fmt(i.cap)} · ${i.locked ? "Planirano (nije aktivno)" : "NPC zadaci · /ilegalniposlovi"} · Gotovina odmah${i.count ? " · Najviše " + esc(i.count) + " bankomata" : ""}</span></div>`).join('');
  openModal('BIRO RADA', `<div style="display:flex;gap:2vh;margin-bottom:2vh;align-items:center">
      <span style="font-size:2.4vh">Tvoj level: <b>${d.level}</b></span>
      <button class="btn bad" id="quitJob" ${d.current ? '' : 'disabled'}>Daj otkaz</button></div>
    <div class="jobs">${cards}<div class="jsec">ILEGALNI POSLOVI</div></div><div style="margin-top:1vh">${ill}</div>`);
  document.querySelectorAll('[data-job]').forEach(b => b.onclick = () => post('jobSelect', { key: b.dataset.job }));
  const q = $('#quitJob'); if (q) q.onclick = () => post('jobQuit');
}

/* ---------------- poruke iz Lua ---------------- */
window.addEventListener('message', e => {
  const m = e.data;
  switch (m.type) {
    case 'hud': renderHud(m.data); break;
    case 'hideHud': ['#status', '#topright', '#vehicle'].forEach(s => $(s).classList.add('hidden')); syncFinance(false); break;
    case 'moneyVisibility': syncFinance(m.show); break;
    case 'hudSettings': applyHudSettings(m.data); refreshHudControls(); break;
    case 'task': renderTask(m.data); break;
    case 'score': renderScore(m.show, m.data); break;
    case 'scale': applyHudSettings({scale:m.value}); refreshHudControls(); break;
    case 'open':
      if (m.panel === 'hudSettings') hudSettingsView(m.data);
      else if (m.panel === 'guide') guideView(m.data);
      else if (m.panel === 'stats') statsView(m.data);
      else if (m.panel === 'jobs') jobsView(m.data);
      break;
    case 'close': closeModal(); break;
  }
});
$('#closeBtn').onclick = () => post('close');
document.addEventListener('keydown', e => { if (e.key === 'Escape') post('close'); });
