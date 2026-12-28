local Plan = require("pcp_plan")
local View = {}

local function tree(lines, result, names)
    local expanded = {}
    local function branch(id, prefix)
        expanded[id] = true
        local inputs = result.steps[id].inputs
        for _, part in ipairs(Plan.keys(inputs)) do
            local shared = inputs[part] ~= result.need[part]
            local label = prefix .. "└  " .. names[part] .. "  × " .. inputs[part]
            if shared then label = label .. "   (전체 " .. result.need[part] .. ")" end
            if result.steps[part] and expanded[part] then label = label .. "   [위에서 합산]" end
            lines[#lines + 1] = label
            if result.steps[part] and not expanded[part] then branch(part, prefix .. "      ") end
        end
    end
    branch(result.target, "")
end

function View.render(data, state)
    local group = data.groups[state.group]
    local target = group.ids[state.item]
    local result = Plan.calculate(data, target, state.qty)
    local names = data.names
    local count = 0
    for _, id in ipairs(result.order) do
        if data.loaded[id] then count = count + 1 end
    end
    local source = count == 0 and "내장 제작법" or
        (count == #result.order and "게임 제작법" or "게임 + 내장 제작법")
    local rows = {}
    if state.tree then
        rows[1] = "하위 부품   /   공통 재료는 전체 수량 기준으로 전개"
        tree(rows, result, names)
    else
        rows[1] = "수집할 원재료"
        for _, id in ipairs(Plan.keys(result.raw)) do
            rows[#rows + 1] = "  " .. names[id] .. "    × " .. result.raw[id]
        end
        rows[#rows + 1] = "\n제작 순서   /   필요량 → 생산량"
        for i, id in ipairs(result.order) do
            local step = result.steps[id]
            local label = string.format("%d.  %s    %d → %d    (%d회)", i, names[id],
                result.need[id], step.made, step.batches)
            if step.extra > 0 then label = label .. "    잉여 " .. step.extra end
            rows[#rows + 1] = label
        end
    end
    return {
        section = string.format("PAL CRAFT    /    %s    %d of %d", group.label, state.item, #group.ids),
        title = names[target] .. "   × " .. state.qty,
        body = table.concat(rows, "\n"),
        note = source .. "   ·   보유량 미반영   ·   " .. (state.tree and "제작 트리" or "요약"),
        keys = "F5 분류    F7 / F8 이전·다음    F9 보기 전환    F6 닫기\n- / = 수량 ±1       Page Up / Down ±10",
    }
end

return View
