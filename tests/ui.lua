-- Run in a fresh Lua 5.4 process from the repository root.
package.path = "PalCraftPlanner/Scripts/?.lua;" .. package.path
local binds, labels, attached = {}, {}, nil
local online, partial = false, false
local function valid() return true end
local function ignore() end
local function fname(id) return { ToString = function() return id end } end
local function findRow(_, id)
    if id ~= "MachineParts" then return end
    local row = { Product_Id=fname(id), Product_Count=2 }
    for i = 1, 5 do
        row["Material" .. i .. "_Id"] = fname("None")
        row["Material" .. i .. "_Count"] = 0
    end
    row.Material1_Id = fname(partial and "UnknownMaterial" or "CopperIngot")
    row.Material1_Count = 1
    return row
end

local function player(class, isLocal, hasPawn)
    return {
        IsValid=valid, GetClass=function() return { GetFName=function() return fname(class) end } end,
        IsLocalPlayerController=function() return isLocal end,
        K2_GetPawn=function() if hasPawn then return { IsValid=valid } end end,
    }
end
local controller = player("BP_PalPlayerController_C", true, true)
local controllers = {}
local constructed, reads, reject = 0, 0, false
function FindAllOf(kind)
    assert(kind == "BP_PalPlayerController_C")
    return controllers
end
function StaticFindObject(path)
    if path:find("^/Game/") then
        reads = reads + 1
        if online then return { IsValid=valid, FindRow=findRow } end
        return { IsValid=valid } -- older UE4SS without FindRow
    end
    return { IsValid=valid, path=path }
end
function StaticConstructObject(kind, owner)
    assert(owner:IsValid())
    constructed = constructed + 1
    if kind.path == "/Script/UMG.UserWidget" then
        assert(owner == controller)
    elseif kind.path == "/Script/UMG.WidgetTree" then
        assert(owner.path == "/Script/UMG.UserWidget")
    else
        assert(owner.path == "/Script/UMG.WidgetTree")
    end
    local obj = {
        path=kind.path,
        IsValid=valid, Font={}, SetPadding=ignore, SetColorAndOpacity=ignore,
        SetBrushColor=ignore, SetContent=ignore, SetAutoSize=ignore, SetAnchors=ignore,
        SetAlignment=ignore, SetPosition=ignore,
        SetVisibility=function(self, v) self.visibility = v end,
        SetText=function(self, v) self.text = v end,
        AddChildToVerticalBox=function(self, label)
            labels[#labels + 1] = label
            return self
        end,
        AddChildToCanvas=function(self) return self end,
        AddToViewport=function(self, z)
            assert(self.path == "/Script/UMG.UserWidget" and self.visibility == 3)
            assert(self.WidgetTree.RootWidget.path == "/Script/UMG.CanvasPanel")
            assert(not attached and z == 100 and #labels == 5 and labels[4].text)
            if not reject then attached = self end
        end,
        IsInViewport=function(self) return attached == self end,
        RemoveFromParent=function(self) assert(self == attached) attached = nil end,
    }
    if kind.path == "/Script/UMG.CanvasPanel" then labels = {} end
    return obj
end
function FText(value) return value end
function ExecuteInGameThread(fn) fn() end
function RegisterKeyBind(key, fn) assert(not binds[key]) binds[key] = fn end
Key = { F5=5, F6=6, F7=7, F8=8, F9=9 }
require("main")
local function press(key, count)
    for _ = 1, count or 1 do binds[key]() end
end
local function has(i, str) assert(labels[i].text:find(str, 1, true), labels[i].text) end
press(8)
press(6)
controllers = {
    player("BP_PalPlayerController_Title_C", true, true),
    player("BP_PalPlayerController_C", false, true),
    player("BP_PalPlayerController_C", true, false),
}
press(6)
assert(not attached and constructed == 0 and reads == 0)
controllers[#controllers + 1] = controller
press(6)
assert(attached and reads > 0)
local first = attached
has(2, "쇠뇌   × 1")
has(3, "내장 제작법")
press(0xBB, 2)
has(4, "금속 광석    × 64")
has(4, "잉여 4")
press(9)
assert(attached == first)
has(4, "전체 32")
has(4, "위에서 합산")
press(7)
has(2, "돌격 소총")
press(8)
has(2, "쇠뇌")
press(5)
has(2, "조악한 탄약")
press(0x21)
has(2, "× 13")
press(0x22, 2)
has(2, "× 1")
press(0xBD)
has(2, "× 1")
press(5, 3)
press(9)
press(6)
assert(not attached)
online = true
press(6)
has(3, "게임 + 내장 제작법")
press(0xBB, 2)
has(4, "금속 광석    × 66")
press(6)
partial = true
press(6)
has(3, "내장 제작법")
has(4, "금속 광석    × 64")
attached = nil
press(8)
assert(not attached)
press(6)
assert(attached)
has(2, "쇠뇌")
press(6)
assert(not attached)
-- A failed mount must not block the next attempt or leave a phantom window.
reject = true
local originalPrint, messages = print, {}
print = function(msg) messages[#messages + 1] = msg end
press(6)
print = originalPrint
assert(not attached and table.concat(messages):find("UserWidget did not enter viewport", 1, true))
reject = false
press(6)
assert(attached)
press(6)
assert(not attached)
print("PASS: title/loading guard, UserWidget tree, close/reopen, failed mount recovery, bindings and recipes")
