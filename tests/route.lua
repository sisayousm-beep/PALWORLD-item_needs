package.path="PalBreedPlanner/Scripts/?.lua;"..package.path
local C,T,R=require("pb_calc"),require("pb_traits"),require("pb_route")
local id=C.ids
local a,b,c,d=T.find("전설")[1],T.find("희귀")[1],T.find("장인 기질")[1],T.find("초절기교")[1]
local goal={a,b,c,d}
local function pal(i,s,slot,...) return {id=i,sex=s,slot=slot,skills={...}} end
local function verify(plan,box,target,g)
    assert(plan and plan.root.id==target)
    local _,seen=T.union(plan.root.skills,{})
    for _,k in ipairs(g) do assert(seen[k]) end
    local function check(p,sex,n)
        assert(not sex or p.sex==sex)
        if p.n then
            assert(p.n<n and plan.steps[p.n]==p)
        else
            local found=false
            for _,q in ipairs(box) do
                if p.slot==q.slot and p.id==q.id and p.sex==q.sex and p.skills==q.skills then found=true end
            end
            assert(found and p.gen==0)
        end
    end
    for i,p in ipairs(plan.steps) do
        assert(p.id==C.child(p.a.id,p.b.id) and p.gen==1+math.max(p.a.gen,p.b.gen))
        assert(p.normal>0 and p.normal<=p.special and p.special<=1)
        assert(p.lowNormal<=p.normal and p.lowSpecial<=p.special)
        check(p.a,1,i) check(p.b,2,i)
        local _,pool=T.union(p.a.skills,p.b.skills)
        for _,k in ipairs(p.skills) do assert(pool[k]) end
    end
    check(plan.root,nil,#plan.steps+1)
end
local box={pal(id.foxmage,1,1,a,b),pal(id.catmage,2,2,c,d)}
local p=R.solve(box,id.catmage_fire,goal)
verify(p,box,id.catmage_fire,goal)
assert(#p.steps==1 and p.root.normal==.1 and p.root.special==1)
local miss,msg=R.solve({box[1]},id.catmage_fire,goal)
assert(not miss and msg:find("장인 기질") and msg:find("초절기교"))
p=R.solve({box[1]},id.foxmage,{a}) assert(p.root.slot==1 and #p.steps==0)
assert(not R.solve({},id.anubis,{}))
assert(not R.solve({box[1]},id.anubis,{a}))
assert(not R.solve(box,id.kingwhale,{}))
-- Two males of the same species cannot supply the traits in one mating.
local split={pal(id.anubis,1,12,a),pal(id.anubis,1,14,b),pal(id.anubis,2,23,c,d)}
p=R.solve(split,id.anubis,goal)
verify(p,split,id.anubis,goal)
assert(p.root.gen==2 and #p.steps==2)
local sample={pal(id.sheepball,1,5,a),pal(id.catmage,2,42,b),pal(id.foxmage,1,17,c),pal(id.anubis,2,65,d)}
local ticks=0
p=R.solve(sample,id.anubis,goal,function() ticks=ticks+1 end)
verify(p,sample,id.anubis,goal)
print("PASS: direct, gender-specific, missing traits, already owned, split individuals, four donors",p.root.gen,#p.steps,ticks)


-- Independent oracle: expand every complete (species, sex, mask) combination,
-- including dominated states, for three generations without pruning.
local function brute(start)
    local sides={{},{}}
    local function add(sex,id,mask)
        sides[sex][16*id+mask]={id=id,mask=mask}
    end
    for _,p in ipairs(start) do
        local mask=0
        for j,k in ipairs(goal) do
            for _,v in ipairs(p.skills) do if v==k then mask=mask|(1<<(j-1)) end end
        end
        add(p.sex,p.id,mask)
    end
    local first={}
    for gen=1,3 do
        local children={}
        for _,m in pairs(sides[1]) do
            for _,f in pairs(sides[2]) do
                local id=C.child(m.id,f.id)
                local mask=m.mask|f.mask
                if mask==15 and not first[id] then first[id]=gen end
                children[id*16+mask]=true
            end
        end
        for key in pairs(children) do
            for sex=1,2 do add(sex,key//16,key%16) end
        end
    end
    return first
end
local sample2={pal(id.kirin,1,1,a),pal(id.snowpeafowl,2,5,b),pal(id.volcanodragon,1,9,c),
    pal(id.volcanicmonster_ice,2,13,d)}
local n=0
for _,start in ipairs({sample,sample2,split}) do
    -- The same reachable states on either side of the large-box shortcut.
    local expanded={}
    for i=1,72 do expanded[i]=start[(i-1)%#start+1] end
    for target,min in pairs(brute(start)) do
        local tree=R.solve(start,target,goal)
        verify(tree,start,target,goal)
        assert(tree.root.gen==min)
        local large=R.solve(expanded,target,goal)
        verify(large,start,target,goal)
        assert(large.root.gen==min)
        n=n+1
    end
end
assert(n>20)
print("PASS: minimum generation vs independent unpruned search",n)
local M=require("pb_model")
local E=require("pb_editor")
local s=M.new()
local function act(a,v) M.act(s,a,v) end
local function tree(a,v) act("tree",{a,v}) end
local function wait()
    local t=0
    while s.job do M.tick(s) t=t+1 assert(t<400) end
end
E.replaceBox(s.editor,sample2)
for _,v in ipairs(sample2) do s.owned[v.id]=v.sex end
act("tab",3) act("editGoal")
for _,id in ipairs(goal) do act("skill",id) end
assert(not s.job and not s.plan) tree('apply') wait()
local t=s.plan
assert(t.root.gen==2 and #t.steps==3 and t.focus==t.root)
tree("node",2) assert(t.focus.n==1)
tree("node",2) assert(t.inspect.slot)
tree("root") tree("done") assert(not t.done[3] and t.focus.n==1)
tree("done") tree("done") tree("done")
assert(t.done[3] and t.done[2] and t.done[1])
tree("node",2) tree("done")
assert(not t.done[3] and t.done[2] and not t.done[1])
act("tab",4) act("tab",3)
assert(s.plan==t and s.plan.done[2])
act("goalSlot",1) assert(not s.job and not s.plan) tree("apply") wait()
assert(s.plan~=t and #s.plan.goal==3)
act("tab",2)
s.m,s.f=id.foxmage,id.catmage
act("tab",4) act("focus",1) act("reset") act("skill",a) act("register")
assert(#s.manual==1 and s.manual[1].skills[1]==a)
act("register") assert(#s.manual==0)
s=M.new()
E.replaceBox(s.editor,sample)
for _,v in ipairs(sample) do s.owned[v.id]=v.sex end
s.editor.lists[3]=goal
act("tab",3) tree("apply") assert(s.job)
tree("stop") assert(not s.job and not s.plan)
tree("retry") wait() verify(s.plan,sample,id.anubis,goal)
print("PASS: step navigation, completion, dependent undo, manual entry, caching, interruption and retry")


-- Stress a dense box and ensure cancelled work cannot publish stale results.
local big={}
for id,palData in ipairs(C.pals) do
    if not palData.blocked then
        for i=1,5 do
            local k=#big+1
            big[k]=pal(id,i%2+1,k,goal[(id+i)%4+1])
        end
    end
end
local slices=0
local full=R.solve(big,id.anubis,goal,function() slices=slices+1 end)
verify(full,big,id.anubis,goal)
assert(full.root.gen==2 and slices>0 and slices<15)
print("PASS: dense box",#big,"profiles",slices,"yields")


s=M.new()
E.replaceBox(s.editor,big)
for _,v in ipairs(big) do s.owned[v.id]=3 end
s.editor.lists[3]={a,b,c,d}
act("tab",3) tree("apply") wait()
local original=s.plan
act("pick",id.catmage_fire) tree("apply") wait()
act("pick",id.anubis) tree("apply")
assert(not s.job and original==s.plan and s.plan)
act("male",id.foxmage)
assert(not s.plan and s.job)
wait() assert(s.plan and s.plan~=original)
act("reset") act("reset")
assert(not s.plan and not s.job and not s.confirmed and not s.donors)
print("PASS: cache hit and invalidation after toggling ownership and reset")
