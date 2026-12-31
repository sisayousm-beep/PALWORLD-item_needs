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
local name
for path in pairs(paths) do if path:match("planner%-0%.txt$") then name=path end end
-- A missing building must survive editing the other targets and a restart.
paths[name]="PCP2\nG\tbowgun\t3\nG\tbuild:Test\t4\nR\tMachineParts\t-\n"
s=Model.new(d)
assert(s.goals.BowGun==3 and #s.pending==1)
Model.act(s,"stock")
Model.act(s,"filter")
Model.act(s,"slot")
Model.act(s,"manualQty",231)
Model.act(s,"manual","Wood")
Model.act(s,"tab",6)
Model.act(s,"quantity",33)
assert(paths[name]:find("build:Test",1,true))
d.recipes["build:Test"]={building=true,output=1,materials={Wood=1}}
d.names["build:Test"]="Test"
d.all[#d.all+1]="build:Test"
s=Model.new(d)
assert(s.goals["build:Test"]==4 and s.goals.BowGun==3 and #s.pending==0)
assert(s.routes.MachineParts==false and s.tab==6 and s.mode==4 and s.slot==2 and s.filter)
assert(s.qty==33 and s.id=="BowGun" and s.focus=="BowGun" and s.manual.Wood==231)
Model.refresh(s,{})
assert(s.plan and s.stock.Wood==231)
Model.act(s,"showTree","build:Test")
s=Model.new(d)
assert(s.tab==3 and s.focus=="build:Test" and s.id==s.focus)
Model.act(s,"stock")
local good=paths[name..".bak"]
paths[name]=paths[name]:sub(1,-6)
s=Model.new(d)
assert(s.mode==4 and s.message:find("backup") and s.goals["build:Test"]==4)
Model.act(s,"zero","Wood")
assert(paths[name..".bak"]==good and Model.new(d).manual.Wood==nil)
s=Model.new(d)
assert(not Store.pinned())
Model.act(s,"pin",true)
assert(Store.pinned() and Model.new(d).pinned)
Model.act(s,"pin",false)
assert(not Store.pinned())
local previous=paths[name]
local rename=os.rename
os.rename=function(from,to)
    if from==name..".tmp" then return nil end
    return rename(from,to)
end
Model.act(s,"remove","BowGun")
assert(s.saveFailed and paths[name]==previous and Model.new(d).goals.BowGun==3)
io,os=oldIO,oldOS
print("PASS: legacy migration, delayed recipes, settings, backup recovery and rename rollback")
print("PASS: English output, Windows replacement, saved goals and preset files")
