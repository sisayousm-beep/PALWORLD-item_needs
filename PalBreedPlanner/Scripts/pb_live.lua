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

-- Read the slots synchronized to the local client. Never request server changes.
function Live.start(player)
    local state=player:GetPalPlayerState()
    assert(valid(state))
    local box=state:GetPalStorage()
    assert(valid(box))
    local size=box.SlotNumInPage
    local pages=box:GetPageNum()
    assert(type(size)=="number" and size>0 and pages>0 and size*pages<=20000)
    return {next=0,total=size*pages,found={},profiles={},keys={},count=0,skipped=0}
end

local function passives(param)
    local raw=param:GetPassiveSkillList()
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

local function slotValue(box,i,keys)
    local slot=box:GetSlotBySlotIndex(i)
    if not valid(slot) then return nil end
    local handle=slot:GetHandle()
    if not valid(handle) then return false end
    local param=handle:TryGetIndividualParameter()
    if not valid(param) then return nil end
    local key=param:GetCharacterID():ToString()
    local id=keys[key]
    if not id then
        id=C.ids[key:lower():gsub("^boss_",""):gsub("^rare_","")]
        keys[key]=id
    end
    local sex=param:GetGenderType()
    if id and (sex==1 or sex==2) then
        local ok,skills=pcall(passives,param)
        return id,sex,ok and skills or nil
    end
end

function Live.advance(player,scan)
    local box=player:GetPalPlayerState():GetPalStorage()
    assert(valid(box))
    -- Empty slots use two cheap lookups. Limit full parameter reads and
    -- stop early when the game thread spends too long on native calls.
    local first,occupied=scan.next,0
    local stop=math.min(first+(scan.batch or 12),scan.total)
    local clock=os and os.clock
    local deadline=clock and clock()+.0015
    for i=first,stop-1 do
        local ok,id,sex,skills=pcall(slotValue,box,i,scan.keys)
        if id~=false then occupied=occupied+1 end
        if not ok or id==nil then scan.skipped=scan.skipped+1
        elseif id then
            scan.found[id]=(scan.found[id] or 0)|sex
            scan.count=scan.count+1
            if skills then
                scan.profiles[#scan.profiles+1]={id=id,sex=sex,slot=i+1,skills=skills}
            end
        end
        scan.next=i+1
        if occupied>=8 or (deadline and (i-first)%4==3 and clock()>=deadline) then break end
    end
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
