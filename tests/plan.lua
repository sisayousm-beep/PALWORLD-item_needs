package.path = "PalCraftPlanner/Scripts/?.lua;" .. package.path
local catalog = require("pcp_catalog")
local plan = require("pcp_plan")
local function make(id, qty) return plan.calculate(catalog, id, qty) end

local bow = make("BowGun", 3)
assert(bow.raw.CopperOre == 64 and bow.raw.Wood == 150 and bow.raw.Stone == 120)
assert(bow.need.MachineParts == 6 and bow.need.CopperIngot == 32)
assert(bow.steps.MachineParts.extra == 4 and bow.steps.MachineParts.batches == 2)
assert(table.concat(bow.order, ",") == "CopperIngot,MachineParts,BowGun")
assert(make("Musket", 1).raw.CopperOre == 52)
assert(make("AssaultRifle_Default1", 1).raw.Coal == 100)
assert(make("PalSphere_Legend", 2).raw.Pal_crystal_S == 22)
assert(make("HandgunBullet", 21).steps.HandgunBullet.extra == 19)
assert(make("HandgunBullet", 20).raw.Wood == 4)
assert(make("Cement", 11).raw.Stone == 40)
for _, n in ipairs({ 0, -1, 1.1, 10000, "3" }) do assert(not pcall(make, "BowGun", n)) end
assert(not pcall(make, "missing", 1))

local shared = { names = { A="A", B="B", C="C", D="D", X="X" }, recipes = {
    A={ output=1, materials={ B=1, C=1 } }, B={ output=1, materials={ D=2 } },
    C={ output=1, materials={ D=3 } }, D={ output=5, materials={ X=1 } },
} }
assert(plan.calculate(shared, "A", 1).raw.X == 1)
shared.recipes.D.materials.A = 1
assert(not pcall(plan.calculate, shared, "A", 1))
shared.recipes.D.materials.A = nil
shared.recipes.D.output = 0
assert(not pcall(plan.calculate, shared, "A", 1))

local count = 0
for _, group in ipairs(catalog.groups) do
    for _, id in ipairs(group.ids) do
        count = count + 1
        for _, n in ipairs({ 1, 3, 10, 9999 }) do
            local result = make(id, n)
            assert(next(result.raw) and result.order[#result.order] == id)
            for part, step in pairs(result.steps) do
                assert(step.extra >= 0 and step.extra < catalog.recipes[part].output)
            end
        end
    end
end
assert(count == 24)
print("PASS: 24 targets x 4 quantities, totals, surplus, shared inputs and errors")
