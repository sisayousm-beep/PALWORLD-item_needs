package.path="PalBreedPlanner/Scripts/?.lua;"..package.path
local M,C,T,Live=require("pb_model"),require("pb_calc"),require("pb_traits"),require("pb_live")
local function guid(n) return {A=n,B=0,C=0,D=0} end
local function valid() return true end
local function slot(i,pal,gender,skill,owner)
    local p={IndividualId={InstanceId=guid(i)},SaveParameter={OwnerPlayerUId=guid(owner or 1),
        PassiveSkillList={skill}},IsValid=valid}
    function p:GetCharacterID() return {ToString=function() return pal end} end
    function p:GetGenderType() return gender end
    local h={IsValid=valid,TryGetIndividualParameter=function() return p end}
    return {GetHandle=function() return h end,IsValid=valid}
end
local function container(...)
    return {IsValid=valid,SlotArray={...},Get=function(self,i) return self.SlotArray[i+1] end}
end
local a=slot(1,"Kirin",1,"Legend")
local party=container(slot(2,"SnowPeafowl",2,"Rare"))
local camp=container(slot(3,"VolcanoDragon",1,"CraftSpeed_up2"),slot(4,"VolcanicMonster_Ice",2,"CraftSpeed_up3",2))
local extra=container(slot(5,"VolcanicMonster_Ice",2,"CraftSpeed_up3"),slot(1,"Kirin",1,"Legend"),
    slot(6,"Anubis",2,"Rare",0))
local calls=0
local storage={IsValid=valid,SlotNumInPage=1,GetPageNum=function() return 1 end,
    GetSlotBySlotIndex=function() calls=calls+1 return a end}
local state={IsValid=valid,GetPalStorage=function() return storage end,
    GetPalPlayerOtomoData=function() return {OtomoCharacterContainerId=12} end}
local player={GetPalPlayerState=function() return state end,GetPlayerUId=function() return guid(1) end}
function StaticFindObject()
    return {GetCharacterContainerManager=function()
        return {GetLocalContainer=function(_,id) assert(id==12) return party end}
    end}
end
function FindAllOf(name)
    if name=="PalBaseCampWorkerDirector" then return {{CharacterContainer=camp}} end
    if name=="PalIndividualCharacterContainer" then return {party,camp,extra} end
end
local files=require("pb_files")
local saved
files.write=function(_,content) saved=content return true end
files.read=function(_,decode) if saved then return decode(saved) end end
local s=M.new(true)
local function act(k,v) M.act(s,k,v,player) end
local function run()
    local ticks=0
    repeat M.tick(s,player) ticks=ticks+1 assert(ticks<100) until not s.job and not s.scan
end
act("tab",3) act("pick",C.ids.anubis)
act("editGoal")
for _,key in ipairs({"Legend","Rare","CraftSpeed_up2","CraftSpeed_up3"}) do
    act("skill",T.ids[key:lower()])
end
run()
assert(calls==0 and not s.plan and not s.job)
act("tree",{"apply"}) assert(s.scan and not s.job)
run()
assert(calls==1 and s.plan and s.plan.root.gen==2)
assert(#s.profiles==4 and s.donors[T.ids.rare]==1)
for i,place in ipairs({"상자","파티","거점","기타"}) do
    assert(Live.location(s.profiles[i])==place.." 1번")
end
local first=s.plan
act("tree",{"apply"}) run()
assert(calls==2 and s.plan==first)
extra.SlotArray[1]=slot(5,"VolcanicMonster_Ice",2,"Rare")
act("tree",{"apply"}) run()
assert(calls==3 and not s.plan and s.problem:find("초절기교"))
act("tree",{"apply"}) act("tree",{"stop"}) run()
assert(calls==3 and not s.confirmed)
act("goalSlot",4) run()
assert(not s.scan and not s.plan and not s.job)
act("tree",{"apply"}) act("goalSlot",2) run()
assert(calls==3 and not s.scan and not s.plan)
act("tree",{"apply"}) run()
assert(calls==4 and s.plan)
player.GetPalPlayerState=function() error("disconnected") end
act("tree",{"apply"}) run()
assert(not s.plan and not s.profiles and not next(s.editor.box[1]))
print("PASS: explicit goal, fresh roster, owner filtering, duplicate IDs, party, camp, other storage, stale scan cancellation")
-- A saved checklist is valid only for the same route after a fresh scan.
player.GetPalPlayerState=function() return state end
extra.SlotArray[1]=slot(5,"VolcanicMonster_Ice",2,"CraftSpeed_up3")
s=M.new(true)
act("editGoal")
act("reset")
for _,key in ipairs({"Legend","Rare","CraftSpeed_up2","CraftSpeed_up3"}) do
    act("skill",T.ids[key:lower()])
end
act("tree",{"apply"}) run()
act("tree",{"todo"}) act("tree",{"done"})
assert(s.plan.done[1])
s=M.new(true)
local before=calls
run()
assert(calls==before and not s.plan and not s.profiles and not next(s.owned))
act("tree",{"apply"}) run()
assert(calls==before+1 and s.plan.done[1])
s=M.new(true)
storage.SlotNumInPage=2
storage.GetSlotBySlotIndex=function(_,i) if i==1 then return a end end
act("tree",{"apply"}) run()
assert(s.plan and not next(s.plan.done))
print("PASS: same roster restores progress, moved donor invalidates progress")
