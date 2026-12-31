local T,Plan,Files=require("pcp_language"),require("pcp_plan"),require("pcp_files")
local Store={}

local function path(slot)
    assert(type(slot)=="number" and slot%1==0 and slot>=0 and slot<=3)
    return "planner-"..slot..".txt"
end

function Store.encode(goals,routes,s)
    local lines={s and "PCP3" or "PCP2"}
    local function rows(kind,values)
        for _,id in ipairs(Plan.keys(values)) do
            lines[#lines+1]=kind.."\t"..id.."\t"..(values[id] or "-")
        end
    end
    rows("G",goals)
    rows("R",routes)
    if s then
        for _,line in ipairs(s.pending or {}) do
            local kind,id=line:match("^([GR])\t([^\t]+)")
            if (kind=="R" and routes[id]==nil) or (kind=="G" and goals[id]==nil) then
                lines[#lines+1]=line
            end
        end
        rows("M",s.manual)
        lines[#lines+1]=table.concat({"P",s.mode,s.tab,s.slot,s.filter and 1 or 0,
            s.combined and 1 or 0,math.tointeger(s.qty),s.id or "-",s.focus or "-",s.group,s.pinned and 1 or 0},"\t")
        lines[#lines+1]="END"
    end
    return table.concat(lines,"\n").."\n"
end

local function decode(data,content,partial)
    local version=assert(content:match("^PCP([23])\r?\n"))
    if version=="3" then assert(content:match("\nEND\r?\n$")) end
    local goals,routes,manual,pending={},{},{},{}
    local prefs,aliases
    -- FName spelling can differ in case between world loads.
    local function resolve(id)
        if data.recipes[id] or data.names[id] then return id end
        if not aliases then
            aliases={}
            for key in pairs(data.names) do aliases[key:lower()]=key end
        end
        return aliases[id:lower()] or id
    end
    for line in content:sub(5):gmatch("[^\r\n]+") do
        if version=="3" and line:sub(1,2)=="P\t" then
            local mode,tab,slot,filter,combined,n,id,focus,group,pin=line:match(
                "^P\t([1-4])\t([1-6])\t([1-3])\t([01])\t([01])\t(%d+)\t([^\t]+)\t([^\t]+)\t(%d+)\t([01])$")
            assert(mode and tonumber(n)>=1 and tonumber(n)<=Plan.limit)
            prefs={mode=tonumber(mode),tab=tonumber(tab),slot=tonumber(slot),filter=filter=="1",
                combined=combined=="1",group=tonumber(group),pinned=pin=="1",qty=tonumber(n),id=resolve(id),focus=resolve(focus)}
        elseif version~="3" or line~="END" then
            local kind,key,value=line:match("^([GRM])\t([^\t]+)\t([^\t]+)$")
            local id=resolve(assert(key))
            if kind=="M" then
                local n=tonumber(value)
                assert(version=="3" and n and n%1==0 and n>=0 and n<=99999999)
                manual[id]=n
            elseif kind=="G" then
                local n=tonumber(value)
                assert(n and n%1==0 and n>=1 and n<=Plan.limit)
                if data.recipes[id] then goals[id]=n
                else pending[#pending+1]=line end
            else
                local route=resolve(value)
                if not data.recipes[id] or (route~="-" and not data.recipes[route]) then
                    pending[#pending+1]=line
                elseif route=="-" then routes[id]=false
                elseif route==id or data.recipes[route].product==id then routes[id]=route
                else pending[#pending+1]=line end
            end
        end
    end
    assert(version=="2" or prefs)
    if next(goals) and not pcall(Plan.solve,data,goals,{},routes) then
        -- Isolate only the goals affected by a changed recipe or a loop.
        local valid={}
        for _,id in ipairs(Plan.keys(goals)) do
            valid[id]=goals[id]
            if not pcall(Plan.solve,data,valid,{},routes) then
                valid[id]=nil
                pending[#pending+1]="G\t"..id.."\t"..goals[id]
            end
        end
        goals=valid
    end
    assert(partial or #pending==0)
    return {goals=goals,routes=routes,prefs=prefs,manual=manual,pending=pending}
end

function Store.decode(data,content)
    local ok,result=pcall(decode,data,content,false)
    if ok then return result.goals,result.routes,result end
    return nil,T("저장 형식 오류", "Invalid file")
end

function Store.save(slot,goals,routes,s)
    local content=Store.encode(goals,routes,s)
    if s and content==s.lastSaved then return true end
    if not Files.write(path(slot),content) then return false end
    if s then s.lastSaved=content end
    return true
end

-- Check once at startup without touching game tables on the title screen.
function Store.pinned()
    local state=Files.read(path(0),function(content)
        assert(content:match("^PCP[23]\r?\n"))
        if content:sub(1,4)=="PCP3" then assert(content:match("\nEND\r?\n$")) end
        return {pin=content:match("\nP\t[^\n]+\t1\r?\nEND\r?\n$")~=nil}
    end)
    return state and state.pin
end

function Store.load(data,slot)
    local saved,recovered=Files.read(path(slot),function(content) return decode(data,content,slot==0) end)
    if not saved then
        if recovered then return nil,T("저장 파일 읽기 실패", "Read failed") end
        return nil,T("빈 슬롯", "Empty slot")
    end
    saved.recovered=recovered
    return saved.goals,saved.routes,saved
end
return Store
