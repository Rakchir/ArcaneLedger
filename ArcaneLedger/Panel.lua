local _, A = ...
local L=A.L
local handle
local function build()
local db
local function tr(en,es) return A.spanish and es or en end
local F=CreateFrame("Frame","ArcaneLedgerPanel",UIParent)
F:Hide()
local function fill(parent,layer,r,g,b,a)
 local tex=parent:CreateTexture(nil,layer)
 tex:SetAllPoints(parent)
 tex:SetColorTexture(r,g,b,a)
 return tex
end
fill(F,"BACKGROUND",.063,.059,.055,.98)
local rim=F:CreateTexture(nil,"BORDER")
rim:SetPoint("TOPLEFT",0,0)
rim:SetPoint("BOTTOMRIGHT",0,0)
rim:SetTexture([[Interface\DialogFrame\UI-DialogBox-Background]])
local header=F:CreateTexture(nil,"ARTWORK")
header:SetPoint("TOPLEFT",2,-2)
header:SetPoint("TOPRIGHT",-2,-2)
header:SetHeight(27)
header:SetColorTexture(.188,.157,.118,1)
F:SetSize(502,570)
F:SetPoint("CENTER",UIParent,"CENTER",0,0)
F:SetFrameStrata("DIALOG")
F:SetClampedToScreen(true)
F:SetClampRectInsets(-12,48,14,-6)
-- Keep the ornamental edge outside the working area.
local trim=CreateFrame("Frame",nil,F,BackdropTemplateMixin and "BackdropTemplate" or nil)
trim:SetPoint("TOPLEFT",-9,9)
trim:SetPoint("BOTTOMRIGHT",9,-9)
if trim.SetBackdrop then
 trim:SetBackdrop({edgeFile=[[Interface\DialogFrame\UI-DialogBox-Border]],edgeSize=24})
 trim:SetBackdropBorderColor(1,.78,.47,1)
end
local seal=CreateFrame("Frame",nil,F)
-- Above content pages (+30), below the full-window weight editor (+35).
seal:SetFrameLevel(F:GetFrameLevel()+34)
seal:EnableMouse(false)
seal:SetSize(44,44)
seal:SetPoint("TOPLEFT",-8,10)
local book=seal:CreateTexture(nil,"ARTWORK")
book:SetAllPoints()
book:SetTexture([[Interface\Icons\INV_Misc_Book_09]])
if SetPortraitToTexture then SetPortraitToTexture(book,[[Interface\Icons\INV_Misc_Book_09]]) end
local ring=seal:CreateTexture(nil,"OVERLAY")
ring:SetPoint("CENTER")
ring:SetSize(60,60)
ring:SetTexture([[Interface\Minimap\MiniMap-TrackingBorder]])
ring:SetTexCoord(0,.625,0,.625)
ring:SetVertexColor(1,.82,.53)
F:EnableMouse(true)
F:SetMovable(true)
F:RegisterForDrag("LeftButton")
F:SetScript("OnDragStart",function(self) self:StartMoving() end)
F:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
F:Hide()
if UISpecialFrames then table.insert(UISpecialFrames,"ArcaneLedgerPanel") end
local function text(parent,font,x,y,width)
 local t=parent:CreateFontString(nil,"OVERLAY",font)
 t:SetPoint("TOPLEFT",x,-y)
 t:SetWidth(width)
 if font=="GameFontHighlightSmall" then t:SetTextColor(.776,.741,.678)
 elseif font=="GameFontHighlight" then t:SetTextColor(.933,.914,.875)
 else t:SetTextColor(.961,.831,.525) end
 t:SetJustifyH("LEFT")
 t:SetWordWrap(false)
 return t
end
local function button(parent,label,x,y,width,fn)
 local b=CreateFrame("Button",nil,parent)
 b:SetSize(width,24)
 b:SetPoint("TOPLEFT",x,-y)
 -- Crop the padded 256 x 32 Classic button texture.
 fill(b,"BACKGROUND",.62,.45,.21,1)
 local inner=b:CreateTexture(nil,"BORDER")
 inner:SetPoint("TOPLEFT",1,-1)
 inner:SetPoint("BOTTOMRIGHT",-1,1)
 inner:SetTexture([[Interface\Buttons\UI-Panel-Button-Up]])
 inner:SetTexCoord(0,.625,0,.6875)
 local hot=fill(b,"HIGHLIGHT",1,.78,.28,.2)
 local caption=b:CreateFontString(nil,"OVERLAY","GameFontNormal")
 caption:SetPoint("CENTER",0,0)
 caption:SetWidth(width-6)
 caption:SetJustifyH("CENTER")
 caption:SetWordWrap(false)
 caption:SetTextColor(1,.878,.651)
 caption:SetText(label)
 b.caption=caption
 b:RegisterForClicks("LeftButtonUp")
 b:SetScript("OnClick",fn)
 return b
end
-- Use the client skin and fonts so the panel follows the installed UI.
local title=text(F,"GameFontNormal",44,9,322)
title:SetJustifyH("CENTER")
button(F,"X",463,4,32,function() F:Hide() end)
title:SetText("Arcane Ledger   |cffe2bf86"..tr("Gear comparison","Comparar equipo").."|r")
local classIcon=F:CreateTexture(nil,"ARTWORK")
classIcon:SetSize(24,24)
classIcon:SetPoint("TOPLEFT",18,-58)
classIcon:SetTexture([[Interface\Glues\CharacterCreate\UI-CharacterCreate-Classes]])
local function slotFrame(parent)
 local edge=parent:CreateTexture(nil,"OVERLAY")
 edge:SetTexture([[Interface\Buttons\UI-Quickslot2]])
 edge:SetPoint("CENTER",parent.icon,"CENTER",0,0)
 edge:SetSize(70,70)
 return edge
end
local qualityColors={
 [0]={.62,.62,.62},[1]={1,1,1},[2]={.12,1,0},[3]={0,.44,.87},
 [4]={.64,.21,.93},[5]={1,.5,0},[6]={.9,.8,.5},[7]={0,.8,1}
}
local function qualityRGB(q)
 local c=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
 if c then return c.r,c.g,c.b end
 local rgb=qualityColors[q] or qualityColors[1]
 return rgb[1],rgb[2],rgb[3]
end
local summary=F:CreateTexture(nil,"ARTWORK")
summary:SetPoint("TOPLEFT",17,-477)
summary:SetSize(468,45)
summary:SetColorTexture(.188,.157,.118,1)
local notice=text(F,"GameFontHighlightSmall",19,160,466)
local result=text(F,"GameFontNormal",26,482,452)
local hint=text(F,"GameFontHighlightSmall",26,502,452)
hint:SetText(L("Estimated scores. Hover a row for details. Procs and set effects excluded."))
local rows={}
local info=(C_Item and C_Item.GetItemInfo) or GetItemInfo
local readItem=A.item
local refresh,add
local popup=CreateFrame("Frame",nil,F)
popup:SetFrameStrata("FULLSCREEN_DIALOG")
popup:SetFrameLevel(F:GetFrameLevel()+20)
popup:EnableMouse(true)
popup:Hide()
fill(popup,"BACKGROUND",.06,.05,.042,1)
local choices={}
local active
local function dismiss()
 popup:Hide()
 active=nil
end
F:SetScript("OnHide",dismiss)
F:SetScript("OnMouseDown",dismiss)
local function menu(anchor,kind,list,width,up,selectChoice,page)
 if active==kind and popup:IsShown() and not page then dismiss() return end
 active=kind
 page=page or 1
 local pages=math.max(1,math.ceil(#list/9))
 local first=(page-1)*9+1
 local shown=math.min(9,#list-first+1)
 popup:ClearAllPoints()
 if kind=="inventory" then
  popup:SetClampedToScreen(true)
  local left=F.GetLeft and F:GetLeft()
  if left and left>=width+6 then popup:SetPoint("TOPRIGHT",F,"TOPLEFT",-6,-48)
  else popup:SetPoint("TOPLEFT",F,"TOPRIGHT",6,-48) end
 else
 popup:SetPoint(up and "BOTTOMLEFT" or "TOPLEFT",anchor,up and "TOPLEFT" or "BOTTOMLEFT",0,up and 3 or -3)
 end
 popup:SetSize(width,shown*27+8+(pages>1 and 28 or 0))
 for _,b in ipairs(choices) do b:Hide() end
 local function entry(n,label,x,y,w,fn)
  local b=choices[n]
  if not b then
   b=button(popup,"",0,0,w,fn)
   choices[n]=b
  end
  b:ClearAllPoints()
  b:SetPoint("TOPLEFT",x,-y)
  b:SetSize(w,25)
  b.caption:SetWidth(w-12)
  b.caption:SetTextColor(1,.878,.651)
  b.caption:SetText(label)
  b:SetScript("OnClick",fn)
  local item=kind=="inventory" and n<=shown and list[first+n-1]
  if item then
   if not rawget(b,"pickerIcon") then
    b.pickerIcon=b:CreateTexture(nil,"ARTWORK")
    b.pickerIcon:SetSize(21,21)
    b.pickerIcon:SetPoint("LEFT",4,0)
    b.source=text(b,"GameFontHighlightSmall",w-91,6,86)
    b.source:SetJustifyH("RIGHT")
   end
   b.pickerIcon:SetTexture(item.icon or 134400)
   b.pickerIcon:Show()
   b.source:SetText(item.source)
   b.source:Show()
   b.caption:ClearAllPoints()
   b.caption:SetPoint("LEFT",30,0)
   b.caption:SetWidth(w-126)
   b.caption:SetJustifyH("LEFT")
   b.caption:SetTextColor(qualityRGB(item.quality))
  elseif rawget(b,"pickerIcon") then
   b.pickerIcon:Hide()
   b.source:Hide()
   b.caption:ClearAllPoints()
   b.caption:SetPoint("CENTER",0,0)
   b.caption:SetJustifyH("CENTER")
   b.caption:SetTextColor(1,.82,0)
  end
  b:Show()
 end
 for n=1,shown do
  local idx=first+n-1
  entry(n,L(list[idx].name),4,4+(n-1)*27,width-8,function()
   dismiss()
   selectChoice(idx)
  end)
 end
 if pages>1 then
  local function turn(step)
   menu(anchor,kind,list,width,up,selectChoice,(page-1+step)%pages+1)
  end
  entry(10,L("Previous"),4,4+shown*27,140,function() turn(-1) end)
  entry(11,L("Next (")..page.."/"..pages..")",148,4+shown*27,width-152,function() turn(1) end)
 end
 popup:Show()
end
local function selector(label,x,width,kind)
 text(F,"GameFontNormalSmall",x,39,width):SetText(label)
 local b=button(F,"",x,58,width,function(self)
  local list=kind=="class" and A.classes or A.classes[db.class].specs
  menu(self,kind,list,width,false,function(i)
   db.auto=false
   if kind=="class" then
    if db.class~=i then db.class=i db.spec=1 end
   else db.spec=i end
   refresh()
  end)
 end)
 b.caption:ClearAllPoints()
 b.caption:SetPoint("LEFT",9,0)
 b.caption:SetWidth(width-32)
 b.caption:SetJustifyH("LEFT")
 local arrow=b:CreateTexture(nil,"ARTWORK")
 arrow:SetPoint("RIGHT",-3,0)
 arrow:SetSize(21,21)
 arrow:SetTexture([[Interface\ChatFrame\UI-ChatIcon-ScrollDown-Up]])
 return b
end
local classButton=selector(L("Class"),48,141,"class")
local specButton=selector(L("Specialization"),195,166,"spec")
specButton:SetScript("OnEnter",function(self)
 GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
 GameTooltip:SetText(A.detectionStatus(db))
 GameTooltip:AddLine(A.milestones(db),1,1,1,true)
 GameTooltip:AddLine("/alc auto on | off   /alc talents   /alc levels",1,1,1,true)
 GameTooltip:Show()
end)
specButton:SetScript("OnLeave",function() GameTooltip:Hide() end)
local function playerClass()
 local _,token=UnitClass("player")
 for i,c in ipairs(A.classes) do if token==c.name:upper() then return i end end
 return 1
end
button(F,L("My class"),367,58,117,function() db.auto=false local i=playerClass() if db.class~=i then db.class=i db.spec=1 end refresh() end)
for i=1,4 do
 local index=i
 local r=CreateFrame("Button",nil,F)
 rows[i]=r
 r:SetSize(468,70)
 r:SetPoint("TOPLEFT",17,-181-(i-1)*74)
 local bg=r:CreateTexture(nil,"BACKGROUND")
 bg:SetAllPoints()
 bg:SetColorTexture(.045,.042,.035,.88)
 r.bg=bg
 r.bar=r:CreateTexture(nil,"ARTWORK")
 r.bar:SetPoint("BOTTOMLEFT",66,6)
 r.bar:SetHeight(5)
 r.bar:SetColorTexture(.58,.53,.44,1)
 r.number=text(r,"GameFontNormalSmall",2,3,22)
 r.number:SetText(tostring(i))
 local line=r:CreateTexture(nil,"BORDER")
 line:SetPoint("TOPLEFT",0,0)
 line:SetPoint("TOPRIGHT",0,0)
 line:SetHeight(1)
 line:SetColorTexture(.533,.443,.310,.75)
 fill(r,"HIGHLIGHT",.96,.83,.53,.08)
 r.icon=r:CreateTexture(nil,"ARTWORK")
 r.icon:SetSize(42,42)
 r.icon:SetPoint("LEFT",11,0)
 r.icon:SetTexCoord(.07,.93,.07,.93)
 r.edge=slotFrame(r)
 r.rank=text(r,"GameFontNormalSmall",349,40,79)
 r.rank:SetJustifyH("RIGHT")
 r.title=text(r,"GameFontNormal",66,13,279)
 r.detail=text(r,"GameFontHighlightSmall",66,39,277)
 r.score=text(r,"GameFontNormalLarge",349,12,79)
 r.score:SetJustifyH("RIGHT")
 r.remove=button(r,"X",433,22,31,function() GameTooltip:Hide() if A.dropQuote then A.dropQuote(db.links[index]) end table.remove(db.links,index) refresh() end)
 r:SetScript("OnEnter",function(self)
  if not self.link then return end
  GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
  GameTooltip:SetHyperlink(self.link)
  GameTooltip:AddLine(" ")
  if self.handAction then GameTooltip:AddLine(self.handAction,1,.82,0) end
  A.breakdown(GameTooltip,A.item(self.link))
  GameTooltip:Show()
 end)
 r:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
local held
local instant=(C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local function gear(link,slot)
 if not slot and instant then slot=select(4,instant(link)) end
 if not slot then slot=select(9,info(link)) end
 if not slot then return nil end
 return A.gearSlots[slot]~=nil
end
local function browse()
 local pendingInfo=false
 local list={}
 local level=A.playerLevel()
 local function offer(link,source,bagged)
  if type(link)~="string" or not link:find("item:",1,true) then return end
  local name,_,quality,_,_,_,_,_,slot,icon=info(link)
  local ok=gear(link,slot)
  if ok==nil then pendingInfo=true end
  if not ok then return end
  if bagged then
   local item=A.item(link)
   if not item then pendingInfo=true return end
   if item.blocked or (item.required or 0)>level then return end
   if item.slot=="INVTYPE_WEAPONOFFHAND" and CanDualWield and not CanDualWield() then return end
  end
  list[#list+1]={link=link,source=source,icon=icon,quality=quality,name=(name or link:match("%[(.-)%]") or L("Loading item"))}
 end
 for slot=1,19 do offer(GetInventoryItemLink("player",slot),L("Worn")) end
 local size=(C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
 local bagLink=(C_Container and C_Container.GetContainerItemLink) or GetContainerItemLink
 if size and bagLink then
  for bag=0,NUM_BAG_SLOTS or 4 do
   for slot=1,size(bag) or 0 do offer(bagLink(bag,slot),L("Bag ")..bag.." / "..slot,true) end
  end
 end
 if pendingInfo then notice:SetText(tr("Some items are loading. Reopen + Add item to retry.","Cargando objetos. Vuelve a abrir la lista para actualizarla.")) end
 if #list==0 and pendingInfo then return end
 if #list==0 then notice:SetText(tr("No usable gear found.","No hay equipo utilizable.")) return end
 menu(held,"inventory",list,374,true,function(i) add(list[i].link) end)
end
local function fromCursor(self,click)
 local kind,id,link=GetCursorInfo()
 if kind=="item" then
  if type(link)~="string" or not link:find("item:",1,true) then
   if type(id)=="string" and id:find("item:",1,true) then link=id
   elseif tonumber(id) then link=select(2,info(tonumber(id))) or ("item:"..id)
   else link=nil end
  end
  if not link then notice:SetText(L("Cannot read this item. Put it back and click + Add item.")) return end
  dismiss()
  if add(link) then ClearCursor() end
 elseif kind then notice:SetText(L("Only equipment can be compared."))
 elseif self==held and click then browse()
 else notice:SetText(L("Click + Add item to choose from bags or equipped gear.")) end
end
for _,r in ipairs(rows) do
 r:SetScript("OnReceiveDrag",fromCursor)
 r:SetScript("OnClick",function(self) if GetCursorInfo()=="item" then fromCursor(self) else dismiss() end end)
end
button(F,L("Clear all"),409,528,78,function() db.links={} db.partners={} if A.dropQuote then A.dropQuote() end refresh() end)
held=button(F,L("+ Add item"),16,528,107,function(self) fromCursor(self,true) end)
held:SetScript("OnReceiveDrag",function(self) fromCursor(self,false) end)
local weightsUI=A.makeWeights(F,text,button,fill,function() refresh() end)
button(F,L("Edit weights"),127,528,120,function()
 dismiss()
 weightsUI.open(db)
end)
-- The guide covers the comparison controls but leaves the title and tabs accessible.
local guide=CreateFrame("Frame",nil,F)
guide:SetFrameLevel(F:GetFrameLevel()+30)
guide:SetPoint("TOPLEFT",5,-28)
guide:SetPoint("BOTTOMRIGHT",-5,5)
guide:EnableMouse(true)
guide:Hide()
fill(guide,"BACKGROUND",.063,.059,.055,1)
local tabs,sections={},{}
local function selectTab(n)
 title:SetText("Arcane Ledger   |cffeee9df"..tabs[n].label.."|r")
 for i,b in ipairs(tabs) do
  b.rim:SetColorTexture(i==n and 1 or .48,i==n and .82 or .34,i==n and .24 or .17,1)
  b.mark:SetShown(i==n)
 end
end
local database,renderDatabase,planner,report,showReport
local function compare()
 if report then report:Hide() end
 if planner then planner:Hide() end
 if database then database:Hide() end
 guide:Hide()
 dismiss()
 selectTab(1)
end
local function page(n)
 for i,p in ipairs(sections) do
  p.body:SetShown(i==n)
  p.key.caption:SetText((i==n and "> " or "")..p.label)
 end
end
local buildPages
local function showGuide(first)
 if report then report:Hide() end
 if planner then planner:Hide() end
 dismiss()
 if weightsUI.visible() then return end
 if database then database:Hide() end
 if not sections[1] then buildPages() page(1) elseif first==true then page(1) end
 guide:Show()
 selectTab(2)
end
local function tab(n,label,icon,fn)
 local b=CreateFrame("Button",nil,F)
 tabs[n]=b
 b.label=label
 b:SetSize(44,46)
 b:SetPoint("TOPLEFT",F,"TOPRIGHT",0,-34-(n-1)*48)
 b.rim=fill(b,"BACKGROUND",.48,.34,.17,1)
 local image=b:CreateTexture(nil,"ARTWORK")
 image:SetPoint("TOPLEFT",3,-3)
 image:SetPoint("BOTTOMRIGHT",-3,3)
 image:SetTexture(icon)
 b.mark=b:CreateTexture(nil,"OVERLAY")
 b.mark:SetTexture([[Interface\Buttons\UI-ActionButton-Border]])
 b.mark:SetBlendMode("ADD")
 b.mark:SetSize(68,68)
 b.mark:SetPoint("CENTER")
 fill(b,"HIGHLIGHT",1,.84,.31,.25)
 b:SetScript("OnClick",function() if not weightsUI.visible() then fn() end end)
 b:SetScript("OnEnter",function(self)
  GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
  GameTooltip:SetText(label)
  if weightsUI.visible() then GameTooltip:AddLine(tr("Apply or cancel your edits first.","Primero aplica o cancela los cambios.")) end
  GameTooltip:Show()
 end)
 b:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
tab(1,tr("Compare","Comparar"),[[Interface\Icons\INV_Chest_Cloth_17]],compare)
tab(2,tr("Guide","Guía"),[[Interface\Icons\INV_Scroll_03]],showGuide)
local function showDatabase()
 if report then report:Hide() end
 if planner then planner:Hide() end
 if weightsUI.visible() then return end
 dismiss()
 guide:Hide()
 if not database then
  database=CreateFrame("Frame",nil,F)
  database:SetFrameLevel(F:GetFrameLevel()+30)
  database:SetPoint("TOPLEFT",5,-28)
  database:SetPoint("BOTTOMRIGHT",-5,5)
  database:EnableMouse(true)
  fill(database,"BACKGROUND",.063,.059,.055,1)
  text(database,"GameFontNormalLarge",18,16,450):SetText(tr("Arcane Ledger Database","Base de datos de Arcane Ledger"))
  local profiles={}
  for i,c in ipairs(A.classes) do
   for j,s in ipairs(c.specs) do profiles[#profiles+1]={c=i,s=j,weights=s.weights} end
  end
  local pos=1
  local label=text(database,"GameFontNormal",18,91,455)
  local body=text(database,"GameFontHighlight",18,117,315)
  local values=text(database,"GameFontNormal",335,117,130)
  values:SetJustifyH("RIGHT")
  body:SetWordWrap(false)
  renderDatabase=function(step)
   if not step then
    for i,p in ipairs(profiles) do if p.c==db.class and p.s==db.spec then pos=i break end end
   else pos=(pos-1+step)%#profiles+1 end
   local p=profiles[pos]
   local c=A.classes[p.c]
   label:SetText(pos.." / "..#profiles.."    "..L(c.name).."    /    "..L(c.specs[p.s].name))
   local lines,multipliers={},{}
   local sorted={}
   for _,key in ipairs(A.statNames) do sorted[key]=p.weights[key] or 0 end
   for _,key in ipairs(A.priorityOrder(sorted)) do
    local v=sorted[key]
    if v and v>0 then lines[#lines+1]=L(key) multipliers[#lines]="x"..v end
   end
   body:SetText(table.concat(lines,"\n"))
   values:SetText(table.concat(multipliers,"\n"))
  end
  text(database,"GameFontHighlightSmall",18,44,455):SetText(tr("Base weights only. Browsing does not change your profile.","Solo pesos base. Consultarlos no cambia tu perfil."))
  button(database,L("Previous"),18,343,143,function() renderDatabase(-1) end)
  button(database,tr("My profile","Mi perfil"),174,343,143,function() renderDatabase() end)
  button(database,tr("Next","Siguiente"),330,343,143,function() renderDatabase(1) end)

  if A.publicURL then
   local url=CreateFrame("EditBox",nil,database)
   url:SetSize(448,25)
   url:SetPoint("TOPLEFT",18,-415)
   url:SetFontObject(GameFontHighlight)
   url:SetAutoFocus(false)
   fill(url,"BACKGROUND",.2,.15,.09,1)
   local address=A.publicURL
   url:SetText(address)
   local function target(label,x,value)
    button(database,label,x,382,143,function()
     address=value
     url:SetText(value)
     url:SetFocus()
     url:HighlightText()
    end)
   end
   target(tr("Research","Estudio"),18,A.publicURL)
   target(tr("Source code","Código"),174,A.sourceURL)
   button(database,tr("Report issue","Informar error"),330,382,143,showReport)
   url:SetScript("OnEditFocusGained",function(self) self:HighlightText() end)
   url:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
   url:SetScript("OnEditFocusLost",function(self) self:SetText(address) end)
   text(database,"GameFontHighlightSmall",18,450,452):SetText(tr("Select the address, copy it and open it in your browser.","Selecciona la dirección, cópiala y ábrela en tu navegador."))
  else
   text(database,"GameFontHighlight",18,416,452):SetText(tr("Offline edition. Public link pending publication.","Edición local. Enlace público pendiente de publicación."))
  end
  button(database,tr("Back to comparison","Volver a comparar"),134,497,224,compare)
 end
 renderDatabase()
 database:Show()
 selectTab(3)
end
tab(3,tr("Database","Base de datos"),[[Interface\Icons\INV_Misc_Book_11]],showDatabase)
local function showPlanner()
 if report then report:Hide() end
 if weightsUI.visible() then return end
 dismiss()
 guide:Hide()
 if database then database:Hide() end
 if not planner then planner=A.makePlanner(F,text,button,fill,tr,compare,function() showGuide() page(4) end) end
 planner.open(db)
 selectTab(4)
end
tab(4,tr("Gear shopping","Compra de equipo"),[[Interface\Icons\INV_Misc_Coin_01]],showPlanner)
showReport=function()
 if weightsUI.visible() then return end
 compare()
 selectTab(3)
 if not report then
  report=CreateFrame("Frame",nil,F)
  report:SetFrameLevel(F:GetFrameLevel()+30)
  report:SetPoint("TOPLEFT",5,-28)
  report:SetPoint("BOTTOMRIGHT",-5,5)
  report:EnableMouse(true)
  fill(report,"BACKGROUND",.063,.059,.055,1)
  text(report,"GameFontNormalLarge",18,14,450):SetText(tr("Prepare a GitHub issue","Preparar informe para GitHub"))
  local kinds={tr("Bug","Error"),tr("Scoring","Puntos"),tr("Compatibility","Compatibilidad"),tr("Feature","Sugerencia")}
  local templates={"bug","scoring","bug","feature"}
  local keys,fields={},{}
  local selected,details=1,false
  local function box(y,max)
   local e=CreateFrame("EditBox",nil,report)
   e:SetSize(452,24)
   e:SetPoint("TOPLEFT",18,-y)
   e:SetFontObject(GameFontHighlight)
   e:SetAutoFocus(false)
   e:SetMaxLetters(max)
   e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
   e:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
   fill(e,"BACKGROUND",.19,.16,.12,1)
   return e
  end
  local output=box(395,1600)
  local function choose(i)
   selected=i
   output:SetText("")
   for j,b in ipairs(keys) do b.caption:SetText((j==i and "> " or "")..kinds[j]) end
  end
  for i,k in ipairs(kinds) do
   keys[i]=button(report,k,18+(i-1)*114,44,112,function() choose(i) end)
  end
  local labels={tr("Summary","Resumen"),tr("Steps or context","Pasos o contexto"),tr("Expected","Resultado esperado"),tr("Observed","Resultado actual")}
  for i,k in ipairs(labels) do
   local y=78+(i-1)*49
   text(report,"GameFontNormal",18,y,450):SetText(k)
   fields[i]=box(y+17,120)
   fields[i]:SetScript("OnTextChanged",function() output:SetText("") end)
  end
  local toggle
  local function diagnostics(on)
   details=on
   output:SetText("")
   toggle.caption:SetText(on and tr("Diagnostics on","Datos activados") or tr("Diagnostics off","Datos desactivados"))
  end
  toggle=button(report,"",18,278,171,function() diagnostics(not details) end)
  text(report,"GameFontHighlightSmall",196,284,275):SetText(tr("Versions, locale, UI, profile, item IDs","Versiones, idioma, interfaz, perfil e ID"))
  local note=text(report,"GameFontHighlight",18,312,454)
  note:SetWordWrap(true)
  note:SetText(tr("Copy the URL with Ctrl+C and open it in a browser. Then copy the report, paste into the issue and review before posting. Omit names and private chat. Nothing is sent automatically.","Copia la URL con Ctrl+C y ábrela en el navegador. Copia el informe, pégalo y revísalo antes de publicar. Omite nombres y mensajes privados. El envío es manual."))
  local function selectOutput(s)
   output:SetText(s)
   output:SetFocus()
   output:HighlightText()
  end
  button(report,tr("1. Select URL","1. Seleccionar URL"),18,364,215,function()
   selectOutput((A.issueURL or "https://github.com/Rakchir/ArcaneLedger/issues").."/new?template="..templates[selected]..".md")
  end)
  button(report,tr("2. Select report","2. Seleccionar informe"),245,364,225,function()
   local parts={kinds[selected]}
   for i,e in ipairs(fields) do
    local s=(e:GetText() or ""):gsub("|",""):gsub("%c"," ")
    if s~="" then parts[#parts+1]=labels[i].." = "..s end
   end
   if details then
    local game,build
    if GetBuildInfo then game,build=GetBuildInfo() end
    local c=A.classes[db.class]
    local ids={}
    local function addID(link)
     local id=type(link)=="string" and link:match("item:(%d+)")
     if id then ids[#ids+1]=id end
    end
    for _,link in ipairs(db.links) do addID(link) addID(db.partners and db.partners[link]) end
    parts[#parts+1]=table.concat({"AL",A.version,game or "?",build or "?",GetLocale(),DaylightUI and "DaylightUI" or "No DaylightUI",c.name,c.specs[db.spec].name,"IDs",table.concat(ids,",")}," ")
   end
   selectOutput(table.concat(parts," / "))
  end)
  local function reset()
   for _,e in ipairs(fields) do e:SetText("") end
   choose(1)
   diagnostics(false)
  end
  reset()
  button(report,tr("Clear draft","Borrar borrador"),18,441,215,reset)
  button(report,tr("Back to Database","Volver a la base"),245,441,225,showDatabase)
  text(report,"GameFontHighlightSmall",18,481,455):SetText(tr("Drafts last until reload. GitHub issues are public.","El borrador dura hasta recargar. Los informes son públicos."))
 end
 report:Show()
end
button(F,tr("Reports","Informes"),370,4,88,showReport)
local function section(n,label,lines)
 local body=CreateFrame("Frame",nil,guide)
 body:SetAllPoints(guide)
 local key=button(guide,label,({12,103,236,350,420})[n],12,({88,130,111,67,67})[n],function() page(n) end)
 sections[n]={body=body,key=key,label=label}
 local content=text(body,"GameFontHighlight",20,54,452)
 content:SetWordWrap(true)
 content:SetText(table.concat(lines,"\n"))
end
local altTip=tr("With Compare open, hover an Auction House item until its tooltip appears. Tap Alt to add it. No purchase needed.","Abre Comparar y apunta a un objeto en Subastas. Cuando veas su descripción, pulsa Alt para añadirlo sin comprar.")
buildPages=function()
 local function heading(s) return "|cffffcf65"..s.."|r" end
 section(1,tr("Weights","Pesos"),{
  heading(tr("Auction House · Tap Alt","Subastas · Pulsa Alt")),altTip,"",
  heading(tr("Compare gear","Comparar equipo")),
  tr("Choose a class and specialization. Use + Add item or drag gear here. Compare up to four items for the same slot.","Elige clase y especialización. En Comparar, usa + Añadir, arrastra equipo o pulsa Alt sobre un objeto. Compara hasta cuatro objetos de la misma ranura."),"",
  heading(tr("How scores work","Cómo se calculan los puntos")),
  tr("Each stat contributes its amount times its weight. Add those points to get the score. A weight of 0 ignores that stat.","Multiplica cada atributo por su peso y suma los puntos. Un peso de 0 ignora ese atributo."),
  tr("Example: 10 Intellect at 0.8 plus 4 Spell Power at 1 gives 8 + 4 = 12 points.","Ejemplo: 10 de intelecto a 0,8 y 4 de poder con hechizos a 1 dan 8 + 4 = 12 puntos."),"",
  heading(tr("Reading the bars","Cómo leer las barras")),
  tr("Gold marks the highest eligible score. A gap of -3 means three points behind the leader. Locked items cannot win. Hover a row for details. Procs and set bonuses are excluded.","El dorado indica el mejor resultado válido. -3 significa tres puntos por debajo del mejor. Los objetos bloqueados no ganan. Pasa el cursor para ver detalles. No se incluyen activaciones ni conjuntos."),"",
  heading(tr("Edit weights","Editar pesos")),
  tr("On Compare, select Edit weights. Apply saves changes for this character and specialization. Defaults followed by Apply restores the preset. Active level bands can override general weights.","En Comparar, edita los pesos. Aplicar guarda cambios para este personaje y especialización. Predeterminados y Aplicar restauran el perfil. Los tramos de nivel tienen prioridad sobre los pesos generales.")
 })
 section(2,tr("Auction House","Subastas"),{
  heading(tr("Add auction items to Compare","Añadir ofertas a Comparar")),
  altTip,"",heading(tr("Optional shortcut when Compare is closed","Atajo opcional con Comparar cerrado")),
  tr("1. Type /macro. Create a macro with this single line:","1. Escribe /macro. Crea una macro con esta línea:"),
  heading("/alc add"),
  tr("2. Drag it to an action bar and bind a key. Expand an auction, hover the exact item until its tooltip appears, then press the key. Compare opens automatically.","2. Ponla en una barra y asigna una tecla. Despliega la oferta, espera a ver la descripción del objeto y pulsa la tecla. Comparar se abre solo."),
  "",
  heading(tr("Compare both hands","Comparar ambas manos")),
  tr("Add a one-handed weapon and its off-hand in either order. They share the most recent compatible row. Add a staff to another row. Each X removes one item.","Añade un arma de una mano y su complemento en cualquier orden. Se unen en la última fila compatible. Añade un bastón en otra fila. Cada X quita un objeto."),"",
  heading(tr("Gear shopping   /alc shop","Compra de equipo   /alc shop")),
  tr("Rank gear by gain or value. Set a budget in Prices / Budget. Enter 0 for owned items. Blank costs are unknown.","Ordena por mejora o valor. En Precios / Tope usa oro decimal, 0 para objetos propios y vacío si falta el precio."),"",
  heading(tr("DaylightUI Buy and standard Browse","Comprar en DaylightUI y búsqueda clásica")),
  tr("Score is for one item. Upgrade is the change against equipped gear from that purchase. A dash means unavailable. Level and restrictions use your character.","Puntos mide un objeto. Mejora indica el cambio frente al equipo actual con esa compra. Una raya indica datos no disponibles. Se aplica tu nivel y restricciones."),
  tr("Up/Gold divides Upgrade by price in gold. +9 for 2g gives +4.50. Confirm the exact item and buyout.","Mej/Oro divide Mejora por el precio en oro. +9 por 2 de oro da +4,50. Verifica el objeto y el precio."),
  tr("Click a heading twice to reverse sorting of loaded groups. DaylightUI shows Slots for bags. /alc ah checks integration.","Pulsa dos veces para invertir el orden de grupos cargados. DaylightUI muestra Casillas en bolsas. /alc ah comprueba la integración.")
 })
 local commands={heading(tr("Commands   /   Aliases: /algear, /arcaneledger","Comandos   /   Alias: /algear, /arcaneledger")),""}
 local function cmd(s,en,es)
  commands[#commands+1]=heading("/alc "..s).."   "..tr(en,es)
 end
 cmd("","Toggle window","Mostrar u ocultar")
 cmd("show","Open Compare","Abrir Comparar")
 cmd("add","Macro: add hovered gear, including auctions","Macro: añadir equipo bajo el cursor, incluso en subastas")
 cmd("pin","Toggle hovered gear in Shop","Fijar o quitar equipo en Compra")
 cmd("unpin","Clear all Shop extras","Borrar extras de Compra")
 cmd("shop","Gear shopping planner","Plan de compra de equipo")
 cmd("report","Prepare a GitHub issue","Preparar informe para GitHub")
 cmd("db","Browse base weights","Consultar pesos base")
 cmd("help","Open Guide","Abrir la guía")
 cmd("[item link]","Add linked gear","Añadir equipo enlazado")
 cmd("clear","Remove compared items","Vaciar comparación")
 cmd("reset","Clear items, center, use own class and first spec","Vaciar, centrar y usar clase propia y primera especialización")
 cmd("details [on/off]","Stat breakdown","Desglose de puntos")
 cmd("tips [on/off]","Show state or set tooltip scores","Ver estado o cambiar puntos")
 cmd("tiptest","Hover gear, then check tooltip activity","Pasa el cursor sobre equipo y revisa la actividad")
 cmd("filter [on/off]","Toggle restriction warnings","Avisos de restricciones")
 cmd("ah","Auction integration status","Estado de subastas")
 cmd("status","Profile and diagnostics","Perfil y diagnóstico")
 cmd("auto [on/off]","Talent detection","Detección de talentos")
 cmd("talents","Talent details","Detalles de talentos")
 cmd("levels [all]","Priority changes by level","Prioridad por nivel")
 cmd("bands on/off","Level-specific weights","Pesos por tramo")
 cmd("raid on/off","Experimental level 60 weights","Pesos experimentales de nivel 60")
 cmd("calibration [on/off]","Talent adjustments","Ajustes por talentos")
 commands[#commands+1]=""
 commands[#commands+1]=tr("Brackets are optional arguments. Choose on or off. For an item, paste its actual link after /alc.","Los corchetes indican opciones. Elige on u off. Para añadir equipo, pega el enlace real después de /alc.")
 section(3,tr("Commands","Comandos"),commands)
 section(4,tr("Shop","Compra"),{
  heading(tr("1. Select gear in Compare","1. Elige equipo en Comparar")),
  altTip,"",
  heading(tr("2. Open the coin tab or type /alc shop","2. Abre la pestaña de monedas o usa /alc shop")),
  tr("Shop combines four Compare rows and eight extras. See Find for auction upgrades and pins. Hover for buying advice.","Combina cuatro filas y ocho extras. Consulta Buscar. Apunta para ver consejos."),"",
  heading(tr("3. Read the result","3. Lee el resultado")),
  tr("Same means no gain. Green adds points and red loses points. Gold highlights the best pick per slot or items in your budget plan. Hover for scores and gain per gold.","Igual indica empate. Verde suma y rojo resta. Dorado marca la mejor opción por ranura o el plan. Pasa el cursor para ver puntos y mejora por oro."),"",
  heading(tr("4. Compare prices","4. Compara precios")),
  tr("Prices / Budget: enter gold per item (0 = owned, blank = unknown). Set a cap and click Apply. Gold marks the plan. Over cap means the item alone exceeds your budget. Unknown costs are excluded. Verify ~ estimates.","En Precios / Tope indica oro (0 si lo tienes, vacío si no sabes). Fija un tope y pulsa Aplicar. Dorado indica el plan. Supera el tope indica que el precio excede el presupuesto. Se excluyen costes desconocidos. Verifica importes con ~."),"",
  heading(tr("5. Check the plan","5. Revisa el plan")),
  tr("Use Upgrades, Within budget or the slot button below the rows. Set a budget first. Filters recalculate the plan for visible choices. Reset filters shows all choices and keeps your budget. Reload clears prices and budget.","Filtra por mejoras, tope o ranura bajo la lista. Define el tope primero. El plan se recalcula con las opciones visibles. Quitar filtros muestra todo y conserva el tope. Recargar borra precios y tope.")
 })
 section(5,tr("Find","Buscar"),{
  heading(tr("1. Search the Auction House","1. Busca en la subasta")),
  tr("Search for gear in Buy or Browse. Leave results open and type /alc shop. With no extras, Shop checks loaded rows automatically. Click AH beside either item to search DaylightUI Buy or fill Browse, then press Enter in Browse. Check variant and price. No purchases.","Busca equipo en Comprar o Buscar. Con la lista abierta usa /alc shop. Sin extras se revisan las filas cargadas. Pulsa AH junto al objeto para buscar en DaylightUI o rellenar Buscar y pulsar Intro. Comprueba variante y precio. No se compra nada."),"",
  heading(tr("2. Refresh suggestions","2. Actualiza sugerencias")),
  tr("Choose Best gain or Up/Gold, then Find upgrades. Up to eight positive individual upgrades replace earlier suggestions and their prices. Pins stay. Verify ~ estimates. Retry after items load. /alc status shows scan activity.","Elige Mayor mejora o Mej/Oro y pulsa Buscar mejoras. Se sustituyen sugerencias y precios por hasta ocho mejoras individuales. Se conservan los fijos. Verifica ~ y repite si faltan datos. /alc status muestra la actividad."),"",
  heading(tr("3. Keep gear between searches","3. Conserva objetos")),
  tr("Bind /alc pin to a key and hover gear. Press once to pin, again to remove. Find checks pairs too. Pin one hand across searches. /alc unpin clears extras only. Reload clears extras. Use the page button in Prices / Budget for items 9–16.","Asigna /alc pin a una tecla. Apunta al objeto y pulsa para fijar o quitar. Se buscan parejas. Fija una mano entre búsquedas. /alc unpin borra extras. Recargar también. En Precios / Tope cambia de página para ver 9–16."),"",
  heading(tr("4. Understand the score","4. Comprende los puntos")),
  tr("Use the Guide button below or /alc details on to show amount × weight on hover. /alc details off hides the breakdown. Basic scores have their own /alc tips setting.","Usa el botón inferior o /alc details on para ver cantidad × peso. /alc details off oculta el desglose. /alc tips controla los puntos básicos.")
 })
 button(guide,tr("Back to comparison","Volver a comparar"),12,497,236,compare)
 local details=button(guide,A.detailsText(db),254,497,220,function() A.setDetails(db,not db.statDetails) end)
 A.detailsButton=details
end
selectTab(1)

-- The first visible panel offers an opt-in once per character, including upgrades.
local offer=CreateFrame("Frame",nil,F)
offer:Hide()
offer:SetSize(418,204)
offer:SetPoint("CENTER",F,"CENTER",0,0)
offer:SetFrameLevel(F:GetFrameLevel()+80)
offer:EnableMouse(true)
fill(offer,"BACKGROUND",.51,.38,.17,1)
local inner=CreateFrame("Frame",nil,offer)
inner:SetPoint("TOPLEFT",2,-2)
inner:SetPoint("BOTTOMRIGHT",-2,2)
fill(inner,"BACKGROUND",.09,.07,.055,1)
text(inner,"GameFontNormalLarge",16,10,380):SetText(tr("Auction House · Tap Alt","Subastas · Pulsa Alt"))
local quick=text(inner,"GameFontHighlight",16,33,380)
quick:SetWordWrap(true)
quick:SetText(altTip)
text(inner,"GameFontNormal",16,87,380):SetText(tr("Show stat details?","¿Mostrar el desglose?"))
local explanation=text(inner,"GameFontHighlight",16,107,380)
explanation:SetWordWrap(true)
explanation:SetText(tr("Show item stats in Compare and points per stat on hover. Scores stay visible either way. Change this anytime in Guide.","Muestra atributos en Comparar y puntos por atributo al pasar el cursor. Los puntos totales siguen visibles. Puedes cambiarlo en Guía."))
local decline=button(inner,tr("Keep off","Dejar desactivado"),15,164,186,function() A.setDetails(db,false) end)
decline.caption:SetTextColor(1,.96,.74)
fill(decline,"ARTWORK",1,.82,.42,.12)
button(inner,tr("Turn on","Activar"),211,164,186,function() A.setDetails(db,true) end)
A.syncDetails=function()
 offer:Hide()
 if A.redraw then A.redraw() end
 if A.detailsButton then A.detailsButton.caption:SetText(A.detailsText(db)) end
end
F:SetScript("OnShow",function()
 if db and not db.detailsOffered and db.statDetails==nil then
  db.detailsOffered=true
  db.statDetails=false
  offer:Show()
 end
end)
F:SetScript("OnHide",function() offer:Hide() compare() weightsUI.close() end)
local toggle=button(F,"",251,528,154,function(self)
 A.setTips(db,db.tooltip==false)
end)
toggle:SetScript("OnEnter",function(self)
 GameTooltip:SetOwner(self,"ANCHOR_TOP")
 GameTooltip:SetText(A.toggleText(db))
 GameTooltip:AddLine(tr("Click to change item scores in tooltips for this character.","Pulsa para cambiar los puntos en descripciones de este personaje."),1,1,1,true)
 GameTooltip:AddLine("/alc tips on   /alc tips off",1,.82,0)
 GameTooltip:Show()
end)
toggle:SetScript("OnLeave",function() GameTooltip:Hide() end)
A.syncToggle=function(state) toggle.caption:SetText(A.toggleText(state)) end
-- Keep one primary link per row. Off-hands stay attached across removals and reloads.
local function joinHands(link,last)
 if last<1 or not A.previewPair then return end
 local item=readItem(link)
 if not item then return end
 local slots=A.gearSlots[item.slot]
 if not slots or (slots[1]~=16 and slots[1]~=17) or item.slot=="INVTYPE_2HWEAPON" then return end
 for i=last,1,-1 do
  local other=db.links[i]
  if other~=link and not db.partners[other] then
   local candidate=readItem(other)
   local total,waiting=A.previewPair(candidate,item)
   if total or waiting then
    if A.gearSlots[candidate.slot][1]==17 or item.slot=="INVTYPE_WEAPONMAINHAND" then
     db.links[i]=link
     db.partners[link]=other
    else
     db.partners[other]=link
    end
    return true
   end
  end
 end
end
local function combineSaved()
 -- Older versions saved separate rows. Retry unresolved links when item data arrives.
 local i=2
 while i<=#db.links do
  local link=db.links[i]
  if not db.partners[link] and joinHands(link,i-1) then table.remove(db.links,i)
  else i=i+1 end
 end
end
local function pairView(row,index)
 local frame=CreateFrame("Frame",nil,row)
 frame:SetAllPoints(row)
 local halves={}
 for h=1,2 do
  local hand=h
  local y=3+(h-1)*27
  local part=CreateFrame("Button",nil,frame)
  halves[h]=part
  part:SetSize(323,26)
  part:SetPoint("TOPLEFT",17,-y)
  part.image=part:CreateTexture(nil,"ARTWORK")
  part.image:SetSize(24,24)
  part.image:SetPoint("LEFT",0,0)
  part.nameLabel=text(part,"GameFontHighlightSmall",30,6,230)
  part.value=text(part,"GameFontNormalSmall",263,6,58)
  part.value:SetJustifyH("RIGHT")
  part:SetScript("OnEnter",function(self)
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
   GameTooltip:SetHyperlink(self.itemLink)
   A.breakdown(GameTooltip,A.item(self.itemLink))
   GameTooltip:Show()
  end)
  part:SetScript("OnLeave",function() GameTooltip:Hide() end)
  button(frame,"X",433,y,31,function()
   GameTooltip:Hide()
   local main=db.links[index]
   if A.dropQuote then A.dropQuote(hand==1 and main or db.partners[main]) end
   if hand==1 then db.links[index]=db.partners[main] end
   db.partners[main]=nil
   refresh()
  end)
 end
 frame.paint=function(a,b,weights)
  for h,part in ipairs(halves) do
   local item=b
   if h==1 then item=a end
   part.itemLink=h==1 and row.link or db.partners[row.link]
   part.image:SetTexture(item and item.icon or 134400)
   part.nameLabel:SetText(item and item.name or L("Loading item"))
   part.nameLabel:SetTextColor(qualityRGB(item and item.quality))
   part.value:SetText(item and next(item.stats) and string.format("%.2f",A.points(item,weights)) or "—")
  end
  frame:Show()
 end
 return frame
end
local retry=0
local pending=false
refresh=function()
 dismiss()
 local class=A.classes[db.class]
 local spec=class.specs[db.spec]
 local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class.name:upper()]
 if coords then
  classIcon:SetTexture([[Interface\Glues\CharacterCreate\UI-CharacterCreate-Classes]])
  classIcon:SetTexCoord(coords[1],coords[2],coords[3],coords[4])
 else
  classIcon:SetTexture([[Interface\Icons\INV_Misc_Book_09]])
  classIcon:SetTexCoord(0,1,0,1)
 end
 classButton.caption:SetText(L(class.name))
 specButton.caption:SetText(L(spec.name))
 local weights=weightsUI.draw(db)
 if planner then planner.update() end
 toggle.caption:SetText(A.toggleText(db))
 notice:SetText(tr("Hover Auction House gear and tap Alt, drag gear here or use + Add item.","Apunta al equipo en Subastas y pulsa Alt, arrástralo o usa + Añadir."))
 local level=A.playerLevel()
 local hasHands=false
 combineSaved()
 local blocked=0
 local high,count,winners,missing,loading,firstSlot,mixed=0,0,{},false,false,nil,false
 for i,r in ipairs(rows) do
  local link=db.links[i]
  r.link=link
  r.parts=nil
  r.handAction=false
  r.bar:Hide()
  r.bg:SetColorTexture(.098,.098,.090,1)
  local partner=link and db.partners[link]
  if rawget(r,"pairFrame") then r.pairFrame:Hide() end
  r.icon:SetShown(not partner)
  r.edge:SetShown(not partner)
  r.title:SetShown(not partner)
  r.detail:SetShown(not partner)
  r.remove:SetShown(link~=nil and not partner)
  r.score:SetTextColor(.933,.914,.875)
  r.rank:SetText("")
  r.points=nil
  local item=link and readItem(link)
  if partner then
   local off=readItem(partner)
   if not rawget(r,"pairFrame") then r.pairFrame=pairView(r,i) end
   r.pairFrame.paint(item,off,weights)
   local total,wait,before,change=A.previewPair(item,off)
   hasHands=true
   firstSlot=firstSlot or "HANDS"
   if firstSlot~="HANDS" then mixed=true end
   r.handAction=tr("Combined score","Puntos combinados")
   r.score:SetText(total and string.format("%.2f",total) or "—")
   r.rank:SetText(total and A.upgradeLabel(change) or tr("Check","Revisar"))
   if wait or not item or not off then loading=true
   elseif total then
    r.points=total
    count=count+1
    if total>high then high=total winners={} end
    if total==high then winners[#winners+1]=i end
   else missing=true end
  elseif not item then
   r.icon:SetTexture([[Interface\PaperDoll\UI-Backpack-EmptySlot]])
   r.icon:SetVertexColor(.72,.72,.72)
   r.edge:SetVertexColor(.8,.75,.63)
   r.title:SetTextColor(.85,.74,.52)
   r.score:SetText("")
   if link then
    r.title:SetText(L("Waiting for item data"))
    r.detail:SetText(L("Reopen the panel to retry if this persists."))
    loading=true
   else
    r.title:SetText(L("Empty slot ")..i)
    r.detail:SetText(i==#db.links+1 and L("Drop an item here or use Alt.") or "")
   end
  else
    r.title:SetText(item.name)
    r.icon:SetTexture(item.icon or 134400)
    r.icon:SetVertexColor(1,1,1)
    local red,green,blue=qualityRGB(item.quality)
    r.title:SetTextColor(red,green,blue)
    r.edge:SetVertexColor(red,green,blue)
    local slot=item.slot=="INVTYPE_ROBE" and "INVTYPE_CHEST" or item.slot
    local targets=A.gearSlots[slot]
    if targets and (targets[1]==16 or targets[1]==17) then slot="HANDS" end
    firstSlot=firstSlot or slot
    if slot~=firstSlot then mixed=true end
    if not next(item.stats) then
     r.score:SetText("")
     r.detail:SetText(L("No supported stats detected. Check the tooltip."))
     missing=true
    else
     local score,parts
     if db.statDetails then score,parts=A.score(item.stats,weights) else score=A.points(item,weights) end
     r.parts=parts
     local locked=item.required and level>0 and item.required>level
     if locked then r.rank:SetText(tr("Locked","Bloqueado")) blocked=blocked+1 r.title:SetText("|cffff6659L"..item.required.."|r  "..item.name) end
     r.points=not locked and score or nil
     r.score:SetText(string.format("%.2f",score))
    local gear=A.gearSlots[item.slot]
    if not locked and gear and (gear[1]==16 or gear[1]==17) and A.upgrade then
     local delta,waiting,action,_,after=A.upgrade(item,score)
     if waiting then loading=true end
     if not after then locked=true end
     if after then r.score:SetText(string.format("%.2f",after)) end
     r.points=after
     score=after or 0
     r.rank:SetText(action=="needMain" and tr("Need 1H","Falta arma") or A.upgradeLabel(delta))
     hasHands=true
     r.handAction=A.handLabel(action)
    end
     local labels={}
     if parts then for j,p in ipairs(parts) do labels[j]="+"..p[2].." "..(A.spanish and A.short(p[1]) or p[1]) end end
     r.detail:SetText(db.statDetails and table.concat(labels,"   ") or r.handAction or "")
     if not locked then
     count=count+1
     if score>high then high=score winners={} end
     if score==high then winners[#winners+1]=i end
     end
    end
  end
 end
 if hasHands then notice:SetText(tr("Each row scores both hands. Signed values compare with equipped gear.","Cada fila suma ambas manos. El cambio se compara con tu equipo.")) end
 if loading and retry<5 and not pending then
  pending=true
  retry=retry+1
  C_Timer.After(.5,function() pending=false if F:IsShown() then refresh() end end)
 end
 if mixed then
  result:SetText(tr("Different slots. Compare matching gear to rank the rows.","Ranuras distintas. Compara la misma ranura para ordenar."))
 elseif hasHands and count==1 and not loading and not missing then
  result:SetText(tr("Add another weapon or pair to compare sets.","Añade otra arma o pareja para comparar conjuntos."))
 elseif loading or missing then result:SetText(L("Incomplete comparison. Check items without a score."))
 elseif blocked>0 and count<2 then result:SetText(A.spanish and "Se excluyen los objetos de nivel superior." or "Above-level gear excluded. Add two items you meet the level for.")
 elseif count<2 then result:SetText(L("Add at least two items to compare."))
 elseif high==0 then result:SetText(L("No weighted stats for this specialization."))
 else
  for _,row in ipairs(rows) do
   if row.points and row.points>0 then
    row.bar:SetWidth(277*row.points/high)
    row.bar:SetColorTexture(.58,.53,.44,1)
    row.bar:Show()
   end
   if row.points==high then
    row.bar:SetColorTexture(.961,.831,.525,1)
    row.bg:SetColorTexture(.204,.176,.125,1)
    row.score:SetTextColor(.961,.831,.525)
    if not row.handAction then row.rank:SetText(#winners>1 and L("Tied best") or L("Best")) end
   elseif row.points and not row.handAction then
    row.rank:SetText(string.format("-%.2f",high-row.points))
   end
  end
  result:SetText((#winners>1 and L("Tie: items ") or L("Best score: item "))..table.concat(winners,", ")..(mixed and L("   -   Different gear slots") or ""))
 end
end
A.redraw=function() if db and F:IsShown() then refresh() end end
add=function(link,capture)
 if not link or not link:find("item:",1,true) then notice:SetText(L("No item found. Hover an item with a tooltip and tap Alt.")) return end
 local ok=gear(link)
 if not ok then
  notice:SetText(ok==nil and tr("Item loading. Try again shortly.","Objeto en carga. Inténtalo de nuevo.") or L("Only equipment can be compared."))
  return
 end
 for _,old in ipairs(db.links) do if old==link or db.partners[old]==link then if capture and A.captureQuote then A.captureQuote(link) end notice:SetText(L("Already selected.")) return end end
 if joinHands(link,#db.links) then if capture and A.captureQuote then A.captureQuote(link) end retry=0 refresh() return true end
 if #db.links>=4 then notice:SetText(L("Four items selected. Remove one with X first.")) return end
 if capture and A.captureQuote then A.captureQuote(link) end
 db.links[#db.links+1]=link
 retry=0
 refresh()
 return true
end
F:RegisterEvent("MODIFIER_STATE_CHANGED")
F:SetScript("OnEvent",function(_,event,key,state)
 if db and F:IsShown() and not (planner and planner:IsShown()) and not (database and database:IsShown()) and not (report and report:IsShown()) and not guide:IsShown() and not weightsUI.visible() and (key=="LALT" or key=="RALT") and tonumber(state)==1 then
  if GameTooltip:IsShown() then local _,link=GameTooltip:GetItem() if link then add(link,true) end end
 end
end)
return function(msg)
 if type(ArcaneLedgerCharacter)~="table" then ArcaneLedgerCharacter={auto=true} end
 db=ArcaneLedgerCharacter
 if type(db.links)~="table" then db.links={} end
 if type(db.partners)~="table" then db.partners={} end
 if not A.classes[db.class] then db.class=playerClass() end
 if not A.classes[db.class].specs[db.spec] then db.spec=1 end
 if (msg=="shop" or msg=="add" or msg=="report" or msg=="db" or msg=="help") and weightsUI.visible() then
  print(tr("Arcane Ledger: Apply or cancel your edits first.","Arcane Ledger: Primero aplica o cancela los cambios."))
  return
 end
 if msg=="pin" or msg=="unpin" then
  if planner and planner:IsShown() and planner.editing() then
   print(tr("Apply or cancel prices first.","Aplica o cancela los precios primero."))
   return
  end
  local message
  if msg=="unpin" then
   A.clearExtras(db)
   message=tr("Shop extras cleared.","Extras eliminados.")
  else
   local link
   if GameTooltip and GameTooltip:IsShown() and GameTooltip.GetItem then link=select(2,GameTooltip:GetItem()) end
   local result=A.pin(db,link)
   local messages={
    hover=tr("Hover gear and press the /alc pin macro.","Apunta al equipo y pulsa la macro /alc pin."),
    gear=tr("Check gear or retry after it loads.","Revisa el equipo o espera a que cargue."),
    compare=tr("Already in Compare.","Ya está en Comparar."),
    removed=tr("Pin removed.","Objeto retirado."),
    full=tr("Eight pins. Remove one with /alc pin.","Ocho fijos. Quita uno con /alc pin."),
    pinned=tr("Pinned to Shop.","Fijado en Compra.")}
   message=messages[result]
  end
  print("Arcane Ledger: "..message.."  "..A.extraCount().."/8")
  if planner and planner:IsShown() then planner.update() end
  return
 end
 if msg=="add" then
  local link
  if GameTooltip and GameTooltip:IsShown() and GameTooltip.GetItem then
   link=select(2,GameTooltip:GetItem())
  end
  if not link then
   print(tr("Arcane Ledger: Hover an exact listing and press the macro key.","Arcane Ledger: Pon el cursor sobre una oferta y pulsa la macro."))
   return
  end
  F:Show()
  compare()
  refresh()
  add(link,true)
  return
 end
 if msg=="shop" and F:IsShown() then showPlanner() return end
 if msg=="report" and F:IsShown() then showReport() return end
 if msg=="db" and F:IsShown() then showDatabase() return end
 if msg=="help" and F:IsShown() then showGuide(true) return end
 if msg=="" and F:IsShown() then F:Hide() return end
 weightsUI.close()
 -- Prune only confirmed non-gear left by older versions. Keep uncached links.
 for i=#db.links,1,-1 do
  local link=db.links[i]
  if type(link)=="string" and gear(link)==false then table.remove(db.links,i) end
 end
 if (msg=="clear" or msg=="reset") and A.dropQuote then A.dropQuote() end
 if msg=="clear" then db.links={} db.partners={} end
 if msg=="reset" then
  A.flush()
  db.links={}
  db.partners={}
  db.auto=false
  db.class=playerClass()
  db.spec=1
  F:ClearAllPoints()
  F:SetPoint("CENTER",UIParent,"CENTER",0,0)
 end
 retry=0
 F:Show()
 refresh()
 compare()
 if msg=="shop" then showPlanner() return end
 if msg=="report" and F:IsShown() then showReport() return end
 if msg=="db" then showDatabase() return end
 if msg=="help" then showGuide(true) return end
 if msg:find("item:",1,true) then add(msg)
 elseif msg~="" and msg~="clear" and msg~="reset" and msg~="show" then
  notice:SetText(L("Use /algear show, /algear clear or /algear reset."))
 end
end
end
function A.open(msg)
 assert(A.classes and A.read and A.score,L("Missing Profiles.lua or Stats.lua. Reinstall the full folder."))
 if not handle then handle=build() end
 handle(msg)
end
