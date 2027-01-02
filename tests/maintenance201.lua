function GetLocale() return arg[1] or "enUS" end
local A={}
local function loadfileA(n) assert(loadfile("ArcaneLedger/"..n..".lua"))("ArcaneLedger",A) end
loadfileA("Locale")
loadfileA("Profiles")
loadfileA("Stats")
loadfileA("Weights")
local mage=A.classes[1].specs[1].weights
local priest=A.classes[2].specs[1].weights
assert(A.score(A.read({ITEM_MOD_INTELLECT_SHORT=4,ITEM_MOD_SPELL_POWER_SHORT=2},{"+4 Intellect","+2 Spell Power"}),mage)==5.2)
local heal=A.read({},{"Equip: Increases healing done by up to 11 and damage done by up to 4 for all magical spells and effects."})
assert(A.score(heal,priest)==11 and A.score(heal,mage)==4)
assert(A.score(A.read({},{"Equip: Increases damage done by Arcane spells and effects by up to 9."}),mage)==8.1)
assert(A.score(A.read({},{"Equip: Restores 3 mana per 5 sec."}),priest)==6)
local frames={}
local function noop() end
local function widget()
 local f={TitleText=false,scripts={},shown=false,value=""}
 function f:GetCenter() return 200,200 end
 function f:CreateFontString() local t=widget() t.parent=self return t end
 function f:GetFrameLevel() return 5 end
 function f:CreateTexture() return widget() end
 function f:SetScript(n,fn) self.scripts[n]=fn end
 function f:Show() self.shown=true if self.scripts.OnShow then self.scripts.OnShow(self) end end
 function f:Hide() self.shown=false end
 function f:SetShown(v) if v then self:Show() else self.shown=false end end
 function f:IsShown() return self.shown end
 function f:SetTextColor(...) self.color={...} end
 function f:GetText() return self.value end
 function f:SetText(t) self.value=t end
 function f:NumLines() return 0 end
 frames[#frames+1]=f
 return setmetatable(f,{__index=function(_,k) if k~="points" and k~="link" and k~="parts" then return noop end end})
end
CreateFrame=widget
UIParent={}
SlashCmdList={}
UISpecialFrames={}
GameTooltip=widget()
function UnitClass() return 'Mage','MAGE' end
C_Item={GetItemInfo=function(k) return k,nil,3,nil,nil,nil,nil,nil,"INVTYPE_HEAD",134400 end,GetItemStats=function(k) return {ITEM_MOD_INTELLECT_SHORT=tonumber(k:sub(-1))} end}
local provider=C_Item.GetItemStats
C_Item.GetItemStats=function(k) return provider(k) end
loadfileA("Boot")
local q,edit={},nil
C_Timer={After=function(delay,fn) if delay<10 then q[#q+1]=fn end end}
local function drain() local i=0 while #q>0 do i=i+1 assert(i<100) table.remove(q,1)() end end
CreateFrame=function(k) local f=widget() if k=="EditBox" then edit=f end return f end
function UnitLevel() return 22 end
function GetInventoryItemLink(_,i) if i==1 then return "item:3" end end
C_Item.GetItemInfo=function(k) return k,nil,3,10,k=="item:9" and 20 or 1,nil,nil,nil,"INVTYPE_HEAD",1 end
loadfileA("Items")
loadfileA("Upgrades")
loadfileA("Auction")
loadfileA("Planner")
local records={}
local function mock(id,slot,int,power)
 local link="item:"..id
 records[link]={name=link,quality=3,slot="INVTYPE_"..slot,stats={Intellect=int,["Spell Power"]=power}}
 return link
end
local sword=mock(1,"WEAPONMAINHAND",2,28)
local rod=mock(2,"HOLDABLE",3,0)
local staff=mock(3,"2HWEAPON",11,22)
local wand=mock(4,"RANGEDRIGHT",4,0)
local other=mock(5,"2HWEAPON",13,26)
function GetInventoryItemLink(_,i) if i==16 then return staff end end
A.item=function(k)return records[k] end
C_Item.GetItemInfo=function(k)return k,nil,3,10,1,nil,nil,nil,records[k].slot,1 end
CreateFrame=function(k,n,parent) local f=widget() f.owner=parent return f end
loadfileA("Panel")
local equipped={[16]=staff}
function GetInventoryItemLink(_,i) return equipped[i] end
local db={class=1,spec=1,links={},partners={}}
ArcaneLedgerCharacter=db
A.open("show")
local function gear(n,slot,value,p)
 local link=mock(n,slot,0,value)
 records[link].id=n
 if p then assert(A.setQuote(link,p)) end
 return link
end
local es=A.spanish
local function button(en,sp)
 local t=es and sp or en
 for _,f in ipairs(frames) do if f.value==t then return f.parent end end
 error(t)
end
local function click(en,sp)
 local b=button(en,sp)
 b.scripts.OnClick(b)
end
local n=0
local tip={AddDoubleLine=function()n=n+1 end}
assert(db.detailsOffered and not db.statDetails)
A.breakdown(tip,records[sword])
assert(n==0)
local modal=button("Keep off","Dejar desactivado").owner.owner
assert(modal.shown)
click("Keep off","Dejar desactivado")
A.open("")
A.open("show")
assert(not db.statDetails and not modal.shown)
A.open("help")
click("Stat details off","Desglose desactivado")
assert(db.statDetails and db.tooltip~=false)
A.breakdown(tip,records[sword])
assert(n==3)
SlashCmdList.ARCANELEDGER("details off")
assert(not db.statDetails)
db.detailsOffered=nil db.statDetails=nil
A.open("show")
assert(modal.shown)
click("Turn on","Activar")
assert(db.statDetails and not modal.shown)
local offers={{sword,10000},{rod,10000}}
A.browseRows=function() return {count=#offers,valid=function()return true end,get=function(i) return offers[i][1],offers[i][2],false end}end
A.open("shop")
drain()
local rows,best=A.shopping(db,false)
assert(best and best.b and best.total==32 and best.gain==1.2 and best.cost==20000)
assert(A.extraCount()==2)
-- Shop action buttons use the visible row and never start a search on redraw.
local pair
for _,w in ipairs(frames) do
 if rawget(w,"entry") and w.entry.b then pair=w break end
end
assert(pair and pair.second.shown)
local calls={}
local bp={COLS={},state={},SortRows=noop,Build=noop,page={box={},table={},IsVisible=function() return true end}}
bp.Submit=function(name,anywhere) assert(anywhere) calls[#calls+1]=name return true end
DaylightUI={GetModule=function() return {ns={BuyPage=bp,Items={},AH={IsOpen=function() return true end}}} end}
loadfileA("Daylight")
assert(#calls==0)
pair.first.scripts.OnClick()
pair.second.scripts.OnClick()
assert(#calls==2 and calls[1]==sword and calls[2]==rod)
bp.state.running=true
assert(A.lookupAuction("x")=="busy" and #calls==2)
bp.page=nil
assert(A.lookupAuction("x")=="unavailable")
local box=widget()
box.IsVisible=function() return true end
AuctionHouseFrame={SearchBar={SearchBox=box}}
assert(A.lookupAuction("Exact name")=="filled" and box.value=="Exact name")
AuctionHouseFrame=nil
DaylightUI=nil
A.searchDaylight=nil
click("Prices / Budget","Precios / Tope")
local field
for _,w in ipairs(frames) do if rawget(w,"preview") and w.link==rod then field=w end end
assert(field)
field:SetText("3,4498")
field.scripts.OnTextChanged(field)
assert(field.preview.value=="3g 44s 98c")
field:SetText("0")
field.scripts.OnTextChanged(field)
assert(field.preview.value==(es and "Propio" or "Owned"))
click("Cancel","Cancelar")
assert(select(2,A.shopping(db,false)).cost==20000)

click("Upgrades only","Solo mejoras")
click("All slots","Todas las ranuras")
assert(button("> Weapons","> Armas"))
click("Reset filters","Quitar filtros")
assert(button("All slots","Todas las ranuras") and button("Upgrades only","Solo mejoras"))
local function scan()
 local count
 A.findUpgrades(db,false,function(reason,n) assert(reason=="ready") count=n end)
 drain()
 return count
end
offers[2][2]=20000
assert(scan()==2)
assert(select(2,A.shopping(db,false)).cost==30000)
assert(A.discoveryReport():match(" 2,"))
records[rod].blocked=true
A.flush()
assert(scan()==0)
records[rod].blocked=false
A.releaseDiscoveryCache()
assert(scan()==2)
print("Reset, refreshed price, cache and restrictions OK")

loadfileA("Database")
A.open("db")
local before=#frames
click("Report issue","Informar error")
local boxes={}
for i=before+1,#frames do
 local f=frames[i]
 if f.scripts.OnEscapePressed then boxes[#boxes+1]=f end
end
assert(#boxes==5)
local output=boxes[1]
boxes[2]:SetText("Example")
local function generate() click("2. Select report","2. Seleccionar informe") return output.value end
assert(generate():find("Example") and not generate():find(A.version,1,true))
click("Scoring","Puntos")
click("1. Select URL","1. Seleccionar URL")
assert(output.value==A.issueURL.."/new?template=scoring.md")
local oldLinks,oldPartners=db.links,db.partners
db.links={"item:123:private"}
db.partners={[db.links[1]]="item:456:private"}
click("Diagnostics off","Datos desactivados")
assert(generate():find("123,456") and not output.value:find("private") and output.value:find(A.version,1,true))
db.links,db.partners=oldLinks,oldPartners
click("Clear draft","Borrar borrador")
assert(not generate():find("Example") and not output.value:find(A.version,1,true))
click("Back to Database","Volver a la base")
assert(not output.owner.shown)
local count=#frames
SlashCmdList.ARCANELEDGER("report")
assert(output.owner.shown and #frames==count)
A.open("shop")
assert(not output.owner.shown)
print("Report privacy, templates and frame reuse passed",GetLocale())

click("Reports","Informes")
assert(output.owner.shown)
print("AH lookup, price conversion and Reports passed", GetLocale())
