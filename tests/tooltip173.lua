function GetLocale() return arg[1] or "enUS" end
local A,events,hook={},nil,nil
local count=0
local gear={[11]="ring1",[12]="ring2",[5]="robe",[16]="main",[17]="off"}
local values={ring1=10,ring2=20,ring3=15,robe=0,chest=12,main=9,off=8,staff=12}
local function slot(k)
 if k:match("ring") then return "INVTYPE_FINGER" end
 if k=="staff" then return "INVTYPE_2HWEAPON" end
 if k=="robe" then return "INVTYPE_ROBE" end
 return "INVTYPE_CHEST"
end
function GetInventoryItemLink(_,id) return gear[id] end
function UnitClass() return "Mage","MAGE" end
C_Item={GetItemInfoInstant=function(k) return 1,nil,nil,slot(k) end,
 GetItemInfo=function(k) if k=="uncached" then return end return k,nil,2,values[k],nil,nil,nil,nil,slot(k),1 end,
 GetItemStats=function(k) count=count+1 return {ITEM_MOD_SPELL_POWER_SHORT=(k=="chest" and 0 or k=="robe" and 3.6 or values[k] or 1), ITEM_MOD_STAMINA_SHORT=1} end}
local function mock()
 local t={lines={}}
 function t:HookScript(k,f) self[k]=f end
 function t:SetScript(k,f) self[k]=f end
 function t:RegisterEvent() end
 function t:AddLine(v) table.insert(self.lines,v) end
 function t:AddDoubleLine(a,b) table.insert(self.lines,a.." "..b) end
 function t:NumLines() return #self.lines end
 function t:Show() end
 function t:SetOwner() end
 function t:Hide() end
 function t:ClearLines() end
 function t:SetHyperlink(k) hook(self,{hyperlink=k}) end
 function t:GetItem() return "ring","ring3" end
 return t
end
function CreateFrame(kind) local f=mock() if kind=="Frame" then events=f end return f end
GameTooltip=mock()
ShoppingTooltip1=mock() ShoppingTooltip2=mock() ItemRefShoppingTooltip1=mock() ItemRefShoppingTooltip2=mock()
ItemRefTooltip=mock()
Enum={TooltipDataType={Item=0}}
TooltipDataProcessor={AddTooltipPostCall=function(t,fn) hook=fn end}
C_Item.GetDetailedItemLevelInfo=function(k) if k=="chest" then return 27 elseif k=="robe" then return 13 end end
for _,n in ipairs({"Locale","Profiles","Stats","Weights","Items","Auction","Upgrades"}) do assert(loadfile("ArcaneLedger/"..n..".lua"))("ArcaneLedger",A) end
events:OnEvent("PLAYER_LOGIN")
local function hover(k)
 GameTooltip.lines={}
 GameTooltip:OnTooltipCleared()
 hook(GameTooltip,{hyperlink=k})
 assert(not A.tipError,A.tipError)
 return table.concat(GameTooltip.lines,"; ")
end
SlashCmdList={}
assert(loadfile("ArcaneLedger/Boot.lua"))("ArcaneLedger",A)
local cmd=SlashCmdList.ARCANELEDGER
local db=A.character()
local initial=db.tooltip
cmd("tips") cmd("tips")
assert(initial==db.tooltip)
assert(#hover("ring3")>0)
GameTooltip:OnTooltipSetItem()
assert(#GameTooltip.lines==5)
cmd("tips off") cmd("tips")
assert(db.tooltip==false and hover("ring3")=="")
cmd("tips on")
assert(#hover("ring3")>0)
for _,tip in ipairs({ShoppingTooltip1,ShoppingTooltip2,ItemRefShoppingTooltip1,ItemRefShoppingTooltip2}) do
 tip:OnTooltipSetItem()
 hook(tip,{hyperlink="ring3"})
 assert(#tip.lines==2)
end
local queue={}
C_Timer={After=function(_,fn) queue[#queue+1]=fn end}
local current="uncached"
function GameTooltip:GetItem() return current,current end
function GameTooltip:IsShown() return true end
assert(hover(current)=="")
current="ring3"
table.remove(queue,1)()
assert(#GameTooltip.lines==0)
current="uncached"
assert(hover(current)=="")
table.remove(queue,1)()
table.remove(queue,1)()
assert(#queue==0)
assert(hover(current)=="")
local read=A.item
A.item=function(k) return read(k=="uncached" and "ring3" or k) end
table.remove(queue,1)()
assert(#GameTooltip.lines==5)
cmd("tiptest")
assert(not A.tipError)
print("Tooltip controls passed",GetLocale())
