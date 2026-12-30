local C,T=require("pb_calc"),require("pb_traits")
local R={}
-- A state is one individual, never a union of all owned Pals of its species.
-- Subsets of the requested traits fit in 4 bits. covered[m] is a bitset of
-- all masks a single Pal carrying m can supply through direct inheritance.
local covered={}
for m=0,15 do
    local bits=0
    for sub=0,m do
        if sub&m==sub then bits=bits|(1<<sub) end
    end
    covered[m]=bits
end

function R.inputs(editor,owned,manual)
    local out={}
    for sex=1,2 do
        for id in ipairs(C.pals) do
            local list=editor.box[sex][id]
            if list and C.has(owned,id,sex) then
                for _,p in ipairs(list) do out[#out+1]=p end
            elseif #editor.lists[3]==0 and C.has(owned,id,sex) then
                out[#out+1]={id=id,sex=sex,skills={}}
            end
        end
    end
    for _,p in ipairs(manual) do out[#out+1]=p end
    return out
end

local function finish(last,goal,targetSex)
    local plan={steps={},goal={table.unpack(goal)},done={}}
    local built={{},{},[0]={}}
    local function visit(state,sex)
        local source=state.source
        if source then sex=source.sex end
        if built[sex][state] then return built[sex][state] end
        local node={id=state.id,sex=sex,gen=state.gen,mask=state.mask,need=0,skills={}}
        built[sex][state]=node
        if source then
            node.source=source
            node.slot,node.manual,node.skills=source.slot,source.manual,source.skills
        else
            node.a=visit(state.a,1)
            node.b=visit(state.b,2)
            node.gen=1+math.max(node.a.gen,node.b.gen)
            node.n=#plan.steps+1
            plan.steps[node.n]=node
        end
        return node
    end
    plan.root=visit(last,targetSex or 0)
    -- Trace each trait back along one branch. A shared intermediate can
    -- serve multiple steps; accumulate its requirements before estimating.
    for i,id in ipairs(goal) do
        local bit=1<<(i-1)
        local p=plan.root
        while p do
            p.need=p.need|bit
            if not p.n then break end
            p.skills[#p.skills+1]=id
            local a,b=p.a,p.b
            if a.mask&bit==0 then p=b
            elseif b.mask&bit==0 then p=a
            elseif a.gen~=b.gen then p=a.gen<b.gen and a or b
            else p=#a.skills<=#b.skills and a or b end
        end
    end
    for _,node in ipairs(plan.steps) do
        local pool=T.poolSize(node.a.skills,node.b.skills)
        local male=C.pals[node.id].male/100
        local rate=node.sex==0 and 1 or node.sex==1 and male or 1-male
        local size=#node.skills
        node.pool,node.rate=pool,rate
        node.normal=T.direct(pool,size,false)*rate
        node.special=T.direct(pool,size,true)*rate
        local extra=(node.a.n and 4-#node.a.skills or 0)+(node.b.n and 4-#node.b.skills or 0)
        node.lowNormal=T.direct(pool+extra,size,false)*rate
        node.lowSpecial=T.direct(pool+extra,size,true)*rate
    end
    plan.focus=plan.root
    return plan
end

local function better(a,b)
    return not b or a.cost<b.cost or (a.cost==b.cost and a.extra<b.extra)
end

-- In large boxes most of the Cartesian product never contributes to
-- the requested species. Try the final recipes backwards, but only accept
-- a witness that attains a proven lower bound on both cost and extras.
-- A two-generation tree needs three leaves, or four if no three owned
-- trait masks cover the goal. Fall through to BFS on a miss or budget cap.
local function fastSecond(parents,target,full,spend)
    local masks,subsets,floor={},0,math.huge
    for sex=1,2 do
        for _,group in pairs(parents[sex]) do
            for mask,p in pairs(group) do
                masks[mask]=true
                subsets=subsets|covered[mask]
                floor=math.min(floor,p.extra)
            end
        end
    end
    local needBoth=true
    for a in pairs(masks) do
        for b in pairs(masks) do
            if subsets&(1<<(full&~(a|b)))~=0 then needBoth=false break end
        end
        if not needBoth then break end
    end
    local possible=0
    for a in pairs(masks) do
        for b in pairs(masks) do possible=possible|(1<<(a|b)) end
    end
    local memo,remaining={},5400
    local function charge()
        remaining=remaining-1
        spend(1)
        return remaining<=0
    end
    local function children(id)
        if memo[id] then return memo[id] end
        local out,missing={},possible
        memo[id]=out
        C.eachPair(id,function(m,f)
            if charge() then return true end
            local ms,fs=parents[1][m],parents[2][f]
            if not ms or not fs then return end
            for _,a in pairs(ms) do
                if a.extra==floor then
                    for _,b in pairs(fs) do
                        if charge() then return true end
                        local mask=a.mask|b.mask
                        if b.extra==floor and not out[mask] then
                            out[mask]={id=id,mask=mask,a=a,b=b,gen=1,cost=1,extra=2*floor}
                            missing=missing&~covered[mask]
                            if missing==0 then return true end
                        end
                    end
                end
            end
        end)
        return out
    end
    local result
    local function join(ms,fs)
        if not ms or not fs then return end
        for _,a in pairs(ms) do
            for _,b in pairs(fs) do
                if charge() then return true end
                if a.mask|b.mask==full and a.extra+b.extra==(needBoth and 4 or 3)*floor then
                    result={id=target,mask=full,a=a,b=b,gen=2,cost=needBoth and 3 or 2,extra=a.extra+b.extra}
                    return true
                end
            end
        end
    end
    C.eachPair(target,function(m,f)
        if remaining<=0 then return true end
        if needBoth then return join(children(m),children(f)) end
        local ms,fs=parents[1][m],parents[2][f]
        if ms and join(ms,children(f)) then return true end
        if fs and join(children(m),fs) then return true end
    end)
    return result
end

R.finish=finish
function R.solve(profiles,target,goal,yieldWork,targetSex)
    local full=(1<<#goal)-1
    local bits,available={},0
    for i,id in ipairs(goal) do bits[id]=1<<(i-1) end
    local parents={{},{}}
    local have={{},{}}
    local function add(sex,p)
        local group=parents[sex]
        local id=p.id
        group[id]=group[id] or {}
        group[id][p.mask]=p
        have[sex][id]=(have[sex][id] or 0)|covered[p.mask]
    end
    local already
    for i,p in ipairs(profiles) do
        local mask,extra=0,0
        for _,id in ipairs(p.skills) do
            if bits[id] then mask=mask|bits[id] else extra=extra+1 end
        end
        local group=parents[p.sex][p.id]
        local old=group and group[mask]
        if not old or extra<old.extra then
            local state={id=p.id,mask=mask,source=p,gen=0,cost=0,extra=extra}
            if p.id==target and (not targetSex or targetSex==0 or targetSex==p.sex) and mask==full and better(state,already) then already=state end
            if not C.pals[p.id].blocked then
                available=available|mask
                add(p.sex,state)
            end
        end
        if yieldWork and i%300==0 then yieldWork(0) end
    end
    if already then return finish(already,goal) end
    if C.pals[target].blocked then return nil,"일반 교배로 얻을 수 없는 팰입니다." end
    if #profiles==0 then return nil,"보유 팰을 확인하거나 패시브 유전 탭에서 부모를 직접 등록하세요." end
    if available~=full then
        local names={}
        for i,id in ipairs(goal) do
            if available&(1<<(i-1))==0 then names[#names+1]=T.skills[id].name end
        end
        return nil,"부족한 패시브   "..table.concat(names," · ")
    end
    if not next(parents[1]) or not next(parents[2]) then return nil,"시작할 수컷과 암컷이 모두 필요합니다." end
    local count,selfOnly=C.recipeInfo(target)
    if count==0 then return nil,"일반 교배 조합이 없는 팰입니다." end
    -- A self-only recipe cannot introduce the species or import outside traits.
    if selfOnly then
        local localMask=0
        for sex=1,2 do
            local group=parents[sex][target]
            if not group then return nil,"동종 교배 전용입니다. 목표 팰의 수컷과 암컷이 모두 필요합니다." end
            for mask in pairs(group) do localMask=localMask|mask end
        end
        if localMask~=full then return nil,"동종 교배 전용입니다. 목표 패시브를 가진 같은 종이 필요합니다." end
        for sex=1,2 do parents[sex]={[target]=parents[sex][target]} end
    end
    local ops=0
    local function spend(gen)
        ops=ops+1
        if yieldWork and ops>=1800 then ops=0 yieldWork(gen) end
    end
    -- Each round uses only earlier generations. Check the target first so
    -- the last round does not need to enumerate unrelated offspring.
    local gen=1
    while true do
        local best
        local function check(m,f)
            local ms,fs=parents[1][m],parents[2][f]
            if not ms or not fs then return end
            for _,a in pairs(ms) do
                for _,b in pairs(fs) do
                    if a.mask|b.mask==full then
                        local cost,extra=a.cost+b.cost+1,a.extra+b.extra
                        if not best or cost<best.cost or (cost==best.cost and extra<best.extra) then
                            best={id=target,gen=gen,mask=full,a=a,b=b,cost=cost,extra=extra}
                            if cost==gen and extra==0 then return true end
                        end
                    end
                    spend(gen)
                end
            end
        end
        C.eachPair(target,check)
        if best then return finish(best,goal,targetSex) end

        if gen==1 and #profiles>=64 then
            local second=fastSecond(parents,target,full,spend)
            if second then return finish(second,goal,targetSex) end
        end
        local active={{},{}}
        local newFemales={}
        for sex=1,2 do
            for id in ipairs(C.pals) do
                local group=parents[sex][id]
                if group then
                    local dominated=0
                    for mask=full,0,-1 do
                        local p=group[mask]
                        if p and dominated&(1<<mask)==0 then
                            local list=active[sex]
                            list[#list+1]=p
                            if sex==2 and p.gen==gen-1 then newFemales[#newFemales+1]=p end
                            dominated=dominated|covered[mask]
                        end
                    end
                end
            end
        end
        local fresh={}
        for _,a in ipairs(active[1]) do
            local females=a.gen==gen-1 and active[2] or newFemales
            for _,b in ipairs(females) do
                local id=C.child(a.id,b.id)
                local mask=a.mask|b.mask
                local both=(have[1][id] or 0)&(have[2][id] or 0)
                if both&(1<<mask)==0 then
                    local key=id*16+mask
                    local old=fresh[key]
                    local cost,extra=a.cost+b.cost+1,a.extra+b.extra
                    if not old or cost<old.cost or (cost==old.cost and extra<old.extra) then
                        fresh[key]={id=id,mask=mask,gen=gen,a=a,b=b,cost=cost,extra=extra}
                    end
                end
                spend(gen)
            end
        end
        if not next(fresh) then return nil,"이 조합으로는 목표에 도달할 수 없습니다. 출발 팰을 추가하세요." end
        for _,p in pairs(fresh) do
            for sex=1,2 do
                local group=parents[sex][p.id]
                if not group or not group[p.mask] then add(sex,p) end
            end
        end
        gen=gen+1
    end
end
return R
