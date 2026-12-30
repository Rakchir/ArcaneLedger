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
local base=gear(910,"2HWEAPON",110.50)
equipped[16]=base
A.flush()
local tie=gear(911,"2HWEAPON",110.50,"5.001")
local lower=gear(912,"2HWEAPON",84.35,"1.9389")
local low=gear(913,"2HWEAPON",77)
db.links={tie,lower,low}
A.open("shop")
local function find(s)
 for _,x in ipairs(frames) do if x.value==s then return x end end
 error(s)
end
find(A.spanish and "Igual" or "Same")
find("5g 10c")
find("1g 93s 89c")
find(A.spanish and "Sin precio" or "Unknown")
find(A.spanish and "Conserva tu equipo. Nada aquí lo mejora." or "Keep your gear. Nothing here scores higher.")
assert(not find(A.spanish and "Siguiente" or "Next").parent.shown)
local offer=gear(999,"2HWEAPON",120)
local price=20000
A.browseRows=function() return {count=1,valid=function()return true end,get=function()return offer,price,true end} end
local function run()
 local done
 A.findUpgrades(db,false,function(k,n) assert(k=="ready" and n==1) done=true end)
 drain()
 assert(done)
 return A.shopping(db,false)[1]
end
local calls=0
local upgrade=A.upgrade
A.upgrade=function(...) calls=calls+1 return upgrade(...) end
assert(run().cost==20000)
price=30000
assert(run().cost==30000)
assert(A.discoveryReport():find(A.spanish and "caché 1" or "reused 1",1,true))
equipped[16]=low
A.flush()
assert(run().gain==43)
assert(A.discoveryReport():find(A.spanish and "caché 0" or "reused 0",1,true))
print("Display and repricing passed",GetLocale())
