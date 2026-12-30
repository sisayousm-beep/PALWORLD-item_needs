local Data=require("pb_data")
local C={pals=Data.pals,ids={},male=1,female=2}
local lookup={}
local function norm(t) return (t:lower():gsub("[%s_%-]","")) end
for i,p in ipairs(C.pals) do
    C.ids[p.key:lower()]=i
    p.search=norm(p.name.."|"..p.en.."|"..p.key)
    lookup[i]={}
end

local function unpackPair(code)
    local n=math.abs(code)
    return n//512,n%512
end
for child,list in ipairs(Data.parents) do
    for _,code in ipairs(list) do
        local a,b=unpackPair(code)
        lookup[a][b]=child
        if code>0 then lookup[b][a]=child end
    end
end

function C.child(m,f)
    return lookup[m] and lookup[m][f]
end

function C.find(query,owned,only)
    local out,q={},norm(query):gsub("^#","")
    local digits,variant=q:match("^(%d+)(b?)$")
    for i,p in ipairs(C.pals) do
        local matches=digits and tonumber(p.no:match("^%d+"))==tonumber(digits)
            and (variant=="" or p.no:sub(-1)=="B")
        if (not only or owned[i]) and (matches or (not digits and p.search:find(q,1,true))) then
            out[#out+1]=i
        end
    end
    return out
end

function C.has(owned,id,gender)
    return ((owned[id] or 0)&gender)~=0
end
local function score(o,m,f)
    return (C.has(o,m,1) and 1 or 0)+(C.has(o,f,2) and 1 or 0)
end

function C.parents(target,owned,readyOnly,locked)
    local out={}
    for _,code in ipairs(Data.parents[target]) do
        local a,b=unpackPair(code)
        local best=score(owned,a,b)
        if code>0 and best<2 and score(owned,b,a)>best then
            a,b=b,a
            best=score(owned,a,b)
        end
        if (not locked or locked==a or locked==b) and (not readyOnly or best==2) then
            local priority=(2-best)*1000000
            if a==target or b==target then priority=priority+500000 end
            out[#out+1]={m=a,f=b,c=target,fixed=code<0,score=best,order=priority+math.abs(code)}
        end
    end
    table.sort(out,function(a,b) return a.order<b.order end)
    return out
end

-- Each round only uses parents available at the start of that generation.
-- A newly bred species can supply either sex after enough hatches.
function C.route(owned,target,yieldWork)
    if C.pals[target].blocked then return {}, "이 팰은 일반 교배 대상에서 제외했습니다" end
    local males,females={},{}
    local known={}
    for id,p in ipairs(C.pals) do
        if not p.blocked then
            if C.has(owned,id,1) then males[#males+1]=id end
            if C.has(owned,id,2) then females[#females+1]=id end
        end
    end
    if #males==0 or #females==0 then return {},"시작할 수컷과 암컷을 왼쪽에서 각각 표시하세요" end
    local fromM,fromF,ops=1,1,0
    local function steps(last)
        local list,done={},{}
        local function visit(pair,want)
            local key=pair.c*4+want
            if done[key] then return end
            done[key]=true
            if not C.has(owned,pair.m,1) then visit(known[pair.m],1) end
            if not C.has(owned,pair.f,2) then visit(known[pair.f],2) end
            list[#list+1]={m=pair.m,f=pair.f,c=pair.c,sex=want,gen=pair.gen}
        end
        visit(last,0)
        return list
    end
    for gen=1,#C.pals do
        local fresh={}
        for i,m in ipairs(males) do
            for j=i<fromM and fromF or 1,#females do
                local f=females[j]
                local c=lookup[m][f]
                if c==target then return steps({m=m,f=f,c=c,gen=gen}) end
                if c and not known[c] and owned[c]~=3 then
                    known[c]={m=m,f=f,c=c,gen=gen}
                    fresh[#fresh+1]=c
                end
                ops=ops+1
                if yieldWork and ops%2500==0 then yieldWork() end
            end
        end
        if #fresh==0 then break end
        fromM,fromF=#males+1,#females+1
        for _,id in ipairs(fresh) do
            if not C.has(owned,id,1) then males[#males+1]=id end
            if not C.has(owned,id,2) then females[#females+1]=id end
        end
    end
    return {},"현재 보유 팰로는 경로가 없습니다. 시작 팰을 추가하세요"
end
return C
