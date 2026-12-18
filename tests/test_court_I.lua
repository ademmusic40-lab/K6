-- Actual court callback routing/authorization/requests, mocked SQL state and wallet.
local cb,threads,cmds,events={},{},{},{}
local now=10000;os.time=function()return 100000+now//1000 end
local chars={[1]='subject',[2]='judge',[3]='lawyer',[4]='cop',[5]='stranger',[6]='head'}
local roles={judge='judge',lawyer='lawyer'};local duty={[2]=true,[3]=true,[4]=true}
local r={id=11,kind='criminal',offense_label='theft',reason='police evidence',fine_amount=250,fine_state='unpaid',points_state='none',jail_total=180,jail_remaining=150,jail_active=1,court_state='police',created_at=100000,subject_cid='subject',officer_cid='cop',org_id=1}
local notes,paid,refund,decisions=0,0,0,0
function GetGameTimer()return now end
function GetConvarInt()return 1 end
function GetPlayerPed(s)return s end
function GetEntityHealth()return 100 end
function GetPlayerRoutingBucket(s)return s==1 and r.jail_active==1 and 990001 or 0 end
function IsPlayerAceAllowed(s)return s==6 end
function UBPoliceIsJailed(s)return s==1 and r.jail_active==1 end
function UBPoliceCustodyRestrained()return false end
function GetPlayers()return {'1','2','3','4','5','6'}end
function TriggerClientEvent()end
function CreateThread(f)threads[#threads+1]=coroutine.create(f)end
function Wait()coroutine.yield()end
function AddEventHandler(n,f)events[n]=f end
function RegisterCommand(n,f)cmds[n]=f end
lib={callback={register=function(n,f)cb[n]=f end}}
exports={qbx_core={GetPlayer=function(_,s)return chars[s] and {PlayerData={citizenid=chars[s]}}end},
 ub_core={IsOrganizationOnDuty=function(_,s,org,feature)if duty[s] and (s==2 or s==3)then return true,{kind='justice',id=2} elseif s==4 and duty[s]then return true,{kind='police',id=1}end;return false end,
 CourtBondWallet=function(_,s,a,n,action)assert(s==1 and a=='subject' and n==11)
  if action=='deposit' and r.bond_state=='offered' then paid=paid+r.bond_amount;r.bond_state='debited';r.revision=r.revision+1;return {ok=true}end
  if action=='refund' and r.bond_state=='refundable' then refund=refund+r.bond_amount;r.bond_state='refunded';return {ok=true}end
  return false
 end}}
local function has(q,t)return q:find(t,1,true)~=nil end
MySQL={
 scalar={await=function()return 6 end},
 single={await=function(q,p)
  if has(q,'FROM ub_court_staff')then local x=roles[p[1]];return x and {role=x,org_id=2} end
  if has(q,'FROM ub_police_cases p LEFT JOIN')then return p[1]==11 and r or nil end
  return nil
 end},
 query={await=function(q,p)
  if has(q,'CALL ub_court_open')then assert(p[1]==11 and p[2]=='subject');r.court_state='pending';r.status='open';r.revision=1;r.appeal_reason=p[3];r.bond_state='none';r.bond_amount=0;return {} end
  if has(q,'CALL ub_court_bond_settle')then assert(r.bond_state=='debited' and p[2]=='subject');r.bond_state='held';r.bond_suspended=r.jail_remaining;r.jail_remaining=0;r.jail_active=nil;r.revision=r.revision+1;return {}end
  if has(q,'CALL ub_court_decide')then assert(p[2]=='judge' and p[3]==r.revision and p[4]=='reduced' and p[5]==50 and r.attended_at);r.status='final';r.decision=p[4];r.court_state='reduced';r.bond_state='refundable';r.revision=r.revision+1;decisions=decisions+1;return {}end
  return {}
 end},
 insert={await=function(q,p)assert(has(q,'ub_court_notes'));notes=notes+1;return notes end},
 update={await=function(q,p)
  if has(q,"WHERE bond_state IN('debiting','refunding')")then return 0 end
  if has(q,'SET judge_cid=?')then assert(p[1]=='judge' and p[3]==r.revision);r.judge_cid=p[1]
  elseif has(q,'SET lawyer_requested=?')then assert(p[1]=='lawyer' and p[3]==r.revision);r.lawyer_requested=p[1]
  elseif has(q,'SET lawyer_cid=?')then assert(p[1]=='lawyer' and p[3]==r.revision);r.lawyer_cid=p[1];r.lawyer_requested=nil
  elseif has(q,"SET status='hearing'")then assert(p[3]==r.revision);r.status='hearing';r.hearing_at=p[1]
  elseif has(q,'SET attended_at=?')then assert(p[3]==r.revision);r.attended_at=p[1]
  elseif has(q,"SET bond_state='offered'")then assert(p[1]==250 and p[3]==r.revision);r.bond_amount=p[1];r.bond_state='offered'
  else error(q)end
  r.revision=r.revision+1;return 1
 end}
}
dofile('resources/ub_police/config.lua');dofile('resources/ub_police/server/court.lua')
assert(coroutine.resume(threads[1]))
local function call(n,s,d)now=now+750;return cb['ub_police:server:'..n](s,d)end
local function act(s,k,d)d=d or {};d.id=11;d.revision=d.revision or r.revision;d.action=k;return call('courtAction',s,d)end
assert(not call('courtOpen',5,{id=11,reason='invented case'}).ok)
assert(call('courtOpen',1,{id=11,reason='I request a hearing'}).ok)
assert(not call('courtDetail',5,11).ok)
assert(not act(3,'claim').ok)
duty[2]=false;assert(not act(2,'claim').ok);duty[2]=true
assert(act(2,'claim').ok)
assert(not act(2,'hearing',{revision=1}).ok)
assert(act(1,'requestLawyer',{target=3}).ok)
assert(not act(5,'acceptLawyer').ok)
assert(act(3,'acceptLawyer').ok)
assert(act(3,'note',{note='Defence statement'}).ok and notes==1)
assert(not act(3,'offerBond').ok)
assert(act(2,'offerBond').ok and r.bond_amount==250)
assert(not call('courtBond',5,{id=11,action='deposit'}).ok)
assert(call('courtBond',1,{id=11,action='deposit'}).ok and paid==250 and r.bond_state=='held')
assert(not call('courtBond',1,{id=11,action='deposit'}).ok and paid==250)
assert(act(2,'hearing').ok)
assert(not act(3,'attend').ok)
assert(act(1,'attend').ok)
assert(not act(5,'decide',{decision='reduced',percent=50,note='not authorized'}).ok)
assert(act(2,'decide',{decision='reduced',percent=50,note='Reduced after hearing'}).ok and decisions==1)
assert(call('courtBond',1,{id=11,action='refund'}).ok and refund==250)
assert(not call('courtBond',1,{id=11,action='refund'}).ok and refund==250)
assert(not call('courtAdminList',1).ok)
print('I court callbacks: subject/outsider, appointed on-duty judge, stale revision, consenting attorney, hearing, server tariff deposit, ruling and refund replay passed')
