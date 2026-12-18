-- Copy into the stock FiveM chat resource and load BEFORE its client scripts.
-- This gates the actual NUI delivery, including suggestions stock chat auto-discovers.
local send=SendNUIMessage
local function allowed(name)
 if GetResourceState('ub_core')~='started' then return false end
 local ok,value=pcall(function()return exports.ub_core:CanSuggestCommand(name)end)
 return ok and value==true
end
SendNUIMessage=function(message)
 if type(message)=='table' then
  if message.type=='ON_SUGGESTION_ADD' then
   if type(message.suggestion)~='table' or not allowed(message.suggestion.name) then return end
  elseif message.type=='ON_SUGGESTIONS_ADD' then
   local filtered={}
   for _,s in ipairs(message.suggestions or {})do if type(s)=='table' and allowed(s.name)then filtered[#filtered+1]=s end end
   message.suggestions=filtered
  end
 end
 return send(message)
end
