"""Generate the E9 read-only schema contract from the ordered migrations.
DDL subset used in this project, not a general MariaDB parser. Run from package root.
"""
import pathlib,re
root=pathlib.Path('.')
order=root/'sql/MIGRATION_ORDER.txt'
paths=[line.split(' ',1)[1] for line in order.read_text().splitlines() if re.match(r'^\d+ ',line)]
def parts(s):
    depth=0; quote=None; start=0
    for i,c in enumerate(s):
        if quote:
            if c==quote and (i==0 or s[i-1]!='\\'): quote=None
        elif c in "'`\"": quote=c
        elif c=='(':depth+=1
        elif c==')':depth-=1
        elif c==',' and depth==0:
            yield s[start:i].strip();start=i+1
    yield s[start:].strip()
def match_body(s,start):
    depth=1; quote=None
    for i in range(start,len(s)):
        c=s[i]
        if quote:
            if c==quote and s[i-1]!='\\':quote=None
        elif c in "'`\"":quote=c
        elif c=='(':depth+=1
        elif c==')':
            depth-=1
            if depth==0:return s[start:i]
    raise ValueError('unclosed CREATE TABLE')
tables={'players':{'citizenid','charinfo'}, 'player_vehicles':set('id license citizenid vehicle hash mods plate state'.split())}
types=r'(?:TINYINT|SMALLINT|MEDIUMINT|INT|INTEGER|BIGINT|VARCHAR|CHAR|TEXT|LONGTEXT|MEDIUMTEXT|DOUBLE|FLOAT|DECIMAL|DATETIME|TIMESTAMP|DATE|ENUM|JSON|BOOLEAN|BIT|BLOB)'
for path in paths:
    s=re.sub(r'--[^\n]*','',pathlib.Path(path).read_text())
    for m in re.finditer(r'CREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?`?(\w+)`?\s*\(',s,re.I):
        tbl=tables.setdefault(m[1],set())
        for field in parts(match_body(s,m.end())):
            c=re.match(r'`?(\w+)`?\s+'+types+r'\b',field,re.I)
            if c:tbl.add(c[1])
            elif not re.match(r'PRIMARY|UNIQUE|INDEX|KEY|CONSTRAINT|FOREIGN|CHECK',field,re.I):raise ValueError(f'{path}: unexpected field {field}')
    for m in re.finditer(r'ALTER\s+TABLE\s+`?(\w+)`?\s+([^;]+);',s,re.I):
        tbl=tables.setdefault(m[1],set())
        for c in re.finditer(r'ADD\s+COLUMN\s+(?:IF\s+NOT\s+EXISTS\s+)?`?(\w+)`?\s+',m[2],re.I): tbl.add(c[1])
lines=['-- Generated from ordered UB migrations by tests/build_schema_contract.py.','UBSchemaContract = {']
for name,cols in sorted(tables.items()):
    lines.append(" ['%s']={%s},"%(name,','.join("'%s'"%c for c in sorted(cols))))
lines.append('}')
out=root/'resources/ub_core/server/e9_schema_contract.lua'
content='\n'.join(lines)+'\n'
if '--check' in __import__('sys').argv:
    assert out.read_text()==content,'Schema contract is out of date'
else:out.write_text(content)
print(f'{len(tables)} tables; {sum(map(len,tables.values()))} expected columns')
