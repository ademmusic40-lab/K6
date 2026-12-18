-- Client-only mocked bridge and router: callbacks never cross resource as serialized closures.
local handlers,threads={},{}
local focus,active,last,invoking=false,nil,nil,'ub_jobs'
local clicks=0
function GetCurrentResourceName()return 'ub_jobs'end
function GetInvokingResource()return invoking end
function AddEventHandler(n,f)handlers[n]=handlers[n] or {};handlers[n][#handlers[n]+1]=f end
function TriggerEvent(n,...)for _,f in ipairs(handlers[n] or {})do f(...)end end
function TriggerServerEvent()error('Unexpected server event')end
function SetNuiFocus(v)focus=v end
function IsNuiFocused()return focus end
function SendNUIMessage(d)last=d end
function RegisterNUICallback(n,f)handlers[n]={f} end
function CreateThread(f)threads[#threads+1]=coroutine.create(f);local ok,err=coroutine.resume(threads[#threads]);assert(ok,err)end
promise={new=function()local p={};function p:resolve(v)self.value=v;if self.waiter then local ok,err=coroutine.resume(self.waiter,v);assert(ok,err) end end;return p end}
Citizen={Await=function(p)if p.value then return p.value end;p.waiter=coroutine.running();return coroutine.yield()end}
lib={notify=function()end}
local exp={}
exports=setmetatable({ub_core=setmetatable({},{__index=function(_,k)return function(_,...)return exp[k](...)end end})},{__call=function(_,n,f)exp[n]=f end})
dofile('resources/ub_core/ui_bridge.lua');dofile('resources/ub_core/client/ui_router.lua')
local function answer(action,fields)
 local id=last.id;local data=fields or {};data.id=id;data.action=action
 handlers.ubDialogResult[1](data,function()end)
end
UBUI.registerContext({id='test',title='Test',options={{title='Info'},{title='Radnja',onSelect=function()clicks=clicks+1 end}}})
UBUI.showContext('test');assert(focus and last.data.rows[1].disabled and not last.data.rows[2].disabled)
handlers.ubDialogResult[1]({id='wrong',action='select',index=2},function()end);assert(focus and clicks==0)
answer('select',{index=1});assert(not focus and clicks==0)
UBUI.showContext('test');answer('select',{index=2});assert(not focus and clicks==1)
local picked
CreateThread(function()picked=UBUI.inputDialog('Test',{{type='select',options={{value=1,label='One'},{value='two',label='Two'}},required=true},{type='number',min=1,max=5,required=true}})end)
assert(focus and last.data.kind=='input')
answer('submit',{values={'2','4'}});assert(not focus and picked[1]=='two' and picked[2]==4)
CreateThread(function()picked=UBUI.inputDialog('Test',{{type='number',min=1,max=5,required=true}})end)
answer('submit',{values={'20'}});assert(picked==nil)
local result
CreateThread(function()result=UBUI.alertDialog({header='Potvrda',content='OK',cancel=true})end);answer('cancel');assert(result=='cancel')
focus=true;UBUI.showContext('test');assert(focus);focus=false
invoking='ub_vehicles';assert(not exp.OpenUBDialog('ub_jobs','fake',{kind='alert'}))
print('F8 shared dialog mock: focus, stale/disabled selection, callback, numeric bounds, select value, cancel, owner guard')
