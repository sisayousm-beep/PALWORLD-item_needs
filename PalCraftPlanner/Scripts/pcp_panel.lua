local T = require("pcp_language")
local M,View,Plan = require("pcp_model"),require("pcp_view"),require("pcp_plan")
local Panel = {}
local function valid(o) return o and o:IsValid() end

function Panel.player()
    for _,p in ipairs(FindAllOf("BP_PalPlayerController_C") or {}) do
        if valid(p) and p:GetClass():GetFName():ToString()~="BP_PalPlayerController_Title_C"
            and p:IsLocalPlayerController() and valid(p:K2_GetPawn()) then return p end
    end
end

local function color(r,g,b,a) return {R=r,G=g,B=b,A=a or 1} end
local C = {
    base=color(.008,.019,.036,.98),side=color(.014,.036,.061), row=color(.022,.052,.08),
    alt=color(.017,.039,.063),btn=color(.075,.15,.215),active=color(.024,.31,.31),
    ink=color(.94,.98,1),muted=color(.55,.70,.81),mint=color(.19,.96,.78),gold=color(1,.73,.31)
}
local function paint(w,c)
    w:SetColorAndOpacity({SpecifiedColor=C[c],ColorUseRule=0})
end
local function make(class,outer)
    local kind=StaticFindObject("/Script/UMG."..class)
    assert(valid(kind),"missing UMG."..class)
    local w=StaticConstructObject(kind,outer)
    assert(valid(w),"failed UMG."..class)
    return w
end

local ui
local function setText(w,text) w:SetText(FText(tostring(text))) end
local function build(player,hud)
    local host=make("UserWidget",player)
    local tree=make("WidgetTree",host)
    host.WidgetTree=tree
    local root=make("CanvasPanel",tree)
    tree.RootWidget=root
    local u={host=host,player=player,hud=hud,controls={},buttons={},fields={},cache={}}
    local width,height=1090,654
    local function place(w,x,y,sx,sy)
        local slot=root:AddChildToCanvas(w)
        local anchor=hud and {X=1,Y=0} or {X=.5,Y=.5}
        slot:SetAnchors({Minimum=anchor,Maximum=anchor})
        slot:SetPosition({X=x-(hud and 350 or width/2),Y=y+(hud and 106 or -height/2)})
        slot:SetSize({X=sx,Y=sy})
        return slot
    end
    local function rect(x,y,w,h,c)
        local b=make("Border",tree)
        b:SetBrushColor(C[c])
        b:SetVisibility(3)
        return place(b,x,y,w,h)
    end
    local function label(key,x,y,w,size,c,value,h)
        local t=make("TextBlock",tree)
        t.Font.Size=size
        paint(t,c or "ink")
        t:SetVisibility(3)
        if value then setText(t,value) end
        place(t,x,y,w,h or 30)
        if key then u.controls[key]={label=t} end
    end
    local function button(key,x,y,w,h,title,action,value)
        local b=make("Button",tree)
        local t=make("TextBlock",tree)
        t.Font.Size=12
        paint(t,"ink")
        setText(t,title)
        b:SetContent(t)
        b:SetBackgroundColor(C.btn)
        place(b,x,y,w,h)
        local entry={button=b,label=t,action=action,value=value}
        u.controls[key]=entry
        u.buttons[#u.buttons+1]=entry
    end
    local function field(key,x,y,w,h,hint)
        local t=make("EditableTextBox",tree)
        t:SetHintText(FText(hint))
        place(t,x,y,w,h)
        u.fields[key]=t
    end

    if hud then
        rect(0,0,324,217,"base")
        rect(0,0,4,217,"mint")
        label("name",18,12,296,16,"mint")
        label("body",18,50,296,13,"ink",nil,126)
        rect(18,42,282,3,"btn")
        u.bar=rect(18,42,282,3,"mint")
        label("hint",18,184,300,11,"muted")
        return u
    end
    rect(0,0,width,height,"base")
    rect(0,0,320,height,"side")
    rect(0,0,320,4,"mint")
    label(nil,20,16,290,16,"mint",T("PAL CRAFT  /  제작 플래너", "PAL CRAFT   /   PLANNER"))
    field("search",20,59,235,35,T("이름 또는 아이템 ID 검색", "Search by name or ID"))
    button("clear",259,59,42,35,"×","clear")
    button("group",20,105,142,32,T("분류", "Category"),"group")
    button("back",171,105,38,32,"‹","list",-1)
    label("listPage",214,113,49,9,"muted")
    button("forward",263,105,38,32,"›","list",1)
    for i=1,M.listSize do button("pick"..i,20,149+(i-1)*38,281,35,"","pick") end
    label("selection",20,421,282,14,"ink")
    label("capacity",20,450,282,11,"muted")
    button("minus10",20,478,46,36,"−10","delta",-10)
    button("minus",69,478,35,36,"−","delta",-1)
    field("quantity",108,478,103,36,T("수량", "Quantity"))
    button("plus",215,478,35,36,"+","delta",1)
    button("plus10",254,478,47,36,"+10","delta",10)
    button("maximum",20,523,83,39,T("최대", "Max"),"maximum")
    button("add",108,523,193,39,T("목표 등록", "Add goal"),"add")
    button("bench",20,573,281,34,T("제작대 선택 가져오기", "Import from workbench"),"bench")
    label(nil,20,618,290,11,"muted",T("F5 분류    F7 / F8 선택    − / = 수량", "F5 Group   F7 / F8 Item   − / = Qty"))

    label("title",344,18,428,19,"ink")
    button("scope",771,16,124,36,"","scope")
    button("pin",901,16,101,36,T("HUD 고정", "Pin HUD"),"pin")
    button("close",1008,16,60,36,T("닫기", "Close"),"toggle")
    label("status",345,60,480,12,"mint")
    button("stock",827,58,241,30,"","stock")
    for i,name in ipairs(View.tabs) do button("tab"..i,344+(i-1)*121,99,116,39,name,"tab",i) end
    local x={354,671,784,904}
    for i=1,4 do label("head"..i,x[i],150,i==1 and 306 or 162,11,"muted") end
    for i=1,M.pageSize do
        local y=179+(i-1)*43
        rect(344,y,724,41,i%2==1 and "row" or "alt")
        for j=1,4 do label("cell"..i..j,x[j],y+9,({307,104,110,156})[j],12,"ink") end
        button("action"..i,896,y+4,105,33,"","noop")
        button("other"..i,1005,y+4,57,33,"","noop")
    end
    label("empty",385,316,648,14,"mint")
    button("filter",344,538,145,34,"","filter")
    field("manualQty",507,538,170,34,T("보유량 입력", "Stock count"))
    button("prev",856,538,54,34,"‹","page",-1)
    label("page",924,544,74,12,"muted")
    button("next",1011,538,57,34,"›","page",1)
    label("message",345,583,724,12,"gold")
    button("slot",344,612,118,31,"","slot")
    button("save",467,612,75,31,T("저장", "Save"),"save")
    button("load",547,612,92,31,T("불러오기", "Load"),"load")
    label(nil,669,617,401,11,"muted",T("F9 보기    Insert 등록    Home 고정    F6 닫기", "F9 View   Insert Add   Home Pin   F6 Close"))
    return u
end

local function put(key,text,style,hide)
    local w=ui.controls[key]
    local token=tostring(text).."|"..tostring(style).."|"..tostring(hide)
    if ui.cache[key]==token then return end
    if w.button then
        w.hidden=hide
        w.button:SetVisibility(hide and 1 or 0)
        w.button:SetBackgroundColor(style and C.active or C.btn)
    elseif style then paint(w.label,style) end
    setText(w.label,text)
    ui.cache[key]=token
end

local function fieldValue(name)
    return ui.fields[name]:GetText():ToString()
end
local function updateField(key,text)
    if fieldValue(key)~=text then setText(ui.fields[key],text) end
end

local function update(s,tick)
    if ui.hud then
        local name,body,foot,progress=View.hud(s,tick)
        put("name",name)
        put("body",body)
        put("hint",foot)
        ui.bar:SetSize({X=282*progress,Y=3})
        return
    end
    local view=View.render(s)
    put("title",View.clip(view.title,25))
    put("status",View.clip(view.status,42))
    put("stock",s.status or T("재고 선택", "Stock"))
    put("scope",s.combined and T("선택 미리보기", "Preview item") or T("목표 합산 ", "All goals ")..#Plan.keys(s.goals),s.combined)
    put("filter",s.filter and T("전체 재료 보기", "Show all") or T("부족분만 보기", "Missing only"),s.filter)
    put("slot",T("프리셋 ", "Preset ")..s.slot.." / 3")
    put("page",s.page.." / "..s.pages)
    put("group",s.group==0 and T("전체  ·  ", "All  ·  ")..#s.matches or s.data.groups[s.group].label.."  ·  "..#s.matches)
    local offset=((s.index-1)//M.listSize)*M.listSize
    put("listPage",#s.matches==0 and "0/0" or (offset//M.listSize+1).."/"..math.ceil(#s.matches/M.listSize))
    for i=1,M.listSize do
        local id=s.matches[i+offset]
        ui.controls["pick"..i].value=i+offset
        local title=id and ((s.goals[id] and "◆  " or "")..View.clip(s.data.names[id],17)) or ""
        put("pick"..i,title,id and id==s.id,not id)
    end
    put("selection",s.id and View.clip(s.data.names[s.id],17) or T("검색 결과 없음", "No results"))
    put("capacity",s.max and (T("재료로 추가 제작 가능  ", "Can craft  ")..s.max..(s.max==Plan.limit and "+" or "")..T("개", "")) or T("추가 제작 가능량  —", "Can craft  —"))
    put("add",s.goals[s.id] and T("목표 수정", "Update goal") or T("목표 등록", "Add goal"),true)
    updateField("search",s.query)
    if ui.qty~=s.qty then updateField("quantity",tostring(s.qty)) ui.qty=s.qty end
    for i,name in ipairs(View.tabs) do put("tab"..i,name,i==s.tab) end
    for i=1,4 do put("head"..i,view.head[i] or "") end
    for i=1,M.pageSize do
        local r=view.rows[i] or {}
        for j=1,4 do
            local v=r[j] or ""
            if j==4 and r.action then v="" end
            put("cell"..i..j,View.clip(v,j==1 and 22 or 10),j==4 and (r.color or "ink") or "ink")
        end
        local first,other=ui.controls["action"..i],ui.controls["other"..i]
        first.action,first.value=r.action,r.value
        other.action,other.value=r.other,r.value
        put("action"..i,r[4] or "",true,not r.action)
        put("other"..i,r.other=="zero" and "0" or T("제거", "Drop"),false,not r.other)
    end
    put("empty",view.empty)
    ui.fields.manualQty:SetVisibility(s.mode==4 and s.tab==6 and 0 or 1)
    local hint=T("목표 등록 시 자동 저장됩니다 · 다른 작업은 프리셋으로 보관하세요", "Goals save automatically. Use presets to keep other plans.")
    if s.tab==6 then hint=s.mode==4 and T("위에 보유량을 적고 해당 재료의 입력을 누르세요", "Enter a stock count above, then click Set on a row.") or T("우측 상단 재고 버튼으로 가방, 총량, 직접 입력을 전환하세요", "Use the stock button above to switch sources.")
    elseif s.combined then hint=T("합산 중 · 왼쪽에서 선택한 수량은 등록 또는 수정 후 반영됩니다", "Combined view · add or update the selected item to apply changes.") end
    put("message",View.clip(s.message~="" and s.message or hint,48))
end

local function inputMode(active)
    local p=ui.player
    if not valid(p) or ui.hud or ui.hadCursor then return end
    p.bShowMouseCursor=active
    local lib=StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    if valid(lib) then
        if active then lib:SetInputMode_GameAndUIEx(p,ui.host,0,false,false)
        else lib:SetInputMode_GameOnly(p,false) end
    end
end

function Panel.close()
    if not ui then return end
    if ui.cursor then pcall(inputMode,false) end
    local host=ui.host
    ui=nil
    if valid(host) and host:IsInViewport() then host:RemoveFromParent() end
end
function Panel.alive()
    return ui and valid(ui.player) and valid(ui.host) and ui.host:IsInViewport()
end

function Panel.open(s,player,hud)
    Panel.close()
    ui=build(player,hud)
    ui.hadCursor=player.bShowMouseCursor
    update(s,0)
    ui.host:SetVisibility(hud and 3 or 4)
    ui.host:AddToViewport(100)
    assert(ui.host:IsInViewport(),"UserWidget did not enter viewport")
    if not hud then
        ui.cursor=true
        local ok,err=pcall(inputMode,true)
        if not ok then print("[PalCraftPlanner] Cursor: "..tostring(err).."\n") end
    end
    print("[PalCraftPlanner] "..(hud and "HUD" or "Panel").." opened\n")
end

function Panel.poll(s)
    if ui.hud then return end
    local query=fieldValue("search")
    if query~=s.query then return "search",query end
    local n=fieldValue("quantity")
    if n~=tostring(s.qty) and n:match("^%d+$") and tonumber(n)>0 and tonumber(n)<=Plan.limit then
        return "quantity",n
    end
    for _,b in ipairs(ui.buttons) do
        if not b.hidden then
            local down=b.button:IsPressed()
            local clicked=b.down and not down and b.button:IsHovered()
            b.down=down
            if clicked then
                if b.action=="manual" then
                    local amount=fieldValue("manualQty")
                    if not amount:match("^%d+$") or tonumber(amount)>99999999 then
                        return "manualQty",""
                    end
                    s.manualQty=tonumber(amount)
                end
                if b.action=="add" and n~=tostring(s.qty) then
                    ui.qty=nil
                    return "quantity",n
                end
                return b.action,b.value
            end
        else b.down=false end
    end
end
Panel.update=update
return Panel
