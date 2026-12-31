package.path = "PalCraftPlanner/Scripts/?.lua;" .. package.path
local binds,objects,attached,controllers={}, {},nil,{}
local reads,reject,poll,stock=0,false,nil,{}
local function valid() return true end
local function ignore() end
function FName(s) return {ToString=function() return s end} end
function FText(s) return s end
local function player(class,localUser,spawn)
    return {IsValid=valid,GetAddress=function() return 42 end,GetClass=function() return {GetFName=function() return FName(class) end} end,
        IsLocalPlayerController=function() return localUser end,GetPlayerUId=function() return {} end,
        bShowMouseCursor=false,K2_GetPawn=function() if spawn then return {IsValid=valid} end end}
end
local look,input=0,"game"
local guards,escapeDown,menus={},false,0
local me=player("BP_PalPlayerController_C",true,true)
function me:SetIgnoreLookInput(active) look=look+(active and 1 or -1) end
function me:IsInputKeyDown(key)
    assert(key.KeyName:ToString()=="Escape")
    return escapeDown
end
function FindAllOf(kind)
    assert(kind=="BP_PalPlayerController_C")
    return controllers
end
function FindFirstOf(kind)
    assert(kind=="PalUIProductSettingModel")
    return {IsValid=valid,GetRecipeId=function() return FName("HandgunBullet") end,GetProductNum=function() return 2 end}
end
local iconsEnabled,requests=false,0
local pointer,checked,viewports=nil,0,0
function StaticFindObject(path)
    if path=="/Script/Pal.Default__PalUIUtility" then
        return {IsValid=valid,SetEnableCommonUIInput=function(_,p,flag,enabled)
            local name=flag:ToString()
            assert(p==me and name=="PalCraftPlanner")
            if enabled then guards[name]=nil else guards[name]=true end
        end}
    end
    if pointer and path:find("WidgetLayoutLibrary") then
        return {IsValid=valid,GetViewportSize=function() return {X=2400,Y=1350} end,
            GetViewportScale=function() return 1.25 end,
            GetMousePositionOnViewport=function() viewports=viewports+1 return pointer end}
    end
    if iconsEnabled and path:find("DT_ItemIconDataTable_Common") then
        return {IsValid=valid,FindRow=function(_,id)
            if id=="BowGun" then return {Icon={GetObjectID=function() return {GetAssetPathName=function() return FName("BowGun") end} end}} end
        end}
    end
    if path:find("^/Game/") then reads=reads+1 return end
    if path:find("ItemUtility") then
        return {IsValid=valid,CountLocalPlayerInventoryItemNum64=function(_,owner,id)
            assert(owner==me)
            return stock[id:ToString()] or 0
        end,CountLocalPlayerAndInsideBaseCampItemNum64=function(_,owner,uid,id)
            assert(owner==me and uid)
            return stock[id:ToString()] or 0
        end}
    end
    return {IsValid=valid,path=path,SetInputMode_UIOnlyEx=function(_,p,focus,lock,flush) assert(p==me and focus and lock==0 and flush) input="ui" end,SetInputMode_GameOnly=function() input="game" end}
end
function StaticConstructObject(kind,owner)
    assert(owner:IsValid())
    if kind.path=="/Script/UMG.UserWidget" then
        assert(owner==me)
        objects={}
    elseif kind.path=="/Script/UMG.WidgetTree" then assert(owner.path=="/Script/UMG.UserWidget")
    else assert(owner.path=="/Script/UMG.WidgetTree") end
    local w={
        path=kind.path, IsValid=valid,
        SetBrushFromSoftTexture=function(self,ref) self.texture=ref requests=requests+1 end, Font={}, SetColorAndOpacity=ignore,
        SetBrushColor=ignore,SetSize=ignore,SetAnchors=ignore,SetPosition=ignore,SetBackgroundColor=ignore,
        SetToolTipText=function(self,t) self.tip=t end,SetContent=function(self,t) self.label=t end,SetHintText=function(self,t) self.hint=t end,
        SetVisibility=function(self,n) self.visibility=n end,
        SetText=function(self,v) self.text=v end,GetText=function(self) return FName(self.text or "") end,
        IsPressed=function(self) checked=checked+1 return self.pressed end,IsHovered=valid,
        AddChildToCanvas=function(self) return self end,
        AddToViewport=function(self,z)
            assert(self.path=="/Script/UMG.UserWidget" and (self.visibility==3 or self.visibility==4))
            assert(self.WidgetTree.RootWidget.path=="/Script/UMG.CanvasPanel" and z==100 and not attached)
            if not reject then attached=self end
        end,
        IsInViewport=function(self) return attached==self end,
        RemoveFromParent=function(self) assert(attached==self) attached=nil end,
    }
    objects[#objects+1]=w
    return w
end
function ExecuteInGameThread(fn) fn() end
function RegisterKeyBind(key,fn) assert(not binds[key]) binds[key]=fn end
function LoopInGameThreadWithDelay(ms,fn) assert(ms==25) poll=fn end
Key={F5=5,F6=6,F7=7,F8=8,F9=9}
local files={}
local store=require("pcp_store")
store.save=function(slot,g,r,s) files[slot]=store.encode(g,r,s) return true end
store.pinned=function() return false end
store.load=function(data,slot) if files[slot] then return store.decode(data,files[slot]) end return nil,"빈 슬롯" end
require("main")
local function press(key,count) for _=1,count or 1 do binds[key]() end end
-- Model CommonUI receiving the same event either before or after UE4SS.
local function dispatchEscape()
    if not next(guards) then menus=menus+1 end
end
local function has(text)
    for _,o in ipairs(objects) do if o.text and o.text:find(text,1,true) then return end end
    error("missing text "..text)
end
local function click(text)
    for _,o in ipairs(objects) do
        if o.label and o.label.text==text and o.visibility~=1 then
            o.pressed=true poll() o.pressed=false poll()
            assert(attached,"lost panel") return
        end
    end
    error("missing button "..text)
end
local function typeIn(hint,text)
    for _,o in ipairs(objects) do
        if o.hint and o.hint:find(hint,1,true) then o.text=text poll() return end
    end
    error(hint)
end
press(8) press(6)
controllers={player("BP_PalPlayerController_Title_C",true,true),player("BP_PalPlayerController_C",false,true),
    player("BP_PalPlayerController_C",true,false)}
press(6)
assert(not attached and #objects==0 and reads==0)
controllers[4]=me
press(0x1B)
assert(not attached and reads==0 and input=="game")
iconsEnabled=true
press(6)
assert(attached and reads>0 and me.bShowMouseCursor)
local first=attached
assert(requests==3 and look==1 and input=="ui")
for _=1,60 do poll() end
assert(requests==3,"icons refreshed without a change")
press(0xBB,2)
has("쇠뇌   × 3") has("64")
press(9)
has("금속 주괴") has("남는 수량")
press(9)
assert(attached==first)
has("공통") has("부족 64")
local function clickNode(title)
    for _,o in ipairs(objects) do
        if o.tip and o.tip:find(title,1,true)==1 and o.label and o.visibility~=1 and o.label.text=="" then
            o.pressed=true poll() o.pressed=false poll()
            return
        end
    end
    error("node not found "..title)
end
clickNode("금속 주괴   ")
has("상위 단계")
click("상위 단계")
clickNode("쇠뇌   ")
click("전체 트리")
has("공통")
press(7) has("돌격 소총") press(8) has("쇠뇌")
press(5) has("조악한 탄약")
press(0x21) has("× 11")
press(0x22,2) press(0xBD) has("× 1")
typeIn("이름","쇄없음")
has("검색 결과 없음")
for _,o in ipairs(objects) do if o.texture then assert(o.visibility==1,"stale icon") end end
typeIn("이름","쇠뇌") typeIn("수량","3")
click("목표 등록") has("목표 1 / 1")
typeIn("이름","musket") click("목표 등록") has("목표 2 / 2")
click("이전 목표") has("목표 1 / 2")
click("다음 목표") has("머스킷   × 1")
click("내 목표") click("트리") has("머스킷   × 1")
click("내 목표") click("제거") has("전체 목표  ·  1종")
click("저장") click("저장") assert(files[1])
click("제거") click("불러오기") click("불러오기") has("목표 1 / 1")
click("가방 + 현재 거점") click("가방만") click("총 필요량")
click("보유량") typeIn("보유량 입력","23") click("입력")
has("23개로 설정")
click("직접 입력")
press(0x24)
assert(attached.visibility==3 and not me.bShowMouseCursor and input=="game" and look==0)
local hud=attached
press(0x1B)
assert(attached==hud and input=="game" and look==0 and not next(guards))
stock={BowGun=3,Musket=3}
for _=1,60 do poll() end
has("목표 달성")
press(6)
assert(me.bShowMouseCursor)
typeIn("이름","쇠뇌")
escapeDown=true
dispatchEscape()
press(0x1B)
dispatchEscape()
assert(attached and attached.visibility==1 and guards.PalCraftPlanner and menus==0)
for _=1,6 do poll() end
press(0x1B)
assert(input=="ui" and look==1)
escapeDown=false
poll()
dispatchEscape()
assert(menus==0)
poll() poll()
assert(not attached and not me.bShowMouseCursor and input=="game" and look==0 and not next(guards))
press(0x1B)
dispatchEscape()
assert(not attached and look==0 and menus==1)
press(0x23)
has("핸드건 탄약   × 40")
attached=nil
press(8)
assert(not attached and not me.bShowMouseCursor and not next(guards))
press(6)
assert(attached)
has("핸드건 탄약   × 40")
click("목표 합산 1") click("제작 트리")
has("목표 1 / 1")
press(6)
reject=true
local original,messages=print,{}
print=function(msg) messages[#messages+1]=msg end
press(6) print=original
assert(not attached and table.concat(messages):find("UserWidget did not enter viewport",1,true))
reject=false me.bShowMouseCursor=true
guards.OtherMenu=true
press(6) assert(attached and guards.PalCraftPlanner) press(0x1B)
poll() poll() poll()
assert(not attached and me.bShowMouseCursor and look==0 and guards.OtherMenu and not guards.PalCraftPlanner)
guards.OtherMenu=nil
escapeDown=true
press(6) press(0x1B)
for _=1,40 do poll() end
assert(not attached and not next(guards) and look==0)
escapeDown=false
-- Scaled window. An idle cursor between buttons must not poll the entire menu.
me.bShowMouseCursor=false
pointer={X=425,Y=225}
press(6)
local plan=require("pcp_plan")
local oldSolve,solves=plan.solve,0
plan.solve=function(...) solves=solves+1 return oldSolve(...) end
checked=0
for _=1,1200 do poll() end
assert(solves==0 and checked==0 and viewports==1200)
pointer.X,pointer.Y=415+390,213+115
click("필요 재료")
has("원재료  /  획득처")
assert(checked>=2 and checked<=4 and solves==0)
pointer.X,pointer.Y=(415+644)*1.25,(213+117)*1.25
click("제작 트리") has("목표 1 / 1")
stock.Wood=12
for _=1,120 do poll() end
assert(solves>0)
press(6)
assert(look==0 and input=="game" and not me.bShowMouseCursor and not next(guards))
-- Simulate a fresh key registration after quitting while pinned.
press(6) press(0x24)
assert(attached.visibility==3 and files[0]:match("\t1\nEND\n$"))
require("pcp_panel").close()
store.pinned=function() return true end
binds={}
package.loaded.main=nil
controllers[4]=nil
require("main")
for _=1,90 do poll() end
assert(not attached and not next(guards))
controllers[4]=me
for _=1,80 do poll() end
assert(attached and attached.visibility==3 and input=="game" and not me.bShowMouseCursor)
press(0x24)
assert(not attached and files[0]:match("\t0\nEND\n$"))
print("PASS: HUD restore waits for a world and leaves player input alone")
print("PASS: single Esc dispatch, key release, other guards, input, search, HUD, restoration, bench, cursor and mount recovery")
