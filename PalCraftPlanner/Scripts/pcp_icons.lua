local Live=require("pcp_live")
local Icons={}
local index
local aliases={MachineParts2="ElectronicCircuit"}

-- Read only names from the local install manifest. No packaged textures or downloads.
function Icons.index(lines,chunked)
    local paths,short={},{}
    local count=0
    for line in lines do
        count=count+1
        if chunked and count%2048==0 then coroutine.yield() end
        if line:find("InventoryItemIcon/Texture/",1,true) or line:find("Texture/BuildObject/",1,true) then
            local path,name=line:match("^Pal/Content/(.-/([%w_]+))%.uasset")
            if path then
                local item=name:lower():match("^t_itemicon_(.+)")
                local building=name:lower():match("^t_icon_buildobject_(.+)")
                if item or building then
                    local key=item or "build:"..building
                    paths[key]="/Game/"..path
                    local id=item and item:match("^[^_]+_(.+)")
                    if id then
                        if short[id]~=nil then short[id]=false else short[id]=paths[key] end
                    end
                end
            end
        end
    end
    for key,path in pairs(short) do
        if path and not paths[key] then paths[key]=path end
    end
    return paths
end

local function manifest(chunked)
    local file=io.open("../../../Manifest_UFSFiles_Win64.txt","rb")
    if not file and debug and debug.getinfo then
        local src=debug.getinfo(1,"S").source:gsub("\\","/")
        local root=src:match("^@(.+)/Mods/NativeMods/UE4SS/")
        if root then file=io.open(root.."/Manifest_UFSFiles_Win64.txt","rb") end
    end
    if not file then return {} end
    local handle <close> = file
    return Icons.index(handle:lines(),chunked)
end

-- Step through the manifest only when a native table lookup misses.
-- The coroutine never owns Unreal objects or calls engine methods.
local scan
function Icons.advance()
    if index then return true end
    if not scan then scan=coroutine.create(manifest) end
    local ok,paths=coroutine.resume(scan,true)
    if coroutine.status(scan)~="dead" then return false end
    index=ok and paths or {}
    scan=nil
    return true
end

local function findPath(paths,key,building)
    key=key:lower():gsub("^t_itemicon_",""):gsub("^t_icon_buildobject_","")
    if building then return paths["build:"..key] end
    return paths[key] or paths[(key:gsub("_%d+$",""))]
end

local function setTexture(image,path)
    local object=path.."."..path:match("[^/]+$")
    local texture=StaticFindObject(object)
    if not (texture and texture:IsValid()) and type(LoadAsset)=="function" then
        texture=LoadAsset(object)
        if not (texture and texture:IsValid()) then texture=StaticFindObject(object) end
    end
    if not (texture and texture:IsValid()) then return false end
    image:SetBrushFromTexture(texture,false)
    return true
end

-- Called on the game thread for changed visible slots only. Keep no UObject cache.
function Icons.bind(image,data,id,phase)
    local r=data.recipes[id]
    local building=(r and r.building) or id:sub(1,6)=="build:"
    local product=r and r.product or id:gsub("^build:","")
    local key=data.icons and not building and data.icons[product] or product
    if phase~="fallback" then
        local ok,loaded=pcall(Live.bindIcon,key,building,image)
        if ok and loaded then return true end
        if phase=="native" then return false end
    end
    if not index then
        local ok,paths=pcall(manifest)
        index=ok and paths or {}
    end
    local path=findPath(index,key,building)
    if path then
        local ok,loaded=pcall(setTexture,image,path)
        if ok and loaded then return true end
    end
    local fallback=findPath(index,aliases[product] or product,building) or (r and r.row and findPath(index,r.row,building))
    return fallback and fallback~=path and setTexture(image,fallback) or false
end
return Icons
