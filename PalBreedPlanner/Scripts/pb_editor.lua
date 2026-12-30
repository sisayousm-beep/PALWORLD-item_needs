local T,C=require("pb_traits"),require("pb_calc")
local E={}
function E.new()
    return {lists={{},{},{}},focus=3,selected={},box={{},{}},filter=0,query="",page=1}
end

function E.search(e,query)
    local ids=T.find(query)
    if e.filter==0 then return ids end
    local out={}
    for _,id in ipairs(ids) do
        if T.skills[id].group==e.filter-1 then out[#out+1]=id end
    end
    return out
end

local function cancel(e)
    e.job,e.best,e.index=nil,nil,nil
end

local function compute(e)
    local l=e.lists
    e.result=T.calculate(l[1],l[2],l[3],e.mutation)
end

local function choose(e,sex,profile)
    e.selected[sex]=profile
    e.lists[sex]=profile and {table.unpack(profile.skills)} or {}
end

function E.replaceBox(e,profiles)
    cancel(e)
    e.box={{},{}}
    for _,p in ipairs(profiles) do
        local group=e.box[p.sex]
        group[p.id]=group[p.id] or {}
        local list=group[p.id]
        p.index=#list+1
        list[p.index]=p
    end
    -- A new scan can move or remove a Pal. Keep edits as manual inputs.
    e.selected={}
end

function E.enter(e,pair)
    cancel(e)
    local prev=e.pair or {}
    e.pair=pair
    for sex,key in ipairs({"m","f"}) do
        if pair[key]~=prev[key] then choose(e,sex,nil) end
    end
    compute(e)
end

-- Rank by distinct requested skills covered, then by fewer unwanted
-- skills. For a complete set this maximizes direct odds for both cakes.
local function rank(e)
    local best,steps={},0
    local target,goal=e.pair.c,e.lists[3]
    for m,ms in pairs(e.box[1]) do
        for f,fs in pairs(e.box[2]) do
            steps=steps+1
            if steps>=512 then steps=0 coroutine.yield() end
            if C.child(m,f)==target then
                for _,a in ipairs(ms) do
                    for _,b in ipairs(fs) do
                        steps=steps+8
                        if steps>=512 then steps=0 coroutine.yield() end
                        local list,seen=T.union(a.skills,b.skills)
                        local missing=0
                        for _,id in ipairs(goal) do if not seen[id] then missing=missing+1 end end
                        local score=(missing*10+#list)*1e9+a.slot*30000+b.slot
                        if #best<5 or score<best[5].score then
                            local i=1
                            while best[i] and best[i].score<score do i=i+1 end
                            table.insert(best,i,{a,b,score=score})
                            best[6]=nil
                        end
                    end
                end
            end
        end
    end
    return best
end

local function apply(s)
    local e=s.editor
    e.index=(e.index or 0)%#e.best+1
    local r=e.best[e.index]
    e.pair={m=r[1].id,f=r[2].id,c=e.pair.c}
    for sex=1,2 do choose(e,sex,r[sex]) end
    compute(e)
    s.note="직접 유전 추천 "..e.index.." / "..#e.best.."   ·   목표 일치 수 우선, 나머지 패시브가 적은 순"
end

function E.tick(s)
    local e=s.editor
    local ok,best=coroutine.resume(e.job)
    if ok and not best then return end
    e.job=nil
    if not ok then s.note="추천 계산 실패. 부모 칸을 눌러 직접 선택하세요."
    elseif #best==0 then s.note="이 자식을 낳을 수 있는 수컷과 암컷이 상자에 없습니다."
    else e.best=best apply(s) end
    return true
end

function E.act(s,a,v)
    local e=s.editor
    if a=="focus" or a=="child" then e.focus=v or 3 return end
    if a=="clean" then e.clean=not e.clean return end
    if a=="recommend" then
        if e.job then cancel(e) s.note="추천을 취소했습니다"
        elseif e.best then apply(s)
        elseif s.scan then s.note="상자 읽기가 끝나면 다시 눌러 주세요."
        elseif not e.pair.c then s.note="먼저 자식 예측에서 부모를 고르세요."
        elseif not next(e.box[1]) or not next(e.box[2]) then s.note="상자에서 패시브를 읽은 수컷과 암컷이 모두 필요합니다."
        else e.job=coroutine.create(function() return rank(e) end) end
        return
    end
    if a=="mutation" then e.mutation=not e.mutation compute(e) return end
    if a=="copy" then
        local pool=T.union(e.lists[1],e.lists[2])
        if #pool==0 then s.note="먼저 부모의 패시브를 입력하세요." return end
        if #pool>4 then s.note="부모의 패시브가 5개 이상입니다. 목표를 직접 골라 주세요." return end
        e.lists[3],e.focus=pool,3
    elseif a=="parent" then
        e.focus=v
        local id=v==1 and e.pair.m or e.pair.f
        local list=e.box[v][id]
        if not list then s.note="이 부모의 상자 정보가 없습니다. 왼쪽에서 패시브를 직접 선택하세요." return end
        local current=e.selected[v]
        choose(e,v,list[(current and current.index or 0)%#list+1])
    else
        local row=e.focus
        if a=="slot" then row=v[1] e.focus=row end
        local l=e.lists[row]
        if a=="reset" then e.lists[row]={}
        elseif a=="slot" then
            if not l[v[2]] then return end
            table.remove(l,v[2])
        elseif a=="skill" then
            local index
            for i,id in ipairs(l) do if id==v then index=i break end end
            if index then table.remove(l,index)
            elseif #l<4 then l[#l+1]=v
            else s.note="최대 4개입니다. 바꿀 패시브를 먼저 눌러 빼세요." return end
        else return end
        e.selected[row]=nil
    end
    cancel(e)
    compute(e)
end
return E
