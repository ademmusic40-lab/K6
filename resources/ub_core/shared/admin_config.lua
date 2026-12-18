-- J: independent account-level staff ranks; only the principal with ub.org.head or ub.admin.head is Head.
-- Do not give "command allow" to staff. Specific legacy module ACEs remain independent.
UBAdmin={
 ranks={[0]='Igrač',[1]='Helper',[2]='Moderator',[3]='Admin',[4]='Senior Admin',[5]='Glavni admin'},
 actions={warn=2,kick=2,gotoPlayer=2,freeze=2,unfreeze=2,spectate=2,bring=3,ban=3,unban=3,voidWarn=4,waypoint=3,bankAdjust=5},
 maxBanDays={[3]=7,[4]=30,[5]=3650},warnDays=30,warnKickCount=3,
 maxBankCorrection=5000,freezeSeconds=60,spectateSeconds=120,
 reportCooldown=60,requestCooldownMs=500,dutyLeaseSeconds=30,
 categories={question='Pitanje',rule='Kršenje RP pravila',bug='Tehnički problem',other='Ostalo'}
}
