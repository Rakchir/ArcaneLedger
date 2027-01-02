local _,A=...
-- Quotes belong to the current session. Never fetch auctions or save old prices.
local quotes={}
local cache,hits,builds=nil,0,0
function A.plannerStats()
 local count=0
 for _ in pairs(quotes) do count=count+1 end
 return count,hits,builds
end
local function itemKey(link)
 return type(link)=="string" and link:match("item:[^|%s]+")
end
function A.captureQuote(link)
 local owner=GameTooltip and GameTooltip.GetOwner and GameTooltip:GetOwner()
 if not owner then return end
 local q=owner.arcaneLedgerOffer
 if type(q)~="table" then return end
 local key=itemKey(link)
 if not key or key~=itemKey(q.link) then return end
 if type(q.unit)=="number" and q.unit>0 then
  quotes[link]={price=q.unit,estimate=q.group}
 else quotes[link]=nil end
end
-- Shop-only items last until reload. Find replaces previous suggestions, never pins.
local extra,pinned={},{}
local scanID=0
local function selected(db,link)
 for _,k in ipairs(db.links or {}) do
  if k==link or (db.partners and db.partners[k]==link) then return true end
 end
end
function A.stopSearch() scanID=scanID+1 end
function A.clearExtras(db,keepPins)
 A.stopSearch()
 local keep={}
 for _,link in ipairs(extra) do
  if keepPins and pinned[link] then keep[#keep+1]=link
  elseif not selected(db,link) then quotes[link]=nil end
 end
 if not keepPins then pinned={} end
 extra=keep
 cache=nil
end
function A.extraCount() return #extra end
function A.pin(db,link)
 if not itemKey(link) then return "hover" end
 local item=A.item(link)
 if not item or not A.gearSlots[item.slot] then return "gear" end
 if selected(db,link) then return "compare" end
 A.stopSearch()
 if pinned[link] then
  for i,k in ipairs(extra) do if k==link then table.remove(extra,i) break end end
  pinned[link],quotes[link],cache=nil,nil,nil
  return "removed"
 end
 local found=false
 for _,k in ipairs(extra) do if link==k then found=true end end
 if not found then
  if #extra>=8 then
   local replace
   for i=#extra,1,-1 do if not pinned[extra[i]] then replace=i break end end
   if not replace then return "full" end
   local old=table.remove(extra,replace)
   if not selected(db,old) then quotes[old]=nil end
  end
  extra[#extra+1]=link
 end
 pinned[link]=true
 A.captureQuote(link)
 cache=nil
 return "pinned"
end
function A.loadedRows()
 local ok,src=pcall(function()
  return (A.daylightRows and A.daylightRows()) or (A.browseRows and A.browseRows())
 end)
 if ok then return src end
end
-- Only scores are reusable. Always read the current auction link and price.
local gains,report
function A.releaseDiscoveryCache()
 gains=nil
end
function A.discoveryReport()
 if not report then return A.spanish and "Sin búsquedas." or "No discovery scan yet." end
 local ms=report.timed and string.format("%.2f ms",report.peak) or "-"
 return string.format(A.spanish and "Subastas %d/%d, caché %d, lotes %d, máximo %s" or "Listings %d/%d, reused %d, batches %d, peak %s",
  report.read,report.total,report.hits,report.batches,ms)
end
function A.findUpgrades(db,byValue,done,slotFilter,maxCost)
 A.stopSearch()
 local id=scanID
 local source=A.loadedRows()
 if not source or source.count==0 then done("empty",0) return end
 local revision,weights=A.itemRevision,A.activeWeights
 local level=A.playerLevel()
 local dual=CanDualWield and CanDualWield()
 if not gains or gains.rev~=revision or gains.weights~=weights or gains.level~=level or gains.dual~=dual then
  gains={rev=revision,weights=weights,level=level,dual=dual,values={},slots={},points={},count=0}
 end
 local gains=gains -- Keep the running scan valid if the AH closes.
 local clock=debugprofilestop
 report={read=0,total=source.count,hits=0,batches=0,peak=0,timed=clock~=nil}
 local cap=32
 local pos,top=1,{}
 local excluded,wear={},{}
 local function skip(link)
  local key=itemKey(link)
  if key then excluded[key]=true end
 end
 for _,link in ipairs(db.links or {}) do skip(link) skip(db.partners and db.partners[link]) end
 for link in pairs(pinned) do skip(link) end
 local function better(a,b)
  if byValue and a.ratio~=b.ratio then return (a.ratio or -1)>(b.ratio or -1) end
  if a.gain~=b.gain then return a.gain>b.gain end
  return (a.price or math.huge)<(b.price or math.huge)
 end
 -- Limit the pairing pool and evaluate it across frames. Include pinned and Compare gear.
 local mains,offs,held={},{},{}
 local function retain(pool,v)
  for i,x in ipairs(pool) do
   if x.key==v.key then
    if (v.price or math.huge)<(x.price or math.huge) then x.price,x.estimate=v.price,v.estimate end
    return
   end
  end
  local i=1
  while pool[i] and (pool[i].points>v.points or (pool[i].points==v.points and (pool[i].price or math.huge)<=(v.price or math.huge))) do i=i+1 end
  if i<=8 then table.insert(pool,i,v) pool[9]=nil end
 end
 local function weapon(item,key,link,price,estimate,fixed,loc,points)
  if slotFilter and slotFilter~=16 then return end
  loc=loc or item.slot
  local main=loc=="INVTYPE_WEAPON" or loc=="INVTYPE_WEAPONMAINHAND"
  local off=loc=="INVTYPE_HOLDABLE" or loc=="INVTYPE_SHIELD" or (dual and (loc=="INVTYPE_WEAPONOFFHAND" or loc=="INVTYPE_WEAPON"))
  if not (main or off) then return end
  local v={item=item,key=key,link=link,points=points or A.points(item,weights),price=price,estimate=estimate,fixed=fixed}
  if fixed then held[#held+1]=v return end
  if main then retain(mains,v) end
  if off then retain(offs,v) end
 end
 local function known(link)
  if not link then return end
  local item=A.item(link)
  if not item then return end
  local q=quotes[link]
  local price=q and q.price
  if link==GetInventoryItemLink("player",16) or link==GetInventoryItemLink("player",17) then price=0 end
  weapon(item,itemKey(link),link,price,q and q.estimate,true)
 end
 for _,link in ipairs(db.links or {}) do known(link) known(db.partners and db.partners[link]) end
 for link in pairs(pinned) do known(link) end
 local scratch={}
 local function visit(i)
  local link,price,estimate=source.get(i)
  local key=itemKey(link)
  if not key or excluded[key] then return end
  if type(price)~="number" or price<=0 then price=nil end
  if maxCost and (not price or price>maxCost) then return end
  local gain=gains.values[key]
  if gain~=nil then
   report.hits=report.hits+1
   local slot=gains.slots[key]
   if gains.points[key] then
    weapon(nil,key,link,price,estimate,false,slot,gains.points[key])
    slot=16
   end
   if slotFilter and slot~=slotFilter then return end
  else
   local item=A.item(link)
   if not item or not A.gearSlots[item.slot] or item.blocked or (item.required or 0)>level or not next(item.stats) then return end
   for _,slot in ipairs(A.gearSlots[item.slot]) do
    if wear[slot]==nil then wear[slot]=itemKey(GetInventoryItemLink("player",slot)) or false end
    if wear[slot]==key then return end
   end
   local slot=A.gearSlots[item.slot][1]
   if slot==17 then slot=16 end
   if slotFilter and slot~=slotFilter then return end
   if slot==16 then weapon(item,key,link,price,estimate) end
   local points=A.points(item,weights)
   local waiting,action
   gain,waiting,action=A.upgrade(item,points)
   if not waiting and (gain or action=="needMain") and gains.count<5120 then
    -- A lone off-hand can still complete a pair. Never cache pending reads.
    gains.values[key]=gain or false
    gains.slots[key]=slot==16 and item.slot or slot
    if slot==16 then gains.points[key]=points end
    gains.count=gains.count+1
   end
  end
  if not gain or gain<=0 then return end
  if type(price)~="number" or price<=0 then price=nil end
  local row=scratch
  row.key,row.link,row.price,row.estimate,row.gain,row.ratio=key,link,price,estimate,gain,A.perGold(gain,price)
  if top[8] and not better(row,top[8]) then return end
  for j,v in ipairs(top) do
   if key==v.key then
    if not better(row,v) then return end
    scratch=table.remove(top,j)
    break
   end
  end
  local j=1
  while top[j] and not better(row,top[j]) do j=j+1 end
  if j<=8 then
   table.insert(top,j,row)
   if row==scratch then scratch=top[9] or {} end
   top[9]=nil
  end
 end
 local pairsList,pairPos={},1
 local function queuePairs()
  local seen={}
  local function queue(a,b)
   if a.key==b.key then return end
   if seen[b.key] and seen[b.key][a.key] then return end
   seen[a.key]=seen[a.key] or {}
   seen[a.key][b.key]=true
   pairsList[#pairsList+1]={a,b}
  end
  for _,a in ipairs(mains) do for _,b in ipairs(offs) do queue(a,b) end end
  for _,a in ipairs(held) do
   for _,b in ipairs(mains) do queue(a,b) end
   for _,b in ipairs(offs) do queue(a,b) end
  end
 end
 local function checkPair(i)
  local a,b=pairsList[i][1],pairsList[i][2]
  local price=a.price and b.price and a.price+b.price
  if maxCost and (not price or price>maxCost) then return end
  a.item=a.item or A.item(a.link)
  b.item=b.item or A.item(b.link)
  local _,_,_,gain=A.previewPair(a.item,b.item)
  if not gain or gain<=0 then return end
  local pair={first=a,second=b,price=price,gain=gain,ratio=A.perGold(gain,price)}
  local j=1
  while top[j] and not better(pair,top[j]) do j=j+1 end
  if j<=16 then table.insert(top,j,pair) top[17]=nil end
 end
 local step
 local function run()
  if id~=scanID then return end
  if revision~=A.itemRevision or weights~=A.activeWeights or not source.valid() then done("changed",0) return end
  if pos<=source.count then
  if clock then
   local start=clock()
   local first=pos
   while pos<=source.count and pos-first<cap do
    visit(pos)
    pos=pos+1
    if clock()-start>=.95 then break end
   end
   local elapsed=clock()-start
   report.peak=math.max(report.peak,elapsed)
   cap=math.max(4,math.min(64,math.floor((pos-first)/math.max(.05,elapsed))))
  else
   pos=A.batchEnd(pos,source.count,visit)
  end
  report.batches=report.batches+1
  report.read=pos-1
  if pos<=source.count then C_Timer.After(.01,step) return end
  queuePairs()
  end
  if pairPos<=#pairsList then
   local start=clock and clock()
   for i=1,12 do
    checkPair(pairPos)
    pairPos=pairPos+1
    if pairPos>#pairsList or (clock and clock()-start>=.75) then break end
   end
   if clock then report.peak=math.max(report.peak,clock()-start) end
   if pairPos<=#pairsList then C_Timer.After(.01,step) return end
  end
  A.clearExtras(db,true)
  local n=0
  local function add(v)
   if v.fixed or excluded[v.key] or selected(db,v.link) then return end
   excluded[v.key]=true
   extra[#extra+1]=v.link
   if v.price then quotes[v.link]={price=v.price,estimate=v.estimate} end
   n=n+1
  end
  for _,v in ipairs(top) do
   if #extra>=8 then break end
   if v.first then
    local a,b=v.first,v.second
    local needed=(excluded[a.key] and 0 or 1)+(excluded[b.key] and 0 or 1)
    if #extra+needed<=8 then add(a) add(b) end
   else add(v) end
  end
  done("ready",n)
 end
 step=function()
  local ok,err=pcall(run)
  if not ok then A.auctionStatus=tostring(err) done("changed",0) end
 end
 step()
end

function A.dropQuote(link)
 cache=nil
 if link then quotes[link]=nil else A.clearExtras(ArcaneLedgerCharacter or {}) quotes={} end
end
local function money(value)
 local s=value:match("^%s*(.-)%s*$"):gsub(",",".")
 if s=="" then return nil end
 if not s:match("^%d+%.?%d*$") or s:match("%.%d%d%d%d%d") or tonumber(s)>99999999 then return false end
 return math.floor(tonumber(s)*10000+.5)
end
function A.setQuote(link,value)
 local amount=money(value)
 if amount==false then return false end
 quotes[link]=amount and {price=amount,manual=true} or nil
 return true
end
local function candidates(db)
 local list={}
 local function append(link)
  if not link then return end
  local item=A.item(link)
  local slots=item and A.gearSlots[item.slot]
  if not slots then return end
  local q=quotes[link]
  list[#list+1]={item=item,link=link,slot=slots[1]==17 and 16 or slots[1],price=q and q.price,estimate=q and q.estimate,manual=q and q.manual}
 end
 for _,link in ipairs(db.links) do append(link) append(db.partners[link]) end
 for _,link in ipairs(extra) do if not selected(db,link) then append(link) end end
 return list
end
local function order(results,byValue)
 table.sort(results,function(a,b)
  if byValue and a.ratio~=b.ratio then return (a.ratio or -math.huge)>(b.ratio or -math.huge) end
  if a.gain~=b.gain then return a.gain>b.gain end
  if a.cost~=b.cost then return (a.cost or math.huge)<(b.cost or math.huge) end
  return a.index<b.index
 end)
end
-- Validate the saved selection without rebuilding candidate tables on cache hits.
local function matches(a,link)
 if not a or a.link~=link or A.item(link)~=a.item then return false end
 local q=quotes[link]
 return a.price==(q and q.price) and a.estimate==(q and q.estimate) and a.manual==(q and q.manual)
end
local function unchanged(db,list)
 local n=0
 for _,link in ipairs(db.links) do
  n=n+1
  if not matches(list[n],link) then return false end
  local partner=db.partners[link]
  if partner then
   n=n+1
   if not matches(list[n],partner) then return false end
  end
 end
 for _,link in ipairs(extra) do
  if not selected(db,link) then
   n=n+1
   if not matches(list[n],link) then return false end
  end
 end
 return n==#list
end
-- A choice replaces one slot group. Two rings/trinkets or both hands form
-- a single choice so that two purchases cannot claim the same baseline.
local function wornScore(slot,link)
 if not link then
  if GetInventoryItemID and GetInventoryItemID("player",slot) then return end
  return 0
 end
 local item=A.item(link)
 if item and next(item.stats) then return A.points(item,A.activeWeights),item end
end
local function compatible(x,y)
 if not x or not y or not (x.unique or y.unique) then return true end
 return x.id and y.id and x.id~=y.id and not x.group and not y.group
end
local names=A.spanish and {"Cabeza","Cuello","Hombros","","Pecho","Cintura","Piernas","Pies","Muñecas","Manos","Anillos","","Abalorios","","Espalda","Armas","","Distancia"}
  or {"Head","Neck","Shoulders","","Chest","Waist","Legs","Feet","Wrists","Hands","Rings","","Trinkets","","Back","Weapons","","Ranged"}
local function slotName(slot)
 return names[slot]
end
-- Exact search over the selected rows only. Costs are copper and gains use hundredths.
function A.plan(results,limit,byValue)
 local groups,slots={},{}
 local chosen={}
 for _,v in ipairs(results) do
  if v.gain>0 and (limit==nil or (v.cost and v.cost<=limit)) then
   if not groups[v.slot] then groups[v.slot]={} slots[#slots+1]=v.slot end
   local group=groups[v.slot]
   group[#group+1]=v
   if limit==nil and (not byValue or v.ratio) and not group.pick then
    group.pick=v
    chosen[v]=true
   end
  end
 end
 if limit==nil then return chosen end
 -- Keep tied budget choices stable across display sorts.
 table.sort(slots)
 for _,slot in ipairs(slots) do
  table.sort(groups[slot],function(x,y) return x.index<y.index end)
 end
 local bound={[#slots+1]=0}
 for i=#slots,1,-1 do
  local max=0
  for _,v in ipairs(groups[slots[i]]) do max=math.max(max,math.floor(v.gain*100+.5)) end
  bound[i]=bound[i+1]+max
 end
 local gain,cost=0,0
 local current={}
 local function visit(i,g,c)
  if g+bound[i]<gain then return end
  if i>#slots then
   if g>gain or (g==gain and c<cost) then
    gain,cost=g,c
    chosen={}
    for v in pairs(current) do chosen[v]=true end
   end
   return
  end
  for _,v in ipairs(groups[slots[i]]) do
   if c+v.cost<=limit then
    current[v]=true
    visit(i+1,g+math.floor(v.gain*100+.5),c+v.cost)
    current[v]=nil
   end
  end
  visit(i+1,g,c)
 end
 visit(1,0,0)
 return chosen,gain/100,cost
end
-- Keep just the current selection and two sort orders. Never reuse pending scores.
function A.shopping(db,byValue)
 local main,off=GetInventoryItemLink("player",16),GetInventoryItemLink("player",17)
 local level,dual=A.playerLevel(),CanDualWield and CanDualWield()
 local mode=byValue and "value" or "score"
 if cache and cache.weights==A.activeWeights and cache.rev==A.itemRevision and
    cache.level==level and cache.dual==dual and cache.main==main and cache.off==off and
    unchanged(db,cache.list) then
  hits=hits+1
  if not cache[mode] then
   local copy={}
   for i,v in ipairs(cache.score or cache.value) do copy[i]=v end
   order(copy,byValue)
   cache[mode]=copy
  end
  return cache[mode],cache.best,cache.deal,cache.list
 end
 cache=nil
 builds=builds+1
 local list=candidates(db)
 local pending=false
 local results={}
 local best,deal
 local function price(x)
  if x.slot==16 and (x.link==main or x.link==off) then return 0 end
  return x.price
 end
 local function insert(a,b,total,gain,action)
  if not total or not gain then return end
  local ca,cb=price(a),b and price(b)
  local cost=ca
  if b then cost=ca and cb and ca+cb end
  local ratio=A.perGold(gain,cost)
  local entry={ca=ca,cb=cb,slot=a.slot,action=action,a=a,b=b,total=total,gain=gain,cost=cost,ratio=ratio,
   estimate=a.estimate or (b and b.estimate),index=#results+1}
  results[#results+1]=entry
  if gain>0 and (not best or gain>best.gain or
   (gain==best.gain and (cost or math.huge)<(best.cost or math.huge))) then best=entry end
  if gain>0 and ratio and (not deal or ratio>deal.ratio) then deal=entry end
 end
 -- Read each occupied slot once per rebuild, including both ring/trinket positions.
 local snapshots
 local function equipped(slot)
  snapshots=snapshots or {}
  if not snapshots[slot] then
   local link=GetInventoryItemLink("player",slot)
   local points,item=wornScore(slot,link)
   snapshots[slot]={link=link,points=points,item=item}
  end
  return snapshots[slot]
 end
 local function eligible(a)
  return next(a.item.stats) and not a.item.blocked and (a.item.required or 0)<=level
 end
 for i,a in ipairs(list) do
  if eligible(a) then
   local points=A.points(a.item,A.activeWeights)
   if a.slot==16 then
    local delta,waiting,action,_,after=A.upgrade(a.item,points)
    pending=pending or waiting
    if a.link~=main and a.link~=off then insert(a,nil,after,delta,action) end
    for j=i+1,#list do
     local b=list[j]
     if b.slot==16 and eligible(b) then
      local total,loading,_,gain=A.previewPair(a.item,b.item)
      pending=pending or loading
      insert(a,b,total,gain,action)
     end
    end
   else
    local slot=a.slot
    local second=A.gearSlots[a.item.slot][2]
    local left=equipped(slot)
    local right=second and equipped(second)
    local function worn(x)
     return x.link==left.link or (right and x.link==right.link)
    end
    local first,x=left.points,left.item
    local other,y=right and right.points,right and right.item
    if not first or (second and not other) then pending=true
    elseif not worn(a) then
     local base=first
     if second then
      base=compatible(a.item,y) and first or nil
      if compatible(a.item,x) and (not base or other<base) then base=other end
     end
     if base then insert(a,nil,points,math.floor((points-base)*100+.5)/100) end
     if second then
      for j=i+1,#list do
       local b=list[j]
       if b.slot==slot and eligible(b) and not worn(b) and compatible(a.item,b.item) then
        local total=points+A.points(b.item,A.activeWeights)
        insert(a,b,total,math.floor((total-first-other)*100+.5)/100)
       end
      end
     end
    end
   end
  end
 end
 if not pending then
  cache={list=list,weights=A.activeWeights,rev=A.itemRevision,level=level,dual=dual,
   main=main,off=off,best=best,deal=deal,[mode]=results}
 end
 order(results,byValue)
 return results,best,deal,list,pending
end

-- Never run on hover, during discovery or on redraw.
function A.lookupAuction(name)
 if type(name)~="string" or name=="" then return "unavailable" end
 if A.searchDaylight then
  local ok,result=pcall(A.searchDaylight,name)
  if not ok or result==false then return "busy" end
  if result then return "searched" end
 end
 local bar=AuctionHouseFrame and AuctionHouseFrame.SearchBar
 local box=bar and bar.SearchBox
 if box and box.IsVisible and box:IsVisible() and box.SetText then
  box:SetText(name)
  box:SetFocus()
  return "filled"
 end
 return "unavailable"
end

function A.makePlanner(F,text,button,fill,tr,compare,guide)
 local f=CreateFrame("Frame",nil,F)
 f:Hide()
 f:SetPoint("TOPLEFT",5,-28)
 f:SetPoint("BOTTOMRIGHT",-5,5)
 f:SetFrameLevel(F:GetFrameLevel()+30)
 f:EnableMouse(true)
 fill(f,"BACKGROUND",.063,.059,.055,1)
 local function label(parent,x,y,w,gold)
  return text(parent,gold and "GameFontNormal" or "GameFontHighlightSmall",x,y,w)
 end
 local function layer()
  local p=CreateFrame("Frame",nil,f)
  p:SetAllPoints(f)
  return p
 end
 local tableView,editor=layer(),layer()
 editor:Hide()
 local byValue,page,db=false,1
 local budget,limit
 local onlyUp,affordable,slotFilter=false,false,nil
 local lastRows,lastLimit,picks,gain,spent,lastPage
 local lines,fields={},{}
 local redraw
 local status,help
 local title=label(f,14,10,153,true)
 local function updateTitle()
  if editor:IsShown() then title:SetText(tr("Prices / Budget","Precios / Tope")) return end
  title:SetText(tr("Shop  ·  +","Compra  ·  +")..#extra.."/8")
 end
 local function find()
  status:SetText(tr("Checking loaded auctions...","Revisando subastas cargadas..."))
  A.findUpgrades(db,byValue,function(reason,n)
   page=1
   lastPage=nil
   redraw()
   if reason=="ready" then
    if n==0 and #extra==8 then help:SetText(tr("All 8 slots pinned. Use /alc pin to remove one.","8 fijos. Usa /alc pin para quitar uno."))
    elseif n==0 then help:SetText(tr("No new upgrades found. Try another search or pin a pair.","Sin mejoras nuevas. Prueba otra búsqueda o fija una pareja.")) end
   elseif reason=="empty" then status:SetText(tr("Open an auction gear search first.","Primero busca equipo en la subasta."))
   else status:SetText(tr("Results changed. Try again.","Resultados modificados. Vuelve a intentarlo.")) end
  end,slotFilter,affordable and limit or nil)
 end
 button(tableView,tr("Find upgrades","Buscar mejoras"),294,4,182,find)
 status=label(f,14,31,462,false)
 local function sort(v) A.stopSearch() byValue=v page=1 redraw() end
 local score=button(tableView,"",14,54,147,function() sort(false) end)
 local value=button(tableView,"",171,54,147,function() sort(true) end)
 local function gold(c)
  if not c then return "—" end
  if c==0 then return tr("Owned","En bolsa") end
  return string.format("%.4f",c/10000):gsub("0+$",""):gsub("%.$","").."g"
 end
 local function coins(c)
  if not c then return tr("Unknown","Sin precio") end
  if c==0 then return tr("Owned","Propio") end
  c=math.floor(c+.5)
  local g,s,b=math.floor(c/10000),math.floor(c/100)%100,c%100
  local label=(g>0 and g.."g " or "")..(s>0 and s.."s " or "")..(b>0 and b.."c" or "")
  return (label:gsub(" $",""))
 end
 local preview,balance
 local pricePage=1
 local flip
 local function showPrices()
  flip.caption:SetText(pricePage==1 and "1 / 2  >" or "<  2 / 2")
  for i,e in ipairs(fields) do
   local show=e.link and math.ceil(i/8)==pricePage or false
   e:ClearFocus()
   e:SetShown(show)
   e.description:SetShown(show)
   e.preview:SetShown(show)
  end
 end
 flip=button(editor,"",350,4,125,function() pricePage=3-pricePage showPrices() end)
 local budgetRequested=false
 local function prices()
  budgetRequested=false
  A.stopSearch()
  pricePage=1
  local items=candidates(db)
  budget:SetText(limit and string.format("%.4f",limit/10000) or "")
  balance:SetText(preview(budget))
  tableView:Hide()
  editor:Show()
  updateTitle()
  for i,e in ipairs(fields) do
   local a=items[i]
   e.link=a and a.link or false
   e:SetShown(a~=nil)
   e.description:SetShown(a~=nil)
   if a then
    e.description:SetText((pinned[a.link] and tr("[Pin] ","[Fijo] ") or "")..a.item.name)
    e.original=a.price and string.format("%.4f",a.price/10000) or ""
    e:SetText(e.original)
    e.preview:SetText(preview(e))
   end
  end
  flip:SetShown(#items>8)
  showPrices()
  status:SetText(tr("Set a spending limit, then review prices. Apply saves until reload.","Fija un tope y revisa precios. Aplicar guarda hasta recargar."))
 end
 button(tableView,tr("Prices / Budget","Precios / Tope"),328,54,147,prices)
 label(tableView,16,89,252):SetText(tr("Item or pair","Objeto o pareja"))
 local change=label(tableView,274,89,91)
 change:SetJustifyH("RIGHT")
 change:SetText(tr("Vs. equipped","Cambio"))
 local cost=label(tableView,369,89,105)
 cost:SetJustifyH("RIGHT")
 cost:SetText(tr("Price","Precio"))
 for i=1,6 do
  local row=CreateFrame("Button",nil,tableView)
  row:SetPoint("TOPLEFT",12,-109-(i-1)*51)
  row:SetSize(468,49)
  row.bg=fill(row,"BACKGROUND",.12,.1,.08,1)
  local function lookup(second)
   local v=row.entry
   if not v then return end
   local candidate=v.a
   if second then candidate=v.b end
   if not candidate then return end
   local result=A.lookupAuction(candidate.item.name)
   if result=="searched" then help:SetText(tr("Search sent. Check the exact variant and buyout.","Busca la variante exacta y comprueba el precio."))
   elseif result=="filled" then help:SetText(tr("Press Enter in Browse. Check filters and variant.","Pulsa Intro en Buscar. Revisa filtros y variante."))
   elseif result=="busy" then help:SetText(tr("Finish the current auction action and retry.","Termina la acción actual y vuelve a intentarlo."))
   else help:SetText(tr("Open Auction House Buy or Browse first.","Abre Comprar o Buscar en la subasta.")) end
  end
  row.first=button(row,"AH",3,1,34,function() lookup(false) end)
  row.second=button(row,"AH",3,25,34,function() lookup(true) end)
  local function hint(b,second)
   b:SetScript("OnEnter",function(self)
    local v=row.entry
    local part=v and (second and v.b or v.a)
    if not part then return end
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText(part.item.name)
    GameTooltip:AddLine(tr("Search in DaylightUI Buy or fill the Browse search box. Check the exact variant.","Busca en DaylightUI o rellena el buscador de subastas. Verifica la variante."),1,.85,.55,true)
    GameTooltip:Show()
   end)
   b:SetScript("OnLeave",function() GameTooltip:Hide() end)
  end
  hint(row.first,false)
  hint(row.second,true)
  row.name1=label(row,42,6,217,true)
  row.name2=label(row,42,26,217)
  row.change=label(row,262,6,91,true)
  row.verdict=label(row,262,26,91)
  row.price=label(row,357,6,105)
  row.qualifier=label(row,357,26,105)
  row.qualifier:SetJustifyH("RIGHT")
  for _,cell in ipairs({row.change,row.verdict,row.price}) do cell:SetJustifyH("RIGHT") end
  row:SetScript("OnEnter",function(self)
   local v=self.entry
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
   GameTooltip:SetText(slotName(v.slot).." - "..v.a.item.name)
   GameTooltip:AddLine((pinned[v.a.link] and tr("[Pin] ","[Fijo] ") or "")..gold(v.ca),1,.85,.55)
   A.breakdown(GameTooltip,v.a.item)
   if v.b then
    GameTooltip:AddLine(v.b.item.name,1,1,1)
    GameTooltip:AddLine((pinned[v.b.link] and tr("[Pin] ","[Fijo] ") or "")..gold(v.cb),1,.85,.55)
    A.breakdown(GameTooltip,v.b.item)
   elseif v.slot==16 then GameTooltip:AddLine(A.handLabel(v.action),1,1,1) end
   GameTooltip:AddDoubleLine(tr("Equipped -> New","Actual -> Nuevo"),string.format("%.2f -> %.2f",v.total-v.gain,v.total))
   GameTooltip:AddDoubleLine(tr("Gain per gold","Mejora por oro"),A.goldLabel(v.ratio))
   GameTooltip:AddDoubleLine(tr("Total cost","Coste total"),(v.estimate and v.cost and "~" or "")..gold(v.cost))
   local why
   if v.gain<=0 then why=tr("Keep your gear. This adds no points.","Conserva tu equipo. No añade puntos.")
   elseif not v.cost then why=tr("Set a price to include this in a budget.","Añade un precio para incluirlo en el plan.")
   elseif limit and v.cost>limit then why=tr("Over budget by ","Supera el tope por ")..coins(v.cost-limit)
   elseif picks and picks[v] then why=limit and tr("Included in your best combined upgrade.","Incluido en tu mejor conjunto.") or tr("Best pick for this slot.","Mejor opción de esta ranura.")
   elseif limit then why=tr("Outside the highest-gain plan.","Fuera del plan de mayor mejora.")
   else why=tr("Compare with the gold pick for this slot.","Compara con la opción dorada de esta ranura.") end
   GameTooltip:AddLine(why,1,.82,0,true)
   GameTooltip:Show()
  end)
  row:SetScript("OnLeave",function() GameTooltip:Hide() end)
  lines[i]=row
 end
 local filtered,filterRows,filterBudget
 local function refilter()
  A.stopSearch()
  page=1
  lastPage=nil
  filterRows=nil
  redraw()
 end
 button(tableView,tr("Reset filters","Quitar filtros"),170,4,118,function()
  onlyUp,affordable,slotFilter=false,false,nil
  refilter()
 end)
 local upgrades=button(tableView,"",14,420,142,function() onlyUp=not onlyUp refilter() end)
 local affordableButton=button(tableView,"",161,420,158,function()
  if not limit then prices() budgetRequested=true return end
  affordable=not affordable
  refilter()
 end)
 local slotButton=button(tableView,"",324,420,151,function()
  local all=A.shopping(db,byValue)
  local following
  for _,v in ipairs(all) do
   if v.slot>(slotFilter or 0) and (not following or following>v.slot) then following=v.slot end
  end
  slotFilter=following
  refilter()
 end)
 help=label(tableView,15,446,460)
 help:SetWordWrap(true)
 local pager=label(tableView,200,468,100,true)
 pager:SetJustifyH("CENTER")
 local pages=1
 local function turn(n) page=(page-1+n)%pages+1 redraw() end
 local prevButton=button(tableView,tr("Previous","Anterior"),14,461,142,function() turn(-1) end)
 local nextButton=button(tableView,tr("Next","Siguiente"),334,461,142,function() turn(1) end)
 button(tableView,tr("Back to comparison","Volver a comparar"),14,498,264,compare)
 if guide then button(tableView,tr("Shop guide","Guía de compra"),286,498,190,guide) end
 local empty=label(tableView,23,143,440,true)
 empty:SetWordWrap(true)
 local note=label(editor,16,91,456)
 label(editor,15,129,208,true):SetText(tr("2. Item","2. Objeto"))
 label(editor,229,129,110,true):SetText(tr("Coin value","Equivalencia"))
 label(editor,352,129,121,true):SetText(tr("Price in gold","Precio en oro"))
 preview=function(e)
  local n=money(e:GetText() or "")
  if n==false then return tr("Invalid","No válido") end
  if e==budget then
   if not n then return tr("No limit","Sin límite") end
   if n==0 then return tr("Owned only","Solo propios") end
  end
  return coins(n)
 end
 note:SetWordWrap(true)
 note:SetText(tr("Item prices in gold. Enter 0 for gear you own. Leave unknown prices blank. Example 3.4498 = 3g 44s 98c.","Precios en oro. Escribe 0 si ya tienes el objeto. Deja en blanco los precios desconocidos. Ejemplo 3,4498 = 3g 44s 98c."))
 for i=1,16 do
  local e=CreateFrame("EditBox",nil,editor)
  local y=149+((i-1)%8)*39
  e.description=label(editor,15,y+6,208,true)
  e.preview=label(editor,229,y+6,118)
  e:SetScript("OnTextChanged",function(self) self.preview:SetText(preview(self)) end)
  e:SetScript("OnEnter",function(self)
   if self.link then GameTooltip:SetOwner(self,"ANCHOR_RIGHT") GameTooltip:SetHyperlink(self.link) GameTooltip:Show() end
  end)
  e:SetScript("OnLeave",function() GameTooltip:Hide() end)
  e:SetSize(123,26)
  e:SetPoint("TOPLEFT",352,-y)
  e:SetFontObject(GameFontHighlight)
  e:SetAutoFocus(false)
  e:SetMaxLetters(13)
  e:SetJustifyH("CENTER")
  fill(e,"BACKGROUND",.21,.17,.12,1)
  e:SetScript("OnEditFocusGained",function(self) self:HighlightText() end)
  e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
  fields[i]=e
 end
 budget=CreateFrame("EditBox",nil,editor)
 budget:SetSize(150,25)
 budget:SetPoint("TOPLEFT",324,-55)
 balance=label(editor,198,61,124)
 budget:SetScript("OnTextChanged",function(self) balance:SetText(preview(self)) end)
 budget:SetFontObject(GameFontHighlight)
 budget:SetAutoFocus(false)
 budget:SetJustifyH("CENTER")
 budget:SetMaxLetters(13)
 fill(budget,"BACKGROUND",.21,.17,.12,1)
 budget:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
 label(editor,15,61,182,true):SetText(tr("1. Total budget (gold)","1. Tope total (oro)"))
 local function closeEditor()
  lastPage=nil
  budget:ClearFocus()
  for _,e in ipairs(fields) do e:ClearFocus() end
  editor:Hide()
  tableView:Show()
 end
 button(editor,tr("Cancel","Cancelar"),14,475,200,function() closeEditor() redraw() end)
 button(editor,tr("Apply","Aplicar"),274,475,200,function()
  local amount=money(budget:GetText())
  if amount==false then
   status:SetText(tr("Invalid budget. Enter gold with up to four decimals.","Presupuesto no válido. Usa hasta cuatro decimales."))
   budget:SetFocus()
   return
  end
  local old=quotes
  quotes={}
  for link,q in pairs(old) do quotes[link]=q end
  for i,e in ipairs(fields) do
   if e.link and e:GetText()~=e.original and not A.setQuote(e.link,e:GetText()) then
    quotes=old
    status:SetText(tr("Enter 0 to 99999999 gold, up to four decimals.","Usa de 0 a 99999999 de oro con hasta cuatro decimales."))
    pricePage=math.ceil(i/8)
    showPrices()
    e:SetFocus()
    return
   end
  end
  limit=amount
  if not limit then affordable=false elseif budgetRequested then affordable=true filterRows=nil end
  closeEditor()
  redraw()
 end)
 local function quality(field,item)
  local color=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[item.quality]
  if color then field:SetTextColor(color.r,color.g,color.b)
  else field:SetTextColor(.933,.914,.875) end
 end
 redraw=function()
  if not f:IsShown() or editor:IsShown() then return end
  local results,best,deal,items,pending=A.shopping(db,byValue)
  if onlyUp or affordable or slotFilter then
   if results~=filterRows or limit~=filterBudget then
    filterRows,filterBudget=results,limit
    filtered={}
    for _,v in ipairs(results) do
     if (not onlyUp or v.gain>0) and (not affordable or (v.cost and v.cost<=limit)) and
       (not slotFilter or v.slot==slotFilter) then filtered[#filtered+1]=v end
    end
   end
   results=filtered
   best,deal=nil,nil
   for _,v in ipairs(results) do
    if v.gain>0 then best=v if v.ratio then deal=v break end end
   end
  end
  -- Unchanged data already has its labels, colors and budget picks on screen.
  if lastPage==page and lastRows==results and limit==lastLimit then return end
  lastPage=nil
  updateTitle()
  upgrades.caption:SetText((onlyUp and "> " or "")..tr("Upgrades only","Solo mejoras"))
  affordableButton.caption:SetText((affordable and "> " or "")..tr("Within budget","Dentro del tope"))
  slotButton.caption:SetText(slotFilter and "> "..slotName(slotFilter) or tr("All slots","Todas las ranuras"))
  empty:SetShown(#results==0)
  if #results==0 then
   local reason
   if (onlyUp or affordable or slotFilter) and #filterRows>0 then
    reason=tr("No matches. Use Reset filters to see all options.","Sin resultados. Pulsa Quitar filtros para ver todo.")
   elseif pending then
    reason=tr("Equipped score unavailable. Check equipped stats and reopen Shop once item data loads.","Falta la puntuación del equipo. Revisa sus estadísticas y vuelve a abrir Compra al cargar los datos.")
   elseif #items==0 then
    reason=tr("No gear loaded. Search for gear at auction and click Find upgrades, or use /alc pin on a hovered item.","Busca equipo en subasta y pulsa Buscar mejoras o usa /alc pin sobre un objeto.")
   else
    reason=tr("Check level, proficiency and stats. Choose gear different from what you wear. An off-hand needs a compatible weapon.","Revisa nivel, competencia y atributos. Añade equipo distinto al actual. Un complemento necesita un arma compatible.")
   end
   empty:SetText(reason.."\n\n"..tr("1. Return to Compare. Add gear for any supported slot.\n\n2. At auction, hover a listing and press a key bound to /alc add.\n\n3. Open /alc shop again. Prices are optional for scores.","1. Vuelve a Comparar. Añade equipo de cualquier ranura compatible.\n\n2. En subasta, apunta a una oferta y pulsa la tecla de la macro /alc add.\n\n3. Abre /alc shop. Los precios son opcionales."))
  end
  score.caption:SetText((not byValue and "> " or "")..tr("Best gain","Mayor mejora"))
  value.caption:SetText((byValue and "> " or "")..tr("Up/Gold","Mej/Oro"))
  local pick=best
  if byValue then pick=deal end
  pages=math.max(1,math.ceil(#results/6))
  page=math.min(page,pages)
  pager:SetText(page.." / "..pages)
  prevButton:SetShown(pages>1)
  nextButton:SetShown(pages>1)
  pager:SetShown(pages>1)
  local summary
  if pending then summary=tr("Waiting for equipped scores.","Esperando datos del equipo.")
  elseif #results==0 and (onlyUp or affordable or slotFilter) then summary=tr("No matching options. Check your filters.","Sin opciones. Revisa los filtros.")
  elseif #results==0 then summary=tr("Add gear or find upgrades at the Auction House.","Añade equipo o busca mejoras en subasta.")
  elseif not best then summary=tr("Keep your gear. Nothing here scores higher.","Conserva tu equipo. Nada aquí lo mejora.")
  elseif not pick then summary=tr("Upgrades found. Add prices to compare value.","Hay mejoras. Añade precios para comparar su valor.")
  else summary=byValue and tr("Gold rows give the best gain per gold for each slot.","Dorado indica la mejor mejora por oro en cada ranura.") or tr("Gold rows give the biggest upgrade for each slot.","Dorado indica la mayor mejora por ranura.") end
  status:SetText(summary)
  if results~=lastRows or limit~=lastLimit then
   picks,gain,spent=A.plan(results,limit,byValue)
   lastRows,lastLimit=results,limit
  end
  if limit and #results>0 then
   local approx=""
   for v in pairs(picks) do if v.estimate then approx="~" end end
   if gain>0 then
    local plan=(pending and tr("Partial ","Parcial ") or "").."Plan "..approx..coins(spent).." / "..coins(limit).."    "..A.upgradeLabel(gain)..tr(" points"," puntos")
    local left=limit-spent
    status:SetText(plan..tr("    Left ","    Quedan ")..approx..(left==0 and "0g" or coins(left)))
    if status.IsTruncated and status:IsTruncated() then status:SetText(plan) end
   elseif best and not pending then
    status:SetText(tr("No priced upgrade fits your budget.","No hay mejoras con precio dentro del presupuesto."))
   end
  end
  for i,row in ipairs(lines) do
   local v=results[(page-1)*6+i]
   row.entry=v
   row:SetShown(v~=nil)
   if v then
    row.second:SetShown(v.b~=nil)
    local win=picks[v]
    row.bg:SetColorTexture(win and .204 or .098,win and .176 or .098,win and .125 or .090,1)
    quality(row.name1,v.a.item)
    if v.b then quality(row.name2,v.b.item) else row.name2:SetTextColor(.776,.741,.678) end
    row.name1:SetText(v.a.item.name)
    row.name2:SetText(v.b and "+ "..v.b.item.name or (v.slot==16 and A.handLabel(v.action) or slotName(v.slot)))
    row.change:SetText(v.gain==0 and tr("Same","Igual") or A.upgradeLabel(v.gain))
    local over=limit and v.cost and v.cost>limit and v.gain>0
    if win then row.verdict:SetTextColor(.961,.831,.525)
    elseif over or v.gain<0 then row.verdict:SetTextColor(.953,.671,.624)
    elseif v.gain>0 then row.verdict:SetTextColor(.651,.945,.627)
    else row.verdict:SetTextColor(.776,.741,.678) end
    row.qualifier:SetText(v.cost and v.cost>0 and (v.estimate and tr("Estimated","Estimado") or tr("Price","Precio")) or "")
    row.verdict:SetText(over and tr("Over cap","Supera el tope") or win and (limit and tr("In plan","En plan") or tr("Best pick","Mejor")) or
     v.gain>0 and tr("Upgrade","Mejora") or v.gain<0 and tr("Worse","Peor") or "")
    row.price:SetText((v.estimate and v.cost and "~" or "")..coins(v.cost))
   end
  end
  help:SetText(tr("Hover for scores. AH searches an item. ~ estimate. > filter.","Pasa el cursor para ver puntos. AH busca. ~ estimado. > filtro."))
  lastPage=page
 end
 f.open=function(data)
  db=data page=1 closeEditor() f:Show() redraw()
  if #extra==0 and A.loadedRows() then find() end
 end
 f.editing=function() return editor:IsShown() end
 f.update=redraw
 f:SetScript("OnHide",function() A.stopSearch() lastRows,picks=nil,nil closeEditor() end)
 return f
end
