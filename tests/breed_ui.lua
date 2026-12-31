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
local auto=M.new()
M.act(auto,"tab",3,me) assert(not auto.scan and not auto.job and not auto.plan)
M.act(auto,"tree",{"apply"},me) assert(auto.scan)
M.tick(auto,me) M.tick(auto,me)
assert(not auto.scan and auto.confirmed and auto.editor.box[2][id.catmage])
M.act(auto,"tab",1,me) M.act(auto,"tab",3,me) assert(not auto.scan)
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
M.act(s,"pick",id.kingwhale) M.act(s,"tree",{"apply"})
assert(s.problem and #s.rows==0)
M.act(s,"reset") M.act(s,"reset")
assert(not next(s.owned))
M.act(s,"male",id.sheepball)
M.act(s,"female",id.anubis)
M.act(s,"pick",id.chickenpal_gold) M.act(s,"tree",{"apply"})
local ticks=0
while s.job do M.tick(s,me) ticks=ticks+1 assert(ticks<100) end
assert(ticks==0 and s.problem) -- no parental recipes, fail before expansion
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
local layout,pressCalls=nil,0
function StaticFindObject(path)
    if layout and path:find("WidgetLayoutLibrary") then return layout end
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
        IsPressed=function(self) pressCalls=pressCalls+1 return self.down end,IsHovered=valid,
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
-- Panel tests run outside the game folder. Persistence has its own disk tests.
local files=require("pb_files")
files.read=function() return nil end
files.write=function() return true end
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
local function atPos(x,y)
    for _,w in ipairs(objects) do
        if w.label and w.visibility~=1 and w.pos.X==x-552 and w.pos.Y==y-330 then
            w.down=true poll() w.down=false poll() assert(attached) return
        end
    end
    error("missing position "..x..","..y)
end
binds[0x79]() assert(not attached)
world=true me.bShowMouseCursor=true binds[0x79]() assert(not attached)
me.bShowMouseCursor=false binds[0x79]()
assert(attached and guarded and locks==1 and me.bShowMouseCursor)
assert(#objects<210) -- no tree and editor on first open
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
click("상자에서 부모 추천")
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
slots[0]=slot("Kirin",1,{"Legend"})
slots[4]=slot("SnowPeafowl",2,{"Rare"})
slots[8]=slot("VolcanoDragon",1,{"CraftSpeed_up2"})
slots[12]=slot("VolcanicMonster_Ice",2,{"CraftSpeed_up3"})
binds[0x79]()
click("팰 상자에서 추가") advance(4)
search("139") atPos(12,144)
click("교배 경로") click("패시브 선택")
for _,q in ipairs({"전설","희귀","장인 기질","초절기교"}) do
    search(q) has(q) atPos(12,144)
end
has("목표 설정") click("목표 설정") advance(15) has("초절기교    ·    보유 1마리")
has("최소 2세대") has("완료 0 / 3") has("상자 13번") has("직접 유전")
has("예상 26.7알")
click("성별 무관") advance(40) has("목표 수컷") has("예상 36.7알")
click("일반 케이크") advance(40) has("특제 케이크")
click("알 수 우선") advance(40) has("세대 우선")
click("다음 할 일") click("이 단계 완료") has("완료 1 / 3")
click("세대 우선") advance(40) has("완료 0 / 3")
click("특제 케이크") advance(40)
click("목표 수컷") advance(40) has("목표 암컷")
click("목표 암컷") advance(40) has("예상 26.7알")
atPos(372,252) has("1단계    레이콘")
atPos(372,252) has("보유 패시브")
click("최종 목표 보기") click("다음 할 일") click("이 단계 완료") has("완료 1 / 3")
click("이 단계 완료") click("이 단계 완료") has("완료 3 / 3")
click("완료 취소") has("완료 2 / 3")
click("목표 비우기") search("빙제") atPos(12,144) click("목표 설정") advance(5) has("부족한 패시브   빙제")
click("팰 선택") click("자식 예측")
binds[0x1B]() advance(4) assert(not attached and not guarded)
-- Exercise the fast pointer path, including a first open on the tree tab.
local mouse={X=620,Y=33}
layout={GetViewportSize=function() return {X=1104,Y=660} end,
    GetViewportScale=function() return 1 end,GetMousePositionOnViewport=function() return mouse end}
binds[0x79]()
atPos(578,16)
assert(attached)
binds[0x79]() binds[0x79]()
has("패시브 선택")
mouse.X,mouse.Y=10,10
advance(25)
pressCalls=0 advance(400) assert(pressCalls==0)
mouse.X,mouse.Y=365,30
advance(20) assert(pressCalls==20)
atPos(340,16) has("부모 조합")
binds[0x1B]() advance(4)
assert(not attached and not guarded)
local empty={IsValid=valid,GetHandle=ignore}

box.SlotNumInPage=1500
for _,full in ipairs({false,true}) do
    box.GetSlotBySlotIndex=function() return full and slot("FoxMage",1,{"Rare"}) or empty end
    local scan=Live.start(me)
    local ticks,peak=0,0
    repeat
        local before=scan.next
        local done=Live.advance(me,scan)
        ticks=ticks+1
        peak=math.max(peak,scan.next-before)
    until done
    assert(scan.count==(full and 1500 or 0))
    if full then assert(peak<=8) else assert(ticks<80 and peak<=36) end
end
print("PASS: lazy first build, pointer, tree reopen, idle, sparse and dense scan budgets")
print("PASS: tree cards, automatic Palbox import, donor counts, drill-down, checklist and missing traits")
print("PASS: per-slot traits, import errors, recommendations, filters, cake UI, icon retry/cache")
print("PASS: F10, cursor, Esc, idle icon queue, search, stock, tabs, session")
