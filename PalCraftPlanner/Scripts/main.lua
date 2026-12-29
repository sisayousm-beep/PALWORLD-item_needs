local Live=require("pcp_live")
local Model=require("pcp_model")
local Panel=require("pcp_panel")
local session, player, mode, sessionOwner
local elapsed, rotation = 0,0
local function log(message) print("[PalCraftPlanner] "..tostring(message).."\n") end

local function shutdown()
    mode,player=nil,nil
    pcall(Panel.close)
end

local function open(action)
    local owner=Panel.player()
    if not owner then log("F6 ignored: enter a world first") return end
    local address=owner:GetAddress()
    if not session or sessionOwner~=address then
        session=Model.new(Live.read())
        sessionOwner=address
    end
    player=owner
    if action=="bench" then Model.act(session,"bench") end
    Model.refresh(session,player)
    Panel.open(session,player,false)
    mode,elapsed,rotation="full",0,0
end

local displayOnly={tab=true,filter=true,page=true,save=true,slot=true,branch=true,up=true,
    fold=true,unfold=true,manualQty=true}
local function handle(action,value)
    if mode and not Panel.alive() then shutdown() session=nil end
    if not mode then
        if action=="toggle" or action=="bench" then open(action) end
        return
    end
    if mode=="hud" then
        if action=="pin" then shutdown()
        elseif action=="toggle" or action=="bench" then open(action) end
        return
    end
    if mode=="closing" then return end
    if action=="close" then
        mode="closing"
        Panel.beginEscape()
        return
    end
    if action=="toggle" then shutdown() return end
    if action=="pin" then
        if session.plan then
            Panel.open(session,player,true)
            mode,elapsed,rotation="hud",0,0
        end
        return
    end
    if action=="view" then action,value="tab",session.tab%6+1 end
    if action=="clear" then action,value="search","" end
    Model.act(session,action,value)
    local quantity=action=="quantity" or action=="maximum" or action=="delta"
    if not displayOnly[action] and not (quantity and session.combined) then
        Model.refresh(session,player)
    end
    Panel.update(session,rotation//3)
end

local function safe(fn,...)
    local ok,err=pcall(fn,...)
    if not ok then shutdown() session=nil log(err) end
end

local keys=require("pcp_keys")
for _,binding in ipairs(keys) do
    local code,action,value=binding[1],binding[2],binding[3]
    RegisterKeyBind(code,function()
        ExecuteInGameThread(function() safe(handle,action,value) end)
    end)
end

local function tick()
    if not mode then return end
    if not Panel.alive() then shutdown() session=nil return end
    if mode=="closing" then
        if Panel.escapeFinished() then shutdown() end
        return
    end
    if mode=="full" then
        local action,value=Panel.poll(session)
        if action then handle(action,value) return end
    end
    Panel.loadPending(session)
    elapsed=elapsed+1
    local hud=mode=="hud"
    if elapsed>=(hud and 60 or 120) then
        elapsed=0
        if not player:K2_GetPawn():IsValid() then shutdown() session=nil return end
        rotation=rotation+1
        local changed=Model.sync(session,player,false,hud)
        if changed or (hud and rotation%3==0 and session.plan and session.plan.total-session.plan.ready>5) then
            Panel.update(session,rotation//3)
        end
    end
end

if type(LoopInGameThreadWithDelay)=="function" then
    LoopInGameThreadWithDelay(25,function() if mode then safe(tick) end end)
else
    -- Older loaders must never queue multiple polls on a slow game thread.
    local pending=false
    LoopAsync(25,function()
        if mode and not pending then
            pending=true
            ExecuteInGameThread(function()
                pending=false
                safe(tick)
            end)
        end
        return false
    end)
end
log("0.4.2 loaded. F6 planner / Esc close / Home HUD / End workbench")
