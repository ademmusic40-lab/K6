-- G3 organization policy; vehicles and equipment actions are future modules.
UBOrgConfig={
 adminAce='ub.org.admin',headAce='ub.org.head',maxOrganizations=100,defaultMemberLimit=30,maxMemberLimit=100,offerSeconds=60,offerCooldown=3,maxPendingOffers=3,
 types={police='MUP',justice='Pravosuđe',government='Vlada',legal='Legalna organizacija',gang='Ulična banda',mafia='Mafija',mc='Motociklistički klub'},
 legal={police=true,justice=true,government=true,legal=true},
 public={police=true,justice=true,government=true},
 finance={maxMemberTransfer=10000,maxStateTransfer=50000,maxHourlyWithdrawal=20000,maxBucket=1000000,quoteSeconds=25},
 permissions={invite=1,members=2,vehicles=4,equipment=8,finance=16},
 legacyLegalJobs={police=true,mup=true,saobracajna=true,krim=true,specijalna=true,government=true,vlada=true,justice=true,judge=true,doj=true}
}
function UBOrgConfig.int(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
function UBOrgConfig.text(v,min,max)
 return type(v)=='string' and #v>=min and #v<=max and not v:find('%c') and v:match('%S')~=nil
end
function UBOrgConfig.key(v,max)
 return type(v)=='string' and #v>=1 and #v<=max and v:match('^[a-zA-Z0-9_%-]+$')~=nil
end

-- Only grant roles with a subset of the actor's permissions, and strictly below their rank.
function UBOrgConfig.canManage(actor,target)
 if not actor or not target then return false end
 local a,t=tonumber(actor.rank_no),tonumber(target.rank_no)
 local af,tf=tonumber(actor.permissions),tonumber(target.permissions)
 if not UBOrgConfig.int(a,1,10) or not UBOrgConfig.int(t,1,10) or not UBOrgConfig.int(af,0,31) or not UBOrgConfig.int(tf,0,31) then return false end
 return a>t and (af & UBOrgConfig.permissions.members)~=0 and (af & tf)==tf
end
