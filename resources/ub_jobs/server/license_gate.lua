-- D7: fail closed, never trust client license claims.
function CheckJobLicense(src,jobKey)
 local cfg=JobsConfig.List[jobKey]
 if not cfg then return false,'Nepoznat posao' end
 local p=exports.qbx_core:GetPlayer(src)
 if not p then return false,'Karakter nije dostupan' end
 local cid=p.PlayerData.citizenid
 if not cfg.licenses then return true end
 local ok,allowed,why=pcall(function()
  for _,cat in ipairs(cfg.licenses) do
   if not exports.ub_autoskola:HasLicense(cid,cat) then return false,'Potrebna važeća kategorija '..cat end
  end
  if not exports.ub_documents:HasPhysicalDocument(src,'driving') then return false,'Preuzmi važeću fizičku vozačku dozvolu na šalteru.' end
  return true
 end)
 local current=exports.qbx_core:GetPlayer(src)
 if not ok or not current or current.PlayerData.citizenid~=cid then return false,'Provjera dozvole trenutno nije dostupna' end
 return allowed==true,why
end
exports('CheckJobLicense',CheckJobLicense)
