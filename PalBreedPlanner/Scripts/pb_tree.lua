local Eggs=require("pb_eggs")
local R=require("pb_route")
local Store=require("pb_store")
local Tree={}

function Tree.invalidate(s)
    s.plan,s.routeMemo,s.donors=nil,nil,nil
end

function Tree.resume(s)
    local ok,plan,msg=coroutine.resume(s.job)
    if not ok then
        print("[PalBreedPlanner] Route error "..tostring(plan).."\n")
        s.problem,s.job="교배 경로를 계산하지 못했습니다.",nil
    elseif type(plan)=="number" then
        if s.generation==plan then return end
        s.generation=plan
    else
        s.plan,s.problem,s.job=plan,msg,nil
        if plan then
            Store.restoreSteps(s)
            local recent=s.routeMemo.recent
            table.insert(recent,1,{key=s.planKey,plan=plan})
            recent[7]=nil
        end
    end
    return true
end

function Tree.start(s)
    local goal=s.editor.lists[3]
    local sex,cake=s.routeSex,s.special
    local key=table.concat({s.goal,sex,cake and 1 or 0,s.byEggs and 1 or 0,table.concat(goal,",")},"/")
    if not s.routeMemo or s.routeMemo.box~=s.editor.box then
        Tree.invalidate(s)
        s.routeMemo={box=s.editor.box,recent={},inputs={}}
    end
    local memo=s.routeMemo
    if s.plan and s.planKey==key then return end
    s.planKey,s.plan,s.generation=key,nil,0
    for i,entry in ipairs(memo.recent) do
        if entry.key==key then
            table.remove(memo.recent,i)
            table.insert(memo.recent,1,entry)
            s.plan=entry.plan
            return
        end
    end
    s.job=coroutine.create(function()
        local mode=#goal==0 and 1 or 2
        local inputs=memo.inputs[mode]
        if not inputs then
            inputs=R.inputs(s.editor,s.autoOwned or s.owned,s.manual)
            memo.inputs[mode]=inputs
        end
        if not s.donors then
            local counts={}
            for i,p in ipairs(inputs) do
                for _,id in ipairs(p.skills) do counts[id]=(counts[id] or 0)+1 end
                if i%500==0 then coroutine.yield(0) end
            end
            s.donors=counts
        end
        -- Cake and priority affect pricing, not reachability. Rebuild just
        -- the small result tree so checklist state never leaks across modes.
        local seedKey=s.goal.."/"..sex.."/"..table.concat(goal,",")
        local plan,msg
        if memo.seedKey==seedKey then
            plan=R.finish(memo.seed,goal,sex)
        else
            plan,msg=R.solve(inputs,s.goal,goal,coroutine.yield,sex)
            if not plan then return nil,msg end
            memo.seedKey,memo.seed=seedKey,plan.root
        end
        Eggs.score(plan,cake)
        local minGen,baseline=plan.root.gen,plan.eggs
        if s.byEggs then plan=Eggs.improve(plan,inputs,goal,sex,cake,coroutine.yield) end
        plan.minGen,plan.baseline=minGen,baseline
        return plan
    end)
    if not s.scan then Tree.resume(s) end
end

function Tree.nodes(plan)
    if not plan then return {} end
    local n=plan.focus
    local a,b=n.a,n.b
    return {n,a,b,a and a.a,a and a.b,b and b.a,b and b.b}
end

local function nextStep(plan)
    for _,p in ipairs(plan.steps) do if not plan.done[p.n] then return p end end
    return plan.root
end

function Tree.act(s,action,value)
    local t=s.plan
    if not t then return end
    local cur=t.focus
    t.inspect=nil
    if action=="node" then
        local p=Tree.nodes(t)[value]
        if p and p.n then t.focus=p
        else t.inspect=p end
    elseif action=="root" then t.focus=t.root
    elseif action=="todo" then t.focus=nextStep(t)
    elseif action=="step" then t.focus=t.steps[(cur.n-1+value)%#t.steps+1]
    elseif action=="done" and cur.n then
        if t.done[cur.n] then
            t.done[cur.n]=nil
            -- Invalidate only downstream steps that used this Pal.
            for i=cur.n+1,#t.steps do
                local p=t.steps[i]
                if (p.a.n and not t.done[p.a.n]) or (p.b.n and not t.done[p.b.n]) then t.done[i]=nil end
            end
        elseif (cur.a.n and not t.done[cur.a.n]) or (cur.b.n and not t.done[cur.b.n]) then
            t.focus=nextStep(t)
            s.note="먼저 필요한 부모를 준비하세요. 미완료 단계로 이동했습니다."
        else
            t.done[cur.n]=true
            t.focus=nextStep(t)
            if t.done[t.root.n] then s.note="목표 팰과 패시브를 모두 완성했습니다." end
        end
    end
end

function Tree.register(s)
    local e=s.editor
    local sex=e.focus
    local id=sex==1 and e.pair.m or e.pair.f
    if sex==3 or not id then s.note="등록할 수컷 또는 암컷 행을 먼저 선택하세요." return end
    if e.selected[sex] then s.note="자동 조회한 개체는 이미 경로에 포함됩니다." return end
    local skills={table.unpack(e.lists[sex])}
    table.sort(skills)
    local key=id.."/"..sex.."/"..table.concat(skills,",")
    Tree.invalidate(s)
    for i,p in ipairs(s.manual) do
        if p.key==key then
            table.remove(s.manual,i)
            s.note="이 수동 등록을 해제했습니다. 남은 개체 "..#s.manual.."마리"
            return
        end
    end
    s.manual[#s.manual+1]={key=key,id=id,sex=sex,skills=skills,manual=true}
    s.note="교배 경로에 등록했습니다. 수동 등록 "..#s.manual.."마리   ·   다시 누르면 해제합니다."
end
return Tree
