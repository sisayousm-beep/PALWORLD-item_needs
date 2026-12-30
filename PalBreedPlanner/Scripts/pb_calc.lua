local Data=require("pb_data")
local C={pals=Data.pals,ids={},male=1,female=2}
local width=#Data.pals
local function norm(t) return (t:lower():gsub("[%s_%-]","")) end
for i,p in ipairs(C.pals) do
    C.ids[p.key:lower()]=i
    p.search=norm(p.name.."|"..p.en.."|"..p.key)
end

-- The generator builds both indexes. Lua strings avoid expanding the
-- entire matrix into thousands of table slots on the game thread.
local byte=string.byte
local function unpackPair(list,i)
    local a,b,c=byte(list,i,i+2)
    local x=((a-35)*64+b-35)*64+c-35
    local pair=x>>1
    return pair//width+1,pair%width+1,x&1==1
end

-- Stream valid orientations. Search and ranking do not need display rows
-- or the ownership sort used by the parent browser.
function C.eachPair(target,visit)
    local list=Data.parents[target]
    for i=1,#list,3 do
        local m,f,fixed=unpackPair(list,i)
        if visit(m,f) then return true end
        if not fixed and m~=f and visit(f,m) then return true end
    end
end

function C.recipeInfo(target)
    local list=Data.parents[target]
    if #list==3 then
        local a,b=unpackPair(list,1)
        return 1,a==target and b==target
    end
    return #list//3,false
end

function C.child(m,f)
    local row=Data.children[m]
    if not row or not f or f<1 or f>width then return end
    local a,b=byte(row,2*f-1,2*f)
    local id=(a-65)*32+b-65
    if id>0 then return id end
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
    local list=Data.parents[target]
    for i=1,#list,3 do
        local a,b,fixed=unpackPair(list,i)
        local order=a*512+b
        local best=score(owned,a,b)
        if not fixed and best<2 and score(owned,b,a)>best then
            a,b=b,a
            best=score(owned,a,b)
        end
        if (not locked or locked==a or locked==b) and (not readyOnly or best==2) then
            local priority=(2-best)*1000000
            if a==target or b==target then priority=priority+500000 end
            out[#out+1]={m=a,f=b,c=target,fixed=fixed,score=best,order=priority+order}
        end
    end
    table.sort(out,function(a,b) return a.order<b.order end)
    return out
end

return C
