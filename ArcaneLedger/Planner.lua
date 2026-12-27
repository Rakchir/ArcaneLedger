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
function A.dropQuote(link)
 cache=nil
 if link then quotes[link]=nil else quotes={} end
end
function A.setQuote(link,value)
 local s=value:match("^%s*(.-)%s*$"):gsub(",",".")
 if s=="" then quotes[link]=nil return true end
 if not s:match("^%d+%.?%d*$") or s:match("%.%d%d%d%d%d") or tonumber(s)>99999999 then return false end
 quotes[link]={price=math.floor(tonumber(s)*10000+.5),manual=true}
 return true
end
local function candidates(db)
 local list={}
 local function append(link)
  if not link then return end
  local item=A.item(link)
  local slots=item and A.gearSlots[item.slot]
  if not slots or (slots[1]~=16 and slots[1]~=17) then return end
  local q=quotes[link]
  list[#list+1]={item=item,link=link,price=q and q.price,estimate=q and q.estimate,manual=q and q.manual}
 end
 for _,link in ipairs(db.links) do append(link) append(db.partners[link]) end
 return list
end
local function order(results,byValue)
 table.sort(results,function(a,b)
  if byValue and a.ratio~=b.ratio then return (a.ratio or -math.huge)>(b.ratio or -math.huge) end
  if a.total~=b.total then return a.total>b.total end
  if a.cost~=b.cost then return (a.cost or math.huge)<(b.cost or math.huge) end
  return a.index<b.index
 end)
end
local function unchanged(list,previous)
 if #list~=#previous then return false end
 for i,a in ipairs(list) do
  local b=previous[i]
  if a.link~=b.link or a.item~=b.item or a.price~=b.price or
     a.estimate~=b.estimate or a.manual~=b.manual then return false end
 end
 return true
end
-- Keep just the current selection and two sort orders. Never reuse pending scores.
function A.shopping(db,byValue)
 local list=candidates(db)
 local main,off=GetInventoryItemLink("player",16),GetInventoryItemLink("player",17)
 local level,dual=A.playerLevel(),CanDualWield and CanDualWield()
 local mode=byValue and "value" or "score"
 if cache and cache.weights==A.activeWeights and cache.rev==A.itemRevision and
    cache.level==level and cache.dual==dual and cache.main==main and cache.off==off and
    unchanged(list,cache.list) then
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
 local pending=false
 local results={}
 local best,deal
 local function insert(a,b,total,gain,action)
  if not total or not gain then return end
  local cost=a.price
  if b then cost=cost and b.price and cost+b.price end
  local ratio=A.perGold(gain,cost)
  local entry={action=action,a=a,b=b,total=total,gain=gain,cost=cost,ratio=ratio,
   estimate=a.estimate or (b and b.estimate),index=#results+1}
  results[#results+1]=entry
  if gain>0 and (not best or total>best.total or
   (total==best.total and (cost or math.huge)<(best.cost or math.huge))) then best=entry end
  if gain>0 and ratio and (not deal or ratio>deal.ratio) then deal=entry end
 end
 for i,a in ipairs(list) do
  if next(a.item.stats) then
   local delta,waiting,action,_,after=A.upgrade(a.item,A.points(a.item,A.activeWeights))
   -- A flexible weapon already worn cannot also fill the other hand without a second copy.
   pending=pending or waiting
   local worn=a.link==main or a.link==off
   if not worn then insert(a,nil,after,delta,action) end
   for j=i+1,#list do
    local b=list[j]
    local total,loading,before,gain=A.previewPair(a.item,b.item)
    pending=pending or loading
    insert(a,b,total,gain,action)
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

function A.makePlanner(F,text,button,fill,tr,compare,guide)
 local f=CreateFrame("Frame",nil,F)
 f:Hide()
 f:SetPoint("TOPLEFT",5,-28)
 f:SetPoint("BOTTOMRIGHT",-5,5)
 f:SetFrameLevel(F:GetFrameLevel()+30)
 f:EnableMouse(true)
 fill(f,"BACKGROUND",.065,.052,.043,1)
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
 local lines,fields={},{}
 local redraw
 label(f,14,10,460,true):SetText(tr("Weapon shopping planner","Plan de compra de armas"))
 local status=label(f,14,31,462,false)
 local function sort(v) byValue=v page=1 redraw() end
 local score=button(tableView,"",14,54,147,function() sort(false) end)
 local value=button(tableView,"",171,54,147,function() sort(true) end)
 local function gold(c)
  if not c then return "—" end
  if c==0 then return tr("Owned","En bolsa") end
  return string.format("%.4f",c/10000):gsub("0+$",""):gsub("%.$","").."g"
 end
 local function prices()
  local items=candidates(db)
  tableView:Hide()
  editor:Show()
  for i,e in ipairs(fields) do
   local a=items[i]
   e.link=a and a.link or false
   e:SetShown(a~=nil)
   e.description:SetShown(a~=nil)
   if a then
    e.description:SetText(a.item.name)
    e.original=a.price and string.format("%.4f",a.price/10000) or ""
    e:SetText(e.original)
   end
  end
  status:SetText(tr("Gold per item. Enter 0 for owned gear. Blank means unknown.","Oro por objeto. Usa 0 si ya lo tienes. Vacío si no sabes el precio."))
 end
 button(tableView,tr("Prices","Precios"),328,54,147,prices)
 for i,h in ipairs({tr("Item or set","Objeto o conjunto"),tr("Score","Puntos"),tr("Gain","Mejora"),tr("Cost","Coste"),tr("Up/Gold","Mej/Oro")}) do
  local col=label(tableView,({14,201,262,325,411})[i],89,({185,57,60,82,66})[i])
  if i>1 then col:SetJustifyH("RIGHT") end
  col:SetText(h)
 end
 for i=1,6 do
  local row=CreateFrame("Button",nil,tableView)
  row:SetPoint("TOPLEFT",12,-109-(i-1)*51)
  row:SetSize(468,49)
  row.bg=fill(row,"BACKGROUND",.12,.1,.08,1)
  row.name1=label(row,4,6,182,true)
  row.name2=label(row,4,26,182)
  row.nums={}
  for k,x in ipairs({189,250,313,399}) do
   local cell=label(row,x,17,({57,60,82,66})[k])
   cell:SetJustifyH("RIGHT")
   row.nums[k]=cell
  end
  row:SetScript("OnEnter",function(self)
   local v=self.entry
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
   GameTooltip:SetText(v.a.item.name)
   GameTooltip:AddLine(gold(v.a.price),1,.85,.55)
   if v.b then
    GameTooltip:AddLine(v.b.item.name,1,1,1)
    GameTooltip:AddLine(gold(v.b.price),1,.85,.55)
   else GameTooltip:AddLine(A.handLabel(v.action),1,1,1) end
   GameTooltip:AddLine(string.format("%.2f -> %.2f",v.total-v.gain,v.total),1,1,1)
   GameTooltip:Show()
  end)
  row:SetScript("OnLeave",function() GameTooltip:Hide() end)
  lines[i]=row
 end
 local help=label(tableView,15,424,460)
 help:SetWordWrap(true)
 local pager=label(tableView,200,468,100,true)
 pager:SetJustifyH("CENTER")
 local pages=1
 local function turn(n) page=(page-1+n)%pages+1 redraw() end
 button(tableView,tr("Previous","Anterior"),14,461,142,function() turn(-1) end)
 button(tableView,tr("Next","Siguiente"),334,461,142,function() turn(1) end)
 button(tableView,tr("Back to comparison","Volver a comparar"),14,498,264,compare)
 if guide then button(tableView,tr("Shop guide","Guía de compra"),286,498,190,guide) end
 local empty=label(tableView,23,143,440,true)
 empty:SetWordWrap(true)
 local note=label(editor,16,58,454)
 note:SetWordWrap(true)
 note:SetText(tr("Use decimal gold, e.g. 1.5025 for 1g 50s 25c. Prices last until reload. Verify exact buyouts before buying.","Usa oro decimal, por ejemplo 1,5025. Los precios duran hasta recargar. Verifica las ofertas antes de comprar."))
 for i=1,8 do
  local e=CreateFrame("EditBox",nil,editor)
  local y=104+(i-1)*43
  e.description=label(editor,15,y+6,302,true)
  e:SetSize(150,26)
  e:SetPoint("TOPLEFT",324,-y)
  e:SetFontObject(GameFontHighlight)
  e:SetAutoFocus(false)
  e:SetMaxLetters(13)
  e:SetJustifyH("CENTER")
  fill(e,"BACKGROUND",.21,.17,.12,1)
  e:SetScript("OnEditFocusGained",function(self) self:HighlightText() end)
  e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
  fields[i]=e
 end
 local function closeEditor()
  for _,e in ipairs(fields) do e:ClearFocus() end
  editor:Hide()
  tableView:Show()
 end
 button(editor,tr("Cancel","Cancelar"),14,475,200,function() closeEditor() redraw() end)
 button(editor,tr("Apply","Aplicar"),274,475,200,function()
  local old=quotes
  quotes={}
  for link,q in pairs(old) do quotes[link]=q end
  for _,e in ipairs(fields) do
   if e.link and e:GetText()~=e.original and not A.setQuote(e.link,e:GetText()) then
    quotes=old
    status:SetText(tr("Enter 0 to 99999999 gold, up to four decimals.","Usa de 0 a 99999999 de oro con hasta cuatro decimales."))
    e:SetFocus()
    return
   end
  end
  closeEditor()
  redraw()
 end)
 redraw=function()
  if not f:IsShown() or editor:IsShown() then return end
  local results,best,deal,items,pending=A.shopping(db,byValue)
  empty:SetShown(#results==0)
  if #results==0 then
   local reason
   if pending then
    reason=tr("Equipped weapon score unavailable. Check equipped stats and reopen Shop once item data loads.","Falta la puntuación del equipo. Revisa sus estadísticas y vuelve a abrir Compra al cargar los datos.")
   elseif #items==0 then
    reason=tr("No hand weapons loaded. Wands and ranged gear use Compare only.","Sin armas de mano cargadas. Usa Comparar para varitas y armas a distancia.")
   else
    reason=tr("No valid swap yet. Check level and proficiency. An equipped weapon alone is not a purchase. Pair an off-hand with a usable one-hander.","Sin cambio válido. Revisa nivel y competencia. Añade un arma distinta de la equipada. Combina un complemento con un arma de una mano.")
   end
   empty:SetText(reason.."\n\n"..tr("1. Return to Compare. Add a different staff or a one-handed weapon and an off-hand.\n\n2. At auction, hover a listing and press a key bound to /alc add.\n\n3. Open /alc shop again. Prices are optional for scores.","1. Vuelve a Comparar. Añade otro bastón o un arma de una mano y un complemento.\n\n2. En subasta, apunta a una oferta y pulsa la tecla de la macro /alc add.\n\n3. Abre /alc shop. Los precios son opcionales."))
  end
  score.caption:SetText((not byValue and "> " or "")..tr("Best score","Puntuación"))
  value.caption:SetText((byValue and "> " or "")..tr("Up/Gold","Mej/Oro"))
  local pick=best
  if byValue then pick=deal end
  pages=math.max(1,math.ceil(#results/6))
  page=math.min(page,pages)
  pager:SetText(page.." / "..pages)
  status:SetText(pending and tr("Waiting for equipped weapon scores.","Esperando datos del equipo.") or #items==0 and tr("Add weapons to Compare with /alc add first.","Primero añade armas con /alc add.") or
   #results==0 and tr("No eligible set. Add a compatible weapon and check item data.","Sin conjunto válido. Añade un arma compatible y revisa los datos.") or
   not pick and (byValue and tr("No priced upgrade. Check Prices.","Sin mejora con precio. Revisa Precios.") or tr("Keep equipped gear. No scored gain.","Conserva tu equipo. No hay mejora.")) or
   tr("Gold highlights the recommended upgrade.","El dorado marca la mejora recomendada."))
  for i,row in ipairs(lines) do
   local v=results[(page-1)*6+i]
   row.entry=v
   row:SetShown(v~=nil)
   if v then
    local win=v==pick
    row.bg:SetColorTexture(win and .29 or .12,win and .20 or .1,.07,1)
    row.name1:SetText(v.a.item.name)
    row.name2:SetText(v.b and "+ "..v.b.item.name or A.handLabel(v.action))
    row.nums[1]:SetText(string.format("%.2f",v.total))
    row.nums[2]:SetText(A.upgradeLabel(v.gain))
    row.nums[3]:SetText((v.estimate and v.cost and "~" or "")..gold(v.cost))
    row.nums[4]:SetText(A.goldLabel(v.ratio))
   end
  end
  help:SetText(tr("~ Group price. Verify buyouts. Use Prices for missing amounts or owned items. Only selected weapons and equipped hands are considered.","~ Precio de grupo. Verifica las ofertas. Edita importes en Precios. Solo se usan las armas seleccionadas y equipadas."))
 end
 f.open=function(data) db=data page=1 closeEditor() f:Show() redraw() end
 f.update=redraw
 f:SetScript("OnHide",closeEditor)
 return f
end
