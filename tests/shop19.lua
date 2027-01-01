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
local function click(s)
 for _,v in ipairs(frames) do if v.value==s and v.parent.scripts.OnClick then v.parent.scripts.OnClick(v.parent) return end end
 error(s)
end
local source,valid={},true
for i=1,40 do source[i]={gear(500+i,"HEAD",i),10000*i,true} end
records[source[40][1]].blocked=true
records[source[39][1]].required=60
source[41]={source[38][1],10000,false}
source[42]={gear(550,"HEAD",1),100,false}
A.browseRows=function() return {count=#source,valid=function()return valid end,
 get=function(i) local x=source[i] return x[1],x[2],x[3] end} end
A.open("shop")
drain()
local rows,best=A.shopping(db,false)
assert(#rows==8 and best.gain==38 and best.cost==10000 and not best.estimate)
click(A.spanish and "Mej/Oro" or "Up/Gold")
click(A.spanish and "Buscar mejoras" or "Find upgrades")
drain()
rows=A.shopping(db,true)
assert(rows[1].gain==1 and rows[1].cost==100)
local state
A.findUpgrades(db,false,function(k) state=k end)
valid=false
drain()
assert(state=="changed" and A.shopping(db,true)[1].gain==1)
valid=true
A.open("unpin")
assert(A.extraCount()==0)
A.browseRows=nil
GameTooltip:Show()
function GameTooltip:GetItem()return "blade",sword end
A.open("pin")
assert(A.extraCount()==1)
A.open("pin")
assert(A.extraCount()==0)
local lines={}
local tip={AddDoubleLine=function(_,k,v) lines[k]=v end}
A.setDetails(db,true)
A.breakdown(tip,records[sword])
local found=false
for k,v in pairs(lines) do if k:find("2 × 0.8",1,true) and v=="+1.60" then found=true end end
assert(found)
for i=1,4 do
 local key=gear(600+i,"WEAPONMAINHAND",25+i)
 db.links[i]=key
 db.partners[key]=gear(610+i,"HOLDABLE",10+i)
end
for i=1,8 do assert(A.pin(db,source[i][1])=="pinned") end
assert(A.pin(db,other)=="full")
A.open("shop")
local options,_,_,items=A.shopping(db,false)
assert(#items==16 and #options>=24)
click(A.spanish and "Precios / Tope" or "Prices / Budget")
click("1 / 2  >")
local n=0
for _,e in ipairs(frames) do
 if rawget(e,"description") and e.shown then n=n+1 e:SetText("0.25") end
end
assert(n==8,n)
click(A.L("Apply"))
local _,_,_,saved=A.shopping(db,false)
assert(saved[16].price==2500 and saved[1].price==nil)
A.open("unpin")
assert(#select(4,A.shopping(db,false))==8)
print("Discovery, pins, prices and stat details passed",GetLocale())
