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
if io.open("ArcaneLedger/Planner.lua") then loadfileA("Planner") end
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
loadfileA('Panel')
local db={class=1,spec=1,links={sword,rod,staff}}
ArcaneLedgerCharacter=db
A.open("show")
local function row(link)
 for _,f in ipairs(frames) do if f.link==link and rawget(f,"bar") then return f end end
end
local function check()
 local r=assert(row(sword))
 assert(db.partners[sword]==rod and r.pairFrame.shown)
 assert(r.score.value=="32.00" and r.rank.value:find("+1.20",1,true))
 assert(r.score.color[2]==.831 and row(staff).score.color[2]~=.831)
end
check()
A.open(other)
local offer={}
GameTooltip.GetOwner=function() return offer end
local function quote(link,unit,group)
 offer.arcaneLedgerOffer={link=link,unit=unit,group=group}
 A.captureQuote(link)
end
quote(other,50000,true)
quote(sword,5000,false)
local res,best,deal=A.shopping(db,false)
assert(#res==3 and best.a.link==other and best.estimate and best.cost==50000)
assert(deal==best)
assert(res[2].cost==nil and res[2].ratio==nil)
quote(rod,2500,false)
res,best,deal=A.shopping(db,true)
assert(best.a.link==other and math.abs(best.ratio-1.12)<0.0001)
assert(deal.b.link==rod and deal.cost==7500 and math.abs(deal.ratio-1.6)<.0001 and deal==res[1])
assert(not A.setQuote(sword,"-1") and not A.setQuote(sword,"1.00001"))
assert(A.setQuote(sword,"0") and A.setQuote(rod,"0,5000"))
res,best,deal=A.shopping(db,true)
assert(deal.cost==5000 and deal.ratio==2.4)
assert(A.setQuote(rod,"0"))
res,best,deal=A.shopping(db,true)
assert(deal==best)
A.dropQuote()
res,best,deal=A.shopping(db,true)
assert(not deal and best)
A.open("shop")
local function click(s)
 for _,v in ipairs(frames) do if v.value==s and v.parent.scripts.OnClick then v.parent.scripts.OnClick() return end end
 error(s)
end
local es=A.spanish
click(es and "Precios / Tope" or "Prices / Budget")
for _,v in ipairs(frames) do if rawget(v,"original") and v.link then v:SetText("1.2500") end end
click(A.L("Apply"))
res,best,deal=A.shopping(db,true)
assert(deal.cost==12500 and res[2].cost==25000)
click(es and "Mej/Oro" or "Up/Gold")
click(es and "Volver a comparar" or "Back to comparison")
A.open("clear")
assert(#A.shopping(db,false)==0)
for i=1,4 do A.open(mock(10+i,"WEAPONMAINHAND",i,20)) end
for i=1,4 do A.open(mock(20+i,"HOLDABLE",i,0)) end
assert(#db.links==4)
for i=1,4 do assert(db.partners[db.links[i]]=="item:"..(25-i)) end
A.open("shop")
assert(#A.shopping(db,false)==20)

A.open('clear')
function CanDualWield() return true end
for i=1,8 do A.open(mock(30+i,"WEAPON",i,20)) end
local count=#A.shopping(db,true)
assert(count==36,count)
local t=os.clock()
for i=1,2000 do A.shopping(db,true) end
print("36 results ms",(os.clock()-t)/2)
GameTooltip:Show()
local link
function GameTooltip:GetItem() return "Auction",link end
local function trial(start)
 collectgarbage("collect")
 local before=collectgarbage("count")
 for i=start,start+999 do
  link="item:"..i
  records[link]=records[staff]
  offer.arcaneLedgerOffer={link=link,unit=12345}
  A.open("add")
  records[link]=nil
 end
 collectgarbage("collect")
 print("rejectedKB",collectgarbage("count")-before)
 assert(#db.links==4)
end
local initial=A.plannerStats()
trial(1000)
trial(2000)
assert(A.plannerStats()==initial)
collectgarbage("collect")
local n=collectgarbage("count")
A.dropQuote()
collectgarbage("collect")
print("freedKB",n-collectgarbage("count"))
A.open("clear")
link=other
offer.arcaneLedgerOffer={link=link,unit=51000}
A.open("add")
local res=A.shopping(db,false)
assert(res[1].cost==51000)
offer.arcaneLedgerOffer.unit=41000
A.open("add")
res=A.shopping(db,false)
assert(res[1].cost==41000)
print("add and reprice passed")
local _,h,b=A.plannerStats()
A.shopping(db,true)
local _,h2,b2=A.plannerStats()
assert(h2==h+1 and b2==b)
A.flush()
A.shopping(db,false)
assert(select(3,A.plannerStats())==b+1)
local previous=A.activeWeights
A.activeWeights={}
A.shopping(db,false)
assert(select(3,A.plannerStats())==b+2)
A.activeWeights=previous
A.shopping(db,true)
assert(select(3,A.plannerStats())==b+3)
print("cache invalidation passed")
