-- All logged-in characters, not the client's streaming scope. Shared cache
-- means opening TAB on 100 clients doesn't launch 100 full-database scans.
local cached,cacheAt,refreshing={rows={},count=0},nil,false
local rate={}
local function logged(src)
 local p=exports.qbx_core:GetPlayer(src);local d=p and p.PlayerData
 return d and type(d.citizenid)=='string' and d.citizenid~='' and d or nil
end
local function clean(s)
 return type(s)=='string' and s:gsub('[%c<>^]',''):sub(1,60) or ''
end
local function fetch()
 local online,cids,seen,levels={},{},{},{}
 for _,raw in ipairs(GetPlayers())do
  local src=tonumber(raw);local d=src and logged(src)
  if d then
   online[#online+1]={id=src,cid=d.citizenid}
   if not seen[d.citizenid]then seen[d.citizenid]=true;cids[#cids+1]=d.citizenid end
  end
 end
 local good=true
 for i=1,#cids,32 do
  local args,marks={},{}
  for j=i,math.min(i+31,#cids)do args[#args+1]=cids[j];marks[#marks+1]='?'end
  local ok,r=pcall(MySQL.query.await,'SELECT citizenid,level FROM ub_players_meta WHERE citizenid IN ('..table.concat(marks,',')..')',args)
  if ok and type(r)=='table'then for _,row in ipairs(r)do levels[row.citizenid]=tonumber(row.level)end
  else good=false end
 end
 local rows={}
 for _,r in ipairs(online)do
  local d=logged(r.id)
  if d and d.citizenid==r.cid then
   local c=d.charinfo or {}
   local name=clean(c.firstname)..' '..clean(c.lastname)
   name=name:match('^%s*(.-)%s*$')
   if name==''then name='Igrač '..r.id end
   local level=levels[r.cid];if level==nil and good then level=tonumber(UBCoreConfig.StartLevel) or 0 end
   local ping=tonumber(GetPlayerPing(r.id))
   rows[#rows+1]={id=r.id,name=name,level=level,ping=ping and ping>=0 and math.floor(ping) or nil}
  end
 end
 table.sort(rows,function(a,b)return a.id<b.id end)
 return {rows=rows,count=#rows}
end
lib.callback.register('ub_core:server:scoreboard',function(src)
 local p=logged(src);if not p then return {rows={},count=0}end
 local cid=p.citizenid;local now=GetGameTimer()
 if rate[src] and now>=rate[src] and now-rate[src]<750 then return cached end
 rate[src]=now
 if not refreshing and (not cacheAt or now<cacheAt or now-cacheAt>=5000)then
  refreshing=true
  local ok,r=pcall(fetch);refreshing=false
  if ok then cached=r;cacheAt=GetGameTimer()end
 end
 local q=logged(src);if not q or q.citizenid~=cid then return {rows={},count=0}end
 return cached
end)
AddEventHandler('playerDropped',function()rate[source]=nil;cacheAt=nil end)
