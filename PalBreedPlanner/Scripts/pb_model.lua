local E=require("pb_editor")
local C,Live=require("pb_calc"),require("pb_live")
local M={listSize=8,pageSize=4}
local function search(s)
    s.matches=s.tab==4 and E.search(s.editor,s.query) or C.find(s.query,s.owned,s.only)
    s.listPages=math.max(1,math.ceil(#s.matches/M.listSize))
    s.listPage=math.min(s.listPages,s.listPage)
end
local function navigate(s,i)
    s.selected=math.max(1,math.min(i,#s.rows))
    s.page=1+(s.selected-1)//M.pageSize
    s.pages=math.max(1,math.ceil(#s.rows/M.pageSize))
end
local function setGoal(s,id)
    if s.goal~=id then
        if #s.history>=32 then table.remove(s.history,1) end
        s.history[#s.history+1]=s.goal
        s.goal=id
    end
    s.ready,s.locked,s.choosing=false,nil,false
end
local function resumeRoute(s)
    local ok,rows,msg=coroutine.resume(s.job)
    if not ok then rows,msg={},"경로 계산에 실패했습니다" end
    if rows then
        s.rows,s.problem,s.job=rows,msg,nil
        navigate(s,1)
        return true
    end
end
local function refresh(s)
    s.job,s.problem,s.rows=nil,nil,{}
    if s.tab==1 then
        s.rows=C.parents(s.goal,s.owned,s.ready,s.locked)
        if #s.rows==0 then
            s.problem=s.locked and "조건에 맞는 조합이 없습니다. 부모 지정이나 보유 필터를 해제하세요." or s.ready and "보유한 조합이 없습니다. 보유 필터를 해제해 보세요." or "일반 교배로 태어나지 않는 팰입니다."
        end
    elseif s.tab==2 then
        local child=C.child(s.m,s.f)
        if not child then s.problem="일반 교배 대상이 아닙니다. 다른 부모를 골라 보세요." end
        if s.m and not C.pals[s.m].blocked then
            for i,p in ipairs(C.pals) do
                if not p.blocked and (not s.ready or C.has(s.owned,i,2)) then
                    s.rows[#s.rows+1]={m=s.m,f=i,c=C.child(s.m,i)}
                end
            end
            if #s.rows==0 then s.problem="보유한 암컷이 없습니다. 왼쪽에서 암컷을 표시하세요." end
        end
    elseif s.tab==3 then
        s.job=coroutine.create(function()
            return C.route(s.owned,s.goal,coroutine.yield)
        end)
        resumeRoute(s)
    end
    navigate(s,1)
    if s.tab==2 then
        for i,r in ipairs(s.rows) do if r.f==s.f then navigate(s,i) break end end
    end
end

function M.new()
    local s={editor=E.new(),tab=1,goal=C.ids.anubis,m=C.ids.foxmage,f=C.ids.catmage,side=1,
        owned={},history={},query="",only=false,listPage=1,ready=false}
    search(s)
    refresh(s)
    return s
end

function M.current(s)
    if s.tab==4 then return s.editor.pair end
    if s.tab==2 then return {m=s.m,f=s.f,c=C.child(s.m,s.f)} end
    return s.rows[s.selected] or {c=s.goal}
end

function M.act(s,a,v,player)
    local confirm=s.confirm
    s.confirm,s.note=false,nil
    if a=="search" then
        s.query,s.listPage=v,1
        search(s)
        return
    elseif a=="list" then s.listPage=(s.listPage-1+v)%s.listPages+1 return
    elseif s.tab==4 and a~="tab" and a~="scan" then
        if a=="only" then
            s.editor.filter,s.listPage=(s.editor.filter+1)%5,1
            search(s)
        else E.act(s,a,v) end
        return
    elseif a=="only" then s.only,s.listPage=not s.only,1 search(s) return
    elseif a=="page" then
        local page=(s.page-1+v)%s.pages+1
        s.page=page
        return
    elseif a=="select" then
        local r=s.rows[v]
        if not r then return end
        navigate(s,v)
        if s.tab==2 then s.f=r.f end
        return
    elseif a=="tab" then
        if v==s.tab then return end
        if v==4 then
            E.enter(s.editor,M.current(s))
            s.savedQuery,s.savedPage=s.query,s.listPage
            s.query,s.listPage=s.editor.query,s.editor.page
        elseif s.tab==4 then
            s.editor.job=nil
            s.editor.query,s.editor.page=s.query,s.listPage
            s.query,s.listPage=s.savedQuery,s.savedPage
        end
        if v==2 and s.tab~=2 then
            local r=M.current(s)
            if r.m then s.m,s.f=r.m,r.f end
            s.side=1
        end
        s.tab,s.ready,s.choosing,s.locked=v,false,false,nil
        search(s)
    elseif a=="lock" then
        if s.locked then s.locked=nil else s.choosing=not s.choosing end
    elseif a=="pick" and s.choosing then
        s.locked,s.choosing=v,false
    elseif a=="pick" then
        if s.tab==2 then
            if s.side==1 then s.m,s.side=v,2 else s.f,s.side=v,1 end
        else setGoal(s,v) end
    elseif a=="male" or a=="female" then
        local sex=a=="male" and 1 or 2
        local mask=(s.owned[v] or 0)~sex
        s.owned[v]=mask>0 and mask or nil
        search(s)
    elseif a=="parent" then
        if s.tab==2 then s.side=v return end
        local r=M.current(s)
        local id=v==1 and r.m or r.f
        if not id then return end
        setGoal(s,id)
        s.tab=1
    elseif a=="back" then
        if #s.history==0 then return end
        s.goal,s.ready,s.choosing,s.locked=table.remove(s.history),false,false,nil
    elseif a=="swap" then s.m,s.f=s.f,s.m
    elseif a=="child" then
        local id=M.current(s).c
        if not id then return end
        setGoal(s,id)
        s.tab=1
    elseif a=="ready" then s.ready=not s.ready
    elseif a=="reset" then
        if not confirm then s.confirm=true s.note="한 번 더 누르면 보유 표시를 모두 지웁니다" return end
        s.owned,s.only,s.ready,s.scan={},false,false,nil
        E.replaceBox(s.editor,{})
        search(s)
    elseif a=="scan" then
        if s.scan then s.scan=nil s.note="상자 읽기를 취소했습니다" return end
        local ok,scan=pcall(Live.start,player)
        if ok then s.scan=scan s.editor.job=nil else s.note="상자를 읽을 수 없습니다. 직접 입력하세요." end
        return
    else return end
    refresh(s)
end

function M.tick(s,player)
    if s.scan then
        local scan=s.scan
        local ok,done=pcall(Live.advance,player,scan)
        if not ok or done then
            s.scan=nil
            if ok and scan.count>0 then
                for id,mask in pairs(scan.found) do s.owned[id]=(s.owned[id] or 0)|mask end
                E.replaceBox(s.editor,scan.profiles)
                s.note="상자 "..scan.count.."마리 확인   ·   패시브 확인 "..#scan.profiles.."마리   ·   미확인 칸 "..scan.skipped
                search(s)
                refresh(s)
            else s.note="읽을 수 있는 팰이 없습니다. 직접 입력하세요." end
            return true
        end
        if scan.next%120==0 then return true end
    end
    if s.tab==4 and s.editor.job then return E.tick(s) end
    if s.job then return resumeRoute(s) end
end
return M
