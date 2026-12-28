local base = require("pcp_catalog")
local Live = {}
local root = "/Game/Pal/DataTable/Item/"
local tables = { "DT_ItemRecipeDataTable", "DT_ItemRecipeDataTable_Common" }

local function number(n)
    return type(n) == "number" and n >= 1 and n <= 9999 and n % 1 == 0
end

-- Only replace a known recipe when its product and full ingredient set match.
-- This prevents an alternate recipe from silently changing the gathering route.
local function decode(row, id, original)
    if not row or row.Product_Id:ToString() ~= id or not number(row.Product_Count) then return end
    local amounts = {}
    for i = 1, 5 do
        local key = "Material" .. i
        local part = row[key .. "_Id"]:ToString()
        local n = row[key .. "_Count"]
        if part ~= "None" and part ~= "" then
            if not original.materials[part] or not number(n) or amounts[part] then return end
            amounts[part] = n
        end
    end
    for part in pairs(original.materials) do
        if not amounts[part] then return end
    end
    return { output = row.Product_Count, materials = amounts }
end

function Live.read()
    local recipes, loaded = {}, {}
    for id, recipe in pairs(base.recipes) do recipes[id] = recipe end
    for _, name in ipairs(tables) do
        local ok, message = pcall(function()
            local data = StaticFindObject(root .. name .. "." .. name)
            if not data or not data:IsValid() or type(data.FindRow) ~= "function" then return end
            for id, original in pairs(base.recipes) do
                if not loaded[id] then
                    local valid, parsed = pcall(function() return decode(data:FindRow(id), id, original) end)
                    if valid and parsed then
                        recipes[id], loaded[id] = parsed, true
                    end
                end
            end
        end)
        if not ok then print("[PalCraftPlanner] " .. tostring(message) .. "\n") end
    end
    return { recipes = recipes, names = base.names, groups = base.groups, loaded = loaded }
end

return Live
