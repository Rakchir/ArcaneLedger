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
local chest=gear(100,"CHEST",10,"6")
local head=gear(101,"HEAD",8,"5")
local ranged=gear(102,"RANGEDRIGHT",8,"5")
local rival=gear(103,"ROBE",9,"4")
db.links={chest,head,ranged}
local r,b,d=A.shopping(db,false)
assert(#r==3 and b.gain==10 and d.a.link==chest)
local picks,g,c=A.plan(r,100000,false)
assert(g==16 and c==100000 and not picks[b])
db.links[4]=rival
r=A.shopping(db,false)
local noLimit=A.plan(r,nil,false)
assert(noLimit[r[1]] and not noLimit[r[2]])
picks,g,c=A.plan(r,100000,false)
assert(g==17 and c==90000)
assert(A.setQuote(head,"0") and A.setQuote(ranged,""))
r=A.shopping(db,true)
picks,g,c=A.plan(r,0,true)
assert(g==8 and c==0)
picks,g,c=A.plan(r,60000,true)
assert(g==18 and c==60000)
for _,x in ipairs({{"FINGER",11},{"TRINKET",13}}) do
 local t,i=x[1],x[2]
 equipped[i]=gear(i*10,t,5)
 equipped[i+1]=gear(i*10+1,t,10)
 local l=gear(i*10+2,t,12,"2")
 local m=gear(i*10+3,t,15,"3")
 A.flush()
 db.links={l,m}
 r=A.shopping(db,false)
 assert(#r==3 and r[1].gain==12 and r[2].gain==10 and r[3].gain==7)
 picks,g,c=A.plan(r,50000,false)
 assert(g==12 and c==50000)
 picks,g,c=A.plan(r,30000,false)
 assert(g==10 and c==30000)
 records[l].unique=true
 records[l].id=records[m].id
 A.flush()
 assert(#A.shopping(db,false)==2)
 records[l].blocked=true
 records[m].required=80
 A.flush()
 assert(#A.shopping(db,false)==0)
end
db.links={sword,rod,other,ranged}
A.setQuote(sword,"1")
A.setQuote(rod,"1")
A.setQuote(other,"5")
A.setQuote(ranged,"2")
A.flush()
r=A.shopping(db,false)
picks,g,c=A.plan(r,40000,false)
assert(g==9.2 and c==40000)
A.open("shop")
local function click(s)
 for _,v in ipairs(frames) do if v.value==s and v.parent.scripts.OnClick then v.parent.scripts.OnClick() return end end
 error(s)
end
local function has(s)
 for _,v in ipairs(frames) do if type(v.value)=="string" and v.value:find(s,1,true) then return true end end
end
click(A.spanish and "Precios / Tope" or "Prices / Budget")
local budget
for _,v in ipairs(frames) do if v.scripts.OnEscapePressed and not rawget(v,"description") and v.value=="" then budget=v end end
assert(budget)
budget:SetText("-1")
click(A.L("Apply"))
assert(has(A.spanish and "Presupuesto no válido" or "Invalid budget"))
budget:SetText("4,0000")
click(A.L("Apply"))
assert(has("Plan 4g / 4g"))
assert(has(A.spanish and "Quedan 0g" or "Left 0g"))
assert(has(A.spanish and "Supera el tope" or "Over cap"))
assert(has(A.spanish and "En plan" or "In plan"))
click(A.spanish and "Mej/Oro" or "Up/Gold")
assert(has("Plan 4g / 4g"))
print("Gear and budget tests passed",GetLocale())
-- Independent exhaustive subset check against randomly generated slot conflicts.
math.randomseed(180)
for trial=1,150 do
 local options={}
 for i=1,8 do
  local v={slot=math.random(1,4),index=i,gain=math.random(-5,20)}
  if math.random(1,5)>1 then v.cost=math.random(0,25) end
  options[i]=v
 end
 local cap=math.random(0,50)
 local picks,g,c=A.plan(options,cap,false)
 local best,low=0,0
 for mask=0,255 do
  local slots,total,spent,ok={},0,0,true
  for i,v in ipairs(options) do
   if math.floor(mask/2^(i-1))%2==1 then
    if slots[v.slot] or not v.cost then ok=false break end
    slots[v.slot]=true
    total,spent=total+v.gain,spent+v.cost
   end
  end
  if ok and spent<=cap and (total>best or (total==best and spent<low)) then best,low=total,spent end
 end
 assert(g==best and c==low)
end
print("150 budget checks passed")
