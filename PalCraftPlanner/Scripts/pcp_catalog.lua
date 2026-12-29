local T = require("pcp_language")
-- Directly gathered materials stop the expansion, even if a crusher recipe exists.
local names = {
    Wood = T("목재", "Wood"), Stone = T("돌", "Stone"), CopperOre = T("금속 광석", "Ore"), Coal = T("석탄", "Coal"),
    Pal_crystal_S = T("팰지움 파편", "Paldium Fragment"), PalOil = T("고급 팰 기름", "High Quality Pal Oil"), Sulfur = T("유황", "Sulfur"),
    Quartz = T("순수한 석영", "Pure Quartz"), FireOrgan = T("발화 기관", "Flame Organ"), Wood_Fine = T("단단한 목재", "Hardwood"),
    Fiber = T("섬유", "Fiber"), Bone = T("뼈", "Bone"), PalFluid = T("수생 팰의 점액", "Aquatic Pal Fluids"),
}
local recipes, groups = {}, {}

local function group(label)
    groups[#groups + 1] = { label = label, ids = {} }
end

local function add(id, label, output, materials)
    local ids = groups[#groups].ids
    ids[#ids + 1] = id
    names[id] = label
    recipes[id] = { output = output, materials = materials }
end

group(T("무기", "Weapons"))
add("BowGun", T("쇠뇌", "Crossbow"), 1, { CopperIngot = 10, Stone = 40, Wood = 50, MachineParts = 2 })
add("Musket", T("머스킷", "Musket"), 1, { CopperIngot = 25, PalOil = 5, Processed_Wood = 3 })
add("HandGun_Default", T("핸드건", "Handgun"), 1, { CopperIngot = 50, PalOil = 15 })
add("AssaultRifle_Default1", T("돌격 소총", "Assault Rifle"), 1, { IronIngot = 40, Polymer = 10, CarbonFiber = 10 })

group(T("탄약", "Ammo"))
add("RoughBullet", T("조악한 탄약", "Coarse Ammo"), 20, { CopperIngot = 1, Gunpowder2 = 1 })
add("HandgunBullet", T("핸드건 탄약", "Handgun Ammo"), 20, { CopperIngot = 1, Gunpowder2 = 1 })
add("AssaultRifleBullet", T("돌격 소총 탄약", "Assault Rifle Ammo"), 20, { IronIngot = 1, Gunpowder2 = 2 })

group(T("스피어", "Spheres"))
add("PalSphere", T("팰 스피어", "Pal Sphere"), 1, { Pal_crystal_S = 1 })
add("PalSphere_Mega", T("메가 스피어", "Mega Sphere"), 1, { Pal_crystal_S = 1, CopperIngot = 1, Wood = 3, Stone = 3 })
add("PalSphere_Giga", T("기가 스피어", "Giga Sphere"), 1, { Pal_crystal_S = 2, CopperIngot = 2, Wood = 5, Stone = 5 })
add("PalSphere_Tera", T("테라 스피어", "Hyper Sphere"), 1, { Pal_crystal_S = 3, CopperIngot = 3, Wood = 8, Stone = 8 })
add("PalSphere_Master", T("울트라 스피어", "Ultra Sphere"), 1, { Pal_crystal_S = 5, IronIngot = 3, Wood = 10, Stone = 10 })
add("PalSphere_Legend", T("전설 스피어", "Legendary Sphere"), 1, { Pal_crystal_S = 5, StealIngot = 3, Wood_Fine = 3, Stone = 20 })

group(T("소재", "Materials"))
add("CopperIngot", T("금속 주괴", "Ingot"), 1, { CopperOre = 2 })
add("IronIngot", T("제련 주괴", "Refined Ingot"), 1, { CopperOre = 2, Coal = 2 })
add("StealIngot", T("팰 금속 주괴", "Pal Metal Ingot"), 1, { CopperOre = 4, Quartz = 1, Pal_crystal_S = 2 })
add("MachineParts", T("못", "Nail"), 5, { CopperIngot = 1 })
add("Processed_Wood", T("나무 판자", "Wooden Board"), 1, { Wood = 10, Fiber = 5, MachineParts = 1 })
add("Charcoal", T("숯", "Charcoal"), 1, { Wood = 2 })
add("Gunpowder2", T("화약", "Gunpowder"), 1, { Charcoal = 2, Sulfur = 1 })
add("Cement", T("시멘트", "Cement"), 10, { Stone = 20, Bone = 1, PalFluid = 1 })
add("Polymer", T("폴리머", "Polymer"), 1, { PalOil = 2, Sulfur = 1 })
add("CarbonFiber", T("카본 섬유", "Carbon Fiber"), 1, { Coal = 2, FireOrgan = 1 })
add("MachineParts2", T("전자기판", "Circuit Board"), 1, { Quartz = 2, Polymer = 1 })

group(T("건축", "Building"))
local function build(id, label, materials)
    add("build:" .. id, label, 1, materials)
    recipes["build:" .. id].building = true
end
build("WorkBench", T("원시적인 작업대", "Primitive Workbench"), { Wood=2 })
build("PalBoxV2", T("팰 상자", "Palbox"), { Pal_crystal_S=1, Wood=8, Stone=3 })
build("ItemChest", T("나무 상자", "Wooden Chest"), { Wood=15, Stone=5 })
build("BlastFurnace", T("원시적인 화로", "Primitive Furnace"), { Wood=20, Stone=40, FireOrgan=3 })
build("Factory_Hard_01", T("상급 작업대", "High Quality Workbench"), { CopperIngot=8, Wood=20, MachineParts=10 })
build("WeaponFactory_Dirty_01", T("무기 제작대", "Weapon Workbench"), { CopperIngot=15, Processed_Wood=10, MachineParts=10 })
build("SphereFactory_Black_01", T("스피어 제작대", "Sphere Workbench"), { Pal_crystal_S=10, Wood=30, MachineParts=10, CopperIngot=20 })

group(T("가공", "Processing"))
add("Fiber", T("섬유", "Fiber"), 2, { Wood=1 })
add("Pal_crystal_S", T("팰지움 파편", "Paldium Fragment"), 1, { Stone=5 })
local gather = { Fiber=true, Pal_crystal_S=true, Wood=true, Stone=true, Coal=true, CopperOre=true,
    Quartz=true, Sulfur=true, PalOil=true, FireOrgan=true, Bone=true, PalFluid=true, Wood_Fine=true }
local station = {
    CopperIngot=T("화로", "Furnace"), IronIngot=T("개선된 화로", "Improved Furnace"), StealIngot=T("전기 화로", "Electric Furnace"), Charcoal=T("화로", "Furnace"),
    MachineParts=T("원시적인 작업대", "Primitive Workbench"), Processed_Wood=T("원시적인 작업대", "Primitive Workbench"), BowGun=T("상급 작업대", "High Quality Workbench"),
    PalSphere=T("원시적인 작업대", "Primitive Workbench"), PalSphere_Mega=T("스피어 제작대", "Sphere Workbench"), PalSphere_Giga=T("스피어 제작대", "Sphere Workbench"),
    PalSphere_Tera=T("스피어 라인 공장", "Sphere Line"), PalSphere_Master=T("스피어 라인 공장 II", "Sphere Line II"),
    PalSphere_Legend=T("스피어 라인 공장 II", "Sphere Line II"), Cement=T("상급 작업대", "High Quality Workbench"), Gunpowder2=T("상급 작업대", "High Quality Workbench"),
    Polymer=T("작업라인 공장", "Assembly Line"), MachineParts2=T("작업라인 공장", "Assembly Line"), CarbonFiber=T("작업라인 공장", "Assembly Line"),
    Fiber=T("파쇄기", "Crusher"), Pal_crystal_S=T("파쇄기", "Crusher"), Musket=T("무기 제작대", "Weapon Workbench"), HandGun_Default=T("무기 제작대", "Weapon Workbench"),
    HandgunBullet=T("무기 제작대", "Weapon Workbench"), RoughBullet=T("무기 제작대", "Weapon Workbench"), AssaultRifleBullet=T("무기라인 공장 II", "Weapon Line II"),
    AssaultRifle_Default1=T("무기라인 공장 II", "Weapon Line II"),
}
local source = {
    Wood=T("벌목", "Logging"), Stone=T("암석 채굴", "Rock"), CopperOre=T("금속 광맥", "Ore deposit"), Coal=T("석탄 광맥", "Coal deposit"),
    Quartz=T("설산 석영 광맥", "Snowfields"), Sulfur=T("유황 광맥", "Sulfur deposit"), Fiber=T("벌목 · 파쇄기", "Log or crush"), Pal_crystal_S=T("푸른 광맥 · 파쇄기", "Mine or crush"),
    PalOil=T("팰 드롭 · 상인", "Loot or buy"), FireOrgan=T("불 속성 팰", "Fire Pals"), PalFluid=T("물 속성 팰", "Water Pals"),
    Bone=T("팰 전리품 · 상인", "Loot or buy"), Wood_Fine=T("단단한 나무 벌목", "Hardwood trees"),
}
return { names=names, groups=groups, recipes=recipes, gather=gather, station=station, source=source }
