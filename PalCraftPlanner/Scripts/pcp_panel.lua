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
    local u={host=host,player=player,hud=hud,controls={},buttons={},fields={},cache={},pending={},icons={},rows={}}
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
        local entry={x=x,y=y,w=w,h=h,key=key,slot=slot,button=b,label=t,action=action,value=value}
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
        u.rows[i]={bg=rect(344,y,724,43,"row")}
        icon("row"..i,356,y+5,34)
        for j=1,4 do label("cell"..i..j,x[j],y+11,({296,104,128,164})[j],12,"ink") end
        button("tree"..i,576,y+5,72,34,T("트리","Tree"),"showTree")
        button("action"..i,896,y+5,104,34,"","noop")
        button("other"..i,1004,y+5,56,34,"","noop")
    end

    -- Fixed pools for the visible tree only. Five columns, at most eleven nodes.
    u.links,u.cards={},{}
    for i=1,22 do u.links[i]=rect(0,0,2,2,"line") end
    for i=1,11 do
        local key="node"..i
        local card={}
        u.cards[i]=card
        button(key,0,0,1,1,"","noop")
        card.track=rect(0,0,1,3,"btn")
        card.fill=rect(0,0,1,3,"mint")
        icon(key,0,0,i==1 and 60 or 46)
        label(key.."Name",0,0,200,i==1 and 15 or 12,"ink")
        label(key.."Count",0,0,200,10,"muted")
        label(key.."State",0,0,200,12,"gold")
        label(key.."Mark",0,0,28,14,"mint")
        label(key.."Shared",0,0,56,9,"muted")
        if i>1 then
            for _,field in ipairs({"Name","Count","State"}) do
                local control=u.controls[key..field]
                control.center=pcall(function() control.label:SetJustification(1) end)
            end
        end
    end
    button("up",692,540,116,32,T("상위 단계","Up a level"),"up")
    label("empty",372,316,668,14,"mint")
    button("filter",344,540,144,32,"","filter")
    field("manualQty",500,540,168,32,T("보유량 입력","Stock count"))
    button("older",344,540,108,32,T("이전 목표","Prev goal"),"cycleGoal",-1)
    button("newer",456,540,108,32,T("다음 목표","Next goal"),"cycleGoal",1)
    button("unfold",572,540,116,32,T("전체 트리","Full tree"),"unfold")
    button("prev",880,540,48,32,"‹","page",-1)
    label("page",948,546,72,12,"muted")
    button("next",1020,540,48,32,"›","page",1)
    label("message",344,582,724,11,"muted")
    button("slot",344,612,116,32,"","slot")
    button("save",464,612,76,32,T("저장","Save"),"save")
    button("load",544,612,92,32,T("불러오기","Load"),"load")
    label(nil,672,618,400,11,"muted",T("F9 보기    Insert 등록    Home 고정    Esc 닫기","F9 View   Insert Add   Home Pin   Esc Close"))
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

local function picture(key,s,id,x,y)
    local icon=ui.icons[key]
    if x and (x~=icon.x or y and y~=icon.y) then
        icon.y=y or icon.y
        move(icon.slot,x,icon.y)
        move(icon.tile.slot,x,icon.y)
        move(ui.controls[key.."fallback"].slot,x+(icon.size-16)/2,icon.y+(icon.size-20)/2)
        icon.x=x
    end
    if icon.id==id then return end
    icon.id=id
    ui.pending[key]=nil
    icon.image:SetVisibility(1)
    icon.tile.widget:SetVisibility(id and 3 or 1)
    local fallback=""
    if id then
        local ok,bound=pcall(Icons.bind,icon.image,s.data,id,'native')
        if ok and bound then icon.image:SetVisibility(3)
        else
            ui.pending[key]=id
            local name=s.data.names[id] or id
            fallback=name:sub(1,(utf8.offset(name,2) or #name+1)-1)
        end
    end
    put(key.."fallback",fallback)
end

function Panel.loadPending(s)
    local key,id=next(ui.pending)
    if not key or not Icons.advance() then return end
    ui.pending[key]=nil
    local icon=ui.icons[key]
    if icon.id~=id then return end
    local ok,bound=pcall(Icons.bind,icon.image,s.data,id,"fallback")
    if ok and bound then
        icon.image:SetVisibility(3)
        put(key.."fallback","")
    end
end

local function visible(obj,show)
    obj.widget:SetVisibility(show and 3 or 1)
end


local function layout(slot,x,y,w,h)
    move(slot,x,y)
    slot:SetSize({X=w,Y=h})
end

local function drawGraph(s,tree)
    if not tree and ui.graph==false then return end
    if tree then
        local layoutKey=s.page.."|"..table.concat(s.trail,"/").."|"..tostring(s.folded[tree.id])
        if ui.graphPlan==tree.plan and ui.graphKey==layoutKey then return end
        ui.graphPlan,ui.graphKey=tree.plan,layoutKey
    else
        ui.graphPlan=nil
    end
    ui.graph=tree~=nil
    for i,link in ipairs(ui.links) do
        local l=tree and tree.lines[i]
        visible(link,l)
        if l then layout(link.slot,l.x,l.y,l.w,l.h) end
    end
    for i,card in ipairs(ui.cards) do
        local n=tree and tree.nodes[i]
        local root=i==1
        local key="node"..i
        local b=ui.controls[key]
        put(key,"",false,not n)
        visible(card.track,n and n.progress)
        visible(card.fill,n and n.progress and n.progress>0)
        if n then
            local x,y,w,h=n.x,n.y,n.w,n.h
            local name=s.data.names[n.id]
            b.action,b.value=n.action or "noop",n.action=="branch" and n or n.id
            b.x,b.y,b.w,b.h=x,y,w,h
            layout(b.slot,x,y,w,h)
            b.button:SetBackgroundColor(root and C.root or n.branch and C.btn or C.row)
            local actual=s.known and tostring(n.have) or "—"
            local amount=actual.." / "..n.total
            local hint=name.."   "..amount.."   ·   "..n.status
            if n.shared then hint=hint..T("   ·   이 경로 ","   ·   This path ")..n.amount end
            if n.branch then
                hint=hint.."   ·   "..tree.plan.steps[n.id].batches..T("회 제작"," runs")
                if n.action=="branch" then hint=hint..T("   ·   클릭해서 하위 재료 보기","   ·   Click for ingredients") end
            end
            pcall(function() b.button:SetToolTipText(FText(hint)) end)
            layout(card.track.slot,x,y+h-3,w,3)
            if n.progress then layout(card.fill.slot,x,y+h-3,w*n.progress,3) end
            picture(key,s,n.id,root and x+10 or n.cx-23,root and y+8 or y+4)
            local function text(field,value,dy,style)
                local c=ui.controls[key..field]
                local tw=root and w-112 or w-8
                local str=View.fit(value,tw,field=="Count" and 10 or (root and field=="Name" and 15 or 12))
                layout(c.slot,root and x+82 or x+(c.center and 4 or 10),y+dy,tw,26)
                put(key..field,str,style)
            end
            text("Name",name,root and 4 or 50,"ink")
            text("Count",T("확보 ","Held ")..amount,root and 31 or 73,"muted")
            text("State",n.status,root and 50 or 92,n.color)
            local mark=n.action=="branch" and "+" or n.action=="up" and "‹" or n.action=="unfold" and "↶" or n.action=="fold" and (n.collapsed and "+" or "−") or ""
            move(ui.controls[key.."Mark"].slot,x+w-24,y+4)
            put(key.."Mark",mark)
            move(ui.controls[key.."Shared"].slot,x+6,y+6)
            put(key.."Shared",n.shared and T("공통","Shared") or "")
        else
            picture(key,s,nil)
            for _,field in ipairs({"Name","Count","State","Mark","Shared"}) do put(key..field,"") end
        end
    end
end

local function drawRow(i,s,r)
    local row=ui.rows[i]
    visible(row.bg,r.id)
    picture("row"..i,s,r.id)
    local name=ui.controls["cell"..i.."1"]
    move(name.slot,400,187+(i-1)*44)
    local maxWidth=r.goal and 168 or 256
    name.slot:SetSize({X=maxWidth,Y=30})
    local value=View.fit(r[1] or "",maxWidth,12)
    if name.tip~=r[1] then
        name.tip=r[1]
        pcall(function()
            name.label:SetToolTipText(FText(r[1] or ""))
            name.label:SetVisibility(r[1] and 0 or 3)
        end)
    end
    put("cell"..i.."1",value,"ink")
    put("cell"..i.."2",View.fit(r[2] or "",100,12),"ink")
    put("cell"..i.."3",View.fit(r[3] or "",128,12),"ink")
    put("cell"..i.."4",r.action and "" or View.fit(r[4] or "",164,12),r.color or "ink")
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
    ui.controls.unfold.x=cycle and 572 or 344
    move(ui.controls.unfold.slot,ui.controls.unfold.x,540)
    put("unfold",T("전체 트리","Full tree"),false,not (tree and (tree.depth>0 or s.folded[tree.id])))
    put("up",T("상위 단계","Up a level"),false,not (tree and tree.depth>0))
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
    if not tree or not ui.graph then
        for i=1,M.pageSize do drawRow(i,s,view.rows[i] or {}) end
    end
    drawGraph(s,tree)
    put("empty",view.empty)
    ui.fields.manualQty:SetVisibility(s.mode==4 and s.tab==6 and 0 or 1)
    local hint=T("목표 등록 시 자동 저장됩니다 · 다른 작업은 프리셋으로 보관하세요", "Goals save automatically. Use presets to keep other plans.")
    if s.tab==6 then hint=s.mode==4 and T("위에 보유량을 적고 해당 재료의 입력을 누르세요", "Enter a stock count above, then click Set on a row.") or T("우측 상단 재고 버튼으로 가방, 총량, 직접 입력을 전환하세요", "Use the stock button above to switch sources.")
    elseif tree then
        if tree.depth>0 then
            local path={s.data.names[tree.id]}
            for _,id in ipairs(s.trail) do path[#path+1]=s.data.names[id] end
            hint=table.concat(path,"  >  ")
        else
            hint=T("+ 부품 클릭으로 하위 재료 보기   ·   공통 부품의 부족량은 목표 전체 기준입니다",
                "Click + to inspect a part. Shared shortages cover this goal once.")
        end
    elseif s.combined then hint=T("합산 중 · 왼쪽에서 선택한 수량은 등록 또는 수정 후 반영됩니다", "Combined view · add or update the selected item to apply changes.") end
    put("message",View.fit(s.message~="" and s.message or hint,724,11),s.message~="" and "gold" or "muted")
end


-- Palworld's CommonUI shortcut routing is separate from UMG's UI-only mode.
-- Release only this mod's named flag, never reset another menu's input guards.
local function setMenuInput(enabled)
    local lib=StaticFindObject("/Script/Pal.Default__PalUIUtility")
    assert(valid(lib),"PalUIUtility unavailable")
    lib:SetEnableCommonUIInput(ui.player,FName("PalCraftPlanner"),enabled)
end

local function acquireInput()
    local p=ui.player
    -- Ignore counters stack. Add exactly one lock of our own and balance it on close.
    ui.look=pcall(function() p:SetIgnoreLookInput(true) end)
    local ok,err=pcall(setMenuInput,false)
    ui.menuGuard=ok
    if not ok then print("[PalCraftPlanner] Menu input guard unavailable: "..tostring(err).."\n") end
    if ui.hadCursor then return end
    ui.cursor=true
    p.bShowMouseCursor=true
    local lib=StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    if valid(lib) then
        ui.input=lib
        local focus=ui.host
        if not pcall(function() focus:SetIsFocusable(true) end) then focus=ui.controls.close.button end
        if pcall(function() lib:SetInputMode_UIOnlyEx(p,focus,0,true) end) then return end
        pcall(function() lib:SetInputMode_GameAndUIEx(p,focus,0,false,true) end)
    end
    ui.move=pcall(function() p:SetIgnoreMoveInput(true) end)
end

local function releaseInput()
    local p=ui.player
    if not valid(p) then return end
    if ui.look then pcall(function() p:SetIgnoreLookInput(false) end) end
    if ui.move then pcall(function() p:SetIgnoreMoveInput(false) end) end
    if ui.cursor then
        if valid(ui.input) then pcall(function() ui.input:SetInputMode_GameOnly(p,true) end) end
        p.bShowMouseCursor=false
    end
end

function Panel.beginEscape()
    ui.host:SetVisibility(1)
    ui.escapeTicks,ui.upTicks=0,0
end

-- Wait through the dispatching frame, including when UI-only input hides
-- the key from PlayerInput. A stale key after focus loss must not trap input.
function Panel.escapeFinished()
    ui.escapeTicks=ui.escapeTicks+1
    local ok,down=pcall(function()
        return ui.player:IsInputKeyDown({KeyName=FName("Escape")})
    end)
    ui.upTicks=ok and down and 0 or ui.upTicks+1
    return ui.upTicks>=3 or ui.escapeTicks>=40
end

function Panel.close()
    if not ui then return end
    if not ui.hud then pcall(releaseInput) end
    if ui.menuGuard and valid(ui.player) then
        local ok,err=pcall(setMenuInput,true)
        if not ok then print("[PalCraftPlanner] Menu input restore failed: "..tostring(err).."\n") end
    end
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
        ui.layout=StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
        local ok,err=pcall(acquireInput)
        if not ok then print("[PalCraftPlanner] Cursor: "..tostring(err).."\n") end
    end
    print("[PalCraftPlanner] "..(hud and "HUD" or "Panel").." opened\n")
end

-- Viewport coordinates are DPI scaled. Avoid a native call for every button.
local function pointer()
    local lib=ui.layout
    if ui.frame%20==1 then
        local screen=lib:GetViewportSize(ui.player)
        local dpi=lib:GetViewportScale(ui.player)
        assert(dpi>0 and screen.X>0 and screen.Y>0)
        ui.left,ui.top,ui.dpi=screen.X/(2*dpi)-545,screen.Y/(2*dpi)-327,dpi
    end
    local pos=lib:GetMousePositionOnViewport(ui.player)
    return pos.X-ui.left,pos.Y-ui.top,pos.X/ui.dpi-ui.left,pos.Y/ui.dpi-ui.top
end

local function nearButton(b,x,y)
    return x>=b.x-2 and x<=b.x+b.w+2 and y>=b.y-2 and y<=b.y+b.h+2
end

function Panel.poll(s)
    if ui.hud then return end
    ui.frame=(ui.frame or 0)+1
    if ui.cursor and ui.frame%4==1 and not ui.player.bShowMouseCursor then
        ui.player.bShowMouseCursor=true
    end
    local x,y,scaledX,scaledY
    if ui.layout then
        local ok,px,py,sx,sy=pcall(pointer)
        if ok then x,y,scaledX,scaledY=px,py,sx,sy else ui.layout=nil end
    end
    if not x or ui.frame%3==1 then
        local query=fieldValue("search")
        if query~=s.query then return "search",query end
        local n=fieldValue("quantity")
        if n~=tostring(s.qty) and n:match("^%d+$") and tonumber(n)>0 and tonumber(n)<=Plan.limit then
            return "quantity",n
        end
    end
    for _,b in ipairs(ui.buttons) do
        if not b.hidden and b.action~="noop" and (b.down or not x or nearButton(b,x,y) or
            (ui.dpi~=1 and nearButton(b,scaledX,scaledY))) then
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
                local n=b.action=="add" and fieldValue("quantity")
                if n and n~=tostring(s.qty) then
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
