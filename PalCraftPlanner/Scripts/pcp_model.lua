local T = require("pcp_language")
local Plan,Live,Store = require("pcp_plan"),require("pcp_live"),require("pcp_store")
local M = { pageSize=8, listSize=7 }

local function normalize(str) return (str:lower():gsub("[%s_%-]","")) end
local function selectAt(s,i)
    if not s.combined then s.trail,s.folded={},{} end
    s.index = i
    s.id = s.matches[i]
    s.qty = s.goals[s.id] or 1
    s.page = 1
end

function M.search(s,query,group)
    s.query, s.group = query, group
    local ids = group == 0 and s.data.all or s.data.groups[group].ids
    local q = normalize(query)
    if q=="" then s.matches=ids selectAt(s,1) return end
    s.matches = {}
    for _,id in ipairs(ids) do
        if not s.terms[id] then s.terms[id]=normalize(s.data.names[id]).."\0"..normalize(id) end
        if s.terms[id]:find(q,1,true) then
            s.matches[#s.matches+1] = id
        end
    end
    selectAt(s,1)
end

local function jump(s,id,group)
    M.search(s,"",group or 0)
    for i,v in ipairs(s.matches) do
        if id == v then selectAt(s,i) return end
    end
    if group and group~=0 then jump(s,id) end
end

function M.new(data)
    local goals,routes,saved = Store.load(data,0)
    local s = { data=data, terms={},trail={},goals=goals or {}, routes=goals and routes or {}, tab=1,
        combined=goals and next(goals) ~= nil, filter=false, mode=1, slot=1, message="", manual={}, page=1 }
    if not goals and routes ~= T("빈 슬롯", "Empty slot") then s.message=routes end
    M.search(s,"",1)
    s.folded={}
    local prefs=saved and saved.prefs
    if saved then
        s.manual,s.pending=saved.manual,saved.pending
        if saved.recovered then s.message=T("백업에서 복원했습니다", "Recovered from backup") end
        if #s.pending>0 then
            s.message=T("미확인 제작법 보관 중 · 다시 열면 재시도", "Missing recipes kept · reopen to retry")
        end
    end
    if s.combined then
        s.focus,s.tab=Plan.keys(goals)[1],3
        jump(s,s.focus)
    end
    if prefs then
        s.mode,s.slot,s.filter,s.tab=prefs.mode,prefs.slot,prefs.filter,prefs.tab
        s.pinned=prefs.pinned
        if s.goals[prefs.focus] then s.focus=prefs.focus end
        if data.recipes[prefs.id] then
            jump(s,prefs.id,data.groups[prefs.group] and prefs.group or 0)
            s.qty,s.combined=prefs.qty,prefs.combined and next(s.goals)~=nil
        elseif s.focus then jump(s,s.focus) end
    end
    if saved then
        print(("[PalCraftPlanner] Restored %d goals, %d pending records\n"):format(#Plan.keys(s.goals),#s.pending))
    end
    return s
end

function M.targets(s)
    if s.combined and next(s.goals) then return s.goals end
    if s.id then return { [s.id]=s.qty } end
    return {}
end

local function calc(s,goals,stock)
    return Plan.solve(s.data,goals,stock,s.routes)
end

function M.refresh(s,player)
    local goals = M.targets(s)
    s.plan, s.problem, s.max = nil,nil,nil
    local ok,full = pcall(calc,s,goals,{})
    if not ok then
        s.problem = not next(goals) and T("검색 결과가 없습니다", "No matches") or tostring(full):gsub("^.*:%d+: ","")
        return
    end
    local relevant = {}
    for id in pairs(full.need) do relevant[id]=true end
    for id in pairs(s.goals) do relevant[id]=true end
    local selectedValid = s.id ~= nil
    if s.id and s.combined and not goals[s.id] then
        local good, single = pcall(calc,s,{[s.id]=1},{})
        selectedValid = good
        if good then for id in pairs(single.need) do relevant[id]=true end end
    end
    s.full,s.relevant,s.selectedValid=full,relevant,selectedValid
    M.sync(s,player,true)
end

local function sameCounts(old,new)
    if not old then return false end
    for id,n in pairs(new) do if n~=old[id] then return false end end
    for id in pairs(old) do if new[id]==nil then return false end end
    return true
end

-- Reuse the stock-independent recipe and avoid repainting identical snapshots.
function M.sync(s,player,force,hud)
    if not force and (not s.plan or s.mode>=3) then return false end
    local old,statusBefore,knownBefore=s.stock,s.status,s.known
    if s.mode == 4 then
        s.stock,s.status,s.known = s.manual,T("직접 입력", "Manual"),true
    else
        local success, stock,status,known = pcall(Live.counts,player,s.data,s.relevant,s.mode)
        if success then s.stock,s.status,s.known = stock,status,known
        else s.stock,s.status,s.known = {},T("재고 미연결 · 총량 표시", "No inventory · totals"),false end
    end
    if not force and knownBefore==s.known and statusBefore==s.status and sameCounts(old,s.stock) then return false end
    s.plan=s.known and calc(s,s.full.goals,s.stock) or s.full
    s.max=nil
    if not hud and s.selectedValid and s.known then
        s.max=Plan.maximum(s.data,s.id,s.stock,s.routes)
    end
    return true
end

local function changeRoute(s,id)
    local routes = s.routes
    local previous = routes[id]
    local variants = s.data.alternatives[id] or {}
    local current = previous
    if current == nil then
        if s.data.gather[id] then current=false else current=id end
    end
    if current==false then routes[id]=id
    elseif current==id then routes[id]=variants[1] or false
    else
        for i,alt in ipairs(variants) do
            if alt==current then routes[id]=variants[i+1] or false end
        end
    end
    if not pcall(calc,s,M.targets(s),{}) or (next(s.goals) and not pcall(calc,s,s.goals,{})) then
        routes[id]=previous
        s.message=T("순환 경로라서 변경할 수 없습니다", "That route would create a loop")
    else
        s.message=s.data.names[id].." · "..(routes[id] and s.data.names[routes[id]]..T(" 제작", " recipe") or T("직접 수집", "Gather"))
    end
end

local function dispatch(s,a,value)
    if a=="add" or a=="remove" or a=="edit" or a=="scope" or a=="cycleGoal" or a=="showTree" or a=="load" or a=="bench" then
        s.trail,s.folded={},{}
    end
    local count = #s.matches
    local was = s.confirm
    s.message, s.confirm = "",nil
    if a=="pin" then s.pinned=value
    elseif a=="search" then M.search(s,value,0)
    elseif a=="group" then M.search(s,"",(s.group+1)%(#s.data.groups+1))
    elseif a=="pick" and s.matches[value] then selectAt(s,value)
    elseif a=="move" and count>0 then selectAt(s,(s.index-1+value)%count+1)
    elseif a=="list" and count>0 then
        local size=M.listSize
        selectAt(s,(((s.index-1)//size+value)%math.ceil(count/size))*size+1)
    elseif a=="delta" then s.qty=math.min(Plan.limit,math.max(1,s.qty+value))
    elseif a=="quantity" then
        local n=tonumber(value)
        if n and n%1==0 and n>0 and n<=Plan.limit then s.qty=n
        else s.message=T("1~9999 사이 정수를 입력하세요", "Enter an integer from 1 to 9999") end
    elseif a=="manualQty" then
        local n=tonumber(value)
        if n and n%1==0 and n>=0 and n<=99999999 then s.manualQty=n
        else s.message=T("보유량은 0~99999999 사이 정수입니다", "Enter a count from 0 to 99999999") end
    elseif a=="maximum" then
        if s.max and s.max>0 then s.qty=s.max else s.message=T("재고를 확인하세요", "Check your stock") end
    elseif a=="add" and s.id then
        local old=s.goals[s.id]
        s.goals[s.id]=s.qty
        if not pcall(calc,s,s.goals,{}) then
            s.goals[s.id]=old
            s.message=T("제작법을 계산할 수 없습니다", "Invalid crafting path")
            return
        end
        s.combined,s.page,s.focus,s.tab,s.folded=true,1,s.id,3,{}
        s.message=s.data.names[s.id].." × "..s.qty..(old and T(" 수정", " updated") or T(" 등록", " added"))
    elseif a=="showTree" and s.goals[value] then
        s.combined,s.page,s.focus,s.tab,s.folded=true,1,value,3,{}
        jump(s,value)
    elseif a=="cycleGoal" and next(s.goals) then
        local keys=Plan.keys(s.goals)
        local current=1
        for i,key in ipairs(keys) do if key==s.focus then current=i end end
        s.focus,s.page,s.folded=keys[(current-1+value)%#keys+1],1,{}
        jump(s,s.focus)
    elseif a=="fold" then s.folded[value]=not s.folded[value] or nil
    elseif a=="unfold" then s.folded,s.trail,s.page={},{},1
    elseif a=="branch" then
        if value.via then s.trail[#s.trail+1]=value.via end
        s.trail[#s.trail+1]=value.id
        s.page=1
    elseif a=="up" then table.remove(s.trail) s.page=1
    elseif a=="edit" then jump(s,value) s.focus=value s.message=T("수량을 바꾸고 목표 수정을 누르세요", "Change quantity and click Update goal")
    elseif a=="remove" then
        s.goals[value]=nil
        s.combined=next(s.goals)~=nil
        if s.focus==value then s.focus=Plan.keys(s.goals)[1] end
        s.message=T("목표에서 제외했습니다", "Goal removed")
    elseif a=="scope" then
        if next(s.goals) then s.combined=not s.combined s.page=1
        else s.message=T("먼저 목표를 등록하세요", "Add a goal first") end
    elseif a=="tab" then s.tab,s.page=value,1
    elseif a=="page" then s.page=math.max(1,math.min(s.page+value,s.pages or 1))
    elseif a=="filter" then s.filter,s.page,s.tab=not s.filter,1,1
    elseif a=="stock" then s.mode=s.mode%4+1 s.page=1
    elseif a=="manual" then
        s.manual[value]=s.manualQty or 0
        s.mode=4
        s.message=(s.data.names[value] or value)..T(" 보유량 ", " stock set to ")..s.manual[value]..T("개로 설정", "")
    elseif a=="zero" then s.manual[value]=nil
    elseif a=="route" then changeRoute(s,value)
    elseif a=="slot" then s.slot=s.slot%3+1
    elseif a=="save" or a=="load" then
        if a=="save" and not next(s.goals) then s.message=T("저장할 목표가 없습니다", "No goals to save") return end
        if was~=a then s.confirm=a s.message=(a=="save" and T("슬롯을 덮어씁니다", "Overwrite preset") or T("현재 목표를 교체합니다", "Replace current goals"))..T(" · 한 번 더 눌러 확인", " · click again to confirm") return end
        if a=="save" then
            s.message=Store.save(s.slot,s.goals,s.routes) and T("프리셋 저장 완료", "Preset saved") or T("저장 실패", "Save failed")
        else
            local goals,routes = Store.load(s.data,s.slot)
            if not goals or not next(goals) then s.message=goals and T("빈 슬롯", "Empty slot") or routes return end
            s.goals,s.routes,s.combined,s.tab=goals,routes,true,3
            s.pending={}
            s.focus,s.folded=Plan.keys(goals)[1],{}
            jump(s,s.focus)
            s.message=T("프리셋 불러오기 완료", "Preset loaded")
        end
    elseif a=="bench" then
        local ok,id,n=pcall(Live.selected,s.data)
        if ok and id then
            jump(s,id)
            s.qty,s.combined,s.tab=n,false,1
            s.message=T("제작대 선택을 가져왔습니다 · 수량 확인 후 등록", "Workbench selection imported · check quantity")
        else s.message=T("제작대에서 제작할 항목을 먼저 선택하세요", "Select a recipe at your workbench first") end
    end
end
-- Never write during inventory polling, text search or tree navigation.
local persistent={group=true,pin=true,pick=true,move=true,list=true,delta=true,quantity=true,maximum=true,add=true,
    showTree=true,cycleGoal=true,edit=true,remove=true,scope=true,tab=true,filter=true,stock=true,
    manual=true,zero=true,route=true,slot=true,load=true,bench=true}

function M.act(s,a,value)
    dispatch(s,a,value)
    if persistent[a] and not s.confirm then
        if not Store.save(0,s.goals,s.routes,s) then
            s.message=T("자동 저장 실패 · 폴더 권한 확인", "Autosave failed · check write access")
            s.saveFailed=true
        else s.saveFailed=nil end
    end
end
return M
