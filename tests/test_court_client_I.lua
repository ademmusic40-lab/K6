-- Real shared menu client: selected ID, appeal, confirmation, consent/bond, no client tariff.
local commands,contexts,requests={},{},{}
local showing,confirm;local inputs={}
local c={id=42,label='Krađa',court='police',kind='criminal',fine=250,fineState='unpaid',jail=100,jailTotal=180,role='subject',createdAt=1,bondAmount=0}
function RegisterCommand(k,f)commands[k]=f end
function SetNewWaypoint()end
UBUI={registerContext=function(d)contexts[d.id]=d end,showContext=function(k)showing=k end,inputDialog=function()return table.remove(inputs,1)end,alertDialog=function()return confirm end}
lib={notify=function()end,callback={await=function(n,_,d)
 requests[#requests+1]={n=n,d=d}
 if n:find('courtDetail')then return {ok=true,case=c}end
 if n:find('courtOpen')then c.court='pending';c.status='open';c.revision=1;c.bond='offered';c.bondAmount=250;return {ok=true}end
 if n:find('courtBond')then c.bond='held';return {ok=true}end
 if n:find('courtList')then return {ok=true,mine={c},tasks={},probation={}}end
 return {ok=false}
end}}
dofile('resources/ub_police/config.lua');dofile('resources/ub_police/client/court.lua')
local function option(t)for _,o in ipairs(contexts[showing].options)do if o.title:find(t,1,true)then return o end end;error(t)end
commands.sud();assert(showing=='ub_court_home')
option('Moji predmeti').onSelect();option('#42').onSelect();assert(showing=='ub_court_case')
inputs={{'RP reason'}};confirm='cancel';local count=#requests;option('Podnesi žalbu').onSelect();assert(#requests==count)
inputs={{'RP reason'}};confirm='confirm';option('Podnesi žalbu').onSelect();assert(requests[#requests-1].d.id==42 and requests[#requests-1].d.reason=='RP reason' and c.status=='open')
option('Položi / dovrši').onSelect();local d=requests[#requests-1].d;assert(d.id==42 and d.action=='deposit' and not d.amount and c.bond=='held')
print('I shared NUI: own case, cancel/confirm appeal, server-selected case ID and bail action with no client price passed')
