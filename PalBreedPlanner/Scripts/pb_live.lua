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
    return {next=0,total=size*pages,found={},count=0,skipped=0}
end

local function slotValue(box,i)
    local slot=box:GetSlotBySlotIndex(i)
    if not valid(slot) then return nil end
    local handle=slot:GetHandle()
    if not valid(handle) then return false end
    local param=handle:TryGetIndividualParameter()
    if not valid(param) then return nil end
    local key=param:GetCharacterID():ToString():lower():gsub("^boss_",""):gsub("^rare_","")
    local id=C.ids[key]
    local sex=param:GetGenderType()
    if id and (sex==1 or sex==2) then return id,sex end
end

function Live.advance(player,scan)
    local box=player:GetPalPlayerState():GetPalStorage()
    assert(valid(box))
    local stop=math.min(scan.next+12,scan.total)
    for i=scan.next,stop-1 do
        local ok,id,sex=pcall(slotValue,box,i)
        if not ok or id==nil then scan.skipped=scan.skipped+1
        elseif id then
            scan.found[id]=(scan.found[id] or 0)|sex
            scan.count=scan.count+1
        end
    end
    scan.next=stop
    return stop==scan.total
end

function Live.picture(image,id)
    local key=C.pals[id].key
    local name="T_"..key.."_icon_normal"
    local folder=key:match("^Yakushima") and "Yakushima/" or ""
    local path="/Game/Pal/Texture/PalIcon/Normal/"..folder..name.."."..name
    local tex=StaticFindObject(path)
    if not valid(tex) and type(LoadAsset)=="function" then tex=LoadAsset(path) end
    if not valid(tex) then return false end
    image:SetBrushFromTexture(tex,false)
    return true
end
return Live
