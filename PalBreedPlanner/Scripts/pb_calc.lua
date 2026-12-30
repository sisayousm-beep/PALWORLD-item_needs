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

-- Stream valid orientations. Search and ranking do not need display rows
-- or the ownership sort used by the parent browser.
function C.eachPair(target,visit)
    for _,code in ipairs(Data.parents[target]) do
        local m,f=unpackPair(code)
        if visit(m,f) then return true end
        if code>0 and m~=f and visit(f,m) then return true end
    end
end

function C.recipeInfo(target)
    local list=Data.parents[target]
    if #list==1 then
        local a,b=unpackPair(list[1])
        return 1,a==target and b==target
    end
    return #list,false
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

return C
