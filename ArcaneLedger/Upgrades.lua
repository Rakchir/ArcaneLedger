local _,A=...
local function tr(en,es) if A.spanish then return es end return en end
function A.toggleText(db)
 if db.tooltip==false then return tr("|cffff7575Tooltip scores: OFF|r","|cffff7575Puntos: NO|r") end
 return tr("|cff71ff86Tooltip scores: ON|r","|cff71ff86Puntos: SÍ|r")
end
function A.setTips(db,on)
 db.tooltip=on
 if A.syncToggle then A.syncToggle(db) end
 local note=on and tr("Tooltip scores enabled.","Puntos en descripciones activados.") or
  tr("Tooltip scores disabled. Type /alc tips on to restore them.","Puntos en descripciones desactivados. Usa /alc tips on para recuperarlos.")
 print("|cffffd100Arcane Ledger|r "..note)
end
local targets={
 INVTYPE_HEAD={1},INVTYPE_NECK={2},INVTYPE_SHOULDER={3},INVTYPE_CHEST={5},INVTYPE_ROBE={5},
 INVTYPE_WAIST={6},INVTYPE_LEGS={7},INVTYPE_FEET={8},INVTYPE_WRIST={9},INVTYPE_HAND={10},
 INVTYPE_FINGER={11,12},INVTYPE_TRINKET={13,14},INVTYPE_CLOAK={15},
 INVTYPE_WEAPON={16},INVTYPE_2HWEAPON={16},INVTYPE_WEAPONMAINHAND={16},
 INVTYPE_WEAPONOFFHAND={17},INVTYPE_SHIELD={17},INVTYPE_HOLDABLE={17},
 INVTYPE_RANGED={18},INVTYPE_RANGEDRIGHT={18},INVTYPE_THROWN={18},INVTYPE_RELIC={18}
}
A.gearSlots=targets
local instant=(C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local function location(link)
 if not link then return end
 if instant then return select(4,instant(link)) end
 local item=A.item(link)
 return item and item.slot
end
local function levelText(item)
 return tr("iLvl ","Niv. ")..(item.level and item.level>0 and tostring(item.level) or "—")
end
local function summary(tip,link)
 local db=A.character()
 if db.tooltip==false then return end
 local loc=location(link)
 if loc and not targets[loc] then return end
 local new=A.item(link)
 if not new or not next(new.stats) then return "missing" end
 loc=new.slot
 local slots=targets[loc]
 if not slots then return end
 local weapon=slots[1]==16 or slots[1]==17
 if not A.activeWeights then
  local weights,_,_,name=A.profile(db)
  A.activeWeights=weights
  A.activeName=name
 end
 local w=A.activeWeights
 local points=A.points(new,w)
 tip:AddLine("Arcane Ledger  -  "..A.activeName,1,.82,0)
 tip:AddDoubleLine(tr("Item score","Puntos del objeto"),string.format("%.2f",points).."  ("..levelText(new)..")",1,1,1,1,.82,0)
 if tip~=GameTooltip and tip~=ItemRefTooltip then return end
 local equipped,changes,levelChanges={},{},{}
 local diff=tr("Score difference","Diferencia de puntos")
 local levelDiff=tr("Item level difference","Diferencia de nivel")
 if weapon and A.upgrade then
  local delta,_,action,before,after=A.upgrade(new,points)
  tip:AddDoubleLine(tr("Both hands","Ambas manos"),before and string.format("%.2f -> %.2f",before,after) or "—",1,1,1,1,.82,0)
  tip:AddDoubleLine(diff,A.upgradeLabel(delta),1,1,1,1,1,1)
  tip:AddLine(A.handLabel(action),1,.82,0)
  return
 end
 for i,slot in ipairs(slots) do
  local oldLink=GetInventoryItemLink("player",slot)
  local old=oldLink and A.item(oldLink)
  local score=oldLink and "—" or tr("Empty","Vacío")
  local change="—"
  if old and next(old.stats) then
   local base=A.points(old,w)
   score=string.format("%.2f",base)
   local delta=points-base
   change=math.abs(delta)<.005 and "0.00" or (delta>0 and "|cff59ff66" or "|cffff6659")..string.format("%+.2f",delta).."|r"
  end
  equipped[i]=old and score.."  ("..levelText(old)..")" or score
  local levels="—"
  if old and old.level and new.level and old.level>0 and new.level>0 then
   local d=new.level-old.level
   levels=d==0 and "0" or (d>0 and "|cff59ff66" or "|cffff6659")..string.format("%+d",d).."|r"
  end
  changes[i]=change
  levelChanges[i]=levels
 end
 local label=tr("Equipped","Equipado")
 if #slots==2 then
  label=label..(weapon and tr(" (main / off)"," (der. / izq.)") or " (1 / 2)")
 end
 tip:AddDoubleLine(label,table.concat(equipped," / "),1,1,1,1,1,1)
 tip:AddDoubleLine(diff,table.concat(changes," / "),1,1,1,1,1,1)
 tip:AddDoubleLine(levelDiff,table.concat(levelChanges," / "),1,1,1,1,1,1)
 local level=A.playerLevel()
 local locked=new.required and level>0 and new.required>level
 if new.blocked then tip:AddLine(tr("Equipment requirement unmet","Requisito de equipo sin cumplir"),1,.45,.38) end
 if locked then tip:AddLine(tr("Requires level ","Requiere nivel ")..new.required.." (+"..(new.required-level)..")",1,.4,.35) end
end
local busy=false
local seen=setmetatable({},{__mode="k"})
local pending={}
local calls,shown,retries,last=0,0,0,"-"
local function supported(t)
 return t and (t==GameTooltip or t==ItemRefTooltip or t==ShoppingTooltip1 or t==ShoppingTooltip2
  or t==ItemRefShoppingTooltip1 or t==ItemRefShoppingTooltip2)
end
local function clear(tip) seen[tip]=nil pending[tip]=nil end
local function annotate(tip,data,source,attempt)
 if busy or not supported(tip) then return end
 if ArcaneLedgerCharacter and ArcaneLedgerCharacter.tooltip==false then return end
 busy=true
 local ok,err=pcall(function()
  local link=data and data.hyperlink
  if not link and tip.GetItem then link=select(2,tip:GetItem()) end
  if not link then return end
  local mark=seen[tip]
  local before=tip:NumLines()
  if mark and mark.link==link and before>=mark.lines then return end
  local active=pending[tip]
  if active and active.link==link then return end
  pending[tip]=nil
  calls=calls+1
  local state=summary(tip,link)
  if tip:NumLines()>before then
   seen[tip]={link=link,lines=tip:NumLines()}
   shown=shown+1
   last=source
   if source~="postcall" then tip:Show() end
  elseif state=="missing" and attempt<2 and C_Timer and C_Timer.After and tip.GetItem and tip.IsShown then
   -- A tooltip can be recycled before item stats arrive. Require the same live link.
   local token={link=link}
   pending[tip]=token
   C_Timer.After(attempt==0 and .2 or .6,function()
    if pending[tip]~=token then return end
    pending[tip]=nil
    if not tip:IsShown() then return end
    local valid,_,current=pcall(tip.GetItem,tip)
    if valid and current==link then
     retries=retries+1
     annotate(tip,nil,"retry",attempt+1)
    end
   end)
  end
 end)
 busy=false
 if not ok then A.tipError=tostring(err) end
end
function A.tipReport()
 return string.format(tr("Tooltip checks %d, scores %d, retries %d, last %s","Consultas %d, puntos mostrados %d, reintentos %d, último %s"),calls,shown,retries,last)
end
local function post(tip,data) annotate(tip,data,"postcall",0) end
local function legacy(tip) annotate(tip,nil,"legacy",0) end
local function enable()
 local modern=TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
 if modern and pcall(TooltipDataProcessor.AddTooltipPostCall,modern,post) then A.hookMode="postcall" end
 for _,name in ipairs({"GameTooltip","ItemRefTooltip","ShoppingTooltip1","ShoppingTooltip2","ItemRefShoppingTooltip1","ItemRefShoppingTooltip2"}) do
  local tip=_G[name]
  if tip and tip.HookScript then
   pcall(tip.HookScript,tip,"OnTooltipCleared",clear)
   pcall(tip.HookScript,tip,"OnHide",clear)
   -- Some clients register postcalls but dispatch only the older event for certain frames.
   local ok,registered=pcall(function()
    if tip.HasScript and not tip:HasScript("OnTooltipSetItem") then return false end
    tip:HookScript("OnTooltipSetItem",legacy)
    return true
   end)
   if ok and registered then
    A.hookMode=A.hookMode or "legacy"
   end
  end
 end
 if not A.hookMode then A.tipError=tr("No compatible tooltip hook.","No se puede activar la comparación automática.") end
end
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:RegisterEvent("SKILL_LINES_CHANGED")
events:SetScript("OnEvent",function(_,event,level)
 if event=="PLAYER_LOGIN" then enable() return end
 if event=="PLAYER_LEVEL_UP" then A.newLevel=tonumber(level) A.activeWeights=nil end
 A.flush()
 if A.refreshAuctionScores then A.refreshAuctionScores() end
 if A.redraw then A.redraw() end
end)
