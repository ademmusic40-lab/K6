"""Verify every active interactive custom full-panel NUI receives the same skin."""
from pathlib import Path
r=Path(__file__).resolve().parents[1]
master=(r/'ui_theme/ub_theme.css').read_bytes()
for name in ('ub_properties','ub_banking','ub_autoskola','ub_vehicles','ub_core'):
    resource=r/'resources'/name
    assert (resource/'html/ub_theme.css').read_bytes()==master, name
    html=(resource/'html/index.html').read_text()
    assert html.index('href="style.css"')<html.index('href="ub_theme.css"'), name
    assert "'html/ub_theme.css'" in (resource/'fxmanifest.lua').read_text(), name
job=r/'resources/ub_jobs'
assert (job/'wood_audio/ub_theme.css').read_bytes()==master
assert 'href="ub_theme.css"' in (job/'wood_audio/index.html').read_text()
assert "'wood_audio/ub_theme.css'" in (job/'fxmanifest.lua').read_text()
hud=r/'resources/ub_hud'
assert (hud/'ui/ub_theme.css').read_bytes()==master
assert 'href="ub_theme.css"' in (hud/'ui/index.html').read_text()
assert "'ui/ub_theme.css'" in (hud/'fxmanifest.lua').read_text()
for name in ('ub_core','ub_autoskola','ub_documents','ub_jobs','ub_properties','ub_vehicles','ub_vip'):
    resource=r/'resources'/name
    assert 'ui_bridge.lua' in (resource/'fxmanifest.lua').read_text()
    import re
    for f in (resource/'client').glob('*.lua'):
        assert not re.search(r'lib\.(registerContext|showContext|inputDialog|alertDialog)\(',f.read_text()),str(f)
print('UnitedBalkan shared theme: seven UI resources plus common dialog bridge for seven callers')
