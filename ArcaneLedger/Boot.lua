local _, A = ...
A.version="0.21.1-beta"
local L=A.L
local prefix="|cffffd100Arcane Ledger 0.21.1|r"
local lastError
function A.detailsText(db)
 if A.spanish then return db.statDetails and "Desglose activado" or "Desglose desactivado" end
 return db.statDetails and "Stat details on" or "Stat details off"
end
function A.setDetails(db,value)
 db.statDetails=value==true
 db.detailsOffered=true
 if A.syncDetails then A.syncDetails() end
 print(prefix.." "..A.detailsText(db))
end
local function command(msg)
 msg=(msg or ""):match("^%s*(.-)%s*$")
 if A.detectCommand and A.detectCommand(msg) then return end
 if msg=="details" or msg=="details on" or msg=="details off" then
  local db=A.character()
  if msg=="details" then print(prefix.." "..A.detailsText(db).."  /alc details on   /alc details off")
  else A.setDetails(db,msg=="details on") end
  return
 end
 if msg=="tips" or msg=="tiptest" or msg=="tips on" or msg=="tips off" then
  local db=A.character()
  if msg=="tips on" or msg=="tips off" then A.setTips(db,msg=="tips on") return end
  print(prefix.." "..A.toggleText(db).." /alc tips on  /alc tips off")
  if msg=="tiptest" then
   print(prefix.." "..(A.hookMode or "-").." / "..A.tipReport())
   if A.tipError then print(prefix.." "..A.tipError) end
   print(A.spanish and "Pasa el cursor sobre equipo con atributos y repite /alc tiptest." or "Hover gear with stats, then repeat /alc tiptest.")
  end
  return
 end
 if msg=="filter" or msg=="filter on" or msg=="filter off" then
  local db=A.character()
  db.showLocked=msg=="filter off" or (msg=="filter" and not db.showLocked)
  A.flush()
  if A.refreshAuctionScores then A.refreshAuctionScores() end
  print(prefix..(A.spanish and " Filtro: " or " Filter: ")..(db.showLocked and "OFF" or "ON"))
  return
 end
 if msg=="ah" then print(prefix.." "..(A.daylightStatus or "-").." / "..(A.auctionStatus or "Browse")) return end
 if msg=="bands on" or msg=="bands off" or msg=="raid on" or msg=="raid off" then
  local db=A.character()
  db[msg:match("^bands") and "bands" or "raid"]=msg:match(" on$")~=nil
  A.activeWeights=nil
  if A.refreshAuctionScores then A.refreshAuctionScores() end
  if A.redraw then A.redraw() end
  print(prefix.." "..msg.." / "..select(4,A.profile(db)))
  return
 end
 if msg=="status" then
  if A.profile and A.character then
   local db=A.character()
   print(prefix.." "..select(4,A.profile(db)))
  end
  if A.character and A.toggleText then
   print(prefix.." "..A.toggleText(A.character()).." / "..(A.hookMode or "-").." / "..A.metrics.reads..(A.spanish and " lecturas, " or " reads, ")..A.metrics.hits..(A.spanish and " aciertos de caché" or " cache hits"))
  end
  if A.tipReport then print(prefix.." "..A.tipReport()) end
  print(prefix.." "..A.detailsText(A.character()))
  if A.discoveryReport then print(prefix.." "..A.discoveryReport()) end
  if A.plannerStats then
   local n,h,b=A.plannerStats()
   print(prefix..string.format(A.spanish and " Plan de compra: %d precios, %d aciertos, %d cálculos" or " Planner: %d quotes, %d cache hits, %d builds",n,h,b))
  end
  if A.tipError then print(prefix.." "..A.tipError) end
  local version=GetBuildInfo and select(4,GetBuildInfo()) or "?"
  print(prefix..L(" loaded. Interface ")..tostring(version)..L(". Panel code: ")..(A.open and L("ready") or L("missing"))..".")
  if lastError then print(prefix.." "..lastError) end
  return
 end
 if not A.open then
  print(prefix..L(" Panel.lua did not load. Check the installation and enable Lua errors."))
  return
 end
 local ok,err=pcall(A.open,msg)
 if not ok then
  lastError=tostring(err)
  print(prefix.." "..lastError)
 else
  lastError=nil
 end
end
SLASH_ARCANELEDGER1="/alc"
SLASH_ARCANELEDGER2="/arcaneledger"
SLASH_ARCANELEDGER3="/algear"
SlashCmdList.ARCANELEDGER=command
local listener=CreateFrame("Frame")
listener:RegisterEvent("PLAYER_LOGIN")
listener:SetScript("OnEvent",function()
 print(prefix..L(" loaded. Type /algear to open."))
end)
