local Live=require("pb_live")
local M=require("pb_model")
local Panel=require("pb_panel")
local state,owner,player,mode
local function log(message) print("[PalBreedPlanner] "..tostring(message).."\n") end

local function close()
    mode,player=nil,nil
    if state then
        if state.scan and state.scan.forGoal then state.confirmed=nil end
        state.scan,state.editor.job=nil,nil
    end
    pcall(Panel.close)
end
local function toggle()
    if mode then close() return end
    local p=Live.player()
    if not p then log("Enter a world before pressing F10") return end
    if p.bShowMouseCursor then log("Close the other menu before pressing F10") return end
    local address=p:GetAddress()
    if not state or owner~=address then state,owner=M.new(true),address
    else state.note,state.confirm=nil,false end
    player=p
    Panel.open(state,p)
    mode="open"
    log("Panel opened")
end

local function escape()
    if mode=="open" and Panel.alive() then
        mode="closing"
        Panel.beginEscape()
    end
end
local function tick()
    if not Panel.alive() then close() state=nil return end
    if mode=="closing" then
        if Panel.escapeFinished() then close() end
        return
    end
    local a,v=Panel.poll(state)
    if a=="close" then close() return end
    if a then M.act(state,a,v,player) end
    local changed=M.tick(state,player)
    if not a and changed=="scan" then Panel.scanProgress(state)
    elseif a or changed then Panel.update(state) end
end
local function safe(fn)
    local ok,err=pcall(fn)
    if not ok then close() state=nil log(err) end
end

RegisterKeyBind(0x79,function() ExecuteInGameThread(function() safe(toggle) end) end) -- F10
RegisterKeyBind(0x1B,function() if mode then ExecuteInGameThread(function() safe(escape) end) end end)
if type(LoopInGameThreadWithDelay)=="function" then
    LoopInGameThreadWithDelay(25,function() if mode then safe(tick) end end)
else
    local pending=false
    LoopAsync(25,function()
        if mode and not pending then
            pending=true
            ExecuteInGameThread(function()
                pending=false
                if mode then safe(tick) end
            end)
        end
        return false
    end)
end
log("0.4.1 loaded. F10 calculator / Esc close")
