-- Exercises the real document inspection export with mocked physical slots and SQL.
local callbacks,ex={},{}
local caller='ub_police';local who='CITIZEN';local changed=false
local p={PlayerData={citizenid=who,charinfo={firstname='Test',lastname='Karakter',birthdate='1999-02-04'},money={bank=99999}}}
local slots={}
local records={
 [1]={id=1,kind='id',status='active'},[2]={id=2,kind='passport',status='revoked'},
 [3]={id=3,kind='driving',status='active'},[4]={id=4,kind='vehicle',status='active',vin='vin',vehicle_plate='UB123',vehicle_revision=2},
 [5]={id=5,kind='bank',status='active'},[6]={id=6,kind='health',status='active'},[7]={id=7,kind='weapon',status='active'},[8]={id=8,kind='work',status='active'}
}
local function item(id,slot,owner)return {name='ub_document',count=1,slot=slot,metadata={documentId=id,owner=owner or who}}end
function vec3(...)return {}end
function GetInvokingResource()return caller end
lib={callback={register=function(n,f)callbacks[n]=f end}}
exports=setmetatable({
 qbx_core={GetPlayer=function(_,src)return src==2 and p end},
 ox_inventory={GetInventoryItems=function(_,src)assert(src==2);return slots end,registerHook=function()return 1 end},
 ub_autoskola={GetPoliceLicenseStatus=function(_,cid)assert(cid==who);return {{category='B',state='valid',points=2},{category='C',state='suspended',remaining=4,points=12}}end}
},{__call=function(_,n,f)ex[n]=f end})
MySQL={query={await=function(q,a)
 assert(q:find('FROM ub_documents',1,true) and a[1]==who)
 local r={};for i=2,#a do if records[a[i]] then r[#r+1]=records[a[i]] end end
 if changed then slots[1]=nil end
 return r
end},single={await=function(q,a)assert(q:find('player_vehicles',1,true) and a[1]=='vin' and a[2]==who and a[3]=='UB123' and a[4]==2);return {plate='UB123',vehicle='blista',ub_registered_until=os.time()-100}end},scalar={await=function(q,a)assert(q:find('ub_job_work',1,true));return 'farmer'end}}
dofile('resources/ub_documents/config.lua');dofile('resources/ub_documents/server/main.lua')
local get=ex.GetPoliceDocumentSnapshot
local r=get(2,who,'identify');assert(r and not r.identityVerified and not r.name and #r.documents==0 and #r.missing==2)
slots={item(1,1),item(2,2),item(3,3),item(4,4),item(5,5),item(6,6),item(7,7),item(8,8),item(9,9,'OTHER'),item(999,10),item(1,11)}
r=get(2,who,'identify');assert(r.identityVerified and r.name=='Test Karakter' and #r.documents==2 and r.documents[2].state=='invalid')
r=get(2,who,'documents');assert(r.identityVerified and #r.documents==6 and r.unverified==3)
local map={};for _,d in ipairs(r.documents)do map[d.kind]=d end
assert(not map.bank and not map.health and not r.bank and map.vehicle.state=='invalid' and map.weapon.state=='unverified' and map.work.state=='valid')
assert(map.driving.state=='valid' and map.driving.categories[2].state=='suspended' and map.driving.categories[2].remaining==4)
caller='other_resource';assert(not get(2,who,'documents'));caller='ub_police'
assert(not get(2,'OTHER','identify'))
changed=true;assert(not get(2,who,'documents'));changed=false
slots={item(2,2)};r=get(2,who,'identify');assert(not r.identityVerified and not r.name and r.documents[1].state=='invalid')
slots=nil;assert(not get(2,who,'identify'))
print('G6.1 document mock: physical presence, own serial/SQL, revoked/expired, active/suspended categories, missing identity, no bank/health, caller and changing inventory')
