package.path="PalBreedPlanner/Scripts/?.lua;"..package.path
local M,C,T=require("pb_model"),require("pb_calc"),require("pb_traits")
local disk,writes={},0
local oldIO,oldOS=io,os
io={open=function(path,mode)
    if mode=="rb" and not disk[path] then return nil end
    return {write=function(_,v) disk[path]=v writes=writes+1 return true end,
        read=function() return disk[path] end,close=function() return true end}
end}
os={remove=function(path) disk[path]=nil end,rename=function(a,b)
    if not disk[a] or disk[b] then return nil end
    disk[b],disk[a]=disk[a],nil
    return true
end}

local s=M.new(true)
local function act(a,v) M.act(s,a,v) end
local function run()
    local count=0
    while s.job do M.tick(s) count=count+1 assert(count<100) end
end
local function restart()
    s=M.new(true)
    assert(not s.confirmed and not s.scan and not s.job and not s.plan and not s.profiles)
end
local goal=C.ids.catmage_fire
local a,b,c,d=T.ids.legend,T.ids.rare,T.ids.craftspeed_up2,T.ids.craftspeed_up3
act("search","test") act("search","")
assert(writes==0)
act("male",C.ids.anubis)
act("tab",2)
act("pick",C.ids.foxmage)
act("pick",C.ids.catmage)
act("tab",4)
act("focus",1) act("skill",a) act("skill",b) act("register")
act("focus",2) act("skill",c) act("skill",d) act("register")
act("copy") act("clean") act("mutation") act("only")
restart()
assert(s.tab==4 and #s.manual==2 and s.editor.clean and s.editor.mutation and s.editor.filter==1)
assert(s.editor.result and s.editor.pair.m==C.ids.foxmage and s.editor.lists[1][2]==b)
assert(s.editor.lists[2][2]==d and #s.editor.lists[3]==4 and s.owned[C.ids.anubis]==1)
act("tab",3)
act("tree",{"priority"}) act("tree",{"cake"}) act("tree",{"sex"})
s.owned[C.ids.kirin]=3 -- Automatic roster data must not leak into saved marks.
act("tree",{"apply"}) run()
assert(s.plan and #s.plan.steps==1)
act("tree",{"done"})
assert(s.plan.done[1])
local savedWrites=writes
for i=1,100 do M.tick(s) end
assert(savedWrites==writes)
restart()
assert(s.tab==3 and s.goal==goal and not s.byEggs and s.special and s.routeSex==1)
assert(not s.owned[C.ids.kirin] and #s.editor.lists[3]==4)
act("tree",{"apply"}) run()
assert(s.plan.done[1])
act("tree",{"cake"}) run()
assert(s.plan and not s.plan.done[1])
restart()
act("tree",{"apply"}) run()
assert(not s.plan.done[1])
act("tree",{"cake"}) run()
assert(s.plan.done[1])
act("tree",{"done"})
restart()
act("tree",{"apply"}) run()
assert(not s.plan.done[1])

local path
for key in pairs(disk) do if key:match("breeding%.txt$") then path=key end end
assert(disk[path]:lower():find("catmage_fire") and disk[path]:lower():find("legend"))
local backup=disk[path..".bak"]
disk[path]="PBP1\ntarget\tAnubis\n"
restart()
assert(s.goal==goal and s.note:find("백업"))
act("tab",1)
assert(disk[path..".bak"]==backup)
act("reset") act("reset")
restart()
assert(#s.manual==0 and not next(s.owned) and #s.checklists==0 and s.goal==goal)
io.open=function() return nil end
act("pick",C.ids.kirin)
assert(s.note:find("저장 실패"))
io,os=oldIO,oldOS
print("PASS: breeding settings, manual parents, 4 traits, no implicit scan, route checks, undo, backup, I/O failure and reset")
