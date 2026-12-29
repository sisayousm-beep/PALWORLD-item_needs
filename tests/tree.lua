package.path="PalCraftPlanner/Scripts/?.lua;"..package.path
local Model,View,Store=require("pcp_model"),require("pcp_view"),require("pcp_store")
function StaticFindObject() end
Store.load=function() return {BowGun=3,Musket=1},{} end
Store.save=function() return true end
local s=Model.new(require("pcp_live").read())
s.mode=4
s.manual={CopperOre=23,Wood=150,Stone=120}
local function render()
    Model.refresh(s,{})
    return View.render(s)
end
local v=render()
assert(v.tree.id=="BowGun" and v.tree.count==2 and v.tree.plan.raw.CopperOre==64)
assert(s.plan.raw.CopperOre==114 and v.rows[1].toggle=="BowGun")
assert(require("pcp_plan").solve(s.data,s.goals,{MachineParts=4}).raw.CopperOre==112)
local count,ore,shared=0,0,0
for _,r in ipairs(v.tree.rows) do
    if r.id=="CopperIngot" then
        count=count+1
        assert(r[3]=="0 / 32" and r.shared)
        shared=shared+r[2]
    elseif r.id=="CopperOre" then
        ore=ore+1
        assert(r.depth==2 and r.lines[1] and r[3]=="23 / 64" and r[4]=="41개 부족")
    end
end
assert(count==2 and ore==1 and shared==32)
Model.act(s,"fold","BowGun")
assert(#render().tree.rows==1)
Model.act(s,"unfold")
assert(#render().tree.rows>1)
Model.act(s,"cycleGoal",1)
assert(render().tree.id=="Musket")
Model.act(s,"showTree","BowGun")
s.manual.BowGun=3
v=render()
assert(#v.tree.rows==1 and v.rows[1].progress==1 and v.status:find("목표 달성"))
s.mode=3
v=render()
assert(not v.rows[1].progress and v.rows[1][3]=="— / 3")
Model.act(s,"remove","BowGun")
assert(render().tree.id=="Musket")
Model.act(s,"scope")
Model.search(s,"invalid query",0)
assert(not render().tree)
local parts={}
for i=1,18 do
    local id="Test"..i
    s.data.names[id]=id
    parts[id]=i
end
s.data.recipes.BowGun.materials=parts
s.id="BowGun"
s.qty=1
assert(#render().tree.rows==19 and s.pages==3)
Model.act(s,"page",2)
assert(#render().rows==3)
Model.act(s,"fold","BowGun")
assert(#render().rows==1 and s.page==1)
print("PASS: goal focus, branch totals, shared stock, folding, completed goals and empty preview")
