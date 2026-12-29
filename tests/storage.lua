package.path = "PalCraftPlanner/Scripts/?.lua;" .. package.path
package.loaded.pcp_language=function(_,en) return en end
local Live,Model,View,Store=require("pcp_live"),require("pcp_model"),require("pcp_view"),require("pcp_store")
function StaticFindObject() return nil end
local d=Live.read()
assert(d.names.BowGun=="Crossbow")
-- Simulate Windows rename behavior without touching the user's saves.
local paths={}
local oldIO,oldOS=io,os
io={open=function(path,mode)
    if mode=="rb" and not paths[path] then return nil end
    return {write=function(_,content) paths[path]=content return true end,
        read=function() return paths[path] end,close=function() return true end}
end}
os={remove=function(path) paths[path]=nil end,rename=function(a,b)
    if not paths[a] or paths[b] then return nil end
    paths[b],paths[a]=paths[a],nil
    return true
end}
assert(Store.save(0,{BowGun=1},{}))
assert(Store.save(0,{BowGun=3,Musket=2},{MachineParts=false}))
local s=Model.new(d)
assert(s.goals.BowGun==3 and s.goals.Musket==2 and s.routes.MachineParts==false)
Model.refresh(s,{})
assert(s.tab==3 and View.render(s).tree.id=="BowGun")
Model.act(s,"tab",1)
assert(View.render(s).title=="Plan  ·  2 goals")
Model.act(s,"remove","Musket")
assert(Model.new(d).goals.Musket==nil)
for i=1,3 do
    assert(Store.save(i,{HandgunBullet=20*i},{}))
    assert(Store.load(d,i).HandgunBullet==20*i)
end
io,os=oldIO,oldOS
print("PASS: English output, Windows replacement, saved goals and preset files")
