local C,T,Files=require("pb_calc"),require("pb_traits"),require("pb_files")
local Store={}
local file="breeding.txt"

-- Catalog positions can change after updates. Store game keys instead.
local function pal(id) return id and C.pals[id].key or "-" end
local function skills(list)
    local keys={}
    for i,id in ipairs(list) do keys[i]=T.skills[id].key end
    return #keys>0 and table.concat(keys,",") or "-"
end
local function bit(value) return value and 1 or 0 end

local function encode(s)
    local e=s.editor
    local pair=e.pair or {}
    local row=s.tab==1 and s.rows[s.selected] or {}
    local lines={"PBP1"}
    local function add(...) lines[#lines+1]=table.concat({...},"\t") end
    add("target",pal(s.goal),s.routeSex,bit(s.special),bit(s.byEggs),skills(e.lists[3]))
    add("view",s.tab,s.side,pal(s.m),pal(s.f),pal(s.locked),pal(row.m),pal(row.f),
        bit(s.only),bit(s.ready),bit(s.fromTree))
    add("editor",pal(pair.m),pal(pair.f),pal(pair.c),skills(e.lists[1]),skills(e.lists[2]),
        e.focus,e.filter,bit(e.clean),bit(e.mutation))
    for id,mask in pairs(s.marks) do add("mark",pal(id),mask) end
    for _,p in ipairs(s.manual) do add("parent",pal(p.id),p.sex,skills(p.skills)) end
    for _,p in ipairs(s.checklists) do add("steps",p.key,p.done) end
    return table.concat(lines,"\n").."\nEND\n"
end

local function number(value,min,max)
    local n=tonumber(value)
    assert(n and n%1==0 and n>=min and n<=max)
    return n
end
local function flag(value) return number(value,0,1)==1 end
local function id(key)
    if key=="-" then return nil end
    return assert(C.ids[key:lower()])
end
local function list(value)
    local out,seen={},{}
    if value~="-" then
        for key in value:gmatch("[^,]+") do
            local i=assert(T.ids[key:lower()])
            assert(not seen[i] and #out<4)
            seen[i]=true
            out[#out+1]=i
        end
    end
    return out
end

local function decode(content)
    content=content:gsub("\r\n","\n")
    local body=assert(content:match("^PBP1\n(.*)\nEND\n$"))
    local r={manual={},marks={},checklists={}}
    for line in body:gmatch("[^\n]+") do
        local v={}
        for field in line:gmatch("[^\t]+") do v[#v+1]=field end
        if v[1]=="target" then
            r.goal,r.routeSex,r.special,r.byEggs=assert(id(v[2])),number(v[3],0,2),flag(v[4]),flag(v[5])
            r.target=list(v[6])
        elseif v[1]=="view" then
            r.tab,r.side=number(v[2],1,4),number(v[3],1,2)
            r.m,r.f,r.locked=assert(id(v[4])),assert(id(v[5])),id(v[6])
            r.rowM,r.rowF=id(v[7]),id(v[8])
            r.only,r.ready,r.fromTree=flag(v[9]),flag(v[10]),flag(v[11])
        elseif v[1]=="editor" then
            r.pair={m=id(v[2]),f=id(v[3]),c=id(v[4])}
            r.male,r.female=list(v[5]),list(v[6])
            r.focus,r.filter=number(v[7],1,3),number(v[8],0,4)
            r.clean,r.mutation=flag(v[9]),flag(v[10])
        elseif v[1]=="mark" then
            r.marks[assert(id(v[2]))]=number(v[3],1,3)
        elseif v[1]=="parent" then
            local p={id=assert(id(v[2])),sex=number(v[3],1,2),skills=list(v[4]),manual=true}
            table.sort(p.skills)
            p.key=p.id.."/"..p.sex.."/"..table.concat(p.skills,",")
            r.manual[#r.manual+1]=p
        elseif v[1]=="steps" then
            assert(#r.checklists<6 and v[3]:match("^[01]+$"))
            r.checklists[#r.checklists+1]={key=v[2],done=v[3]}
        else error("invalid record") end
    end
    assert(r.goal and r.tab and r.pair)
    return r
end

function Store.load(s)
    local r,backup=Files.read(file,decode)
    if r then
        for _,k in ipairs({"goal","routeSex","special","byEggs","tab","side","m","f","locked",
            "only","ready","fromTree","manual","marks","checklists"}) do s[k]=r[k] end
        for key,mask in pairs(s.marks) do s.owned[key]=mask end
        local e=s.editor
        e.pair,e.lists=r.pair,{r.male,r.female,r.target}
        e.focus,e.filter,e.clean,e.mutation=r.focus,r.filter,r.clean,r.mutation
        s.note=backup and "백업에서 교배 설정을 복원했습니다." or nil
        print("[PalBreedPlanner] Restored target "..pal(s.goal)..", "..#r.target.." traits\n")
    elseif backup then s.note="교배 설정 파일을 읽지 못했습니다." end
    return r
end

function Store.save(s)
    local content=encode(s)
    if content==s.lastSaved then return end
    if Files.write(file,content) then s.lastSaved=content
    else s.note="교배 설정 저장 실패 · 모드 폴더 쓰기 권한을 확인하세요." end
end

-- Step numbers alone are unsafe. Match the complete ordered route after
-- a fresh scan, including the parent slots, sexes and required passives.
local function signature(s)
    local plan=s.plan
    local parts={pal(s.goal),s.routeSex,bit(s.special),bit(s.byEggs),skills(plan.goal)}
    local function node(p)
        local source=p.source or {}
        return table.concat({pal(p.id),p.sex,skills(p.skills),p.n or 0,bit(p.manual),bit(p.clean),
            p.slot or 0,source.place or "-",source.position or 0},":")
    end
    for _,p in ipairs(plan.steps) do
        parts[#parts+1]=node(p).."="..node(p.a).."+"..node(p.b)
    end
    return table.concat(parts,"/")
end

function Store.record(s)
    if not s.plan then return end
    local key=signature(s)
    local recent=s.checklists
    for i,p in ipairs(recent) do
        if p.key==key then table.remove(recent,i) break end
    end
    if not next(s.plan.done) then return end
    local bits={}
    for i in ipairs(s.plan.steps) do bits[i]=bit(s.plan.done[i]) end
    table.insert(recent,1,{key=key,done=table.concat(bits)})
    recent[7]=nil
end

function Store.restoreSteps(s)
    if not s.checklists or #s.checklists==0 then return end
    local key=signature(s)
    for _,saved in ipairs(s.checklists) do
        if saved.key==key and #saved.done==#s.plan.steps then
            for i,p in ipairs(s.plan.steps) do
                if saved.done:sub(i,i)=="1" and (not p.a.n or s.plan.done[p.a.n])
                    and (not p.b.n or s.plan.done[p.b.n]) then s.plan.done[i]=true end
            end
            return
        end
    end
end
return Store
