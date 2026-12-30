package.path="PalBreedPlanner/Scripts/?.lua;"..package.path
local C,M,Live=require("pb_calc"),require("pb_model"),require("pb_live")
local id=C.ids
local function valid() return true end
local function ignore() end
function FName(s) return {ToString=function() return s end} end
function FText(s) return s end

local function slot(key,sex,skills)
    local param={IsValid=valid,GetCharacterID=function() return FName(key) end,GetGenderType=function() return sex end}
    param.GetPassiveSkillList=function() return skills end
    local handle={IsValid=valid,TryGetIndividualParameter=function() return param end}
    return {IsValid=valid,GetHandle=function() return handle end}
end
local slots={[0]=slot("BOSS_FoxMage",1,{ForEach=function(_,visit)
    for i,name in ipairs({"Rare","Legend","Rare"}) do visit(i,{get=function() return FName(name) end}) end
end}),[12]=slot("CatMage",2,{"CraftSpeed_up2"}),[15]=slot("Unknown",1)}
local box={IsValid=valid,SlotNumInPage=16,GetPageNum=function() return 1 end,
    GetSlotBySlotIndex=function(_,i) return slots[i] or {IsValid=valid,GetHandle=ignore} end}
local state={IsValid=valid,GetPalStorage=function() return box end}
local locks=0
local me={IsValid=valid,GetAddress=function() return 42 end,GetPalPlayerState=function() return state end,
    GetClass=function() return {GetFName=function() return FName("BP_PalPlayerController_C") end} end,
    K2_GetPawn=function() return {IsValid=valid} end,IsLocalPlayerController=valid,
    SetIgnoreLookInput=function(_,on) locks=locks+(on and 1 or -1) end}
local s=M.new()
assert(s.goal==id.anubis and #s.rows>100)
M.act(s,"lock") M.act(s,"pick",id.amaterasuwolf_dark)
assert(s.goal==id.anubis and #s.rows>0 and #s.rows<100)
for _,r in ipairs(s.rows) do assert(r.m==s.locked or r.f==s.locked) end
M.act(s,"lock")
assert(not s.locked and #s.rows>100)
M.act(s,"male",id.sheepball)
M.act(s,"scan",nil,me)
assert(s.scan and not M.tick(s,me) and s.scan.next==12)
assert(M.tick(s,me) and not s.scan and s.owned[id.foxmage]==1 and s.owned[id.catmage]==2)
assert(s.owned[id.sheepball]==1)
assert(#s.editor.box[1][id.foxmage][1].skills==2 and s.editor.box[2][id.catmage][1].slot==13)
slots[9]=slot("FoxMage",1,{"UNSUPPORTED"})
slots[10]=slot("CatMage",2)
slots[11]=slot("CatMage",2,{})
local scan=Live.start(me)
while not Live.advance(me,scan) do end
assert(scan.count==5 and #scan.profiles==3 and #scan.profiles[2].skills==0)
slots[9],slots[10],slots[11]=nil,nil,nil
M.act(s,"scan",nil,{})
assert(not s.scan and s.owned[id.sheepball]==1 and s.note)
M.act(s,"pick",id.catmage_fire)
M.act(s,"ready")
assert(#s.rows==1 and s.rows[1].fixed)
M.act(s,"tab",2)
assert(M.current(s).c==id.catmage_fire)
M.act(s,"swap")
assert(M.current(s).c==id.foxmage_dark)
M.act(s,"child")
assert(s.goal==id.foxmage_dark and s.tab==1)
M.act(s,"back")
assert(s.goal==id.catmage_fire)
M.act(s,"tab",3)
assert(M.current(s).c==id.catmage_fire)
M.act(s,"pick",id.kingwhale)
assert(s.problem and #s.rows==0)
M.act(s,"reset") M.act(s,"reset")
assert(not next(s.owned))
M.act(s,"male",id.sheepball)
M.act(s,"female",id.anubis)
M.act(s,"pick",id.chickenpal_gold)
local ticks=0
while s.job do M.tick(s,me) ticks=ticks+1 assert(ticks<100) end
assert(ticks>0 and s.problem)
M.act(s,"pick",id.chickenpal_gold)
M.act(s,"tab",1)
assert(not s.job and s.problem)
print("PASS: box merge, gender filters, swap, history, routes, cancellation, missing data")

local objects,binds,poll,attached,world={},{}
local successful,attempts,draws=false,0,0
local texture={IsValid=valid}
function LoadAsset(path)
    attempts=attempts+1
    assert(path:find("/PalIcon/Normal/"))
    if successful and path:find(".",1,true) then return texture end
end
local nativeCount=0
local guarded=false
function StaticFindObject(path)
    if path:find("PalUIUtility") then return {IsValid=valid,SetEnableCommonUIInput=function(_,p,flag,on)
        assert(flag:ToString()=="PalBreedPlanner") guarded=not on end} end
    if path:find("^/Game/") then nativeCount=nativeCount+1 return end
    return {IsValid=valid,path=path,SetInputMode_GameOnly=ignore,SetInputMode_UIOnlyEx=ignore}
end
function FindAllOf() return world and {me} or {} end
function StaticConstructObject(kind,outer)
    if kind.path=="/Script/UMG.UserWidget" then objects={} end
    local w={path=kind.path,IsValid=valid,Font={},SetColorAndOpacity=ignore,SetBackgroundColor=ignore,
        SetBrushFromTexture=function(_,tex) assert(tex==texture) draws=draws+1 end,
        SetToolTipText=ignore,SetBrushColor=ignore,SetVisibility=function(self,n) self.visibility=n end,
        SetContent=function(self,t) self.label=t end,SetText=function(self,t) self.text=t end,
        GetText=function(self) return FName(self.text or "") end,SetHintText=function(self,t) self.hint=t end,
        IsPressed=function(self) return self.down end,IsHovered=valid,
        AddChildToCanvas=function(self,item) return {SetAnchors=ignore,SetPosition=function(_,p) item.pos=p end,
            SetSize=function(_,v) item.size=v end} end,
        AddToViewport=function(self) assert(not attached) attached=self end,
        IsInViewport=function(self) return self==attached end,
        RemoveFromParent=function(self) assert(attached==self) attached=nil end}
    objects[#objects+1]=w
    return w
end
function RegisterKeyBind(code,fn) assert(not binds[code]) binds[code]=fn end
function ExecuteInGameThread(fn) fn() end
function LoopInGameThreadWithDelay(delay,fn) assert(delay==25) poll=fn end
require("main")
local function advance(n) for _=1,n do poll() end end
local function click(t)
    for _,w in ipairs(objects) do
        if w.label and w.label.text==t and w.visibility~=1 then
            w.down=true poll() w.down=false poll() assert(attached) return
        end
    end
    error("missing "..t)
end
local function has(t)
    for _,w in ipairs(objects) do if w.text and w.text:find(t,1,true) then return end end
    error("not shown "..t)
end
local function search(value)
    for _,w in ipairs(objects) do if w.hint then w.text=value advance(4) return end end
end
binds[0x79]() assert(not attached)
world=true me.bShowMouseCursor=true binds[0x79]() assert(not attached)
me.bShowMouseCursor=false binds[0x79]()
assert(attached and guarded and locks==1 and me.bShowMouseCursor)
advance(40)
local loads=nativeCount
advance(200)
assert(loads>0 and nativeCount==loads)
has("아누비스의 부모 조합")
search("없는팰이름") has("검색 결과가 없습니다")
search("도로롱") click("수") has("보유 1종")
click("팰 상자에서 추가") advance(3) has("2마리 확인")
search("캐티위자드")
for _,w in ipairs(objects) do
    if w.label and w.visibility~=1 and w.pos.X==12-552 and w.pos.Y==144-330 then
        w.down=true poll() w.down=false poll() break
    end
end
has("캐티위자드의 부모 조합")
search("도로롱")
click("자식 예측")
successful=true
click("패시브 유전")
has("무패시브")
search("전설") click("전설     ·     유전 전용")
has("부모에게 없는 목표 1개")
click("상자에서 부모 추천   ·   직접 유전 기준")
has("상자 1번") has("상자 13번") has("직접 유전 추천 1 / 1")
has("부모에게 없는 목표 0개")
click("목표 모두 포함") has("목표만 남기기")
click("일반 알") has("돌연변이 조건")
click("목표 비우기") has("무패시브")
click("자식 예측") has("도로롱")
click("성별 바꾸기")
advance(50)
assert(draws>0 and attempts>0)
local before=attempts
advance(200) assert(before==attempts)
click("패시브 유전") has("전설     ·     유전 전용")
click("자식 예측")
click("교배 경로") advance(60)
click("부모 찾기")
binds[0x1B]() advance(4)
assert(not attached and not me.bShowMouseCursor and not guarded and locks==0)
binds[0x79]() has("보유 3종") binds[0x79]()
assert(not attached and locks==0 and not guarded)
local cache={}
local im={SetBrushFromTexture=ignore}
local n=attempts
assert(Live.picture(im,id.foxmage,cache) and attempts==n+2)
assert(Live.picture(im,id.foxmage,cache) and attempts==n+2)
print("PASS: per-slot traits, import errors, recommendations, filters, cake UI, icon retry/cache")
print("PASS: F10, cursor, Esc, idle icon queue, search, stock, tabs, session")
