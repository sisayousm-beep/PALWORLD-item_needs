package.path="PalBreedPlanner/Scripts/?.lua;"..package.path
local c=require("pb_calc")
local id=c.ids
assert(#c.pals==301 and c.find("아 누비스",{})[1]==id.anubis and c.find("139",{})[1]==id.anubis)
assert(c.find("3B",{})[1]==id.chickenpal_gold and #c.find("????",{})==0)
assert(c.child(id.catmage,id.foxmage)==id.foxmage_dark)
assert(c.child(id.foxmage,id.catmage)==id.catmage_fire)
assert(not c.child(id.kingwhale,id.catmage))
assert(c.child(id.chickenpal_gold,id.chickenpal_gold)==id.chickenpal)
local n=0
for i,p in ipairs(c.pals) do
    for _,r in ipairs(c.parents(i,{})) do
        assert(c.child(r.m,r.f)==i)
        if not r.fixed then assert(c.child(r.f,r.m)==i) end
        n=n+1
    end
end
assert(n==44851)
local function checkRoute(start,target)
    local rows,problem=c.route(start,target)
    local have={}
    for k,v in pairs(start) do have[k]=v end
    for i,r in ipairs(rows) do
        assert(c.has(have,r.m,1) and c.has(have,r.f,2))
        assert(c.child(r.m,r.f)==r.c)
        if r.sex>0 then have[r.c]=(have[r.c] or 0)|r.sex
        else assert(i==#rows and r.c==target) end
    end
    return rows
end
local box={[id.foxmage]=1,[id.catmage]=2}
assert(#checkRoute(box,id.catmage_fire)==1)
assert(#c.parents(id.catmage_fire,box,true)==1 and #c.parents(id.foxmage_dark,box,true)==0)
assert(#checkRoute({},id.anubis)==0 and #checkRoute({[id.sheepball]=1},id.anubis)==0)
assert(#checkRoute({[id.anubis]=3},id.anubis)==1)
local selected={[id.sheepball]=1,[id.anubis]=2}
local complex=0
for i=1,#c.pals do
    local route=checkRoute(selected,i)
    if #route>=2 then complex=complex+1 end
end
assert(complex>10)
print("PASS: "..n.." recipes, gender, search, "..complex.." multistep routes")
