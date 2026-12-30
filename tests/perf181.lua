-- Run from the repository root with texlua tests/perf181.lua enUS.
local file=assert(io.open("tests/gear18.lua"))
local src=file:read("*a")
file:close()
local start=assert(src:find("-- Independent exhaustive",1,true))
local test=[=[
local function measure(label,n,fn)
 for i=1,30 do fn(i) end
 collectgarbage("collect")
 local mem=collectgarbage("count")
 local size=#frames
 local t=os.clock()
 for i=1,n do fn(i) end
 local us=(os.clock()-t)*1000000/n
 collectgarbage("collect")
 assert(#frames==size)
 print("BENCH",label,us,collectgarbage("count")-mem)
end
measure("cached",25000,function(i) A.shopping(db,i%2==0) end)
measure("refresh",3500,A.redraw)
local function prices() click(A.spanish and "Precios / Tope" or "Prices / Budget") end
prices()
budget:SetText("0")
click(A.L("Apply"))
assert(has(A.spanish and "No hay mejoras con precio" or "No priced upgrade fits"))
prices()
budget:SetText("8")
click(A.spanish and "Cancelar" or "Cancel")
assert(has(A.spanish and "No hay mejoras con precio" or "No priced upgrade fits"))
prices()
budget:SetText("")
click(A.L("Apply"))
assert(has(A.spanish and "Pasa el cursor para ver puntos" or "Hover for scores"))
A.open("clear")
db.links={}
db.partners={}
for i=1,4 do db.links[i]=gear(400+i,"FINGER",10+i,tostring(i)) end
A.flush()
local old=GetInventoryItemLink
local reads=0
function GetInventoryItemLink(u,i)
 if i==11 or i==12 then reads=reads+1 end
 return old(u,i)
end
local rows=A.shopping(db,false)
assert(#rows==10)
print("ring_reads",reads)
A.open("shop")
click(A.spanish and "Siguiente" or "Next")
assert(has("2 / 2"))
A.redraw()
assert(has("2 / 2"))
click(A.spanish and "Anterior" or "Previous")
assert(has("1 / 2"))
measure("rings",2500,function(i)
 A.setQuote(db.links[1],tostring(1+i%2))
 local choices=A.shopping(db,false)
 assert(#choices==10)
end)
equipped[11]=gear(500,"FINGER",30)
A.flush()
local new=A.shopping(db,false)
assert(new[1].gain==4)
print("refresh checks passed")
]=]
assert((loadstring or load)(src:sub(1,start-1)..test))()
