local T=require("pb_traits")
local C=require("pb_calc")
local Live={}
local function valid(obj) return obj and obj:IsValid() end

function Live.player()
    for _,p in ipairs(FindAllOf("BP_PalPlayerController_C") or {}) do
        if valid(p) and p:GetClass():GetFName():ToString()~="BP_PalPlayerController_Title_C"
            and p:IsLocalPlayerController() and valid(p:K2_GetPawn()) then return p end
    end
end

local function guid(g)
    if not g then return end
    local a,b,c,d=g.A,g.B,g.C,g.D
    if a and b and c and d and (a~=0 or b~=0 or c~=0 or d~=0) then
        return a.."/"..b.."/"..c.."/"..d
    end
end

local function optional(fn)
    local ok,value=pcall(fn)
    if ok then return value end
end

local function address(obj)
    if not obj then return end
    return optional(function() return obj:GetAddress() end) or obj
end

-- Query only on explicit refresh. Never request inventory replication or
-- import a copy from global storage. Shared containers require current ownership.
function Live.start(player,previous)
    local state=player:GetPalPlayerState()
    assert(valid(state))
    local scan={previous=previous,next=0,total=0,found={},profiles={},count=0,skipped=0,keys={},sources={},source=1,
        places={},seen={},owner=optional(function() return guid(player:GetPlayerUId()) end)}
    local containers={}
    local function add(obj,n,place,kind,shared)
        if type(n)~="number" or n<1 or n>20000 then return end
        local key=address(obj)
        if containers[key] then return end
        containers[key]=true
        scan.sources[#scan.sources+1]={obj=obj,offset=scan.total,size=n,place=place,kind=kind,shared=shared}
        scan.total=scan.total+n
    end
    local function container(obj,place,shared)
        if not valid(obj) or containers[address(obj)] then return end
        local slots=obj.SlotArray
        local n=type(slots)=="table" and not slots.GetArrayNum and #slots or slots:GetArrayNum()
        add(obj,n,place,"container",shared)
    end
    optional(function()
        local storage=state:GetPalStorage()
        if not valid(storage) then return end
        add(storage,storage.SlotNumInPage*storage:GetPageNum(),"상자","box")
        local primary=storage.TargetContainer
        if valid(primary) and scan.total>0 then containers[address(primary)]=true end
    end)
    local util=optional(function() return StaticFindObject("/Script/Pal.Default__PalUtility") end)
    optional(function()
        local data=state:GetPalPlayerOtomoData()
        local manager=util:GetCharacterContainerManager(player)
        container(manager:GetLocalContainer(data.OtomoCharacterContainerId),"파티")
    end)
    local last=scan.sources[#scan.sources]
    if not last or last.place~="파티" then
        optional(function()
            local holder=util:GetOtomoHolderComponent(player)
            if valid(holder) then add(holder,holder:GetMaxOtomoNum(),"파티","party") end
        end)
    end
    if scan.owner then
        for _,director in ipairs(optional(function() return FindAllOf("PalBaseCampWorkerDirector") end) or {}) do
            optional(function() container(director.CharacterContainer,"거점",true) end)
        end
        for _,obj in ipairs(optional(function() return FindAllOf("PalIndividualCharacterContainer") end) or {}) do
            optional(function() container(obj,"기타",true) end)
        end
    end
    assert(scan.total>0,"no synchronized containers")
    return scan
end

function Live.location(p)
    if not p.slot then return p.manual and "직접 등록" or "보유 표시" end
    return (p.place or "상자").." "..(p.position or p.slot).."번"
end

local function passives(param)
    local raw=optional(function() return param:GetPassiveSkillList() end)
    if not raw then raw=param.SaveParameter.PassiveSkillList end
    local ids,seen={},{}
    local function add(name)
        local key=type(name)=="string" and name or name:ToString()
        key=key:lower()
        if key=="none" then return end
        local id=assert(T.ids[key])
        if not seen[id] then
            ids[#ids+1]=id
            seen[id]=true
        end
    end
    if type(raw)=="table" and not raw.ForEach then
        for _,name in ipairs(raw) do add(name) end
    else
        raw:ForEach(function(_,v) add(v:get()) end)
    end
    if #ids<=4 then return ids end
end

local function slotValue(source,i,scan)
    local handle
    if source.kind=="party" then
        handle=source.obj:GetOtomoIndividualHandle(i)
    else
        local slot
        if source.kind=="box" then slot=source.obj:GetSlotBySlotIndex(i)
        else slot=source.obj:Get(i) end
        if not valid(slot) then return nil end
        handle=slot:GetHandle()
    end
    if not valid(handle) then return false end
    local param=handle:TryGetIndividualParameter()
    if not valid(param) then return nil end
    if source.shared then
        local owner=optional(function() return guid(param.SaveParameter.OwnerPlayerUId) end)
        if not owner then owner=guid(param:GetSaveParameter().OwnerPlayerUId) end
        if not owner or owner~=scan.owner then return false end
    end
    local uid=optional(function() return guid(param.IndividualId.InstanceId) end) or address(param)
    if scan.seen[uid] then return false end
    local keys=scan.keys
    local key=param:GetCharacterID():ToString()
    local id=keys[key]
    if not id then
        id=C.ids[key:lower():gsub("^boss_",""):gsub("^rare_","")]
        keys[key]=id
    end
    local sex=param:GetGenderType()
    if id and (sex==1 or sex==2) then
        scan.seen[uid]=true
        local ok,skills=pcall(passives,param)
        return id,sex,ok and skills or nil
    end
end

function Live.advance(player,scan)
    local source=scan.sources[scan.source]
    if not valid(source.obj) then
        local last=source.offset+source.size
        scan.skipped=scan.skipped+last-scan.next
        scan.next,scan.source=last,scan.source+1
        return last==scan.total
    end
    -- Empty slots use two cheap lookups. Limit full parameter reads and
    -- stop early when the game thread spends too long on native calls.
    local first,occupied=scan.next,0
    local stop=math.min(first+(scan.batch or 12),source.offset+source.size)
    local clock=os and os.clock
    local deadline=clock and clock()+.0015
    for i=first,stop-1 do
        local pos=i-source.offset
        local ok,id,sex,skills=pcall(slotValue,source,pos,scan)
        if id~=false or source.shared then occupied=occupied+1 end
        if not ok or id==nil then scan.skipped=scan.skipped+1
        elseif id then
            scan.found[id]=(scan.found[id] or 0)|sex
            scan.count=scan.count+1
            scan.places[source.place]=(scan.places[source.place] or 0)+1
            if skills then
                local index=#scan.profiles+1
                local old=scan.previous and scan.previous[index]
                if old and old.id==id and old.sex==sex and old.slot==i+1 and old.place==source.place
                    and old.position==pos+1 and #old.skills==#skills then
                    for k,v in ipairs(skills) do
                        if v~=old.skills[k] then old=nil break end
                    end
                else old=nil end
                if not old then scan.previous=nil end
                scan.profiles[index]=old or {id=id,sex=sex,slot=i+1,place=source.place,position=pos+1,skills=skills}
            end
        end
        scan.next=i+1
        if occupied>=8 or (deadline and (i-first)%4==3 and clock()>=deadline) then break end
    end
    if scan.next==source.offset+source.size then scan.source=scan.source+1 end
    scan.batch=occupied<3 and 36 or 12
    return scan.next==scan.total
end

local function texture(path)
    local tex=StaticFindObject(path)
    if valid(tex) then return tex end
    if type(LoadAsset)~="function" then return end
    for _,asset in ipairs({path:match("^[^.]+"),path}) do
        local ok,result=pcall(LoadAsset,asset)
        if ok and (type(result)=="userdata" or type(result)=="table") and valid(result) then return result end
        tex=StaticFindObject(path)
        if valid(tex) then return tex end
    end
end

function Live.picture(image,id,cache)
    local key=C.pals[id].key
    local name="T_"..key.."_icon_normal"
    local folder=key:match("^Yakushima") and "Yakushima/" or ""
    local path="/Game/Pal/Texture/PalIcon/Normal/"..folder..name.."."..name
    local tex=cache[id]
    if not valid(tex) then
        tex=texture(path)
        if not valid(tex) then return false end
        cache[id]=tex
    end
    image:SetBrushFromTexture(tex,false)
    return true
end
return Live
