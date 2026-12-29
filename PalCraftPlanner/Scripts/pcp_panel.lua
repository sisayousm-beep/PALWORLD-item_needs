local T = require("pcp_language")
local M,View,Plan = require("pcp_model"),require("pcp_view"),require("pcp_plan")
local Icons=require("pcp_icons")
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
    base=color(.008,.013,.020,.99),side=color(.015,.024,.034),row=color(.023,.036,.049),
    alt=color(.018,.028,.041),btn=color(.054,.085,.118),active=color(.013,.195,.179),
    ink=color(.94,.98,1),muted=color(.52,.64,.73),mint=color(.19,.96,.74),gold=color(1,.67,.22),
    line=color(.17,.35,.39),root=color(.014,.084,.087)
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
    local u={host=host,player=player,hud=hud,controls={},buttons={},fields={},cache={},icons={},rows={}}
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
        return {slot=place(b,x,y,w,h),widget=b}
    end
    local function label(key,x,y,w,size,c,value,h)
        local t=make("TextBlock",tree)
        t.Font.Size=size
        paint(t,c or "ink")
        t:SetVisibility(3)
        if value then setText(t,value) end
        local slot=place(t,x,y,w,h or 30)
        if key then u.controls[key]={label=t,slot=slot} end
    end
    local function button(key,x,y,w,h,title,action,value)
        local b=make("Button",tree)
        local t=make("TextBlock",tree)
        t.Font.Size=12
        paint(t,"ink")
        setText(t,title)
        b:SetContent(t)
        b:SetBackgroundColor(C.btn)
        local slot=place(b,x,y,w,h)
        local entry={slot=slot,button=b,label=t,action=action,value=value}
        u.controls[key]=entry
        u.buttons[#u.buttons+1]=entry
    end
    local function field(key,x,y,w,h,hint)
        local t=make("EditableTextBox",tree)
        t:SetHintText(FText(hint))
        place(t,x,y,w,h)
        u.fields[key]=t
    end


    local function icon(key,x,y,size)
        local tile=rect(x,y,size,size,"base")
        tile.widget:SetVisibility(1)
        local image=make("Image",tree)
        image:SetVisibility(1)
        local slot=place(image,x,y,size,size)
        label(key.."fallback",x+(size-16)/2,y+(size-20)/2,size,11,"mint")
        u.icons[key]={tile=tile,image=image,slot=slot,y=y,size=size,x=x}
    end
    if hud then
        rect(0,0,324,252,"base")
        rect(0,0,4,252,"mint")
        icon("target",16,12,36)
        label("name",64,16,252,15,"ink")
        rect(16,56,292,4,"btn")
        u.bar=rect(16,56,292,4,"mint")
        for i=1,5 do
            local y=68+(i-1)*30
            icon("hud"..i,16,y,26)
            label("line"..i,52,y+2,260,12,"ink")
        end
        label("hint",16,220,300,11,"muted")
        return u
    end
    rect(0,0,width,height,"base")
    rect(0,0,320,height,"side")
    label(nil,20,16,280,17,"ink",T("제작 플래너","Craft planner"))
    field("search",20,56,236,36,T("이름 또는 아이템 ID 검색","Search by name or ID"))
    button("clear",260,56,40,36,"×","clear")
    button("group",20,100,140,32,T("분류","Category"),"group")
    button("back",168,100,36,32,"‹","list",-1)
    label("listPage",210,108,52,9,"muted")
    button("forward",264,100,36,32,"›","list",1)
    for i=1,M.listSize do
        local y=144+(i-1)*40
        button("pick"..i,16,y,288,38,"","pick")
        icon("list"..i,24,y+3,32)
        label("item"..i,68,y+8,188,12,"ink")
        label("saved"..i,252,y+9,48,11,"mint")
    end
    rect(20,432,280,1,"btn")
    icon("selected",20,444,44)
    label("selection",76,440,224,14,"ink")
    label("capacity",76,468,224,11,"muted")
    button("minus10",20,500,48,36,"−10","delta",-10)
    button("minus",72,500,36,36,"−","delta",-1)
    field("quantity",112,500,96,36,T("수량","Quantity"))
    button("plus",212,500,36,36,"+","delta",1)
    button("plus10",252,500,48,36,"+10","delta",10)
    button("maximum",20,544,84,40,T("최대","Max"),"maximum")
    button("add",108,544,192,40,T("목표 등록","Add goal"),"add")
    button("bench",20,592,280,32,T("제작대에서 가져오기   End","Import from workbench   End"),"bench")
    label(nil,20,632,288,10,"muted",T("F5 분류    F7 / F8 선택    − / = 수량","F5 Group   F7 / F8 Item   − / = Qty"))

    icon("target",344,20,56)
    label("title",412,16,352,18,"ink")
    label("status",412,54,384,11,"mint")
    button("scope",772,16,124,32,"","scope")
    button("pin",904,16,96,32,T("HUD 고정","Pin HUD"),"pin")
    button("close",1008,16,60,32,T("닫기","Close"),"toggle")
    button("stock",828,56,240,32,"","stock")
    for i,name in ipairs(View.tabs) do button("tab"..i,344+(i-1)*121,100,118,36,name,"tab",i) end
    local x={356,664,772,904}
    for i=1,4 do label("head"..i,x[i],148,({300,100,128,164})[i],11,"muted") end
    for i=1,M.pageSize do
        local y=176+(i-1)*44
        local row={lines={}}
        u.rows[i]=row
        row.bg=rect(344,y,724,43,"row")
        for j=1,6 do row.lines[j]=rect(360+(j-1)*20,y,2,44,"line") end
        row.elbow=rect(360,y+21,16,2,"line")
        row.down=rect(360,y+36,2,8,"line")
        row.track=rect(772,y+34,108,3,"btn")
        row.fill=rect(772,y+34,108,3,"mint")
        button("fold"..i,348,y+7,28,30,"","fold")
        icon("row"..i,356,y+5,34)
        for j=1,4 do label("cell"..i..j,x[j],y+11,({296,104,128,164})[j],12,"ink") end
        button("tree"..i,576,y+5,72,34,T("트리","Tree"),"showTree")
        button("action"..i,896,y+5,104,34,"","noop")
        button("other"..i,1004,y+5,56,34,"","noop")
    end
    label("empty",372,316,668,14,"mint")
    button("filter",344,540,144,32,"","filter")
    field("manualQty",500,540,168,32,T("보유량 입력","Stock count"))
    button("older",344,540,108,32,T("이전 목표","Prev goal"),"cycleGoal",-1)
    button("newer",456,540,108,32,T("다음 목표","Next goal"),"cycleGoal",1)
    button("unfold",572,540,116,32,T("모두 펼치기","Expand all"),"unfold")
    button("prev",880,540,48,32,"‹","page",-1)
    label("page",948,546,72,12,"muted")
    button("next",1020,540,48,32,"›","page",1)
    label("message",344,582,724,11,"muted")
    button("slot",344,612,116,32,"","slot")
    button("save",464,612,76,32,T("저장","Save"),"save")
    button("load",544,612,92,32,T("불러오기","Load"),"load")
    label(nil,672,618,400,11,"muted",T("F9 보기    Insert 등록    Home 고정    F6 닫기","F9 View   Insert Add   Home Pin   F6 Close"))
    return u
end

local function put(key,text,style,hide)
    local w=ui.controls[key]
    local token=tostring(text).."|"..tostring(style).."|"..tostring(hide)
    if ui.cache[key]==token then return end
    if w.button then
        w.hidden=hide
        w.button:SetVisibility(hide and 1 or 0)
        w.button:SetBackgroundColor(style and C.active or (key:match("^pick") and C.row or C.btn))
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


local function move(slot,x,y)
    slot:SetPosition({X=x-(ui.hud and 350 or 545),Y=y+(ui.hud and 106 or -327)})
end

local function picture(key,s,id,x)
    local icon=ui.icons[key]
    if x and x~=icon.x then
        move(icon.slot,x,icon.y)
        move(icon.tile.slot,x,icon.y)
        move(ui.controls[key.."fallback"].slot,x+(icon.size-16)/2,icon.y+(icon.size-20)/2)
        icon.x=x
    end
    if icon.id==id then return end
    icon.id=id
    icon.image:SetVisibility(1)
    icon.tile.widget:SetVisibility(id and 3 or 1)
    local fallback=""
    if id then
        local ok,bound=pcall(Icons.bind,icon.image,s.data,id)
        if ok and bound then icon.image:SetVisibility(3)
        else
            local name=s.data.names[id] or id
            fallback=name:sub(1,(utf8.offset(name,2) or #name+1)-1)
        end
    end
    put(key.."fallback",fallback)
end

local function visible(obj,show)
    obj.widget:SetVisibility(show and 3 or 1)
end

local function drawRow(i,s,r)
    local row=ui.rows[i]
    local y=176+(i-1)*44
    local depth=r.depth and math.min(r.depth,6)
    local x=360+(depth or 0)*20
    local nameX=depth and x+60 or 400
    local id=r.id
    visible(row.bg,id)
    row.bg.widget:SetBrushColor(depth==0 and C.root or (i%2==1 and C.row or C.alt))
    for j,line in ipairs(row.lines) do
        visible(line,depth and (j==depth or j<depth and r.lines[j]))
        line.slot:SetSize({X=2,Y=depth==j and r.last and 22 or 44})
    end
    visible(row.elbow,depth and depth>0)
    if depth and depth>0 then move(row.elbow.slot,x-20,y+21) end
    visible(row.down,r.branch and not r.folded and depth<6)
    if depth then move(row.down.slot,x,y+36) end
    local fold=ui.controls["fold"..i]
    fold.value=r.toggle
    move(fold.slot,x-14,y+7)
    put("fold"..i,r.folded and "+" or "−",false,not r.toggle)
    picture("row"..i,s,id,depth and x+20 or 356)
    local name=ui.controls["cell"..i.."1"]
    move(name.slot,nameX,y+11)
    local maxWidth=(r.goal and 568 or 656)-nameX
    name.slot:SetSize({X=maxWidth,Y=30})
    local suffix=r.shared and T(" · 공통"," · shared") or ""
    local value=View.fit(r[1] or "",maxWidth-(r.shared and 60 or 0),12)..suffix
    if name.tip~=r[1] then
        name.tip=r[1]
        pcall(function()
            name.label:SetToolTipText(FText(r[1] or ""))
            name.label:SetVisibility(r[1] and 0 or 3)
        end)
    end
    put("cell"..i.."1",value,depth==0 and "mint" or "ink")
    put("cell"..i.."2",View.fit(r[2] or "",100,12),"ink")
    put("cell"..i.."3",View.fit(r[3] or "",128,12),"ink")
    put("cell"..i.."4",r.action and "" or View.fit(r[4] or "",164,12),r.color or "ink")
    visible(row.track,r.progress)
    visible(row.fill,r.progress and r.progress>0)
    if r.progress then row.fill.slot:SetSize({X=108*r.progress,Y=3}) end
    ui.controls["tree"..i].value=r.goal
    put("tree"..i,T("트리","Tree"),false,not r.goal)
    local first,other=ui.controls["action"..i],ui.controls["other"..i]
    first.action,first.value=r.action,r.value
    other.action,other.value=r.other,r.value
    put("action"..i,r[4] or "",false,not r.action)
    put("other"..i,r.other=="zero" and "0" or T("제거","Drop"),false,not r.other)
end

local function update(s,tick)
    if ui.hud then
        local name,body,foot,progress,lines,ids=View.hud(s,tick)
        local target=s.plan and #s.plan.targets==1 and s.plan.target
        picture("target",s,target or nil)
        move(ui.controls.name.slot,target and 64 or 16,16)
        put("name",View.fit(name,250,15))
        lines=lines or {body}
        for i=1,5 do
            picture("hud"..i,s,ids and ids[i])
            put("line"..i,View.fit(lines[i] or "",260,12))
        end
        put("hint",View.fit(foot,300,11))
        ui.bar.slot:SetSize({X=292*progress,Y=4})
        return
    end
    local view=View.render(s)
    local tree=view.tree
    local target=tree and tree.id or (s.plan and #s.plan.targets==1 and s.plan.target)
    picture("target",s,target or nil)
    move(ui.controls.title.slot,target and 412 or 344,16)
    move(ui.controls.status.slot,target and 412 or 344,54)
    local title=View.fit(view.title,target and 352 or 420,18)
    if target and title~=view.title then
        local qty=tree and tree.plan.goals[target] or s.plan.goals[target]
        title=View.fit(s.data.names[target],222,18).."   × "..qty
    end
    put("title",title)
    put("status",View.fit(view.status,target and 396 or 472,11))
    put("stock",s.status or T("재고 선택", "Stock"))
    put("scope",s.combined and T("선택 미리보기", "Preview item") or T("목표 합산 ", "All goals ")..#Plan.keys(s.goals),s.combined)
    put("filter",s.filter and T("전체 재료 보기", "Show all") or T("부족분만 보기", "Missing only"),s.filter,s.tab~=1)
    local cycle=tree and tree.count>1
    put("older",T("이전 목표","Prev goal"),false,not cycle)
    put("newer",T("다음 목표","Next goal"),false,not cycle)
    move(ui.controls.unfold.slot,cycle and 572 or 344,540)
    put("unfold",T("모두 펼치기","Expand all"),false,not (tree and next(s.folded)))
    put("prev","‹",false,s.page<=1)
    put("next","›",false,s.page>=s.pages)
    put("slot",T("프리셋 ", "Preset ")..s.slot.." / 3")
    put("page",s.pages>1 and s.page.." / "..s.pages or "")
    put("group",s.group==0 and T("전체  ·  ", "All  ·  ")..#s.matches or s.data.groups[s.group].label.."  ·  "..#s.matches)
    local offset=((s.index-1)//M.listSize)*M.listSize
    put("listPage",#s.matches==0 and "0/0" or (offset//M.listSize+1).."/"..math.ceil(#s.matches/M.listSize))
    for i=1,M.listSize do
        local id=s.matches[i+offset]
        local pick=ui.controls["pick"..i]
        pick.value=i+offset
        if id and id~=pick.tip then
            pick.tip=id
            pcall(function() pick.button:SetToolTipText(FText(s.data.names[id].."  ·  "..id)) end)
        end
        put("pick"..i,"",id and id==s.id,not id)
        picture("list"..i,s,id)
        put("item"..i,id and View.fit(s.data.names[id],s.goals[id] and 180 or 228,12) or "")
        put("saved"..i,s.goals[id] and "×"..s.goals[id] or "")
    end
    picture("selected",s,s.id)
    put("selection",s.id and View.fit(s.data.names[s.id],224,14) or T("검색 결과 없음", "No results"))
    put("capacity",s.max and (T("재료로 추가 제작 가능  ", "Can craft  ")..s.max..(s.max==Plan.limit and "+" or "")..T("개", "")) or T("추가 제작 가능량  —", "Can craft  —"))
    put("add",s.goals[s.id] and T("목표 수정", "Update goal") or T("목표 등록", "Add goal"),true,not s.id)
    updateField("search",s.query)
    if ui.qty~=s.qty then updateField("quantity",tostring(s.qty)) ui.qty=s.qty end
    for i,name in ipairs(View.tabs) do put("tab"..i,name,i==s.tab) end
    for i=1,4 do put("head"..i,view.head[i] or "") end
    for i=1,M.pageSize do drawRow(i,s,view.rows[i] or {}) end
    put("empty",view.empty)
    ui.fields.manualQty:SetVisibility(s.mode==4 and s.tab==6 and 0 or 1)
    local hint=T("목표 등록 시 자동 저장됩니다 · 다른 작업은 프리셋으로 보관하세요", "Goals save automatically. Use presets to keep other plans.")
    if s.tab==6 then hint=s.mode==4 and T("위에 보유량을 적고 해당 재료의 입력을 누르세요", "Enter a stock count above, then click Set on a row.") or T("우측 상단 재고 버튼으로 가방, 총량, 직접 입력을 전환하세요", "Use the stock button above to switch sources.")
    elseif tree then
        hint=cycle and T("− 로 가지 접기   ·   공통 부품은 한 번만 합산   ·   필요 재료와 HUD는 전체 목표 기준","Fold with −. Shared parts count once. Materials and HUD cover all goals.")
            or T("− 로 가지 접기   ·   경로 수량은 해당 가지에서 쓰는 양입니다. 공통 부품은 한 번만 합산합니다.","Fold with −. Branch shows local use. Shared parts count once.")
    elseif s.combined then hint=T("합산 중 · 왼쪽에서 선택한 수량은 등록 또는 수정 후 반영됩니다", "Combined view · add or update the selected item to apply changes.") end
    put("message",View.fit(s.message~="" and s.message or hint,724,11),s.message~="" and "gold" or "muted")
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
