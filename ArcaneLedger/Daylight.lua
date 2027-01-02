local _,A=...
local ui=DaylightUI
if not (ui and ui.GetModule) then return end
local mod=ui:GetModule("AuctionHouse")
local ns=mod and mod.ns
local bp=ns and ns.BuyPage
if not (bp and bp.COLS and bp.state and bp.SortRows and bp.Build and ns.Items) then
 A.daylightStatus="Daylight: module unavailable"
 return
end
-- Explicit player request only. Search across categories like an item link.
function A.searchDaylight(name)
 if not (bp.page and bp.page:IsVisible()) then return nil end
 if not (ns.AH and ns.AH.IsOpen and ns.AH.IsOpen() and bp.Submit and bp.page.box)
    or bp.state.running or bp.state.pending or bp.state.opening then return false end
 return bp.Submit(name,true)==true
end
local id="arcaneLedgerScore"
local upgrade="arcaneLedgerUpgrade"
local gold="arcaneLedgerGold"
local state=bp.state
local label=A.spanish and "Puntos" or "Score"
-- Daylight's level and recipe skill columns belong to Daylight. Only adapt
-- our own columns. Category filters are authoritative for an empty search.
local mode="gear"
local slotLabel=A.spanish and "Casillas" or "Slots"
local capacities={}
local scanner
local function parseSlots(line)
 if type(line)~="string" then return end
 line=line:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):lower()
 return tonumber(line:match("(%d+)[%s%-]+slots?%f[%A]") or line:match("(%d+)%s+casillas?%f[%A]")
  or line:match("(%d+)%s+huecos?%f[%A]") or line:match("(%d+)%s+ranuras?%f[%A]"))
end
local function scanBag(item)
 if C_TooltipInfo and C_TooltipInfo.GetItemByID then
  local tip=C_TooltipInfo.GetItemByID(item)
  for i=2,#(tip and tip.lines or {}) do
   local line=tip.lines[i]
   local slots=parseSlots(line.leftText) or parseSlots(line.rightText)
   if slots then return slots end
  end
 end
 scanner=scanner or CreateFrame("GameTooltip","ArcaneLedgerBagScan",UIParent,"GameTooltipTemplate")
 scanner:SetOwner(UIParent,"ANCHOR_NONE")
 scanner:ClearLines()
 scanner:SetHyperlink("item:"..item)
 local slots
 for i=2,scanner:NumLines() do
  local font=_G["ArcaneLedgerBagScanTextLeft"..i]
  slots=parseSlots(font and font:GetText())
  if slots then break end
 end
 scanner:Hide()
 return slots
end
local function itemID(row)
 return row.itemID or (row.itemKey and row.itemKey.itemID) or
  (row.kind=="step" and state.open and state.open.itemID)
end
local function capacity(row)
 local item=itemID(row)
 if not item then return end
 if capacities[item] then return capacities[item] end
 local ok,n=pcall(scanBag,item)
 if ok and n and n>0 then capacities[item]=n return n end
end
local function classMode(class)
 if class==1 or class==11 then return "bag" end
 if class==2 or class==4 then return "gear" end
 if class then return "other" end
end
local function searchMode()
 local path=state.query and state.query.path
 local node=path and bp.Categories and bp.Categories.Find(path)
 if node and node.path and #(node.filters or {})==0 then node=bp.Categories.Find(node.path[1]) end
 local found
 for _,f in ipairs(node and node.filters or {}) do
  local kind=classMode(f.classID)
  if found and kind~=found then return "gear" end
  found=kind
 end
 if found then return found end
 -- Text, link and favorite searches have no category. Inspect actual item
 -- classes rather than matching words such as "bag" in a localized name.
 for _,row in ipairs(state.rows or {}) do
  local item=itemID(row)
  local class
  if item and C_Item and C_Item.GetItemInfoInstant then
   local _,_,_,loc,_,cid=C_Item.GetItemInfoInstant(item)
   class=cid or (loc=="INVTYPE_BAG" and 1)
  end
  if not class and item and ns.Items.Gear then class=select(3,ns.Items.Gear(item)) end
  local kind=classMode(class)
  if kind=="gear" then return kind end
  if kind and found and kind~=found then return "gear" end
  found=found or kind
 end
 return found or "gear"
end
local gearSort
local function adapt()
 local t=bp.page and bp.page.table
 local head=t and t.head
 if not head or not head.cells[id] then return end
 local nextMode=searchMode()
 if t.ledgerMode==nextMode then return end
 t.ledgerMode,mode=nextMode,nextMode
 local function show(key,visible,width,title)
  local c=head.cells[key]
  if not (c and c.col and c.text) then return end
  c.col.width=visible and width or 0
  if title then c.text:SetText(title) end
  c:SetShown(visible)
 end
 show(id,mode~="other",70,mode=="bag" and slotLabel or label)
 show(upgrade,mode=="gear",78)
 show(gold,mode=="gear",74)
 local key=state.sort.id
 if mode=="gear" and gearSort then
  if key==gearSort.fallback and (key==id or state.sort.desc==gearSort.direction) then
   state.sort.id,state.sort.desc=gearSort.key,gearSort.desc
  end
  gearSort=nil
 elseif mode~="gear" and (key==upgrade or key==gold or key==id) then
  if not gearSort then gearSort={key=key,desc=state.sort.desc} end
  state.sort.id=mode=="bag" and id or "name"
  state.sort.desc=mode=="bag"
  gearSort.fallback,gearSort.direction=state.sort.id,state.sort.desc
 end
 if head.SetSort then head:SetSort(state.sort.id,state.sort.desc) end
 if t.Layout then t:Layout() end
 return true
end
local memo=setmetatable({},{__mode="k"})
local revision,internal=0,false
local function resolve(row)
 local link=row.link
 if not link and row.kind=="line" then
  if row.key and ns.Items.RealLinkOf then link=ns.Items.RealLinkOf(row.key) end
  if not link and row.itemKey then link=A.auctionLink(row) end
  if not link and (not row.itemKey or (row.itemKey.itemSuffix or 0)==0) then
   link=ns.Items.RowLink(row)
  end
 end
 return link or row.itemLink
end
function A.daylightRows()
 if not (bp.page and bp.page:IsVisible() and mode=="gear" and state.rows) then return end
 local rows,gen,rev=state.rows,state.gen,revision
 local count=#rows
 return {count=count,valid=function()
  return bp.page and bp.page:IsVisible() and mode=="gear" and state.rows==rows and state.gen==gen and revision==rev and #rows==count
 end,get=function(i)
  local row=rows[i]
  if not row or row.gone or (row.kind~="line" and row.kind~="step") then return end
  return resolve(row),row.unit,row.kind~="step"
 end}
end
local function read(row)
 local old=memo[row]
 if old and old.gen==state.gen and old.rev==A.itemRevision and old.itemLink==row.itemLink and old.weights==A.activeWeights and old.key==row.key and old.link==row.link then
  return old.score,old.warning,old.delta
 end
 local link=resolve(row)
 if not link then return end
 local score,warning,delta,pending=A.auctionScore(link)
 if not pending and (score or warning) then memo[row]={resolved=link,gen=state.gen,delta=delta,warning=warning,rev=A.itemRevision,itemLink=row.itemLink,score=score,weights=A.activeWeights,key=row.key,link=row.link} end
 return score,warning,delta
end
local function evaluate(row)
 if mode~="gear" then
  row[id],row[upgrade],row[gold]=nil,nil,nil
  if mode=="bag" then row[id]=capacity(row) end
  return row[id]
 end
 local ok,v,warning,delta=pcall(read,row)
 if not ok then A.daylightStatus="Daylight: "..tostring(v) v=nil end
 row[id],row[upgrade]=v,delta
 row[gold]=A.perGold(delta,row.unit)
 return v,warning,delta
end
local function cell(button,cols,key,value)
 local col=cols[key]
 if not col then
  if button[key] then button[key]:Hide() end
  return
 end
 local text=button[key]
 if not text then
  text=ui.Style.Text(button,ui.Style.SIZE.body,"RIGHT")
  text:SetWordWrap(false)
  text:SetTextColor(.55,.87,1)
  button[key]=text
 end
 if text.ledgerX~=col.x or text.ledgerW~=col.w then
  text.ledgerX,text.ledgerW=col.x,col.w
  text:ClearAllPoints()
  text:SetPoint("RIGHT",button,"LEFT",col.x+col.w,0)
  text:SetWidth(col.w)
 end
 if text.ledgerValue~=value then text:SetText(value) text.ledgerValue=value end
 text:Show()
end
local function paint(button,row,cols)
 button.arcaneLedgerOffer=nil
 if mode~="gear" then
  local n=evaluate(row)
  if mode=="bag" then cell(button,cols,id,n and tostring(n) or "—")
  elseif button[id] then button[id]:Hide() end
  if button[upgrade] then button[upgrade]:Hide() end
  if button[gold] then button[gold]:Hide() end
  return
 end
 local value,warning,delta=evaluate(row)
 local offer=button.ledgerQuoteCache
 if type(offer)~="table" then offer={} button.ledgerQuoteCache=offer end
 offer.link=row.link or row.itemLink or (memo[row] and memo[row].resolved)
 offer.unit=row.unit
 offer.group=row.kind~="step"
 if offer.link and not row.gone then button.arcaneLedgerOffer=offer end
 cell(button,cols,id,A.scoreLabel(value,warning))
 cell(button,cols,upgrade,A.upgradeLabel(delta))
 cell(button,cols,gold,A.goldLabel(row[gold]))
end
local function wrap(fill)
 return function(button,row,cols)
  fill(button,row,cols)
  paint(button,row,cols)
 end
end
local function refresh()
 if internal then return end
 local changed=adapt()
 revision=revision+1
 if changed and mode=="other" and state.sort.id=="name" then
  internal=true
  local ok,err=pcall(bp.SortRows)
  internal=false
  if not ok then A.daylightStatus=tostring(err) end
 end
 local key=state.sort.id
 if key~=id and key~=upgrade and key~=gold then return end
 local token,rows,gen=revision,state.rows,state.gen
 local pos=1
 local rev,weights=A.itemRevision,A.activeWeights
 local function visit(i) evaluate(rows[i]) end
 local function step()
  if revision~=token or state.rows~=rows or state.gen~=gen or state.sort.id~=key then return end
  if rev~=A.itemRevision or (weights and weights~=A.activeWeights) then refresh() return end
  pos=A.batchEnd(pos,#rows,visit)
  weights=A.activeWeights
  if pos<=#rows then C_Timer.After(.01,step) return end
  -- Daylight owns tie breaking, the selected row, and the price rows beneath it.
  internal=true
  local ok,err=pcall(bp.SortRows)
  internal=false
  if ok then bp.Rebuild(true) else A.daylightStatus=tostring(err) end
 end
 C_Timer.After(0,step)
end
local function bind(page)
 local t=page and page.table
 if not (t and t.opts and t.opts.fill and t.head.cells[id]) then
  A.daylightStatus="Daylight: unsupported column layout"
  return
 end
 if t[id] then return end
 t[id]=true
 for _,kind in ipairs({"line","step"}) do
  if t.opts.fill[kind] then t.opts.fill[kind]=wrap(t.opts.fill[kind]) end
 end
 adapt()
 A.daylightStatus="Daylight: "..label
 bp.Rebuild(true)
 refresh()
end
if bp.page and bp.page.table then A.daylightStatus="Daylight: reload UI" return end
table.insert(bp.COLS,2,{id=id,text=label,width=70,justify="RIGHT",sort=true,highFirst=true})
table.insert(bp.COLS,3,{id=upgrade,text=A.spanish and "Mejora" or "Upgrade",width=78,justify="RIGHT",sort=true,highFirst=true})
table.insert(bp.COLS,4,{id=gold,text=A.spanish and "Mej/Oro" or "Up/Gold",width=74,justify="RIGHT",sort=true,highFirst=true})
hooksecurefunc(bp,"Build",bind)
hooksecurefunc(bp,"SortRows",refresh)
if bp.PaintLevelHead then hooksecurefunc(bp,"PaintLevelHead",function()
 if adapt() then revision=revision+1 end
end) end
A.daylightStatus="Daylight: ready"
local events=CreateFrame("Frame")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
events:RegisterEvent("PLAYER_LEVEL_UP")
local queued=false
local function repaint()
 if queued or not (bp.page and bp.page:IsVisible()) then return end
 queued=true
 C_Timer.After(.3,function()
  queued=false
  if bp.page and bp.page:IsVisible() then
   refresh()
   bp.Rebuild(true)
  end
 end)
end
events:SetScript("OnEvent",repaint)
A.refreshAuctionScores=repaint
