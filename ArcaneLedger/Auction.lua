local _,A=...
local function T(en,es) if A.spanish then return es end return en end
local title=T("Score","Puntos")
-- Use the same profile, item parser and score rounding as the tooltip.
local locked=T("|cffff8275Locked|r","|cffff8275Bloq.|r")
local levelLabel=T("|cffffcc66Lvl ","|cffffcc66Niv. ")
function A.scoreLabel(value,warning)
 return warning or (value and string.format("%.2f",value) or "—")
end
-- One equipment snapshot per profile and equipment revision. Never cache missing data.
local base,revision,weights={},nil,nil
local function equipped(slot)
 local saved=base[slot]
 if saved then return saved end
 local link=GetInventoryItemLink("player",slot)
 if not link then
  if GetInventoryItemID and GetInventoryItemID("player",slot) then return end
  saved={score=0}
 else
  local item=A.item(link)
  if not item then return end
  saved={item=item,slot=item.slot,score=next(item.stats) and A.points(item,weights)}
  if not saved.score then return end
 end
 base[slot]=saved
 return saved
end
-- Compare a single acquisition with both hands. Never assume another purchase.
local function pair(item,score,main,off)
 local loc=item.slot
 if item.blocked or (item.required and item.required>A.playerLevel()) then return end
 local two=main.slot=="INVTYPE_2HWEAPON"
 if two and off.slot then return end
 local dual=CanDualWield and CanDualWield()
 if dual==nil then dual=off.slot=="INVTYPE_WEAPON" or off.slot=="INVTYPE_WEAPONOFFHAND" end
 local total=main.score+off.score
 local best,action
 local function choose(value,how)
  if not best or value>best then best,action=value,how end
 end
 if loc=="INVTYPE_2HWEAPON" then
  choose(score,off.slot and "both" or "main")
 else
  local flexible=loc=="INVTYPE_WEAPON"
  local canMain=flexible or loc=="INVTYPE_WEAPONMAINHAND"
  local canOff=loc=="INVTYPE_HOLDABLE" or loc=="INVTYPE_SHIELD" or
   (dual and (flexible or loc=="INVTYPE_WEAPONOFFHAND"))
  local function compatible(other)
   return not other or not (item.unique or other.unique) or
    (item.id and other.id and item.id~=other.id and not item.group and not other.group)
  end
  if canMain then
   if compatible(off.item) then choose(score+off.score,"main") end
   if dual and main.slot=="INVTYPE_WEAPON" and compatible(main.item) then
    choose(score+main.score,"move")
   end
  end
  if canOff and not canMain and (two or not main.slot) then return nil,false,"needMain" end
  if canOff and not two and main.slot and compatible(main.item) then
   choose(score+main.score,"off")
  end
 end
 if best then return math.floor((best-total)*100+.5)/100,false,action,total,best end
end
-- Two explicitly chosen items, separate from the one-purchase AH calculation.
function A.previewPair(a,b)
 if not a or not b or not next(a.stats) or not next(b.stats) then return end
 local function main(x) return x.slot=="INVTYPE_WEAPONMAINHAND" or x.slot=="INVTYPE_WEAPON" end
 if not main(a) or b.slot=="INVTYPE_WEAPONMAINHAND" then a,b=b,a end
 if not main(a) or a.blocked or b.blocked then return end
 local level=A.playerLevel()
 if (a.required or 0)>level or (b.required or 0)>level then return end
 if b.slot~="INVTYPE_SHIELD" and b.slot~="INVTYPE_HOLDABLE" then
  if b.slot~="INVTYPE_WEAPONOFFHAND" and b.slot~="INVTYPE_WEAPON" then return end
  if not (CanDualWield and CanDualWield()) then return end
 end
 if (a.unique or b.unique) and (not a.id or not b.id or a.id==b.id or a.group or b.group) then return end
 if weights~=A.activeWeights or revision~=A.itemRevision then
  base,weights,revision={},A.activeWeights,A.itemRevision
 end
 local m,o=equipped(16),equipped(17)
 if not m or not o or (m.slot=="INVTYPE_2HWEAPON" and o.slot) then return nil,true end
 local total=A.points(a,weights)+A.points(b,weights)
 local before=m.score+o.score
 return total,false,before,math.floor((total-before)*100+.5)/100
end
function A.handLabel(action)
 if action=="needMain" then return T("Requires a one-handed main weapon","Requiere un arma de una mano") end
 if action=="both" then return T("Replace both hands","Sustituye ambas manos") end
 if action=="off" then return T("Replace off-hand","Cambia mano izquierda") end
 if action=="move" then return T("Move main to off-hand","Pasa la principal a la izquierda") end
 if action=="main" then return T("Replace main hand","Cambia mano principal") end
 return T("Check both hands","Revisa ambas manos")
end
function A.upgrade(item,score)
 if weights~=A.activeWeights or revision~=A.itemRevision then
  base,weights,revision={},A.activeWeights,A.itemRevision
 end
 local slots=A.gearSlots[item.slot]
 local first=equipped(slots[1])
 if not first then return nil,true end
 local value=first.score
 if slots[2] then
  local second=equipped(slots[2])
  if not second then return nil,true end
  value=math.min(value,second.score)
 elseif slots[1]==16 or slots[1]==17 then
  local main,off=equipped(16),equipped(17)
  if not main or not off then return nil,true end
  return pair(item,score,main,off)
 end
 return math.floor((score-value)*100+.5)/100
end
function A.upgradeLabel(v)
 if not v then return "—" end
 if v==0 then return "0.00" end
 return (v>0 and "|cff59ff66" or "|cffff6659")..string.format("%+.2f",v).."|r"
end
-- Bound expensive cold reads per frame while letting warm sorts finish quickly.
function A.batchEnd(start,count,visit)
 local clock=debugprofilestop
 local deadline=clock and clock()+2
 for i=start,math.min(count,start+(clock and 95 or 15)) do
  visit(i)
  if deadline and clock()>=deadline then return i+1 end
 end
 return math.min(count+1,start+(clock and 96 or 16))
end
function A.auctionScore(link)
 if not link then return end
 if not A.activeWeights then
  local w,_,_,name=A.profile(A.character())
  A.activeWeights,A.activeName=w,name
 end
 local item=A.item(link)
 if item and A.gearSlots[item.slot] then
  if not (ArcaneLedgerCharacter and ArcaneLedgerCharacter.showLocked) then
   local level=A.newLevel or UnitLevel("player")
   if level and level>0 and item.required and item.required>level then
    return nil,levelLabel..item.required.."|r"
   end
   if item.blocked then return nil,locked end
  end
  if not next(item.stats) then return end
  local score=A.points(item,A.activeWeights)
  local delta,pending=A.upgrade(item,score)
  return score,nil,delta,pending
 end
end
function A.auctionLink(data)
 if data.itemLink then return data.itemLink end
 local k=data.itemKey
 if not k or not k.itemID or k.itemID<=0 then return end
 local instant=(C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
 if instant then
  local loc=select(4,instant(k.itemID))
  if loc and not A.gearSlots[loc] then return end
 end
 if C_AuctionHouse and C_AuctionHouse.GetItemKeySampleLink then
  local sample=C_AuctionHouse.GetItemKeySampleLink(k)
  if sample and sample~="" then return sample end
 end
 if C_TooltipInfo and C_TooltipInfo.GetItemKey then
  local tip=C_TooltipInfo.GetItemKey(k.itemID,k.itemLevel or 0,k.itemSuffix or 0)
  if tip and tip.hyperlink then return tip.hyperlink end
 end
 if (k.itemSuffix or 0)==0 then return "item:"..k.itemID end
end
local function order(scores,count,descending)
 local ids={}
 for i=1,count do ids[i]=i end
 table.sort(ids,function(a,b)
  local x,y=scores[a],scores[b]
  if x==y then return a<b end
  if x==nil then return false end
  if y==nil then return true end
  if descending then return x>y end
  return x<y
 end)
 return ids
end
local timer,open,box,list,header,source,installed,sorting
local upgradeTitle=T("Upgrade","Mejora")
local goldTitle=T("Up/Gold","Mej/Oro")
local upgradeHeader,goldHeader,selected
function A.perGold(delta,copper)
 if type(delta)=="number" and type(copper)=="number" and copper>0 then return delta*10000/copper end
end
function A.goldLabel(v)
 if not v then return "—" end
 if v==0 then return "0.00" end
 if math.abs(v)<.01 or math.abs(v)>=10000 then return string.format("%+.2g",v) end
 return string.format("%+.2f",v)
end
local cells={}
local generation=0
-- Reverse groups of equal scores, keeping ties in source order and unknowns last.
local lastIDs,lastScores
local function reverseGroups(scores,count)
 local ids={}
 local finish=count
 while finish>0 and not scores[lastIDs[finish]] do
  ids[finish]=lastIDs[finish]
  finish=finish-1
 end
 local pos=1
 while finish>0 do
  local first=finish
  local value=scores[lastIDs[first]]
  while first>1 and scores[lastIDs[first-1]]==value do first=first-1 end
  for i=first,finish do ids[pos]=lastIDs[i] pos=pos+1 end
  finish=first-1
 end
 return ids
end
local results={}
local function reset()
 results={}
 lastIDs,lastScores=nil,nil
 generation=generation+1
 sorting=nil
 installed=nil
 selected=nil
 if header then header:SetText(title) upgradeHeader:SetText(upgradeTitle) goldHeader:SetText(goldTitle) end
end
local function linkAt(i)
 local data=list.getEntry(i)
 if not data then return end
 return A.auctionLink(data),data.minPrice
end
local function scoreAt(i)
 local link,price=linkAt(i)
 if not link then return end
 -- Cache only resolved numeric results for this Browse provider.
 local r=results[i]
 if r and r.link==link and r.rev==A.itemRevision and r.weights==A.activeWeights then
  return r.value,nil,r.delta,price
 end
 local value,warning,delta,pending=A.auctionScore(link)
 if value and not pending and i<=2048 then
  results[i]={link=link,rev=A.itemRevision,weights=A.activeWeights,value=value,delta=delta}
 end
 return value,warning,delta,price
end
local tick
local function sortRows(button)
 button=button or header
 local caption=button==header and title or button==upgradeHeader and upgradeTitle or goldTitle
 local provider=box:GetDataProvider()
 if not provider or sorting then return end
 if provider~=installed then reset() end
 local count=provider:GetSize()
 -- Never replace another addon's custom row model.
 if not installed and provider.Find then
  for i=1,count do
   if provider:Find(i)~=i then
    A.auctionStatus="Unsupported Browse data provider"
    return
   end
  end
 end
 if count==0 then return end
 local descending=selected~=button or not button.descending
 local token,rev=generation,A.itemRevision
 local unchanged=selected==button and lastIDs and #lastIDs==count
 local scores={}
 local index=1
 sorting=true
 local function visit(i)
  local ok,v,_,delta,price=pcall(scoreAt,i)
  if ok then
   if button==header then scores[i]=v elseif button==upgradeHeader then scores[i]=delta else scores[i]=A.perGold(delta,price) end
  end
  if unchanged and scores[i]~=lastScores[i] then unchanged=false end
 end
 local current=A.activeWeights
 local function step()
  if token~=generation then return end
  if rev~=A.itemRevision or (current and current~=A.activeWeights) then sorting=nil button:SetText(caption) return end
  if not open or not box:IsVisible() or box:GetDataProvider()~=provider or count~=provider:GetSize() then reset() return end
  index=A.batchEnd(index,count,visit)
  current=A.activeWeights
  if index<=count then
   button:SetText(math.floor((index-1)*100/count).."%")
   C_Timer.After(.01,step)
   return
  end
  -- Pass the original entry indices through the native row initializer.
  local ids=unchanged and reverseGroups(scores,count) or order(scores,count,descending)
  if count<=2048 then lastIDs,lastScores=ids,scores else lastIDs,lastScores=nil,nil end
  local sorted=CreateDataProvider()
  sorted:InsertTable(ids)
  installed=sorted
  selected=button
  button.descending=descending
  header:SetText(title)
  upgradeHeader:SetText(upgradeTitle) goldHeader:SetText(goldTitle)
  sorting=nil
  box:SetDataProvider(sorted)
  if box.ScrollToBegin then box:ScrollToBegin() end
  button:SetText(caption..(descending and " v" or " ^"))
  tick()
 end
 step()
end
local function clear()
 reset()
 if header then header:Hide() upgradeHeader:Hide() goldHeader:Hide() end
 for _,c in ipairs(cells) do c:Hide() end
 box,list,source=nil,nil,nil
end
local function update()
 local parent=AuctionHouseFrame and AuctionHouseFrame.BrowseResultsFrame
 local current=parent and (parent.ItemList or parent)
 local view=current and current.ScrollBox
 if not (view and view:IsVisible() and current.getEntry and view.ForEachFrame and view.GetDataProvider and CreateDataProvider) then
  if box then clear() end
  A.auctionStatus=T("No compatible Browse list visible","Lista de subastas no disponible")
  return
 end
 if box~=view then
  clear()
  list,box=current,view
  if not header then
   local function makeHeader()
   local header=CreateFrame("Button",nil,UIParent,"UIPanelButtonTemplate")
   header:SetSize(76,23)
   header:SetScript("OnClick",sortRows)
   header:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText("Arcane Ledger")
    GameTooltip:AddLine(T("Click for highest value first. Click again to reverse.","Clic para ordenar de mayor a menor. Otro clic invierte el orden."),1,1,1,true)
    GameTooltip:AddLine(T("Lvl = required level. Locked = red equipment requirement. /alc filter off shows scores.","Niv. = nivel requerido. Bloq. = requisito en rojo. /alc filter off muestra puntos."),.65,.85,1,true)
    GameTooltip:AddLine(T("Grouped scores are estimates. Check the exact auction.","Puntuaciones de grupo estimadas. Revisa la subasta."),1,.82,0,true)
    GameTooltip:AddLine(T("Upgrade = score minus equipped score. Rings and trinkets use the weaker slot. Weapon swaps include both hands.","Mejora = puntos menos puntos equipados. Anillos y abalorios usan la ranura más débil. Las armas incluyen ambas manos."),1,1,1,true)
    GameTooltip:AddLine(T("Up/Gold = upgrade points per gold at the displayed minimum price.","Mej/Oro = puntos de mejora por oro al precio mínimo mostrado."),1,1,1,true)
    GameTooltip:Show()
   end)
   header:SetScript("OnLeave",function() GameTooltip:Hide() end)
   return header
   end
   header,upgradeHeader,goldHeader=makeHeader(),makeHeader(),makeHeader()
  end
  header:SetParent(parent)
  local _,y=parent:GetCenter()
  header:ClearAllPoints()
  header:SetPoint("LEFT",parent,"RIGHT",4,box:GetTop()-y+12)
  header:SetText(title)
  header:Show()
  upgradeHeader:SetParent(parent)
  upgradeHeader:ClearAllPoints()
  upgradeHeader:SetPoint("LEFT",header,"RIGHT",0,0)
  upgradeHeader:SetText(upgradeTitle) goldHeader:SetText(goldTitle)
  upgradeHeader:Show()
  goldHeader:SetParent(parent)
  goldHeader:ClearAllPoints()
  goldHeader:SetPoint("LEFT",upgradeHeader,"RIGHT",0,0)
  goldHeader:Show()
 end
 local provider=box:GetDataProvider()
 if source~=provider then
  if provider~=installed then reset() end
  source=provider
 end
 local n=0
 local x=header:GetCenter()
 box:ForEachFrame(function(row)
  local i=row:GetElementData()
  if type(i)~="number" or not row:IsVisible() then return end
  n=n+1
  local c=cells[n]
  if not c then
   c=CreateFrame("Frame",nil,parent)
   c:SetWidth(228)
   local bg=c:CreateTexture(nil,"BACKGROUND")
   bg:SetAllPoints()
   bg:SetColorTexture(.04,.06,.08,.96)
   c.value=c:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
   c.value:SetPoint("CENTER",-76,0)
   c.delta=c:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
   c.delta:SetPoint("CENTER",0,0)
   c.gold=c:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
   c.gold:SetPoint("CENTER",76,0)
   cells[n]=c
  end
  local rx,height=row:GetRight(),row:GetHeight()
  if not x or not rx then c:Hide() return end
  if c.row~=row or c.offset~=x-rx or c.height~=height then
   c.row,c.offset,c.height=row,x-rx,height
   c:SetHeight(height)
   c:ClearAllPoints()
   c:SetPoint("CENTER",row,"RIGHT",x-rx+76,0)
  end
  local resolved,link,price=pcall(linkAt,i)
  if not resolved then link=nil end
  local offer=row.arcaneLedgerOffer
  if type(offer)~="table" then offer={group=true} row.arcaneLedgerOffer=offer end
  if offer.link~=link or offer.unit~=price then offer.link,offer.unit=link,price end
  -- Reuse the rendered value only for a resolved, unchanged listing.
  if not link or link~=c.link or c.weights~=A.activeWeights or c.rev~=A.itemRevision then
   local ok,value,warning,delta,pending=pcall(A.auctionScore,link)
   local label=ok and A.scoreLabel(value,warning) or "—"
   if label~=c.label then c.value:SetText(label) c.label=label end
   local change=A.upgradeLabel(ok and delta)
   if change~=c.change then c.delta:SetText(change) c.change=change end
   c.gain=ok and delta or nil
   c.link=ok and not pending and (value or warning) and link or nil
   c.weights,c.rev=A.activeWeights,A.itemRevision
  end
  if c.lastGain~=c.gain or c.price~=price or not c.goldReady then
   c.gold:SetText(A.goldLabel(A.perGold(c.gain,price)))
   c.lastGain,c.price,c.goldReady=c.gain,price,true
  end
  c:Show()
 end)
 for i=n+1,#cells do cells[i]:Hide() end
 A.auctionStatus=title.." / "..n
end
local f=CreateFrame("Frame")
f:RegisterEvent("AUCTION_HOUSE_SHOW")
f:RegisterEvent("AUCTION_HOUSE_CLOSED")
tick=function()
 if not open then return end
 local ok,err=pcall(update)
 if not ok then clear() A.auctionStatus=tostring(err) end
end
f:SetScript("OnEvent",function(_,event)
 open=event=="AUCTION_HOUSE_SHOW"
 if open then
  if not timer then timer=C_Timer.NewTicker(.15,tick) end
  tick()
 else
  if A.releaseDiscoveryCache then A.releaseDiscoveryCache() end
  if timer then timer:Cancel() timer=nil end
  clear()
 end
end)

-- Read original result indices. Sorting only changes their display order.
function A.browseRows()
 if not open or not box or not box:IsVisible() or not list then return end
 local provider=box:GetDataProvider()
 if not provider then return end
 local token,count=generation,provider:GetSize()
 return {count=count,valid=function()
  return open and generation==token and box and box:IsVisible() and box:GetDataProvider()==provider and provider:GetSize()==count
 end,get=function(i)
  local link,price=linkAt(i)
  return link,price,true
 end}
end
