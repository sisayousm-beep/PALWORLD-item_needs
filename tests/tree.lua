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
assert(s.plan.raw.CopperOre==114 and v.tree.nodes[1].id=="BowGun")
assert(require("pcp_plan").solve(s.data,s.goals,{MachineParts=4}).raw.CopperOre==112)
local count,ore,shared=0,0,0
for _,r in ipairs(v.tree.nodes) do
    if r.id=="CopperIngot" then
        count=count+1
        assert(r.have==0 and r.total==32 and r.shared)
        shared=shared+r.amount
    elseif r.id=="CopperOre" then
        ore=ore+1
        assert(r.level==2 and r.have==23 and r.total==64 and r.status=="부족 41")
    end
end
assert(count==2 and ore==1 and shared==32)
local function checkLayout(t)
    assert(#t.nodes<=11 and #t.lines<=22 and t.nodes[1].cx==706)
    for i,a in ipairs(t.nodes) do
        assert(a.x>=344 and a.x+a.w<=1068 and a.y+a.h<=528)
        for j=1,i-1 do
            local b=t.nodes[j]
            assert(a.level~=b.level or a.x>=b.x+b.w or b.x>=a.x+a.w)
        end
    end
end
checkLayout(v.tree)
assert(#v.tree.lines>0)
Model.act(s,"branch",{id="CopperIngot",via="MachineParts"})
v=render()
assert(v.tree.depth==2 and v.tree.nodes[2].id=="CopperIngot" and v.tree.nodes[3].id=="CopperOre")
Model.act(s,"up")
assert(render().tree.nodes[2].id=="MachineParts")
s.manual.MachineParts=6
assert(render().tree.depth==0)
s.manual.MachineParts=nil
Model.act(s,"fold","BowGun")
assert(#render().tree.nodes==1)
Model.act(s,"unfold")
assert(#render().tree.nodes>1)
Model.act(s,"cycleGoal",1)
assert(render().tree.id=="Musket")
Model.act(s,"showTree","BowGun")
s.manual.BowGun=3
v=render()
assert(#v.tree.nodes==1 and v.tree.nodes[1].progress==1 and v.status:find("목표 달성"))
s.mode=3
v=render()
assert(not v.tree.nodes[1].progress and v.tree.nodes[1].status=="필요 3")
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
assert(#render().tree.nodes==6 and s.pages==4)
checkLayout(render().tree)
Model.act(s,"page",3)
assert(#render().tree.nodes==4)
Model.act(s,"fold","BowGun")
assert(#render().tree.nodes==1 and s.page==1)
print("PASS: goal focus, branch totals, shared stock, folding, completed goals and empty preview")
