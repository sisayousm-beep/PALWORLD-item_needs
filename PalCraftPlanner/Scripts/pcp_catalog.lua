-- Directly gathered materials stop the expansion, even if a crusher recipe exists.
local names = {
    Wood = "목재", Stone = "돌", CopperOre = "금속 광석", Coal = "석탄",
    Pal_crystal_S = "팰지움 파편", PalOil = "고급 팰 기름", Sulfur = "유황",
    Quartz = "순수한 석영", FireOrgan = "발화 기관", Wood_Fine = "단단한 목재",
    Fiber = "섬유", Bone = "뼈", PalFluid = "수생 팰의 점액",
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

group("무기")
add("BowGun", "쇠뇌", 1, { CopperIngot = 10, Stone = 40, Wood = 50, MachineParts = 2 })
add("Musket", "머스킷", 1, { CopperIngot = 25, PalOil = 5, Processed_Wood = 3 })
add("HandGun_Default", "핸드건", 1, { CopperIngot = 50, PalOil = 15 })
add("AssaultRifle_Default1", "돌격 소총", 1, { IronIngot = 40, Polymer = 10, CarbonFiber = 10 })

group("탄약")
add("RoughBullet", "조악한 탄약", 20, { CopperIngot = 1, Gunpowder2 = 1 })
add("HandgunBullet", "핸드건 탄약", 20, { CopperIngot = 1, Gunpowder2 = 1 })
add("AssaultRifleBullet", "돌격 소총 탄약", 20, { IronIngot = 1, Gunpowder2 = 2 })

group("스피어")
add("PalSphere", "팰 스피어", 1, { Pal_crystal_S = 1 })
add("PalSphere_Mega", "메가 스피어", 1, { Pal_crystal_S = 1, CopperIngot = 1, Wood = 3, Stone = 3 })
add("PalSphere_Giga", "기가 스피어", 1, { Pal_crystal_S = 2, CopperIngot = 2, Wood = 5, Stone = 5 })
add("PalSphere_Tera", "테라 스피어", 1, { Pal_crystal_S = 3, CopperIngot = 3, Wood = 8, Stone = 8 })
add("PalSphere_Master", "울트라 스피어", 1, { Pal_crystal_S = 5, IronIngot = 3, Wood = 10, Stone = 10 })
add("PalSphere_Legend", "전설 스피어", 1, { Pal_crystal_S = 5, StealIngot = 3, Wood_Fine = 3, Stone = 20 })

group("소재")
add("CopperIngot", "금속 주괴", 1, { CopperOre = 2 })
add("IronIngot", "제련 주괴", 1, { CopperOre = 2, Coal = 2 })
add("StealIngot", "팰 금속 주괴", 1, { CopperOre = 4, Quartz = 1, Pal_crystal_S = 2 })
add("MachineParts", "못", 5, { CopperIngot = 1 })
add("Processed_Wood", "나무 판자", 1, { Wood = 10, Fiber = 5, MachineParts = 1 })
add("Charcoal", "숯", 1, { Wood = 2 })
add("Gunpowder2", "화약", 1, { Charcoal = 2, Sulfur = 1 })
add("Cement", "시멘트", 10, { Stone = 20, Bone = 1, PalFluid = 1 })
add("Polymer", "폴리머", 1, { PalOil = 2, Sulfur = 1 })
add("CarbonFiber", "카본 섬유", 1, { Coal = 2, FireOrgan = 1 })
add("MachineParts2", "전자기판", 1, { Quartz = 2, Polymer = 1 })

return { names = names, groups = groups, recipes = recipes }
