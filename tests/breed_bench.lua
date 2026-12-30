-- Lua 5.4, deterministic workloads. A yield is a deferred work slice, not an FPS measurement.
package.path="PalBreedPlanner/Scripts/?.lua;"..package.path
local R,C,M,E=require("pb_route"),require("pb_calc"),require("pb_model"),require("pb_editor")
local goal={1,2,3,4}
local dense={}
for id,p in ipairs(C.pals) do
    if not p.blocked then
        for i=1,5 do
            dense[#dense+1]={id=id,sex=i%2+1,slot=#dense+1,skills={goal[(id+i)%4+1]}}
        end
    end
end
local function measure(name,fn)
    collectgarbage("collect")
    local start=os.clock()
    local count=fn()
    local elapsed=os.clock()-start
    print(("%s   yields=%d   CPU=%.2f ms"):format(name,count,elapsed*1000))
end
local function route(box,keys,gen)
    local n=0
    local p=R.solve(box,C.ids.anubis,keys,function() n=n+1 end)
    assert(p.root.gen==gen)
    return n
end
measure("dense-1495",function() return route(dense,goal,2) end)
local sparse={}
for i,id in ipairs({C.ids.sheepball,C.ids.catmage,C.ids.foxmage,C.ids.anubis}) do
    sparse[i]={id=id,sex=(i-1)%2+1,slot=i,skills={i}}
end
measure("sparse-4",function() return route(sparse,goal,5) end)
local function rank(box,target)
    local s=M.new()
    M.act(s,"tab",4)
    local e=s.editor
    E.replaceBox(e,box)
    e.pair={c=target}
    e.lists[3]=goal
    M.act(s,"recommend")
    local n=0
    while e.job do M.tick(s) n=n+1 end
    assert(e.best and #e.best==5)
    return n-1
end
measure("rank-1495",function() return rank(dense,C.ids.anubis) end)
local same={}
for i=1,400 do
    same[i]={id=C.ids.anubis,sex=i%2+1,slot=i,skills=i%2==1 and {1,2} or {3,4}}
end
measure("rank-duplicates-400",function() return rank(same,C.ids.anubis) end)
measure("revisit-5",function()
    local s=M.new()
    for _,p in ipairs(dense) do s.owned[p.id]=3 end
    E.replaceBox(s.editor,dense)
    s.editor.lists[3]=goal
    M.act(s,"tab",3)
    local n=0
    for i=1,5 do
        if i>1 then M.act(s,"pick",i%2==1 and C.ids.anubis or C.ids.catmage_fire) end
        M.act(s,"tree",{"apply"})
        while s.job do M.tick(s) n=n+1 end
        assert(s.plan and s.plan.root.id==s.goal)
    end
    return n
end)
