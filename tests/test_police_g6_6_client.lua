-- Actual shared-NUI client. Mock callback responses and user choices.
local commands,contexts,calls,inputs={}, {}, {},{}
local ui,alert,clock,wp,lastNotice=nil,'confirm',1000,nil,nil
function GetGameTimer()return clock end
function Wait(n)clock=clock+n end
function SetNewWaypoint(x,y)wp={x,y}end
function RegisterCommand(n,f)commands[n]=f end
UBUI={registerContext=function(r)contexts[r.id]=r end,showContext=function(id)ui=contexts[id]end,
 inputDialog=function()return table.remove(inputs,1)end,alertDialog=function()return alert end}
local current={id=12,title='Test istraga',description='RP opis',offenseLabel='Krađa',priority=2,status='open',assignedName='Emir Test',revision=1,canWrite=true,canManage=true,canEvidence=true,mine=true}
local ref={notes={{id=1,kind='scene',body='RP mjesto',x=10,y=20,authorName='Emir Test'}},subjects={{id=3,subject_name='Test',check_id=4,role='suspect',reason='RP razlog',active_slot=1}},
 evidence={{id=4,evidence_id=8,kind='cash',item_name='cash',quantity=50,status='archived',last_reason='Test'},{id=5,evidence_id=9,kind='item',item_name='test_item',quantity=1,status='archived',last_reason='Test'}},history={},links={}}
lib={notify=function(r)lastNotice=r end,callback={await=function(n,_,d)
 calls[#calls+1]={n=n,d=d}
 if n=='ub_police:server:invList' then return {ok=true,rows={current},canCreate=true}end
 if n=='ub_police:server:invCreate' then return {ok=true,id=12,message='Kreiran'}end
 if n=='ub_police:server:invDetail' then return {ok=true,case=current}end
 if n=='ub_police:server:invSection' then return {ok=true,case=current,rows=ref[d.section]}end
 if n=='ub_police:server:invEvidenceCandidates' then return {ok=true,case=current,rows={{id=21,kind='item',item_name='test',quantity=1}}}end
 if n=='ub_police:server:invWrite' then assert(d.id==12 and d.revision==current.revision);current.revision=current.revision+1;return {ok=true,message='Uspjeh'}end
 error(n)
end}}
dofile('resources/ub_police/config.lua');dofile('resources/ub_police/client/investigations.lua')
local function find(name)for _,x in ipairs(ui.options)do if x.title:find(name,1,true) then return x end end end
local function selectItem(name)local x=assert(find(name),name);assert(x.onSelect,name);x.onSelect()end
commands.istrage();assert(find('Otvori novi predmet'))
inputs[1]={'Test naslov','theft','2','Test opis istrage'};selectItem('Otvori novi predmet')
assert(ui.id=='ub_inv_case' and calls[#calls-1].d.priority==2)
inputs[1]={99,'suspect','Test povezivanje'};selectItem('Poveži lice')
assert(calls[#calls-1].d.ref==99 and calls[#calls-1].d.kind=='suspect')
selectItem('Službene bilješke');selectItem('Zapisnik s lokacije');assert(wp[1]==10 and wp[2]==20)
selectItem('Nazad na predmet')
inputs[1]={'scene','RP lokacija'};selectItem('Nova bilješka')
assert(calls[#calls-1].d.kind=='scene' and calls[#calls-1].d.x==nil)
inputs[1]={'warrant',15,'RP povezivanje'};selectItem('Poveži policijski zapis');assert(calls[#calls-1].d.ref==15 and calls[#calls-1].d.kind=='warrant')
selectItem('Povezana lica');inputs[1]={'Ispravka RP zapisa'};selectItem('Test | Osumnjičeni');assert(calls[#calls-1].d.action=='withdraw_subject')
inputs[1]={7};selectItem('Evidentiraj zaplijenjeni predmet');inputs[1]={'RP dokaz'};selectItem('#21');assert(calls[#calls-1].d.action=='evidence_attach' and calls[#calls-1].d.ref==21)
selectItem('Dokazni registar')
inputs[1]={'disposal_recorded','Test razlog'};selectItem('#9');assert(calls[#calls-1].d.action=='evidence_state' and calls[#calls-1].d.kind=='disposal_recorded')
current.canManage=false;commands.predmet(nil,{'12'});assert(not find('Dodijeli istražitelja'))
current.canManage=true;current.status='review';commands.predmet(nil,{'12'});assert(find('Zaključi predmet') and not find('Nova bilješka'))
inputs[1]={'resolved','Test završetak'};alert='cancel';local count=#calls;selectItem('Zaključi predmet');assert(#calls==count)
inputs[1]={'resolved','Test završetak'};alert='confirm';selectItem('Zaključi predmet');assert(calls[#calls-1].d.action=='close')
current.status='closed';commands.predmet(nil,{'12'});assert(find('Ponovo otvori predmet') and not find('Dodijeli istražitelja'))
print('G6.6 NUI mock: create, revision, role correction, scene GPS, record linking, evidence register, management/closure and confirmation')
