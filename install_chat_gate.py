"""Install the K5.3 strict suggestion gate in stock FiveM chat, without replacing it."""
from pathlib import Path
import argparse, shutil, re
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('chat_dir',type=Path,help='directory of the actual chat resource containing fxmanifest.lua')
args=parser.parse_args();root=args.chat_dir.resolve()
manifest=root/'fxmanifest.lua'
if not manifest.is_file(): manifest=root/'__resource.lua'
if not manifest.is_file(): parser.error('No chat manifest found')
source=Path(__file__).resolve().parent/'resources/ub_core/install/ub_suggestion_gate.lua'
raw=manifest.read_text(encoding='utf-8-sig')
if not re.search(r'\bclient_scripts?\b',raw): parser.error('No recognizable client script declaration; install manually')
if not any('cl_chat.lua' in p.name for p in root.rglob('*.lua')):parser.error('Not recognized as stock FiveM chat; inspect manually')
backup=manifest.with_name(manifest.name+'.ub_k5_3.bak')
if not backup.exists():shutil.copy2(manifest,backup)
shutil.copy2(source,root/source.name)
line="client_script 'ub_suggestion_gate.lua'"
if line not in raw:
    m=re.search(r'(?m)^\s*client_scripts?\b',raw)
    if not m:parser.error('Client declaration not found')
    manifest.write_text(raw[:m.start()]+'\n'+line+'\n'+raw[m.start():],encoding='utf-8')
print('Chat gate installed. Restart chat and ub_core. Manifest backup:',backup)
