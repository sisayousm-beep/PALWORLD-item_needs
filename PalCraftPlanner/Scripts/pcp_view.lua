local T = require("pcp_language")
local Plan,M = require("pcp_plan"),require("pcp_model")
local Tree=require("pcp_tree")
local View = { tabs={T("필요 재료", "Materials"),T("제작 순서", "Steps"),T("제작 트리", "Tree"),T("내 목표", "Goals"),T("수급 경로", "Routes"),T("보유량", "Stock")} }

function View.clip(str,n)
    str=tostring(str)
    local k=utf8.offset(str,n+1)
    return k and str:sub(1,k-1).."…" or str
end

function View.fit(value,width,size)
    local text=tostring(value)
    local used=0
    for pos,code in utf8.codes(text) do
        local advance=size*(code==32 and .44 or code<128 and .84 or 1.38)
        if used+advance>width then
            local cut=utf8.offset(text,-1,pos) or pos
            return text:sub(1,cut-1).."…"
        end
        used=used+advance
    end
    return text
end

local function order(data,t)
    local ids=Plan.keys(t)
    table.sort(ids,function(a,b) return data.names[a]<data.names[b] end)
    return ids
end
local function facility(data,id,r)
    if r.building then return T("건축 메뉴", "Build menu") end
    return data.station[r.product or id] or T("제작대 확인", "Workbench")
end
local function row(list,a,b,c,d,color,action,value,other,id)
    list[#list+1]={a,b,c,d,color=color,action=action,value=value,other=other,id=id or value}
end

local function tableRows(s)
    local data,p=s.data,s.plan
    local list,head={},{}
    if s.tab==4 then
        head={T("등록한 목표", "Saved goals"),T("수량", "Qty"),T("확보", "Owned"),T("선택하여 수정", "Manage")}
        for _,id in ipairs(order(data,s.goals)) do
            local r=data.recipes[id]
            local held=s.stock and s.stock[r.product or id] or 0
            local done=s.known and held>=s.goals[id] and not r.building
            row(list,data.names[id],s.goals[id],r.building and T("건축", "Build") or (s.known and held or "—"),
                done and T("달성", "Done") or T("수정", "Edit"),done and "mint" or "ink","edit",id,"remove")
            list[#list].goal=id
        end
        return head,list,T("왼쪽에서 수량을 고른 뒤 목표 등록을 누르세요", "Pick an item, set its quantity and click Add goal.")
    end
    if not p then return head,list,s.problem end
    if s.tab==1 then
        head={T("원재료  /  획득처", "Material  /  Source"),T("필요", "Need"),T("보유", "Have"),s.known and T("부족", "Missing") or T("준비량", "Total")}
        local ids=order(data,s.filter and p.missing or p.raw)
        table.sort(ids,function(a,b)
            if (p.shortage[a]>0)~=(p.shortage[b]>0) then return p.shortage[a]>0 end
            return data.names[a]<data.names[b]
        end)
        for _,id in ipairs(ids) do
            local hint=data.source[id]
            row(list,data.names[id]..(hint and "  ·  "..hint or ""),p.raw[id],s.known and (s.stock[id] or 0) or "—",
                p.shortage[id]>0 and p.shortage[id] or T("완료", "Ready"),p.shortage[id]>0 and "gold" or "mint",nil,id)
        end
    elseif s.tab==2 then
        head={T("공정  /  추천 시설", "Step  /  Station"),T("제작 횟수", "Batches"),T("생산량", "Output"),T("남는 수량", "Left over")}
        for i,id in ipairs(p.order) do
            local step=p.steps[id]
            row(list,i..". "..data.names[id].."  ·  "..facility(data,id,step.recipe),
                step.batches,step.made,step.extra,step.extra>0 and "gold" or "ink",nil,id)
        end
    elseif s.tab==3 then
        local tree=Tree.build(s)
        head={T("목표와 하위 재료","Goal and ingredients"),T("경로 수량","Branch"),T("확보 / 총 필요","Held / Total"),T("다음 작업","Next action")}
        return head,tree.rows,"",tree
    elseif s.tab==5 then
        head={T("중간 부품  /  사용 재료", "Part  /  Inputs"),T("필요", "Need"),T("보유", "Have"),T("눌러서 변경", "Click to cycle")}
        for _,id in ipairs(order(data,p.need)) do
            if data.recipes[id] and not p.goals[id] then
                local step=p.steps[id]
                local desc=T("직접 수집", "Gather")
                local name=data.names[id]
                if step then
                    local recipe=step.recipe
                    desc=recipe==data.recipes[id] and T("직접 제작", "Craft") or T("대체 제작", "Alternate")
                    local items={}
                    for _,part in ipairs(order(data,recipe.materials)) do
                        items[#items+1]=data.names[part].."×"..recipe.materials[part]
                    end
                    name=name.."  ·  "..table.concat(items," ")
                end
                row(list,name,p.need[id],s.known and (s.stock[id] or 0) or "—",desc,"mint","route",id)
            end
        end
        return head,list,T("바꿀 수 있는 중간 부품이 없습니다", "No intermediate items to change")
    elseif s.tab==6 then
        head={T("목표 · 부품 · 원재료", "Items and materials"),T("필요", "Need"),T("보유", "Have"),s.mode==4 and T("보유량 적용", "Edit stock") or T("추가 필요", "Missing")}
        local seen={}
        for _,id in ipairs(order(data,s.full.need)) do
            local r=data.recipes[id]
            local key=r and r.product or id
            if not (r and r.building) and not seen[key] then
                seen[key]=true
                local edit=s.mode==4
                row(list,data.names[id],p.need[id] or 0,s.known and (s.stock[key] or 0) or "—",
                    edit and T("입력", "Set") or (p.shortage[id] or 0),"ink",edit and "manual",key,edit and "zero")
            end
        end
    end
    return head,list,p.done==#p.targets and T("목표 수량을 이미 보유하고 있습니다", "All requested items are in stock.") or T("수집 완료 · 제작 순서를 확인하세요", "Materials ready. Check Steps.")
end

function View.render(s)
    local head,rows,empty,tree=tableRows(s)
    s.pages=math.max(1,math.ceil(#rows/M.pageSize))
    s.page=math.min(s.page,s.pages)
    local shown={}
    for i=1,M.pageSize do shown[i]=rows[(s.page-1)*M.pageSize+i] end
    local p=tree and tree.plan or s.plan
    local title=s.combined and (T("전체 목표  ·  ", "Plan  ·  ")..#Plan.keys(s.goals)..T("종", " goals")) or
        (s.id and s.data.names[s.id].."   × "..s.qty or T("아이템을 선택하세요", "Select an item"))
    if tree then
        title=s.data.names[tree.id].."   × "..p.goals[tree.id]
    end
    local status=s.problem
    if p then
        local source,count=0,0
        for id,step in pairs(s.full.steps) do
            count=count+1
            if s.data.loaded[s.routes[id] or id] then source=source+1 end
        end
        local origin=source==0 and T("기본 제작법", "Built in") or (source==count and T("게임 제작법", "Live") or T("게임 + 기본", "Mixed"))
        local ready=p.done==#p.targets and T("목표 달성", "Done") or (next(p.missing) and T("준비 중", "Gathering") or T("제작 가능", "Ready"))
        status=string.format(T("%s  ·  %s %d/%d  ·  %d개 공정  ·  %s", "%s · %s %d/%d · %d steps · %s"),s.known and ready or T("총량", "Totals"),
            s.known and T("수집", "Gather") or T("원재료", "Items"),p.ready,p.total,#p.order,origin)
    end
    if tree then
        local scope=s.combined and T("목표 ","Goal ")..tree.position.." / "..tree.count or T("미리보기","Preview")
        local state=not s.known and T("총 필요량","Totals") or p.done==1 and T("목표 달성","Done")
            or not next(p.missing) and T("재료 준비 완료","Materials ready") or T("수집 중","Gathering")
        status=scope.."   ·   "..state.."   ·   "..T("원재료 ","Materials ")..(s.known and p.ready.."/" or "")..p.total..T("종","")
    end
    return {tree=tree,head=head,rows=shown,empty=#rows==0 and empty or "",title=title,status=status or ""}
end

function View.hud(s,tick)
    if not s.plan then return T("제작 플래너", "Planner"),s.problem or T("목표 없음", "No goal"),T("F6  열기", "F6 Open"),0 end
    local p=s.plan
    local title=#p.targets>1 and (T("제작 목표  ", "Goals   ")..p.done.." / "..#p.targets) or
        View.clip(s.data.names[p.target],16).."  × "..p.goals[p.target]
    local items=order(s.data,p.missing)
    local lines,ids={},{}
    if #items==0 then
        if #p.order==0 then lines[1]=T("목표 달성", "Done")
        else
            lines[1]=T("재료 준비 완료", "Materials ready")
            local id=p.order[1]
            ids[2]=id
            lines[2]=T("다음  ", "Next  ")..View.clip(s.data.names[id],13).." × "..p.steps[id].made
        end
    else
        local first=(tick%math.ceil(#items/5))*5+1
        for i=first,math.min(first+4,#items) do
            local id=items[i]
            ids[#lines+1]=id
            lines[#lines+1]=View.clip(s.data.names[id],12).."   "..(s.known and p.used[id].." / " or "")..p.raw[id]
        end
    end
    local progress=p.total>0 and p.ready/p.total or 1
    return title,table.concat(lines,"\n"),(s.status or "")..T("   ·   F6 열기", "   ·   F6 Open"),progress,lines,ids
end
return View
