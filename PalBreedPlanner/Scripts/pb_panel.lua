local C,M,Live=require("pb_calc"),require("pb_model"),require("pb_live")
local Panel={}
local ui
local function valid(o) return o and o:IsValid() end
local function color(r,g,b) return {R=r,G=g,B=b,A=1} end
local colors={
    base=color(.009,.014,.023),side=color(.016,.026,.040),row=color(.024,.039,.057),
    line=color(.13,.24,.29),button=color(.052,.087,.121),active=color(.012,.176,.167),
    ink=color(.91,.97,1),muted=color(.51,.64,.74),mint=color(.21,.95,.74),
    amber=color(1,.69,.25),male=color(.36,.74,1),female=color(1,.56,.52)
}
local function paint(w,c) w:SetColorAndOpacity({SpecifiedColor=colors[c],ColorUseRule=0}) end
local function setText(w,t) w:SetText(FText(tostring(t))) end
local function build(player)
    local classes={}
    local function make(class,outer)
        local kind=classes[class] or StaticFindObject("/Script/UMG."..class)
        assert(valid(kind),"missing UMG."..class)
        classes[class]=kind
        local w=StaticConstructObject(kind,outer)
        assert(valid(w),"failed to create UMG."..class)
        return w
    end
    local host=make("UserWidget",player)
    local tree=make("WidgetTree",host)
    host.WidgetTree=tree
    local root=make("CanvasPanel",tree)
    tree.RootWidget=root
    local u={host=host,player=player,widgets={},buttons={},pending={},images={},frame=0}
    local function place(w,x,y,width,height)
        local slot=root:AddChildToCanvas(w)
        local center={X=.5,Y=.5}
        slot:SetAnchors({Minimum=center,Maximum=center})
        slot:SetPosition({X=x-552,Y=y-330})
        slot:SetSize({X=width,Y=height})
    end
    local function rect(x,y,w,h,c)
        local b=make("Border",tree)
        b:SetBrushColor(colors[c])
        b:SetVisibility(3)
        place(b,x,y,w,h)
    end
    local function label(key,x,y,w,size,c,text)
        local t=make("TextBlock",tree)
        t.Font.Size=size
        paint(t,c or "ink")
        t:SetVisibility(3)
        if text then setText(t,text) end
        place(t,x,y,w,32)
        if key then u.widgets[key]={label=t} end
    end
    local function button(key,x,y,w,h,title,action,value)
        local b=make("Button",tree)
        local t=make("TextBlock",tree)
        t.Font.Size=12
        paint(t,"ink")
        setText(t,title)
        b:SetContent(t)
        b:SetBackgroundColor(colors.button)
        place(b,x,y,w,h)
        local item={key=key,label=t,button=b,action=action,value=value,x=x,y=y,w=w,h=h}
        u.buttons[#u.buttons+1]=item
        u.widgets[key]=item
    end
    local function image(key,x,y,size)
        local img=make("Image",tree)
        img:SetVisibility(1)
        place(img,x,y,size,size)
        label(key.."Alt",x+2,y+size//2-10,size,10,"muted")
        u.images[key]={widget=img}
    end

    rect(0,0,1104,660,"base")
    rect(0,0,316,660,"side")
    label(nil,18,15,180,18,"ink","교배 계산기")
    label("owned",188,22,116,11,"mint")
    u.search=make("EditableTextBox",tree)
    u.search:SetHintText(FText("팰 이름 또는 도감 번호 검색"))
    place(u.search,16,58,240,36)
    button("clear",260,58,40,36,"×","search","")
    button("only",16,102,124,32,"","only")
    button("listPrev",148,102,38,32,"‹","list",-1)
    label("listPage",198,109,64,11,"muted")
    button("listNext",262,102,38,32,"›","list",1)
    for i=1,M.listSize do
        local y=144+(i-1)*49
        button("pick"..i,12,y,206,46,"","pick")
        image("left"..i,18,y+4,38)
        label("name"..i,64,y+3,154,12,"ink")
        label("number"..i,64,y+26,154,9,"muted")
        button("male"..i,222,y,38,46,"수","male")
        button("female"..i,264,y,38,46,"암","female")
    end
    label("empty",32,306,260,12,"muted")
    rect(16,542,284,1,"line")
    button("scan",16,554,178,36,"","scan")
    button("reset",198,554,102,36,"표시 지우기","reset")
    label(nil,16,602,292,11,"muted","수 · 암 버튼으로 보유 성별을 표시하세요")
    label(nil,16,628,288,10,"muted","표시는 현재 게임 세션에만 유지됩니다")

    for i,title in ipairs({"부모 찾기","자식 예측","교배 경로"}) do
        button("tab"..i,340+(i-1)*144,16,140,40,title,"tab",i)
    end
    button("back",824,16,132,40,"이전 목표","back")
    button("close",964,16,116,40,"닫기   Esc","close")
    label("subtitle",340,68,740,12,"muted")
    -- The child stays above its two parents in every mode.
    rect(709,178,2,18,"line")
    rect(518,195,385,2,"line")
    rect(518,196,2,16,"line")
    rect(901,196,2,16,"line")
    button("child",555,100,310,80,"","child")
    image("childIcon",566,108,64)
    label("childName",644,111,218,17,"ink")
    label("childInfo",644,148,218,10,"mint")
    for j,x in ipairs({354,737}) do
        button("parent"..j,x,212,330,74,"","parent",j)
        image("hero"..j,x+10,219,60)
        label("sex"..j,x+82,222,226,11,j==1 and "male" or "female")
        label("parentName"..j,x+82,247,228,15,"ink")
    end
    label(nil,701,233,32,18,"muted","×")
    label("heading",340,309,485,13,"ink")
    button("lock",810,300,126,36,"부모 지정","lock")
    button("swap",810,300,126,36,"성별 바꾸기","swap")
    button("ready",944,300,136,36,"","ready")
    for i=1,M.pageSize do
        local y=348+(i-1)*54
        local key="pair"..i
        button(key,340,y,740,50,"","select")
        image(key.."A",350,y+4,42)
        label(key.."Left",402,y+13,185,12,"ink")
        label(key.."Op",589,y+11,32,14,"muted")
        image(key.."B",628,y+4,42)
        label(key.."Right",680,y+13,180,12,"ink")
        label(key.."State",875,y+13,202,11,"mint")
    end
    label("problem",360,424,696,13,"amber")
    label("hint",340,583,540,11,"muted")
    button("prev",892,574,48,36,"‹","page",-1)
    label("page",955,582,72,12,"muted")
    button("next",1032,574,48,36,"›","page",1)
    label("note",340,626,740,11,"muted")
    return u
end

local function put(key,text,style,hide)
    local item=ui.widgets[key]
    local token=tostring(text).."|"..tostring(style).."|"..tostring(hide)
    if token==item.token then return end
    item.token=token
    if item.button then
        item.hidden=hide
        item.button:SetVisibility(hide and 1 or 0)
        item.button:SetBackgroundColor(colors[style or "button"])
    else paint(item.label,style or "ink") end
    setText(item.label,text)
end

local function picture(key,id)
    local entry=ui.images[key]
    if entry.id==id then return end
    entry.id=id
    entry.widget:SetVisibility(1)
    ui.pending[key]=id
    local no=id and C.pals[id].no or ""
    put(key.."Alt",#no<=4 and no or "EX","muted")
end

local function loadPicture()
    local key,id=next(ui.pending)
    if not key then return end
    ui.pending[key]=nil
    local img=ui.images[key]
    if img.id~=id then return end
    local ok,loaded=pcall(Live.picture,img.widget,id)
    if ok and loaded then
        img.widget:SetVisibility(3)
        put(key.."Alt","")
    end
end

local function updateList(s,current)
    local count=0
    for _ in pairs(s.owned) do count=count+1 end
    put("owned","보유 "..count.."종","mint")
    if ui.search:GetText():ToString()~=s.query then setText(ui.search,s.query) end
    put("only",s.only and "보유 팰만" or "전체  ·  "..#s.matches,s.only and "active" or "button")
    put("listPage",s.listPage.." / "..s.listPages,"muted")
    put("empty",#s.matches==0 and (s.only and "일치하는 보유 팰이 없습니다" or "검색 결과가 없습니다") or "","muted")
    local selected=s.tab==2 and (s.side==1 and current.m or current.f) or s.goal
    for i=1,M.listSize do
        local id=s.matches[(s.listPage-1)*M.listSize+i]
        local p=id and C.pals[id]
        for _,stem in ipairs({"pick","male","female"}) do ui.widgets[stem..i].value=id end
        put("pick"..i,"",id==selected and "active" or "row",not id)
        picture("left"..i,id)
        put("name"..i,p and p.name or "")
        put("number"..i,p and "No. "..p.no or "","muted")
        put("male"..i,"수",C.has(s.owned,id,1) and "active" or "button",not id)
        put("female"..i,"암",C.has(s.owned,id,2) and "active" or "button",not id)
    end
    put("scan",s.scan and "상자 읽기 취소" or "팰 상자에서 추가")
    put("reset",s.confirm and "지우기 확인" or "표시 지우기")
end

local function updatePair(s,r)
    local p=r.c and C.pals[r.c]
    put("child","","active")
    ui.widgets.child.action=s.tab~=1 and p and "child" or "noop"
    picture("childIcon",r.c)
    put("childName",p and p.name or "결과 없음")
    put("childInfo",p and ("No. "..p.no.."   수 "..math.floor(p.male+.5).."%   암 "..(100-p.male).."%") or "부모를 확인하세요","mint")
    for sex=1,2 do
        local id=sex==1 and r.m or r.f
        local parent=id and C.pals[id]
        local selected=s.tab==2 and sex==s.side
        put("parent"..sex,"",selected and "active" or "row")
        picture("hero"..sex,id)
        local title=sex==1 and "수컷" or "암컷"
        if selected then title=title.." 선택 중"
        elseif id and C.has(s.owned,id,sex) then title=title.."   ·   보유" end
        put("sex"..sex,title,sex==1 and "male" or "female")
        put("parentName"..sex,parent and parent.name or "—")
    end
end

local function updateRows(s)
    local forward,route=s.tab==2,s.tab==3
    for i=1,M.pageSize do
        local index=(s.page-1)*M.pageSize+i
        local r=s.rows[index]
        local key="pair"..i
        ui.widgets[key].value=index
        local chosen=forward and r and s.f==r.f or not forward and index==s.selected
        put(key,"",chosen and "active" or "row",not r)
        local left=r and (forward and r.f or r.m)
        local right=r and (forward and r.c or r.f)
        picture(key.."A",left)
        picture(key.."B",right)
        put(key.."Left",left and (route and index..". " or "")..C.pals[left].name or "")
        put(key.."Right",right and C.pals[right].name or "")
        put(key.."Op",r and (forward and "→" or "×") or "","muted")
        local status,ink="","muted"
        if r then
            if route then
                local sex=({[0]="목표","수컷","암컷"})[r.sex]
                status="→ "..C.pals[r.c].name.." · "..sex
                ink=r.sex==0 and "mint" or "ink"
            elseif forward then
                status=C.has(s.owned,r.f,2) and "암컷 보유" or "암컷 미표시"
            else
                status=(r.fixed and "성별 고정   " or "")..(r.score==2 and "둘 다 보유" or "보유 "..r.score.." / 2")
                ink=r.score==2 and "mint" or r.fixed and "amber" or "muted"
            end
        end
        put(key.."State",status,ink)
    end
end

function Panel.update(s)
    local r=M.current(s)
    updateList(s,r)
    updatePair(s,r)
    updateRows(s)
    local forward,route=s.tab==2,s.tab==3
    for i,name in ipairs({"부모 찾기","자식 예측","교배 경로"}) do
        put("tab"..i,name,s.tab==i and "active" or "button")
    end
    put("back","이전 목표",nil,forward or #s.history==0)
    put("swap","성별 바꾸기",nil,not forward)
    put("lock",s.locked and "지정 해제" or s.choosing and "선택 취소" or "부모 지정",s.choosing and "active" or "button",s.tab~=1)
    put("ready",s.ready and "전체 조합 보기" or (forward and "보유 암컷만" or "보유 조합만"),s.ready and "active" or "button",route)
    local goal=C.pals[s.goal].name
    local sub,heading,hint
    if route then
        sub="목표   "..goal.."     /     보유 팰에서 출발하는 최소 세대 경로"
        local last=s.rows[#s.rows]
        heading=last and ("총 "..last.gen.."세대   ·   교배 "..#s.rows.."단계   ·   현재 "..s.selected.."단계") or "교배 순서"
        hint="왼쪽이 수컷, 오른쪽이 암컷입니다. 표시된 성별의 자식을 남기세요."
    elseif forward then
        sub="부모 칸을 누르고 왼쪽에서 팰을 고르세요. 수컷과 암컷을 바꿔 비교할 수 있습니다."
        heading=C.pals[s.m].name.." 수컷과 교배할 암컷   →   예상 자식"
        hint="위쪽 자식 칸을 클릭하면 해당 팰의 부모 조합을 봅니다."
    else
        sub="왼쪽에서 목표 팰을 고르세요. 아래 조합을 누르면 부모가 바뀝니다."
        if s.choosing then sub="왼쪽에서 부모 한 마리를 지정하세요. 목표 "..goal.."에 맞는 짝만 표시합니다."
        elseif s.locked then sub="지정한 부모   "..C.pals[s.locked].name.."     /     이 팰이 포함된 조합만 표시합니다." end
        heading=goal.."의 부모 조합   ·   "..#s.rows.."개"
        hint="왼쪽은 수컷, 오른쪽은 암컷입니다. 부모 칸을 눌러 한 세대 더 거슬러 올라갑니다."
    end
    put("subtitle",sub,s.choosing and "mint" or "muted")
    put("heading",heading)
    put("hint",hint,"muted")
    put("problem",s.job and "교배 경로를 찾고 있습니다…" or s.problem or "","amber")
    put("prev","‹",nil,s.pages<=1)
    put("next","›",nil,s.pages<=1)
    put("page",s.pages>1 and s.page.." / "..s.pages or "","muted")
    put("note",s.note or "일반 교배 기준   ·   돌연변이와 특수 아이템 효과 제외     /     F10 열기 · 닫기",s.note and "amber" or "muted")
end
-- Palworld's CommonUI shortcut routing is separate from UMG's UI-only mode.
-- Release only this mod's named flag, never reset another menu's input guards.
local function setMenuInput(enabled)
    local lib=StaticFindObject("/Script/Pal.Default__PalUIUtility")
    assert(valid(lib),"PalUIUtility unavailable")
    lib:SetEnableCommonUIInput(ui.player,FName("PalBreedPlanner"),enabled)
end

local function acquireInput()
    local p=ui.player
    -- Ignore counters stack. Add exactly one lock of our own and balance it on close.
    ui.look=pcall(function() p:SetIgnoreLookInput(true) end)
    local ok,err=pcall(setMenuInput,false)
    ui.menuGuard=ok
    if not ok then print("[PalBreedPlanner] Menu input guard unavailable: "..tostring(err).."\n") end
    if ui.hadCursor then return end
    ui.cursor=true
    p.bShowMouseCursor=true
    local lib=StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    if valid(lib) then
        ui.input=lib
        local focus=ui.host
        if not pcall(function() focus:SetIsFocusable(true) end) then focus=ui.widgets.close.button end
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
    pcall(releaseInput)
    if ui.menuGuard and valid(ui.player) then
        local ok,err=pcall(setMenuInput,true)
        if not ok then print("[PalBreedPlanner] Menu input restore failed: "..tostring(err).."\n") end
    end
    local host=ui.host
    ui=nil
    if valid(host) and host:IsInViewport() then host:RemoveFromParent() end
end
function Panel.alive()
    return ui and valid(ui.player) and valid(ui.host) and ui.host:IsInViewport()
end


function Panel.open(s,player)
    ui=build(player)
    ui.hadCursor=player.bShowMouseCursor
    Panel.update(s)
    ui.host:SetVisibility(4)
    ui.host:AddToViewport(110)
    assert(ui.host:IsInViewport(),"Panel not mounted")
    ui.layout=StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
    acquireInput()
end

-- Viewport coordinates are DPI scaled. Avoid a native call for every button.
local function pointer()
    local lib=ui.layout
    if ui.frame%20==1 then
        local screen=lib:GetViewportSize(ui.player)
        local dpi=lib:GetViewportScale(ui.player)
        assert(dpi>0 and screen.X>0 and screen.Y>0)
        ui.left,ui.top,ui.dpi=screen.X/(2*dpi)-552,screen.Y/(2*dpi)-330,dpi
    end
    local pos=lib:GetMousePositionOnViewport(ui.player)
    return pos.X-ui.left,pos.Y-ui.top,pos.X/ui.dpi-ui.left,pos.Y/ui.dpi-ui.top
end

local function nearButton(b,x,y)
    return x>=b.x-2 and x<=b.x+b.w+2 and y>=b.y-2 and y<=b.y+b.h+2
end


function Panel.poll(s)
    ui.frame=ui.frame+1
    if ui.cursor and ui.frame%4==1 and not ui.player.bShowMouseCursor then
        ui.player.bShowMouseCursor=true
    end
    loadPicture()
    if ui.frame%3==1 then
        local query=ui.search:GetText():ToString()
        if query~=s.query then return "search",query end
    end
    local x,y,scaledX,scaledY
    if ui.layout then
        local ok,px,py,sx,sy=pcall(pointer)
        if ok then x,y,scaledX,scaledY=px,py,sx,sy else ui.layout=nil end
    end
    for _,b in ipairs(ui.buttons) do
        if not b.hidden and b.action~="noop" and (b.down or not x or nearButton(b,x,y) or
            (ui.dpi~=1 and nearButton(b,scaledX,scaledY))) then
            local down=b.button:IsPressed()
            local clicked=b.down and not down and b.button:IsHovered()
            b.down=down
            if clicked then return b.action,b.value end
        else b.down=false end
    end
end
return Panel
