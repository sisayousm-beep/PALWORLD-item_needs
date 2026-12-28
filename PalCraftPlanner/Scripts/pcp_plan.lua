local Plan = { limit = 9999 }

local function positive(n)
    return type(n) == "number" and n > 0 and n < math.huge and n % 1 == 0
end

function Plan.keys(values)
    local ids = {}
    for id in pairs(values) do ids[#ids + 1] = id end
    table.sort(ids)
    return ids
end

-- Postorder is also the production sequence. Reversing it visits every
-- consumer before a shared component, so each component is rounded only once.
function Plan.calculate(catalog, target, quantity)
    assert(positive(quantity) and quantity <= Plan.limit, "수량은 1~9999 사이의 정수여야 합니다.")
    assert(catalog.recipes[target], "등록되지 않은 제작 목표입니다.")
    local order, visiting, done = {}, {}, {}
    local function visit(id)
        if done[id] then return end
        assert(not visiting[id], "순환 제작법: " .. id)
        assert(catalog.names[id], "알 수 없는 재료: " .. id)
        visiting[id] = true
        local recipe = catalog.recipes[id]
        if recipe then
            assert(positive(recipe.output) and next(recipe.materials), "잘못된 제작법: " .. id)
            for _, part in ipairs(Plan.keys(recipe.materials)) do
                assert(positive(recipe.materials[part]), "잘못된 재료 수량: " .. part)
                visit(part)
            end
            order[#order + 1] = id
        end
        visiting[id], done[id] = nil, true
    end
    visit(target)

    local need, steps, raw = { [target] = quantity }, {}, {}
    for i = #order, 1, -1 do
        local id = order[i]
        local recipe = catalog.recipes[id]
        local batches = math.ceil(need[id] / recipe.output)
        local made = batches * recipe.output
        local step = { batches = batches, made = made, extra = made - need[id], inputs = {} }
        steps[id] = step
        for part, amount in pairs(recipe.materials) do
            local count = batches * amount
            step.inputs[part] = count
            need[part] = (need[part] or 0) + count
            if not catalog.recipes[part] then raw[part] = need[part] end
        end
    end
    return { target = target, need = need, order = order, steps = steps, raw = raw }
end

return Plan
