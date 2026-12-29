local T = require("pcp_language")
local base = require("pcp_catalog")
local Plan = require("pcp_plan")
local Live = {}

local function stringOf(v)
    return type(v) == "string" and v or v:ToString()
end

local function copy(t)
    local result = {}
    for k,v in pairs(t) do result[k] = v end
    return result
end

local function tableAt(path,load)
    local name = path:match("[^/]+$")
    local asset="/Game/Pal/DataTable/"..path.."."..name
    local object=StaticFindObject(asset)
    if load and not (object and object:IsValid()) and type(LoadAsset)=="function" then
        object=LoadAsset(asset)
    end
    if object and object:IsValid() and type(object.FindRow) == "function" then return object end
end

local function readFamily(path, fallback, apply)
    local seen = {}
    for _, suffix in ipairs({ "", "_Common" }) do
        local ok, err = pcall(function()
            local dt = tableAt(path .. suffix)
            if not dt then return end
            local ids = type(dt.GetRowNames) == "function" and dt:GetRowNames() or fallback
            if not ids or #ids == 0 then ids = fallback end
            for _, name in ipairs(ids) do
                local key = stringOf(name)
                if not seen[key] then
                    local parsed, accepted = pcall(function()
                        local row = dt:FindRow(key)
                        if row then return apply(key, row) end
                    end)
                    if parsed and accepted then seen[key] = true end
                end
            end
        end)
        if not ok then print("[PalCraftPlanner] " .. path .. ": " .. tostring(err) .. "\n") end
    end
end

local function positive(n)
    return type(n) == "number" and n >= 1 and n <= 999999 and n % 1 == 0
end

local function decode(row, building)
    local product = stringOf(building and row.MapObjectId or row.Product_Id)
    local output = building and 1 or row.Product_Count
    if product == "" or product == "None" or not positive(output) then return end
    local materials = {}
    for i = 1, building and 4 or 5 do
        local key = "Material" .. i
        local id = stringOf(row[key .. "_Id"])
        local n = row[key .. "_Count"]
        if id ~= "None" and id ~= "" then
            if not positive(n) or materials[id] then return end
            materials[id] = n
        elseif n and n > 0 then return end
    end
    if not next(materials) or (not building and materials[product]) then return end
    return { output=output, materials=materials, building=building, product=product }
end

local function localized(path, prefix)
    local names = {}
    readFamily("Text/" .. path, {}, function(key, row)
        local value = stringOf(row.TextData)
        if value == "" or value == "None" then return end
        key = key:lower()
        names[key] = value:gsub("[\r\n]+", " ")
        names[key:gsub("^"..prefix.."_?", "")] = names[key]
        return true
    end)
    return names
end

local function newData()
    local data = {names=copy(base.names), recipes=copy(base.recipes), groups={}, loaded={}, rows={}, icons={},
        source=base.source, station=copy(base.station), gather=copy(base.gather), alternatives={}, all={} }
    for i,g in ipairs(base.groups) do data.groups[i] = {label=g.label,ids=copy(g.ids)} end
    return data
end

-- Copy values immediately. UE4SS row objects cannot outlive their world.
function Live.read()
    local data, items, buildings = newData(), {}, {}
    local labels = localized("DT_ItemNameText", "item_?name")
    local structures = localized("DT_MapObjectNameText", "map_?object_?name")
    local ids, buildIds = {}, {}
    for id, recipe in pairs(base.recipes) do
        if recipe.building then buildIds[#buildIds+1]=id:sub(7) else ids[#ids+1]=id end
    end
    local function collect(list, building)
        return function(key, row)
            local recipe = decode(row, building)
            if not recipe then return end
            local product = recipe.product
            if base.recipes[key] and product == key then
                -- An incomplete read must not silently discard a known ingredient.
                for part in pairs(base.recipes[key].materials) do
                    if not recipe.materials[part] then return end
                end
            end
            recipe.row = key
            list[#list+1] = recipe
            return true
        end
    end
    readFamily("Item/DT_ItemRecipeDataTable", ids, collect(items,false))
    readFamily("MapObject/Building/DT_BuildObjectDataTable", buildIds, collect(buildings,true))

    local extra, variants = {label=T("기타", "Other"),ids={}}, {label=T("대체", "Variants"),ids={}}
    local armor, food, gear = {label=T("방어구", "Armor"),ids={}}, {label=T("음식", "Food"),ids={}}, {label=T("장신구", "Gear"),ids={}}
    local groups = {data.groups[1], data.groups[1], armor, gear, data.groups[4], extra,
        data.groups[2], food, extra, armor, gear}
    local category, rarity = {}, {}
    readFamily("Item/DT_ItemDataTable",{},function(key,row)
        category[key] = (row.TypeB==16 or key:match("^PalSphere")) and data.groups[3] or groups[row.TypeA]
        if row.TypeA==5 and (row.TypeB==23 or row.TypeB==26 or row.TypeB==27 or row.TypeB==29) then
            data.gather[key]=true
        end
        if row.TypeA==1 or row.TypeA==3 or row.TypeA==4 then
            rarity[key]=({ T("비범", "Uncommon"),T("희귀", "Rare"),T("영웅", "Epic"),T("전설", "Legendary") })[row.Rarity]
        end
        if row.OverrideName then
            local override=stringOf(row.OverrideName):lower()
            if override~="none" and labels[override] then labels[key:lower()]=labels[override] end
        end
        if row.IconName then
            local icon=stringOf(row.IconName)
            if icon~="" and icon~="None" then data.icons[key]=icon end
        end
        return true
    end)
    local function add(recipe, id, group, label)
        if not data.recipes[id] then group.ids[#group.ids+1] = id end
        data.recipes[id], data.loaded[id], data.names[id] = recipe, true, label
        for part in pairs(recipe.materials) do
            data.names[part] = data.names[part] or labels[part:lower()] or part
        end
    end
    table.sort(items,function(a,b)
        local da,db = a.product == a.row,b.product == b.row
        if da ~= db then return da end
        return a.row < b.row
    end)
    for _,r in ipairs(items) do
        local id = r.product
        local label = base.names[id] or labels[id:lower()] or id
        if rarity[id] and not label:find(rarity[id],1,true) then label=label.." · "..rarity[id] end
        local variant = data.loaded[id] or (base.recipes[id] and id ~= r.row)
        if variant then
            local alt = "alt:" .. r.row
            local list = data.alternatives[id] or {}
            list[#list+1], data.alternatives[id] = alt, list
            add(r, alt, variants, label .. " · " .. #list)
            data.rows[r.row] = alt
        else
            add(r,id,category[id] or extra,label)
            data.rows[r.row] = id
        end
    end
    for _,r in ipairs(buildings) do
        local id = "build:" .. r.product
        if not data.loaded[id] then
            add(r,id,data.groups[5],base.names[id] or structures[r.product:lower()] or structures[r.row:lower()] or r.product)
        end
    end
    for _,group in ipairs({armor,gear,food,extra,variants}) do
        if #group.ids > 0 then data.groups[#data.groups+1]=group end
    end
    for _,group in ipairs(data.groups) do
        for _, id in ipairs(group.ids) do data.all[#data.all+1] = id end
    end
    print(string.format("[PalCraftPlanner] %d item rows, %d buildings, %d targets\n",#items,#buildings,#data.all))
    return data
end

-- Pass the soft reference directly to UMG while the table row is valid.
function Live.bindIcon(key,building,image)
    local path=building and "MapObject/Building/DT_BuildObjectIconDataTable" or "Item/DT_ItemIconDataTable"
    for _,suffix in ipairs({"","_Common"}) do
        local dt=tableAt(path..suffix,true)
        if dt then
            local row=dt:FindRow(key)
            local ref=row and row[building and "SoftIcon" or "Icon"]
            if ref then
                local name=ref:GetObjectID():GetAssetPathName():ToString()
                if not name or name=="" or name=="None" then return false end
                image:SetBrushFromSoftTexture(ref,false)
                return true
            end
        end
    end
end

function Live.selected(data)
    local model = FindFirstOf("PalUIProductSettingModel")
    if not model or not model:IsValid() then return end
    local key = stringOf(model:GetRecipeId())
    local id = data.rows[key] or key
    local r = data.recipes[id]
    if not r then return end
    local n = model:GetProductNum()
    pcall(function()
        local name=stringOf(model.TargetMapObjectName)
        if name~="" and name~="None" then data.station[r.product or id]=name end
    end)
    return id, math.min(Plan.limit,(positive(n) and n or 1)*r.output)
end

-- The combined counter already includes the bag. Never add the two counters.
function Live.counts(player, data, relevant, mode)
    if mode == 3 then return {}, T("총 필요량", "Totals"), false end
    local lib = StaticFindObject("/Script/Pal.Default__PalItemUtility")
    if not lib or not lib:IsValid() then return {}, T("재고 미연결", "No inventory"), false end
    local function query(combined)
        local stock = {}
        local uid = combined and player:GetPlayerUId()
        for id in pairs(relevant) do
            local recipe = data.recipes[id]
            local key = recipe and recipe.product or id
            if not (recipe and recipe.building) and stock[key] == nil then
                local n
                if combined then
                    n = lib:CountLocalPlayerAndInsideBaseCampItemNum64(player,uid,FName(key))
                else
                    n = lib:CountLocalPlayerInventoryItemNum64(player,FName(key))
                end
                assert(type(n)=="number" and n >= 0 and n%1 == 0,"invalid count")
                stock[key] = n
            end
        end
        return stock
    end
    if mode == 1 then
        local ok, stock = pcall(query,true)
        if ok then return stock,T("가방 + 현재 거점", "Bag + nearby base"),true end
    end
    local ok, stock = pcall(query,false)
    if ok then return stock,mode==1 and T("가방만 · 거점 미연결", "Bag only · base offline") or T("가방만", "Bag only"),true end
    return {}, T("재고 미연결 · 총량 표시", "No inventory · totals"), false
end
return Live
