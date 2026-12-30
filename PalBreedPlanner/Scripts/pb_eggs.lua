local C,T,R=require("pb_calc"),require("pb_traits"),require("pb_route")
local Eggs={}

-- Charge each distinct step once. For unobserved intermediate parents,
-- budget for every free slot being filled by a different unwanted trait.
local function tally(plan,cake)
    local sum=0
    for _,p in ipairs(plan.steps) do
        local n=p.pool+p.a.free+p.b.free
        local k=#p.skills
        p.free=p.clean and 0 or 4-k
        p.pass=p.clean and T.exact(n,k) or T.direct(n,k,cake)
        p.chance=p.rate*p.pass
        p.eggs=1/p.chance
        sum=sum+p.eggs
    end
    return sum
end

function Eggs.score(plan,cake)
    for _,p in ipairs(plan.steps) do
        p.clean=false
        p.a.free,p.b.free=0,0
    end
    local best=tally(plan,cake)
    -- On ordinary cake it can pay to reject extras before the final cross.
    -- Reprice every dependent step, including branches that reuse the parent.
    if not cake then
        for i=#plan.steps-1,1,-1 do
            local p=plan.steps[i]
            if #p.skills<4 and (#p.skills>0 or p.pool==0) then
                p.clean=true
                local cost=tally(plan,false)
                if cost<best then best=cost else p.clean=false end
            end
        end
    end
    plan.eggs=tally(plan,cake)
    plan.cake=cake
    return plan
end

local function child(id,a,b)
    return {id=id,mask=a.mask|b.mask,gen=1+math.max(a.gen,b.gen),a=a,b=b}
end

-- Rebuild only ancestors of the changed cross. Preserve shared parents.
local function replace(root,old,sub)
    if root==old then return sub end
    local cache={[old]=sub}
    local function visit(p)
        if cache[p] then return cache[p] end
        if not p.n or p.n<old.n then return p end
        local a,b=visit(p.a),visit(p.b)
        cache[p]=a==p.a and b==p.b and p or child(p.id,a,b)
        return cache[p]
    end
    return visit(root)
end


local function better(p,b)
    if p.eggs<b.eggs-1e-8 then return true end
    if math.abs(p.eggs-b.eggs)>1e-8 then return false end
    if p.root.gen~=b.root.gen then return p.root.gen<b.root.gen end
    return #p.steps<#b.steps
end

-- Bounded local search. Always retain the shortest-generation baseline.
-- Compare actual individuals, gender reversals, earlier reusable steps,
-- and one extra generation of intermediates made from owned parents.
function Eggs.improve(base,box,goal,sex,cake,pause)
    if #base.steps==0 then return base end
    local best=base
    local target,full=base.root.id,(1<<#goal)-1
    local floor=1/(base.root.rate*T.direct(#goal,#goal,cake))
    if best.eggs<=floor+1e-8 then return best end
    local left,slice=18000,0
    local function spend(n)
        left,slice=left-n,slice+n
        if pause and slice>=900 then slice=0 pause(-1) end
        return left<=0
    end
    local bits,groups,all={},{{},{}},{{},{}}
    for i,id in ipairs(goal) do bits[id]=1<<(i-1) end
    local function add(sex,p)
        local list=groups[sex][p.id]
        if not list then list={} groups[sex][p.id]=list end
        list[#list+1]=p
        if p.source then list.owned=#list end
    end
    for i,p in ipairs(box) do
        if not C.pals[p.id].blocked then
            local mask=0
            for _,id in ipairs(p.skills) do mask=mask|(bits[id] or 0) end
            local q={id=p.id,mask=mask,gen=0,source=p,skills=p.skills}
            add(p.sex,q)
            local list=all[p.sex]
            list[#list+1]=q
        end
        if pause and i%400==0 then pause(-1) end
    end

    local function try(plan,node,a,b)
        if left<=0 or (a.mask|b.mask)&node.need~=node.need then return end
        local root=replace(plan.root,node,child(node.id,a,b))
        if root.mask~=full then return end
        local p=Eggs.score(R.finish(root,goal,sex),cake)
        if better(p,best) then best=p end
        spend(60+#p.steps*8)
    end

    -- For a direct final cross only the distinct pool size matters. Never
    -- allocate a tree per slot pair; evaluate the best observed pair once.
    local male,female,size=nil,nil,9
    if base.root.gen==1 then C.eachPair(target,function(m,f)
        local ms,fs=groups[1][m],groups[2][f]
        if not ms or not fs then return end
        for _,a in ipairs(ms) do
            for _,b in ipairs(fs) do
                if a.mask|b.mask==full then
                    local n=T.poolSize(a.skills,b.skills)
                    if n<size then
                        male,female,size=a,b,n
                        if n==#goal then return true end
                    end
                end
                if spend(1) then return true end
            end
        end
    end) end
    if male then
        local p=Eggs.score(R.finish(child(target,male,female),goal,sex),cake)
        if better(p,best) then best=p end
    end
    if best.eggs<=floor+1e-8 or left<=0 then return best end

    local function refine(plan)
        for i=#plan.steps,1,-1 do
            local p=plan.steps[i]
            if left<=0 then return end
            -- A newly hatched parent can be selected for either sex, but
            -- an individual already in the box can never change sex.
            if p.a.n and p.b.n and C.child(p.b.id,p.a.id)==p.id then
                try(plan,p,p.b,p.a)
            end
            if p.a.source and p.b.source and p.pool==#p.skills then goto continue end
            local added={}
            for j=1,i-1 do
                local q=plan.steps[j]
                for side=1,2 do
                    add(side,q)
                    added[#added+1]=groups[side][q.id]
                end
            end
            C.eachPair(p.id,function(m,f)
                local ms,fs=groups[1][m],groups[2][f]
                if not ms or not fs then return end
                local final=p==plan.root
                if final and ms.owned==#ms and fs.owned==#fs then return end
                for _,a in ipairs(ms) do
                    local first=final and a.source and (fs.owned or 0)+1 or 1
                    for j=first,#fs do
                        local b=fs[j]
                        if spend(1) then return true end
                        local same=(a.source or a)==(p.a.source or p.a) and (b.source or b)==(p.b.source or p.b)
                        if not same then try(plan,p,a,b) end
                    end
                end
            end)
            for _,list in ipairs(added) do list[#list]=nil end
            ::continue::
        end
    end
    refine(best)
    -- Limit temporary states per species/mask, not per possible pairing.
    local made={}
    local function bridge(a,b)
        local id=C.child(a.id,b.id)
        local key=id*16+(a.mask|b.mask)
        local old=made[key]
        local n=T.poolSize(a.skills,b.skills)
        if not old or n<old.width then
            local q=child(id,a,b)
            q.width=n
            made[key]=q
        end
    end
    if left>0 then
        if #all[1]*#all[2]<=2400 then
            for _,a in ipairs(all[1]) do
                for _,b in ipairs(all[2]) do
                    if spend(2) then return best end
                    bridge(a,b)
                end
            end
        else
            -- For a large box, work backwards from species on the baseline.
            local seen={}
            local function expand(id)
                if seen[id] then return end
                seen[id]=true
                local limit=96
                C.eachPair(id,function(m,f)
                    local ms,fs=groups[1][m],groups[2][f]
                    if spend(1) then return true end
                    if not ms or not fs then return end
                    for _,a in ipairs(ms) do
                        for _,b in ipairs(fs) do
                            bridge(a,b)
                            limit=limit-1
                            if spend(2) or limit==0 then return true end
                        end
                    end
                end)
            end
            for i=#best.steps,1,-1 do
                expand(best.steps[i].a.id)
                expand(best.steps[i].b.id)
                if left<=0 then return best end
            end
        end
        for _,q in pairs(made) do add(1,q) add(2,q) end
        refine(best)
    end
    return best
end
return Eggs
