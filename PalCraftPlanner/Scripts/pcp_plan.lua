local T = require("pcp_language")
local Plan = { limit = 9999 }
local function positive(n)
    return type(n) == "number" and n > 0 and n <= 1000000000 and n % 1 == 0
end

function Plan.keys(values)
    local ids = {}
    for id in pairs(values) do ids[#ids + 1] = id end
    table.sort(ids)
    return ids
end

-- Reverse postorder expands all consumers before their shared input. Reserve
-- inventory once per product, then round only the remaining demand to batches.
function Plan.solve(data, goals, stock, routes)
    stock, routes = stock or {}, routes or {}
    local order, path, visited, recipes = {}, {}, {}, {}
    local need, used, shortage, raw, steps, available = {}, {}, {}, {}, {}, {}
    local function visit(id, depth)
        if visited[id] then return end
        assert(not path[id] and depth <= 48, T("순환 제작법: ", "Recipe loop at ") .. id)
        assert(data.names[id], T("알 수 없는 재료: ", "Unknown material ") .. id)
        local route = routes[id]
        local recipe = data.recipes[route or id]
        if not goals[id] and (route == false or (route == nil and data.gather and data.gather[id])) then
            recipe = nil
        end
        path[id] = true
        if recipe then
            assert(positive(recipe.output) and next(recipe.materials), T("잘못된 제작법: ", "Invalid recipe ") .. id)
            recipes[id] = recipe
            for _, part in ipairs(Plan.keys(recipe.materials)) do
                assert(positive(recipe.materials[part]), T("잘못된 재료 수량: ", "Invalid amount for ") .. part)
                visit(part, depth + 1)
            end
        end
        path[id], visited[id] = nil, true
        order[#order + 1] = id
    end
    local targets = Plan.keys(goals)
    assert(#targets > 0, T("목표가 없습니다.", "No goal selected"))
    for _, id in ipairs(targets) do
        local n = goals[id]
        assert(positive(n) and n <= Plan.limit, T("목표 수량은 1~9999 사이의 정수여야 합니다.", "Target quantity must be 1 to 9999"))
        assert(data.recipes[id], T("등록되지 않은 제작 목표입니다.", "Unknown target"))
        need[id] = n
        visit(id, 1)
    end
    local missing, total, ready = {}, 0, 0
    for i = #order, 1, -1 do
        local id = order[i]
        local n = need[id] or 0
        local recipe = recipes[id]
        local product = recipe and recipe.product or id
        local held = 0
        if not (recipe and recipe.building) then
            if available[product] == nil then available[product] = math.max(0, stock[product] or 0) end
            held = math.min(n, available[product])
            available[product] = available[product] - held
        end
        used[id], shortage[id] = held, n - held
        if n > 0 and recipe then
            local batches = math.ceil(shortage[id] / recipe.output)
            local made = batches * recipe.output
            local step = { batches=batches, made=made, extra=made-shortage[id], inputs={}, recipe=recipe }
            steps[id] = step
            if batches > 0 then
                for part, amount in pairs(recipe.materials) do
                    local count = batches * amount
                    assert(positive(count) and (need[part] or 0)+count <= 1000000000, T("재료 수량 한도 초과", "Quantity limit reached"))
                    step.inputs[part] = count
                    need[part] = (need[part] or 0) + count
                end
            end
        elseif n > 0 then
            raw[id], total = n, total + 1
            if shortage[id] > 0 then missing[id] = shortage[id] else ready = ready + 1 end
        end
    end
    local sequence, done = {}, 0
    for _, id in ipairs(order) do
        if steps[id] and steps[id].batches > 0 then sequence[#sequence + 1] = id end
    end
    for _, id in ipairs(targets) do if used[id] >= goals[id] then done = done + 1 end end
    return { target=targets[1], goals=goals, targets=targets, done=done, need=need, order=sequence,
        steps=steps, raw=raw, used=used, shortage=shortage, missing=missing, ready=ready, total=total }
end

function Plan.calculate(data, id, qty)
    return Plan.solve(data, { [id]=qty })
end

-- Additional production from materials, excluding completed units of the target.
function Plan.maximum(data, id, stock, routes)
    local inventory = {}
    for key, n in pairs(stock) do inventory[key] = n end
    inventory[data.recipes[id].product or id] = 0
    local function fits(amount)
        local ok,result=pcall(Plan.solve,data,{[id]=amount},inventory,routes)
        return ok and not next(result.missing)
    end
    -- Most equipment and building previews cannot make even one unit.
    if not fits(1) then return 0 end
    if not fits(2) then return 1 end
    local lo,hi=2,Plan.limit
    while lo < hi do
        local mid=(lo+hi+1)//2
        if fits(mid) then lo=mid else hi=mid-1 end
    end
    return lo
end
return Plan
