local commands,context,dialog,confirmation,quote,confirmed={},nil,nil,'confirm',nil,nil
local org={id=2,label='MC',kind='mc',enabled=1,revision=7,rank_no=10,rank_label='Lider',permissions=31,balance=300,payroll_cap=500}
local v={id=2,label='MC',kind='mc',enabled=true,revision=7,mode='member',salary=100,balance=300,illegalBalance=80,paid=100,cap=500,canDeposit=true,canWithdraw=true,rows={},blocked=false}
UBUI={registerContext=function(x)context=x end,showContext=function()end,inputDialog=function()return dialog end,alertDialog=function()return confirmation end}
lib={notify=function()end,callback={await=function(n,_,d)
 if n=='ub_core:server:orgMy' then return {ok=true,org=org} end
 if n=='ub_core:server:orgFinanceView' then assert(d.id==2 and d.mode=='member');return {ok=true,data=v} end
 if n=='ub_core:server:orgFinanceQuote' then quote=d;return {ok=true,token='one-use',kind=d.kind,bucket=d.bucket,amount=d.amount,expires=25} end
 if n=='ub_core:server:orgFinanceConfirm' then confirmed=d;return {ok=true} end
 error(n)
end}}
function RegisterCommand(n,f)commands[n]=f end
dofile('resources/ub_core/shared/organizations.lua')
dofile('resources/ub_core/shared/organization_assets.lua')
dofile('resources/ub_core/client/organizations.lua')
local function option(n)for _,o in ipairs(context.options) do if o.title==n then return o end end end
local function click(n)local o=assert(option(n),n);assert(o.onSelect);o.onSelect()end
commands.organizacija();click('Finansije organizacije');assert(context.id=='ub_org_finance')
assert(option('Legalna kasa: $300') and option('Ilegalna kasa: $80'))
dialog={40,'illegal'};confirmation='cancel';click('Uplati u kasu');assert(quote.bucket=='illegal' and quote.amount==40 and confirmed==nil)
confirmation='confirm';click('Uplati u kasu');assert(confirmed=='one-use' and quote.revision==7 and quote.id==2)
v.canWithdraw=false;v.balance=nil;v.illegalBalance=nil;click('Osvježi');assert(not option('Legalna kasa: $300') and not option('Isplati iz kase') and option('Uplati u kasu'))
v.blocked=true;click('Osvježi');assert(not option('Uplati u kasu') and option('Tvoje finansije privremeno blokirane'))
click('Evidencija transakcija');assert(context.id=='ub_org_finance_history')
print('G3 shared NUI mock: separated balances, tokenized confirmation, cancel, restricted fields, pending warning and history')
