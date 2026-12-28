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

local viewport = {
    IsValid=valid,
    AddWidget=function(_, w, slot)
        assert(not attached and slot.bAutoRemoveOnWorldRemoved and w.visibility == 3)
        attached = w
        return true
    end,
    IsWidgetAdded=function(_, w) return attached == w end,
}
function FindFirstOf(kind)
    if kind == "GameViewportSubsystem" then return viewport end
    if kind == "PalPlayerController" then return { IsValid=valid } end
end
function StaticFindObject(path)
    if path:find("^/Game/") then
        if online then return { IsValid=valid, FindRow=findRow } end
        return { IsValid=valid } -- older UE4SS without FindRow
    end
    return { IsValid=valid, path=path }
end
function StaticConstructObject(kind, owner)
    assert(owner:IsValid())
    local obj = {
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
assert(not attached)
press(6)
has(2, "쇠뇌   × 1")
has(3, "내장 제작법")
press(0xBB, 2)
has(4, "금속 광석    × 64")
has(4, "잉여 4")
press(9)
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
assert(attached)
has(2, "머스킷")
press(6)
assert(not attached)
print("PASS: key bindings, mount, close, grouping, views, refresh, mixed and fallback data")
