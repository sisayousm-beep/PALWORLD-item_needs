local Plan = require("pcp_plan")
local Live = require("pcp_live")
local View = require("pcp_view")
local Panel = require("pcp_panel")

local data
local state = { group=1, item=1, qty=1, tree=false }

local function handle(action)
    local owner
    if action == "toggle" then
        data = nil
        if Panel.isOpen() then
            Panel.close()
            return
        end
        owner = Panel.player()
        if not owner then
            print("[PalCraftPlanner] F6 ignored: enter a world and wait for the player to spawn.\n")
            return
        end
        data = Live.read()
    elseif not data or not Panel.isOpen() then
        data = nil
        return
    elseif action == "group" then
        state.group, state.item = state.group % #data.groups + 1, 1
    elseif action == "prev" or action == "next" then
        local delta = action == "prev" and -1 or 1
        state.item = (state.item - 1 + delta) % #data.groups[state.group].ids + 1
    elseif action == "view" then
        state.tree = not state.tree
    else
        state.qty = math.max(1, math.min(Plan.limit, state.qty + action))
    end
    local page = View.render(data, state)
    local shown, message = pcall(Panel.show, page, owner)
    if not shown then
        print("[PalCraftPlanner] " .. page.title .. "  " .. page.note .. "\n" .. page.body .. "\n")
        error(message)
    end
end

local function bind(key, action)
    RegisterKeyBind(key, function()
        ExecuteInGameThread(function()
            local ok, err = pcall(handle, action)
            if not ok then
                data = nil
                pcall(Panel.close)
                print("[PalCraftPlanner] " .. tostring(err) .. "\n")
            end
        end)
    end)
end

bind(Key.F6, "toggle")
bind(Key.F5, "group")
bind(Key.F7, "prev")
bind(Key.F8, "next")
bind(Key.F9, "view")
-- Windows virtual keys: OEM_MINUS, OEM_PLUS, PRIOR, NEXT
bind(0xBD, -1)
bind(0xBB, 1)
bind(0x21, 10)
bind(0x22, -10)
print("[PalCraftPlanner] 0.1.1 loaded. F6: open / close in world\n")
