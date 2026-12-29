local Panel = {}
local window, labels
local function valid(object) return object and object:IsValid() end

-- The title screen also has a PalPlayerController, but no gameplay HUD.
function Panel.player()
    for _, player in ipairs(FindAllOf("BP_PalPlayerController_C") or {}) do
        if valid(player) and player:GetClass():GetFName():ToString() ~= "BP_PalPlayerController_Title_C"
            and player:IsLocalPlayerController() and valid(player:K2_GetPawn()) then
            return player
        end
    end
end

local function widget(class, outer)
    local kind = StaticFindObject("/Script/UMG." .. class)
    assert(valid(kind), "UMG class unavailable: " .. class)
    local object = StaticConstructObject(kind, outer)
    assert(valid(object), "Cannot create " .. class)
    return object
end

local function build(owner)
    -- Only the UserWidget goes into the viewport. Its tree owns all controls.
    local host = widget("UserWidget", owner)
    local tree = widget("WidgetTree", host)
    host.WidgetTree = tree
    local root = widget("CanvasPanel", tree)
    tree.RootWidget = root
    local background = widget("Border", tree)
    background:SetBrushColor({ R=0.009, G=0.027, B=0.049, A=0.96 })
    background:SetPadding({ Left=24, Top=18, Right=24, Bottom=20 })
    local slot = root:AddChildToCanvas(background)
    slot:SetAutoSize(true)
    slot:SetAnchors({ Minimum={ X=0.5, Y=0.5 }, Maximum={ X=0.5, Y=0.5 } })
    slot:SetAlignment({ X=0.5, Y=0.5 })
    slot:SetPosition({ X=0, Y=0 })
    local box = widget("VerticalBox", tree)
    background:SetContent(box)

    local text = {}
    local accent = { R=0.18, G=0.91, B=0.84, A=1 }
    local bright = { R=0.95, G=0.98, B=1, A=1 }
    local muted = { R=0.58, G=0.72, B=0.82, A=1 }
    local function line(name, size, color, top)
        local label = widget("TextBlock", tree)
        label.Font.Size = size
        label:SetColorAndOpacity({ SpecifiedColor=color, ColorUseRule=0 })
        local row = box:AddChildToVerticalBox(label)
        row:SetPadding({ Left=0, Top=top, Right=0, Bottom=0 })
        text[name] = label
    end
    line("section", 13, accent, 0)
    line("title", 24, bright, 5)
    line("note", 12, muted, 3)
    line("body", 15, bright, 14)
    line("keys", 12, accent, 16)

    return host, text
end

function Panel.close()
    local old = window
    window, labels = nil, nil
    if valid(old) and old:IsInViewport() then old:RemoveFromParent() end
end

function Panel.isOpen()
    return valid(window) and window:IsInViewport()
end

function Panel.show(page, owner)
    local opening = not Panel.isOpen()
    if opening then
        window, labels = build(owner)
    end
    for name, value in pairs(page) do labels[name]:SetText(FText(value)) end
    if opening then
        window:SetVisibility(3) -- HitTestInvisible, including descendants
        window:AddToViewport(100)
        assert(window:IsInViewport(), "UserWidget did not enter viewport")
        print("[PalCraftPlanner] Panel opened: " .. page.title .. " / " .. page.note .. "\n")
    end
end

return Panel
