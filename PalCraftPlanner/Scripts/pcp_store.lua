local T = require("pcp_language")
-- Only IDs, quantities and processing choices are persisted. Never execute file contents.
local Plan = require("pcp_plan")
local Store = {}
local folder = "../../../Mods/NativeMods/UE4SS/Mods/PalCraftPlanner/"
if debug and debug.getinfo then
    local path = debug.getinfo(1,"S").source:gsub("\\","/")
    folder = path:match("^@(.+/)Scripts/[^/]+$") or folder
end

function Store.encode(goals, routes)
    local lines = { "PCP2" }
    for _,id in ipairs(Plan.keys(goals)) do
        lines[#lines+1] = "G\t"..id.."\t"..goals[id]
    end
    for _,id in ipairs(Plan.keys(routes)) do
        lines[#lines+1] = "R\t"..id.."\t"..(routes[id] or "-")
    end
    return table.concat(lines,"\n").."\n"
end

function Store.decode(data, content)
    if not content or #content > 131072 or not content:match("^PCP2\r?\n") then return nil,T("저장 형식 오류", "Invalid file") end
    local goals,routes = {},{}
    for line in content:sub(5):gmatch("[^\r\n]+") do
        local kind,id,s = line:match("^([GR])\t([^\t]+)\t([^\t]+)$")
        if not id or not data.recipes[id] then return nil,T("저장된 제작법을 찾지 못했습니다", "Recipe unavailable") end
        if kind == "G" then
            local n = tonumber(s)
            if not n or n < 1 or n > Plan.limit or n%1~=0 then return nil,T("저장 수량 오류", "Invalid count") end
            goals[id] = n
        elseif s == "-" then routes[id] = false
        elseif s == id or (data.recipes[s] and data.recipes[s].product == id) then routes[id] = s
        else return nil,T("저장 경로 오류", "Invalid route") end
    end
    if next(goals) and not pcall(Plan.solve,data,goals,{},routes) then return nil,T("저장된 제작 경로 오류", "Invalid saved plan") end
    return goals,routes
end

local function path(slot)
    assert(type(slot)=="number" and slot%1==0 and slot>=0 and slot<=3)
    return folder.."planner-"..slot..".txt"
end

function Store.save(slot,goals,routes)
    local ok,result = pcall(function()
        local name = path(slot)
        local content = Store.encode(goals,routes)
        local file = assert(io.open(name..".tmp","wb"))
        local written = file:write(content)
        local closed = file:close()
        if not written or not closed then return false end
        if os.rename(name..".tmp",name) then return true end
        -- On Windows, rename cannot replace an existing file.
        os.remove(name..".bak")
        if not os.rename(name,name..".bak") then return false end
        if os.rename(name..".tmp",name) then return true end
        os.rename(name..".bak",name)
        return false
    end)
    return ok and result == true
end

function Store.load(data,slot)
    local ok,goals,routes = pcall(function()
        local name = path(slot)
        local file = io.open(name,"rb") or io.open(name..".bak","rb")
        if not file then return nil,T("빈 슬롯", "Empty slot") end
        local content = file:read(131073)
        file:close()
        return Store.decode(data,content)
    end)
    if not ok then return nil,T("파일 읽기 실패", "Read failed") end
    return goals,routes
end
return Store
