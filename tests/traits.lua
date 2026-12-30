package.path="PalBreedPlanner/Scripts/?.lua;"..package.path
local T=require("pb_traits")
local function eq(a,b) assert(math.abs(a-b)<1e-9,("%.12g ~= %.12g"):format(a,b)) end
local a,b,c,d=T.find("전설")[1],T.find("희귀")[1],T.find("염제")[1],T.find("빙제")[1]
local skill=T.find("장인 기질")[1]
local high=T.find("초절기교")[1]
local special=T.find("불사신")[1]
assert(#T.skills==125 and T.find("Legend")[1]==a and T.find("장인기질")[1]==skill)
local r=T.calculate({a,b},{c,d},{a,b,c,d})
eq(r[1].direct,.1) eq(r[1].any,.1) eq(r[1].clean,.1)
eq(r[2].any,1) eq(r[2].clean,1)
r=T.calculate({a,b,skill},{a,c,d},{a,b,c,d})
assert(r.n==5)
eq(r[1].any,.02) eq(r[2].any,.2)
r=T.calculate({a},{a},{a})
eq(r[1].any,1) eq(r[1].clean,.4) eq(r[2].any,1) eq(r[2].clean,0)
r=T.calculate({a},{b},{a,b})
eq(r[1].any,.6) eq(r[1].clean,.24)
r=T.calculate({}, {},{})
eq(r[1].clean,.4) eq(r[2].clean,0)
r=T.calculate({a,b},{c},{a,b,c,skill})
eq(r[2].any,100/7360)
r=T.calculate({a,b},{c},{a,b,c,high})
eq(r[2].any,5/7360)
r=T.calculate({a,b},{c},{a,b,c,special})
eq(r[2].any,0)
r=T.calculate({a,b},{c,d},{a,b},true)
eq(r[1].any,1/6) eq(r[2].any,1/6)
r=T.calculate({a,b},{c,d},{special,high},true)
eq(r[1].any,1/60) eq(r[2].any,1/60)
r=T.calculate({special,high},{},{special,high},true)
eq(r[1].any,1) eq(r[2].any,1)
for _,mutation in ipairs({true,false}) do
    for i=1,125 do
        local t=T.calculate({a,b,skill,high},{c,d,special},{i},mutation)
        for j=1,2 do assert(t[j].any>=t[j].clean and t[j].any<=1 and t[j].clean>=0) end
    end
end
print("PASS: 125 traits, duplicates, direct inheritance, weighted fills, both cakes, mutation condition")


local C,M,E=require("pb_calc"),require("pb_model"),require("pb_editor")
local state=M.new()
local e=state.editor
local function act(k,v) M.act(state,k,v) end
act("search","139")
act("tab",4)
act("only")
for _,i in ipairs(state.matches) do assert(T.skills[i].group==0) end
act("focus",1)
act("skill",a) act("skill",b)
act("focus",2)
act("skill",b) act("skill",c) act("skill",d)
act("copy")
assert(#e.lists[3]==4 and e.focus==3)
local cached=e.result
for i=1,500 do M.tick(state) end
assert(e.result==cached)
act("skill",skill)
assert(state.note and #e.lists[3]==4)
act("slot",{3,4})
assert(#e.lists[3]==3)
act("skill",a)
assert(#e.lists[3]==2)
act("reset") assert(#e.lists[3]==0)
act("recommend") assert(state.note and not e.job)
act("tab",2) assert(state.query=="139")
state.m,state.f=C.ids.foxmage,C.ids.catmage
act("tab",4)
act("skill",a) act("skill",b)
local box={}
for i=1,40 do
    box[#box+1]={id=state.m,sex=1,skills=i==12 and {a} or {a,c},slot=i}
    box[#box+1]={id=state.f,sex=2,skills=i==34 and {b} or {},slot=i+40}
end
box[#box+1]={id=state.f,sex=1,skills={a,b},slot=81}
box[#box+1]={id=state.m,sex=2,skills={},slot=82}
E.replaceBox(e,box)
act("recommend") assert(e.job)
act("tab",2) assert(not e.job)
act("tab",4) act("recommend")
local ticks=0
while e.job do M.tick(state) ticks=ticks+1 assert(ticks<100) end
assert(ticks==1 and #e.best==5)
assert(e.selected[1].slot==12 and e.selected[2].slot==74)
eq(e.result[1].direct,.6)
act("recommend") assert(e.index==2)
act("parent",1) assert(e.selected[1] and not e.best)
local p=e.selected[1]
act("slot",{1,1})
assert(not e.selected[1] and #p.skills==#e.lists[1]+1)
-- A larger scan must still be cancellable after starting the compact index.
for i=83,600 do box[i]={id=state.m,sex=1,slot=i,skills={a}} end
E.replaceBox(e,box)
act("recommend") M.tick(state) assert(e.job)
act("tab",2) assert(not e.job)
print("PASS: edit limits, caching, targeting, 1600 pairs across "..ticks.." ticks, ranked slots and cancellation")


-- Compare compacted candidates to all individual pairings, including ties.
local profiles={}
for i=1,160 do
    local skillSet=({{a,c},{d},{a,b},{b,a},{skill},{},{a},{c,d},{high,c}})[(i%9)+1]
    profiles[i]={id=C.ids.anubis,sex=(i%2)+1,slot=i,skills=skillSet}
end
E.replaceBox(e,profiles)
e.pair={c=C.ids.anubis}
state.tab=4
for _,wanted in ipairs({{},{a},{a,b,c,d},{c,high,skill}}) do
    e.lists[3]=wanted
    e.best,e.index=nil,nil
    act("recommend")
    while e.job do M.tick(state) end
    local scores={}
    for i=2,160,2 do
        for j=1,159,2 do
            local pool,seen=T.union(profiles[i].skills,profiles[j].skills)
            local missing=0
            for _,k in ipairs(wanted) do if not seen[k] then missing=missing+1 end end
            scores[#scores+1]=(missing*10+#pool)*1e9+i*30000+j
        end
    end
    table.sort(scores)
    for i=1,5 do assert(scores[i]==e.best[i].score) end
end
print("PASS: top five match exhaustive ranking for 25600 comparisons")
