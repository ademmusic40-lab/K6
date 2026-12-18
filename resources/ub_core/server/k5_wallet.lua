-- K5: no auto-replay or compensating credit on ambiguous Qbox operations.
-- These queries run under the existing per-character finance lock when changing wallets.
function UBK5WalletPending(cid)
 if type(cid)~='string' or #cid<1 or #cid>50 then return true end
 local n=MySQL.scalar.await([[SELECT COUNT(*) FROM ub_wallet_moves
  WHERE (sender=? OR recipient=?) AND status NOT IN ('completed','rejected')]],{cid,cid})
 if tonumber(n)==nil or tonumber(n)>0 then return true end
 local b=MySQL.scalar.await([[SELECT COUNT(*) FROM ub_bank_transfers
  WHERE (sender=? AND status='debiting') OR (recipient=? AND status='crediting')]],{cid,cid})
 if tonumber(b)==nil or tonumber(b)>0 then return true end
 if GetConvarInt('ub_estate_storage_enabled',0)==1 then
  local n=MySQL.scalar.await('SELECT COUNT(*) FROM ub_estate_safe_ops WHERE citizenid=? AND active_slot=1',{cid})
  return tonumber(n)==nil or tonumber(n)>0
 end
 return false
end
function UBK5WalletPrepare(a,b,from,to,n,fee,ba,bb)
 local caller=GetInvokingResource() or GetCurrentResourceName()
 if type(caller)~='string' or #caller>64 then return end
 local t=os.time()
 local id=MySQL.insert.await([[INSERT INTO ub_wallet_moves
 (sender,recipient,from_account,to_account,amount,fee,sender_before,recipient_before,caller,created_at,updated_at)
 VALUES (?,?,?,?,?,?,?,?,?,?,?)]],{a,b,from,to,n,fee,ba,bb,caller,t,t})
 return type(id)=='number' and id>0 and id%1==0 and id or nil
end
function UBK5WalletStage(id,old,new)
 if new=='review' then
  return MySQL.update.await([[UPDATE ub_wallet_moves SET status='review',review_stage=?,updated_at=GREATEST(updated_at,?) WHERE id=? AND status=?]],{old,os.time(),id,old})==1
 end
 return MySQL.update.await([[UPDATE ub_wallet_moves SET status=?,updated_at=GREATEST(updated_at,?) WHERE id=? AND status=?]],{new,os.time(),id,old})==1
end
-- Only server console sees journal detail, never sends money or resolves anything.
RegisterCommand('ubwalletreview',function(src)
 if src~=0 then return end
 local ok,rows=pcall(MySQL.query.await,[[SELECT id,sender,recipient,from_account,to_account,amount,fee,sender_before,recipient_before,status,review_stage,caller,created_at,updated_at FROM ub_wallet_moves
 WHERE status NOT IN ('completed','rejected') ORDER BY id LIMIT 50]])
 if not ok or type(rows)~='table' then print('[UB K5] Wallet journal unavailable.');return end
 print(('[UB K5] Prvih %d otvorenih wallet zapisa (max 50). Ne ponavljaj niti refundiraj bez provjere stvarnih stanja.'):format(#rows))
 for _,r in ipairs(rows)do
  print(('[UB K5] #%s %s:%s -> %s:%s | %s + naknada %s | prije %s / %s | %s (%s) | %s'):format(
   r.id,r.sender,r.from_account,r.recipient,r.to_account,r.amount,r.fee,r.sender_before,r.recipient_before,r.status,r.review_stage or '-',r.caller))
 end
end,false)
