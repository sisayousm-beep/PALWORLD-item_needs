package.path="PalBreedPlanner/Scripts/?.lua;"..package.path
local C,R,E,T=require("pb_calc"),require("pb_route"),require("pb_eggs"),require("pb_traits")
local id=C.ids
local target=id.anubis
local goal={1,2,3,4}
local function eq(x,y) assert(math.abs(x-y)<1e-7,("%g ~= %g"):format(x,y)) end
local function pal(i,sex,slot,...)
    assert(i)
    return {id=i,sex=sex,slot=slot,skills={...}}
end
local function verify(t,sex,goals)
    local sum=0
    local function uses(node,s)
        assert(node.sex==s)
        if node.source then assert(node.source.sex==s and node.source.id==node.id) end
    end
    assert(t.root.id==target)
    if sex~=0 then assert(t.root.sex==sex) end
    for i,p in ipairs(t.steps) do
        assert(p.n==i and C.child(p.a.id,p.b.id)==p.id)
        uses(p.a,1) uses(p.b,2)
        for _,q in ipairs({p.a,p.b}) do
            assert(q.source or q.n<p.n and t.steps[q.n]==q)
        end
        local _,seen=T.union(p.a.skills,p.b.skills)
        for _,k in ipairs(p.skills) do assert(seen[k]) end
        local male=C.pals[p.id].male/100
        eq(p.rate,p.sex==0 and 1 or p.sex==1 and male or 1-male)
        eq(p.pass*p.rate,p.chance)
        assert(p.chance>0 and p.chance<=1.0000001)
        assert(not p.clean or (p~=t.root and not t.cake))
        sum=sum+1/p.chance
    end
    local _,seen=T.union(t.root.skills,{})
    for _,k in ipairs(goals) do assert(seen[k]) end
    eq(sum,t.eggs)
end
local function solve(box,sex,cake,goals)
    goals=goals or goal
    local base=E.score(assert(R.solve(box,target,goals,nil,sex)),cake)
    local ticks=0
    local t=E.improve(base,box,goals,sex,cake,function() ticks=ticks+1 end)
    verify(t,sex,goals)
    assert(t.eggs<=base.eggs+1e-8 and ticks<50)
    return t,base
end
eq(T.exact(2,2),.24)
eq(T.exact(4,2),.02)
eq(T.exact(4,4),.1)
eq(T.exact(2,0),0)
eq(T.exact(0,0),.4)
local pair={pal(target,1,1,1,2),pal(target,2,2,3,4)}
eq(solve(pair,0,false).eggs,10)
eq(solve(pair,1,false).eggs,20)
eq(solve(pair,2,true).eggs,2)
eq(solve(pair,1,false,{1,2}).eggs,0)
assert(solve(pair,2,false,{1,2}).eggs>0)
local dirty={pal(target,1,1,1,2,5,6),pal(target,2,2,3,4,7,8),pal(target,2,3)}
local t,base=solve(dirty,0,false)
print("extra generation",base.eggs,t.eggs,t.root.gen)
eq(base.eggs,700)
assert(t.root.gen>base.root.gen and t.eggs<base.eggs and t.steps[1].clean)
local special=solve(dirty,0,true)
assert(special.eggs<=70.000001)
local overlap={pal(target,1,1,1,2,5,6),pal(target,1,2,1,2,7,8),pal(target,2,3,3,4,7,8)}
t,base=solve(overlap,0,false)
assert(t.eggs<=150.0001 and t.eggs<base.eggs)
local mixed={pal(id.leafprincess,1,1,1),pal(id.flowerdoll,2,2,2),
    pal(id.amaterasuwolf_dark,1,3,3),pal(id.herculesbeetle_ground,2,4,4)}
t,base=solve(mixed,0,false)
print("gender",base.eggs,t.eggs,C.pals[t.root.a.id].name,C.pals[t.root.b.id].name)
assert(t.root.a.id==id.icenarwhal and t.root.b.id==id.lilyqueen)
eq(t.eggs,10+1/(.58*.24)+1/(.7*.24))
-- Force the valid but more expensive reverse orientation as the starting tree.
local x,y=t.root.a,t.root.b
local flipped=E.score(R.finish({id=target,a=y,b=x,mask=15},goal,0),false)
eq(flipped.eggs,10+1/(.3*.24)+1/(.42*.24))
local fixed=E.improve(flipped,mixed,goal,0,false)
eq(fixed.eggs,t.eggs)
print(("reversed parents: %.2f -> %.2f eggs"):format(flipped.eggs,fixed.eggs))
-- Multiple generations and branches reusing a child should be billed once.
local deep={pal(id.sheepball,1,5,1),pal(id.catmage,2,42,2),pal(id.foxmage,1,17,3),pal(id.anubis,2,65,4)}
for sex=0,2 do for _,cake in ipairs({true,false}) do solve(deep,sex,cake) end end
for sex=0,2 do
    for _,cake in ipairs({true,false}) do
        solve(mixed,sex,cake)
        solve(dirty,sex,cake)
        solve(overlap,sex,cake)
    end
end
print("PASS: target sex, distinct pools, cleaner intermediate, gender reversal, both cakes and expected eggs")
