local _,A=...
local scan
-- Use the client's own red equipment labels, including custom proficiencies.
local function restricted(font)
 if not (font and font.GetTextColor and font:GetText() and font:GetText()~="") then return false end
 local r,g,b=font:GetTextColor()
 return r and r>.85 and g<.32 and b<.32
end
local classPrefix=type(ITEM_CLASSES_ALLOWED)=="string" and ITEM_CLASSES_ALLOWED:match("^([^%%]+)")
local function scanLines(link,slot)
 scan=scan or CreateFrame("GameTooltip","ArcaneLedgerScan",UIParent,"GameTooltipTemplate")
 local lines,blocked={},false
 scan:SetOwner(UIParent,"ANCHOR_NONE")
 scan:ClearLines()
 if pcall(scan.SetHyperlink,scan,link) then
  for i=2,scan:NumLines() do
   local t=_G["ArcaneLedgerScanTextLeft"..i]
   local label=t and t:GetText()
   if label and classPrefix and label:sub(1,#classPrefix)==classPrefix and restricted(t) then
    blocked=true
   end
   if label and (label==_G[slot] or label==_G.INVTYPE_WEAPON or label==_G.INVTYPE_RANGED) then
    blocked=restricted(t) or restricted(_G["ArcaneLedgerScanTextRight"..i]) or blocked
   end
   if t and t:GetText() then lines[#lines+1]=t:GetText() end
  end
 end
 scan:Hide()
 return lines,blocked
end
local info=(C_Item and C_Item.GetItemInfo) or GetItemInfo
local getStats=(C_Item and C_Item.GetItemStats) or GetItemStats
local detailed=(C_Item and C_Item.GetDetailedItemLevelInfo) or GetDetailedItemLevelInfo
local function readItem(link)
 local name,_,quality,level,required,_,_,_,slot,icon=info(link)
 if not name then return nil end
 if not slot or slot=="" then return {name=name,icon=icon,quality=quality,slot="",stats={}} end
 if detailed then
  local ok,value=pcall(detailed,link)
  if ok and tonumber(value) and tonumber(value)>0 then level=tonumber(value) end
 end
 local raw
 if getStats then
  local ok,data=pcall(getStats,link)
  if ok and type(data)=="table" then raw=data end
 end
 local scanned,lines,blocked=pcall(scanLines,link,slot)
 if not scanned then lines={} end
 local ranged=slot=="INVTYPE_RANGED" or slot=="INVTYPE_RANGEDRIGHT" or slot=="INVTYPE_THROWN"
 local unique,group=false,false
 for _,line in ipairs(lines) do
  for _,token in ipairs({ITEM_UNIQUE or "Unique",ITEM_UNIQUE_EQUIPPABLE or "Unique-Equipped","Único","Única"}) do
   if line:sub(1,#token)==token then
    unique=true
    if line:find(":",1,true) then group=true end
   end
  end
 end
 return {unique=unique,group=group,id=tostring(link):match("item:(%d+)"),blocked=blocked, name=name,required=tonumber(required),level=tonumber(level),quality=quality,icon=icon,slot=slot,stats=A.read(raw,lines,ranged)}
end

-- Keep full links so suffixes and enchantments remain distinct.
local cache,order,position={},{},1
local metrics={reads=0,hits=0}
A.metrics=metrics
A.itemRevision=0
function A.flush()
 A.itemRevision=(A.itemRevision or 0)+1
 cache,order,position={},{},1
end
function A.item(link)
 local item=cache[link]
 if item then metrics.hits=metrics.hits+1 return item end
 metrics.reads=metrics.reads+1
 item=readItem(link)
 if item and next(item.stats) then
  if order[position] then cache[order[position]]=nil end
  order[position]=link
  position=position%128+1
  cache[link]=item
 end
 return item
end
function A.character()
 if type(ArcaneLedgerCharacter)~="table" then ArcaneLedgerCharacter={auto=true} end
 local db=ArcaneLedgerCharacter
 if not A.classes[db.class] then
  local _,token=UnitClass("player")
  db.class=1
  for i,c in ipairs(A.classes) do if c.name:upper()==token then db.class=i break end end
 end
 if not A.classes[db.class].specs[db.spec] then db.spec=1 end
 return db
end
function A.points(item,w)
 if item.weightRef~=w then
  local sum=0
  for k,v in pairs(item.stats) do sum=sum+v*(w[k] or 0) end
  item.total=math.floor(sum*100+.5)/100
  item.weightRef=w
 end
 return item.total
end
