local sent={}
function SendNUIMessage(m)sent[#sent+1]=m end
local ready=false
function GetResourceState()return ready and 'started' or 'stopped'end
exports={ub_core={CanSuggestCommand=function(_,n)return n=='/rever'end}}
dofile('resources/ub_core/install/ub_suggestion_gate.lua')
local function add(n)SendNUIMessage({type='ON_SUGGESTION_ADD',suggestion={name=n}})end
add('/aveh');add('/rever');assert(#sent==0);ready=true;add('/aveh');add('/rever');assert(#sent==1 and sent[1].suggestion.name=='/rever')
SendNUIMessage({type='ON_SUGGESTION_REMOVE',name='/aveh'});assert(#sent==2)
SendNUIMessage({type='ON_MESSAGE',message={args={'hello'}}});assert(#sent==3)
print('K5.3 stock chat gate: fail closed and no unauthorized adds, messages and removals unaffected')
