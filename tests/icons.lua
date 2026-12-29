package.path="PalCraftPlanner/Scripts/?.lua;"..package.path
local Icons=require("pcp_icons")
local function valid() return true end
local function ref(name)
    return {GetObjectID=function() return {GetAssetPathName=function()
        return {ToString=function() return name end}
    end} end}
end
local refs={Armor_Jacket={Icon=ref("Jacket")},House={SoftIcon=ref("House")}}
local data={recipes={["alt:rare"]={product="Rare"},["build:House"]={product="House",building=true}},
    icons={Rare="Armor_Jacket"}}
local item="/Game/Others/InventoryItemIcon/Texture/T_itemicon_Material_Wood"
function StaticFindObject(path)
    if path:match("IconDataTable_Common$") then
        return {IsValid=valid,FindRow=function(_,key) return refs[key] end}
    end
end
function LoadAsset(path)
    if path==item..".T_itemicon_Material_Wood" then return {IsValid=valid,asset=path} end
end
local image={
    SetBrushFromSoftTexture=function(self,icon,resize) assert(not resize) self.icon=icon end,
    SetBrushFromTexture=function(self,t,resize) assert(not resize) self.texture=t.asset end
}
assert(Icons.bind(image,data,"alt:rare") and image.icon==refs.Armor_Jacket.Icon)
assert(Icons.bind(image,data,"build:House") and image.icon==refs.House.SoftIcon)
local old=io.open
io.open=function()
    return setmetatable({lines=function()
        return ("Pal/Content/Others/InventoryItemIcon/Texture/T_itemicon_Material_Wood.uasset\tdate\nPal/Content/NotIcons/Weapon.uasset\n"):gmatch("[^\n]+")
    end},{__close=function() end})
end
assert(Icons.bind(image,data,"Wood") and image.texture==item..".T_itemicon_Material_Wood")
io.open=old
assert(not Icons.bind(image,data,"missing"))
print("PASS: live icon rows, variants, buildings, local inventory textures and missing icons")
