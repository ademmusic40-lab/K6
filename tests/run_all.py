"""Run Lua and Node mocks and static checks. No FiveM/MariaDB simulation claim."""
import ctypes as C,ctypes.util,os,pathlib,subprocess,sys
root=pathlib.Path(__file__).resolve().parents[1]
os.chdir(root)
subprocess.run([sys.executable,'tests/build_schema_contract.py','--check'],check=True)
subprocess.run([sys.executable,'tests/static_audit.py'],check=True)
subprocess.run([sys.executable,'tests/check_ui_theme.py'],check=True)
lib=C.CDLL(ctypes.util.find_library('lua5.4') or 'liblua5.4.so.0')
lib.luaL_newstate.restype=C.c_void_p
lib.luaL_openlibs.argtypes=[C.c_void_p]
lib.luaL_loadfilex.argtypes=[C.c_void_p,C.c_char_p,C.c_char_p];lib.luaL_loadfilex.restype=C.c_int
lib.lua_pcallk.argtypes=[C.c_void_p,C.c_int,C.c_int,C.c_int,C.c_longlong,C.c_void_p];lib.lua_pcallk.restype=C.c_int
lib.lua_tolstring.argtypes=[C.c_void_p,C.c_int,C.c_void_p];lib.lua_tolstring.restype=C.c_char_p
lib.lua_close.argtypes=[C.c_void_p]
count=0
for base in [root,root/'resources/ub_vehicles',root/'resources/ub_properties']:
 os.chdir(base)
 for f in sorted(pathlib.Path('tests').glob('test_*.lua')):
  L=lib.luaL_newstate();lib.luaL_openlibs(L)
  err=lib.luaL_loadfilex(L,str(f).encode(),None)
  if not err:err=lib.lua_pcallk(L,0,0,0,0,None)
  if err:sys.exit(f'{f}: {lib.lua_tolstring(L,-1,None).decode()}')
  lib.lua_close(L);count+=1
 for f in sorted(pathlib.Path('tests').glob('test_*.js')):
  subprocess.run(['node',str(f)],check=True);count+=1
print(f'{count} mock test files passed.')
