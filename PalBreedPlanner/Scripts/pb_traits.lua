local T={skills=require("pb_skills"),ids={}}
local counts={0,0,0,0}
local function normalize(s) return (s:lower():gsub("[%s_%-]","")) end
for id,p in ipairs(T.skills) do
    p.search=normalize(p.name.."|"..p.en.."|"..p.key)
    T.ids[p.key:lower()]=id
    local g=p.group==0 and 4 or p.group
    counts[g]=counts[g]+1
end

function T.find(q)
    local out={}
    q=normalize(q)
    for id,p in ipairs(T.skills) do
        if p.search:find(q,1,true) then out[#out+1]=id end
    end
    return out
end

function T.union(a,b)
    local out,seen={},{}
    for _,list in ipairs({a,b}) do
        for _,id in ipairs(list) do
            if not seen[id] then seen[id]=true out[#out+1]=id end
        end
    end
    return out,seen
end

-- Inputs are unique per individual and capped at four; no hash tables
-- are needed when an estimate only needs the size of the union.
function T.poolSize(a,b)
    local n=#a+#b
    for i=1,#a do
        for j=1,#b do
            if a[i]==b[j] then n=n-1 break end
        end
    end
    return n
end

local roll={.4,.3,.2,.1}
local function choose(n,k)
    if k<0 or k>n then return 0 end
    local value=1
    for i=1,k do value=value*(n-i+1)/i end
    return value
end

-- Direct inheritance only. Subsets of a given size are equally likely.
local function direct(n,wanted,cake)
    if wanted>n then return 0 end
    local function chance(k)
        k=math.min(k,n)
        return choose(n-wanted,k-wanted)/choose(n,k)
    end
    if cake then return chance(4) end
    local p=0
    for i,w in ipairs(roll) do p=p+w*chance(i) end
    return p
end

-- At most eight distinct parental traits and four child slots. Build the
-- small probability table once instead of enumerating subsets per route.
local odds,exact={},{}
for n=0,8 do
    for k=0,4 do
        local index=n*5+k
        odds[index]=direct(n,k,false)
        odds[45+index]=direct(n,k,true)
        if k>n or (k==0 and n>0) then exact[index]=0
        elseif k==4 then exact[index]=odds[index]
        else
            local rate=k==n and odds[index] or roll[k]/choose(n,k)
            exact[index]=rate*roll[1]
        end
    end
end
function T.direct(n,k,cake) return odds[n*5+k+(cake and 45 or 0)] end
-- Ordinary cake only: inherit exactly the required traits, with no random additions.
function T.exact(n,k) return exact[n*5+k] end

-- Bins 1..4 represent ordinary, high-rank, mutation and inherited-only skills.
-- Bins 5..8 are the same pools restricted to requested skills. Grouping keeps
-- weighted draws small without simulating individual eggs or rolling an RNG.
local function prepare(a,b,goal)
    local pool,seen=T.union(a,b)
    local wanted,missing={},0
    local avail={counts[1],counts[2],counts[3],counts[4],0,0,0,0}
    local parent={0,0,0,0,0,0,0,0}
    for _,id in ipairs(goal) do
        local g=T.skills[id].group
        if g==0 then g=4 end
        avail[g],avail[g+4]=avail[g]-1,avail[g+4]+1
        wanted[id]=true
        if not seen[id] then missing=missing+1 end
    end
    for _,id in ipairs(pool) do
        local g=T.skills[id].group
        if g==0 then g=4 end
        g=g+(wanted[id] and 4 or 0)
        parent[g]=parent[g]+1
    end
    return parent,avail,#pool,missing
end

local function evaluate(parent,avail,n,k,cake,mutation)
    local any,clean=0,0
    local function finish(hits,size,prob)
        if hits~=k then return end
        any=any+prob
        if size==k then clean=clean+prob end
    end

    -- On a mutation with a Special Cake, two new traits precede the
    -- original four. Only the first two original draws survive.
    local function override(hits,prob)
        local h=avail[6]/(avail[2]+avail[6])
        local m=avail[7]/(avail[3]+avail[7])
        finish(hits,4,prob*(1-h)*(1-m))
        finish(hits+1,4,prob*(h*(1-m)+(1-h)*m))
        finish(hits+2,4,prob*h*m)
    end
    local function nextHit(i,size)
        if mutation and cake and size>=2 then return 0 end
        return i>4 and 1 or 0
    end
    local function fill(left,size,hits,prob)
        if left==0 or size==4 then
            if mutation and cake then override(hits,prob) else finish(hits,size,prob) end
            return
        end
        local sum=(avail[1]+avail[5])*100+(avail[2]+avail[6])*5
        for _,i in ipairs({1,2,5,6}) do
            local count=avail[i]
            if count>0 then
                avail[i]=count-1
                fill(left-1,size+1,hits+nextHit(i,size),prob*count*((i==1 or i==5) and 100 or 5)/sum)
                avail[i]=count
            end
        end
    end
    local function inherit(left,total,size,hits,prob)
        if left==0 or total==0 then
            if cake or mutation then fill(4-size,size,hits,prob)
            elseif size==4 then finish(hits,size,prob)
            else for i,w in ipairs(roll) do fill(i-1,size,hits,prob*w) end end
            return
        end
        for i,count in ipairs(parent) do
            if count>0 then
                parent[i],avail[i]=count-1,avail[i]-1
                inherit(left-1,total-1,size+1,hits+nextHit(i,size),prob*count/total)
                parent[i],avail[i]=count,avail[i]+1
            end
        end
    end
    -- A mutation without Special Cake draws one mutation skill and one
    -- high-rank skill first, excluding either one from the parental pool.
    local function bonus(g,total,hits,prob)
        if g==1 then inherit(2,total,2,hits,prob) return end
        local sum=avail[g]+avail[g+4]
        for i=g,g+4,4 do
            local count,overlap=avail[i],parent[i]
            if count>0 then
                avail[i]=count-1
                local hit=hits+(i>4 and 1 or 0)
                if count>overlap then bonus(g-1,total,hit,prob*(count-overlap)/sum) end
                if overlap>0 then
                    parent[i]=overlap-1
                    bonus(g-1,total-1,hit,prob*overlap/sum)
                    parent[i]=overlap
                end
                avail[i]=count
            end
        end
    end
    if mutation and not cake then bonus(3,n,0,1)
    elseif cake then inherit(4,n,0,0,1)
    else for i,w in ipairs(roll) do inherit(i,n,0,0,w) end end
    return {any=math.min(1,any),clean=math.min(1,clean)}
end

function T.calculate(a,b,goal,mutation)
    local parent,avail,n,missing=prepare(a,b,goal)
    local r={n=n,missing=missing}
    for i=1,2 do
        r[i]=evaluate(parent,avail,n,#goal,i==2,mutation)
        r[i].direct=not mutation and (missing==0 and T.direct(n,#goal,i==2) or 0) or nil
    end
    return r
end

function T.percent(p)
    if p>0 and p<.0001 then return "<0.01%" end
    if p<.999999999 and p>.9999 then return ">99.99%" end
    return (string.format("%.2f%%",p*100):gsub("%.00%%","%%"))
end
return T
