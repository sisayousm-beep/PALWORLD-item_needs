local Panel = {}
local canvas, labels
local function valid(object) return object and object:IsValid() end

local function widget(class, outer)
    local kind = StaticFindObject("/Script/UMG." .. class)
    assert(valid(kind), "UMG class unavailable: " .. class)
    local object = StaticConstructObject(kind, outer)
    assert(valid(object), "Cannot create " .. class)
    return object
end

local function build(viewport, owner)
    local root = widget("CanvasPanel", owner)
    root:SetVisibility(3) -- HitTestInvisible, including descendants
    local background = widget("Border", root)
    background:SetBrushColor({ R=0.009, G=0.027, B=0.049, A=0.96 })
    background:SetPadding({ Left=24, Top=18, Right=24, Bottom=20 })
    local slot = root:AddChildToCanvas(background)
    slot:SetAutoSize(true)
    slot:SetAnchors({ Minimum={ X=0.5, Y=0.5 }, Maximum={ X=0.5, Y=0.5 } })
    slot:SetAlignment({ X=0.5, Y=0.5 })
    slot:SetPosition({ X=0, Y=0 })
    local box = widget("VerticalBox", root)
    background:SetContent(box)

    local text = {}
    local accent = { R=0.18, G=0.91, B=0.84, A=1 }
    local bright = { R=0.95, G=0.98, B=1, A=1 }
    local muted = { R=0.58, G=0.72, B=0.82, A=1 }
    local function line(name, size, color, top)
        local label = widget("TextBlock", root)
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

    local full = {
        Anchors={ Minimum={ X=0, Y=0 }, Maximum={ X=1, Y=1 } },
        Offsets={ Left=0, Top=0, Right=0, Bottom=0 },
        Alignment={ X=0, Y=0 }, ZOrder=100, bAutoRemoveOnWorldRemoved=true,
    }
    assert(viewport:AddWidget(root, full), "Viewport rejected panel")
    canvas, labels = root, text
end

function Panel.close()
    local old = canvas
    canvas, labels = nil, nil
    if valid(old) then old:RemoveFromParent() end
end

function Panel.show(page)
    local viewport = FindFirstOf("GameViewportSubsystem")
    local owner = FindFirstOf("BP_PalPlayerController_C")
    if not valid(owner) then owner = FindFirstOf("PalPlayerController") end
    assert(valid(viewport) and valid(owner), "Open in a loaded world")
    if not valid(canvas) or not viewport:IsWidgetAdded(canvas) then
        build(viewport, owner)
    end
    for name, value in pairs(page) do labels[name]:SetText(FText(value)) end
end

return Panel
