"""E9 static audit. Lua syntax accepts Cfx hash literals after replacing them only in memory.
Does not validate SQL semantics, dynamic event names, FXServer natives or actual resource runtime.
Run from pack root with Python 3 + liblua5.4 and Node present.
"""
import re,pathlib,collections,ctypes as C,ctypes.util,subprocess,sys
root=pathlib.Path('.')
active=[p for p in (root/'resources').glob('ub_*') if p.is_dir()]
legacy=list((root/'legacy_resources').glob('ub_*'))
errors=[];warnings=[];reg=collections.defaultdict(list);uses=collections.defaultdict(list);exports=collections.defaultdict(set);called=collections.defaultdict(set);events=collections.defaultdict(list);triggers=collections.defaultdict(list)
for r in active:
 mf=r/'fxmanifest.lua'
 if not mf.is_file():errors.append(f'missing manifest {r}');continue
 for ref in re.findall(r"['\"]([^'\"\n]+\.(?:lua|js|css|html|wav))['\"]",mf.read_text()):
  if ref.startswith('@'):continue
  if not list(r.glob(ref)):errors.append(f'{r}: missing manifest asset {ref}')
 for p in r.rglob('*.lua'):
  if 'tests' in p.parts or 'install' in p.parts:continue
  s=p.read_text()
  for k in re.findall(r"\bexports\s*\(\s*['\"]([^'\"]+)",s):exports[r.name].add(k)
  for a,b,k in re.findall(r"exports\s*(?:\.([a-zA-Z0-9_]+)|\[['\"]([^'\"]+)['\"]\])\s*:\s*([a-zA-Z0-9_]+)",s):called[a or b].add(k)
  for k in re.findall(r"lib\.callback\.register\s*\(\s*['\"]([^'\"]+)",s):
   if k not in ('ub_police:server:','ub_core:server:','ub_jobs:server:'):reg[k].append(str(p))
  if r.name=='ub_police' and p.name in ('traffic.lua','dispatch.lua','investigations.lua','court.lua','prison_work.lua'):
   if p.parent.name=='server':
    for k in re.findall(r"(?<![.\w])register\(\s*'([a-zA-Z][a-zA-Z0-9_]*)'",s):reg['ub_police:server:'+k].append(str(p))
   elif p.parent.name=='client':
    for k in re.findall(r"(?<![.\w])(?:call|api)\(\s*'([a-zA-Z][a-zA-Z0-9_]*)'",s):uses['ub_police:server:'+k].append(str(p))
  if r.name=='ub_core' and p.name in ('organization_crime.lua','illegal_specializations.lua'):
   if p.parent.name=='server':
    for k in re.findall(r"(?<![.\w])register\(\s*'([a-zA-Z][a-zA-Z0-9_]*)'",s):reg['ub_core:server:'+k].append(str(p))
   elif p.parent.name=='client':
    for k in re.findall(r"(?<![.\w])api\(\s*'([a-zA-Z][a-zA-Z0-9_]*)'",s):uses['ub_core:server:'+k].append(str(p))
  if r.name=='ub_jobs' and p.name=='illegal_jobs.lua':
   if p.parent.name=='server':
    for k in re.findall(r"(?<![.\w])guarded\(\s*'([a-zA-Z][a-zA-Z0-9_]*)'",s):reg['ub_jobs:server:'+k].append(str(p))
   elif p.parent.name=='client':
    for k in re.findall(r"(?<![.\w])api\(\s*'([a-zA-Z][a-zA-Z0-9_]*)'",s):uses['ub_jobs:server:'+k].append(str(p))
  if p.name in ('bank_heists.lua','illegal_supply.lua','organization_stash.lua','armored.lua','civil_work.lua','security_contracts.lua','admin.lua'):
   prefix='ub_jobs:server:' if p.name in ('illegal_supply.lua','armored.lua','civil_work.lua','security_contracts.lua') else 'ub_core:server:'
   if p.parent.name=='server':
    wrapper='raidGuard' if p.name=='organization_stash.lua' else ('register' if p.name=='security_contracts.lua' else 'guard')
    for k in re.findall(r"(?<![.\w])"+wrapper+r"\(\s*'([a-zA-Z][a-zA-Z0-9_]*)'",s):reg[prefix+k].append(str(p))
   elif p.parent.name=='client':
    for k in re.findall(r"(?<![.\w])(?:api|action)\(\s*'([a-zA-Z][a-zA-Z0-9_]*)'",s):uses[prefix+k].append(str(p))
    if p.name=='armored.lua':
     for a,b,c in re.findall(r"(?<![.\w])run\(\s*'([a-zA-Z0-9_]+)'\s*,\s*'([a-zA-Z0-9_]+)'\s*,\s*'([a-zA-Z0-9_]+)'",s):
      for k in (a,b,c):uses[prefix+k].append(str(p))
  for k in re.findall(r"lib\.callback(?:\.await)?\s*\(\s*['\"]([^'\"]+)",s):uses[k].append(str(p))
  for k in re.findall(r"(?:RegisterNetEvent|RegisterServerEvent|AddEventHandler)\s*\(\s*['\"]([^'\"]+)",s):events[k].append(str(p))
  for k in re.findall(r"Trigger(?:Server|Client)?Event\s*\(\s*['\"]([^'\"]+)",s):triggers[k].append(str(p))
for k,arr in reg.items():
 if len(arr)>1:errors.append(f'duplicate callback: {k}: {arr}')
for r,methods in called.items():
 if r.startswith('ub_'):
  for m in sorted(methods-exports[r]):errors.append(f'unknown literal export {r}:{m}')
for cb,arr in uses.items():
 if cb.startswith('ub_') and cb not in ('ub_core:server:','ub_police:server:','ub_jobs:server:') and cb not in reg:errors.append(f'unknown literal callback {cb}: {arr}')
for ev,arr in triggers.items():
 if ev.startswith('ub_') and ev not in events:
  warnings.append(f'unmatched literal event (dynamic/legacy possible): {ev}')
# Verify literal NUI calls, manifest HTML assets, and the boot profile.
nui_count=0
for r in active:
 mf=(r/'fxmanifest.lua').read_text()
 cb=collections.Counter()
 for p in (r/'client').glob('*.lua'):
  for name in re.findall(r"RegisterNUICallback\s*\(\s*['\"]([^'\"]+)",p.read_text()):cb[name]+=1
 for name,count in cb.items():
  if count>1:errors.append(f'{r.name}: duplicate NUI handler {name}')
 for p in r.rglob('*.js'):
  if 'tests' in p.parts:continue
  for name in re.findall(r"\b(?:post|api|send)\s*\(\s*['\"]([a-zA-Z][a-zA-Z0-9_]*)['\"]",p.read_text()):
   nui_count+=1
   if name not in cb:errors.append(f'{r.name}: no NUI handler for {name} ({p.name})')
 for p in r.rglob('*.html'):
  for asset in re.findall(r'(?:src|href)=["\']([^"\']+\.(?:js|css|wav))["\']',p.read_text()):
   if '://' not in asset and not (p.parent/asset).is_file():errors.append(f'{r.name}: missing HTML asset {asset}')
cfg=(root/'ub_k5.cfg').read_text()
boot=re.findall(r'^ensure\s+(\w+)\s*$',cfg,re.M)
if len(boot)!=len(set(boot)): errors.append('Duplicate ensure in ub_k5.cfg')
if set(r.name for r in active)!=set(n for n in boot if n.startswith('ub_')):errors.append('Boot profile does not equal active UB resource list')
for r in active:
 mf=(r/'fxmanifest.lua').read_text()
 deps=[]
 for group in re.findall(r"dependencies\s*\{([^}]+)\}",mf):deps+=re.findall(r"['\"]([^'\"]+)['\"]",group)
 deps+=re.findall(r"\bdependency\s+['\"]([^'\"]+)['\"]",mf)
 for dep in deps:
  if dep.startswith('/'):continue
  if dep not in boot:errors.append(f'{r.name}: dependency not in boot: {dep}')
  elif boot.index(dep)>=boot.index(r.name):errors.append(f'{r.name}: dependency started too late: {dep}')
print(f'{nui_count} literal NUI calls checked; {len(boot)} boot entries checked.')
# Syntax check all source Lua and scripts in both profiles.
lib=C.CDLL(ctypes.util.find_library('lua5.4') or 'liblua5.4.so.0')
lib.luaL_newstate.restype=C.c_void_p
lib.luaL_loadbufferx.argtypes=[C.c_void_p,C.c_char_p,C.c_size_t,C.c_char_p,C.c_char_p];lib.luaL_loadbufferx.restype=C.c_int
lib.lua_tolstring.argtypes=[C.c_void_p,C.c_int,C.c_void_p];lib.lua_tolstring.restype=C.c_char_p
lib.lua_close.argtypes=[C.c_void_p]
n=0
for p in sorted(root.rglob('*.lua')):
 s=re.sub(r'`[^\n`]+`','12345',p.read_text()).encode()
 L=lib.luaL_newstate();err=lib.luaL_loadbufferx(L,s,len(s),str(p).encode(),None)
 if err:errors.append(f'{p}: {lib.lua_tolstring(L,-1,None).decode()}')
 else:n+=1
 lib.lua_close(L)
js=list(root.rglob('*.js'))
for p in js:
 if subprocess.run(['node','--check',str(p)],capture_output=True).returncode:errors.append(f'JS parse failed: {p}')
print(f'{len(active)} active + {len(legacy)} quarantined resources; {n} Lua parses; {len(js)} JS parses; {len(reg)} literal callbacks.')
print(f'{len(errors)} errors; {len(warnings)} warnings.')
for l in errors+warnings:print(l)
sys.exit(bool(errors))
