local TreeView=require("pb_tree_view")
local T=require("pb_traits")
local tabs={"부모 찾기","자식 예측","교배 경로","패시브 유전"}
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
    local u={host=host,player=player,widgets={},buttons={},pending={},images={},cache={},hits=0,misses=0,frame=0}
    u.normal,u.tree={keys={},images={},lines={}},{keys={},images={},lines={}}
    local section
    local function remember(key)
        if section and key then section.keys[#section.keys+1]=key end
    end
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
        if section==u.normal then section.lines[#section.lines+1]=b end
        return b
    end
    local function label(key,x,y,w,size,c,text)
        remember(key)
        local t=make("TextBlock",tree)
        t.Font.Size=size
        paint(t,c or "ink")
        t:SetVisibility(3)
        if text then setText(t,text) end
        place(t,x,y,w,32)
        if key then u.widgets[key]={label=t,text=text,style=c or "ink"} end
    end
    local function button(key,x,y,w,h,title,action,value)
        remember(key)
        local b=make("Button",tree)
        local t=make("TextBlock",tree)
        t.Font.Size=12
        paint(t,"ink")
        setText(t,title)
        b:SetContent(t)
        b:SetBackgroundColor(colors.button)
        place(b,x,y,w,h)
        local item={text=title,style="button",hidden=false,key=key,label=t,button=b,action=action,value=value,x=x,y=y,w=w,h=h}
        u.buttons[#u.buttons+1]=item
        u.widgets[key]=item
    end
    local function image(key,x,y,size)
        if section then section.images[#section.images+1]=key end
        local img=make("Image",tree)
        img:SetVisibility(1)
        place(img,x,y,size,size)
        label(key.."Alt",x+2,y+size//2-10,size,10,"muted")
        u.images[key]={widget=img}
    end

    rect(0,0,1104,660,"base")
    rect(0,0,316,660,"side")
    label("leftTitle",18,15,180,18,"ink","교배 계산기")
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
    label("help1",16,602,292,11,"muted","수 · 암 버튼으로 보유 성별을 표시하세요")
    label("help2",16,628,288,10,"muted","표시는 현재 게임 세션에만 유지됩니다")

    for i,title in ipairs(tabs) do
        button("tab"..i,340+(i-1)*119,16,114,40,title,"tab",i)
    end
    button("back",824,16,132,40,"이전 목표","back")
    button("close",964,16,116,40,"닫기   Esc","close")
    function u.buildNormal()
        u.buildNormal=nil
        section=u.normal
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
        label("cross",701,233,32,18,"muted","×")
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
        section=nil
    end
    label("note",340,626,740,11,"muted")
    u.passiveKeys={}
    local function traitButton(key,x,y,w,h,action,value)
        button(key,x,y,w,h,"",action,value)
        u.passiveKeys[#u.passiveKeys+1]=key
    end
    local function traitText(key,x,y,w,size)
        label(key,x,y,w,size)
        u.passiveKeys[#u.passiveKeys+1]=key
    end
    function u.buildSkills()
        u.buildSkills=nil
        for i=1,M.listSize do
            traitButton("skill"..i,12,144+(i-1)*49,290,46,"skill")
        end
        section=nil
    end
    function u.buildEditor()
        u.buildEditor=nil
        for row=1,3 do
            local y=303+(row-1)*43
            traitButton("focus"..row,340,y,100,37,"focus",row)
            for col=1,4 do
                traitButton("slot"..row..col,446+(col-1)*160,y,154,37,"slot",{row,col})
            end
        end
        traitButton("copy",824,16,132,40,"copy")
        traitText("summary",340,444,730,11)
        for i,x in ipairs({340,720}) do
            traitText("cake"..i,x,479,155,14)
            traitText("chance"..i,x+164,470,186,21)
            traitText("odds"..i,x,514,364,11)
        end
        traitButton("clean",340,554,176,42,"clean")
        traitButton("mutation",522,554,176,42,"mutation")
        traitButton("recommend",704,554,226,42,"recommend")
        traitButton("register",936,554,144,42,"register")
        section=nil
    end
    function u.buildTree()
        u.buildTree=nil
        section=u.tree
        TreeView.build(u,label,button,image,rect)
        section=nil
    end
    return u
end

local function put(key,text,style,hide)
    local item=ui.widgets[key]
    if item.button then
        hide=hide==true
        if item.hidden~=hide then
            item.hidden=hide
            item.button:SetVisibility(hide and 1 or 0)
        end
        if hide then return end
        style=style or "button"
        if style~=item.style then item.button:SetBackgroundColor(colors[style]) end
    else
        style=style or "ink"
        if style~=item.style then paint(item.label,style) end
    end
    item.style=style
    if item.text~=text then
        setText(item.label,text)
        item.text=text
    end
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
    local queue=ui.pending
    local key=queue.branch1Icon and "branch1Icon" or queue.branch2Icon and "branch2Icon" or queue.branch3Icon and "branch3Icon" or queue.childIcon and "childIcon" or queue.hero1 and "hero1" or queue.hero2 and "hero2" or next(queue)
    local id=queue[key]
    if not key then return end
    ui.pending[key]=nil
    local img=ui.images[key]
    if img.id~=id then return end
    local ok,loaded=pcall(Live.picture,img.widget,id,ui.cache)
    if ok and loaded then
        img.widget:SetVisibility(3)
        put(key.."Alt","")
        ui.hits=ui.hits+1
        if ui.hits==1 then print("[PalBreedPlanner] Icon loaded: "..C.pals[id].key.."\n") end
    else
        ui.misses=ui.misses+1
        if ui.misses==1 then print("[PalBreedPlanner] Icon unavailable: "..C.pals[id].key.." "..tostring(loaded).."\n") end
    end
end

local groups={[0]="유전 전용","일반","상급","돌연변이"}
local rows={"수컷","암컷","목표"}
local function tooltip(key,skill)
    local item=ui.widgets[key]
    if item.tip==skill then return end
    item.tip=skill
    local text=skill and (skill.name.."  ·  "..groups[skill.group].."\n"..skill.desc) or ""
    pcall(function() item.button:SetToolTipText(FText(text)) end)
end

function Panel.scanProgress(s)
    put("scan",s.scan and ("중단   "..math.floor(100*s.scan.next/s.scan.total).."%") or (s.tab==3 and "보유 팰 확인" or "팰 상자에서 추가"))
end

local function updateList(s,current)
    local editing,e=s.tab==4 or s.treeEdit==true,s.editor
    local count=0
    for _ in pairs(s.owned) do count=count+1 end
    put("leftTitle",editing and "패시브 선택" or "교배 계산기")
    put("owned",editing and (rows[e.focus].."   "..#e.lists[e.focus].." / 4") or "보유 "..count.."종","mint")
    if ui.editing~=editing then
        ui.search:SetHintText(FText(editing and "패시브 이름 검색" or "팰 이름 또는 도감 번호 검색"))
        ui.editing=editing
    end
    if ui.search:GetText():ToString()~=s.query then setText(ui.search,s.query) end
    if editing then
        put("only",(groups[e.filter-1] or "전체").."  ·  "..#s.matches,e.filter>0 and "active" or "button")
    else
        put("only",s.only and "보유 팰만" or "전체  ·  "..#s.matches,s.only and "active" or "button")
    end
    put("listPage",s.listPage.." / "..s.listPages,"muted")
    put("empty",#s.matches==0 and (not editing and s.only and "일치하는 보유 팰이 없습니다" or "검색 결과가 없습니다") or "","muted")
    local selected=s.tab==2 and (s.side==1 and current.m or current.f) or s.goal
    for i=1,M.listSize do
        local id=s.matches[(s.listPage-1)*M.listSize+i]
        if editing then
            local key="skill"..i
            local p=T.skills[id]
            ui.widgets[key].value=id
            local active=false
            for _,v in ipairs(e.lists[e.focus]) do if v==id then active=true break end end
            local caption=p and (p.name.."     ·     "..groups[p.group]) or ""
            if p and s.treeEdit and s.donors then
                caption=p.name.."    ·    보유 "..(s.donors[id] or 0).."마리"
            end
            put(key,caption,active and "active" or "row",not p)
            tooltip(key,p)
            id=nil
        end
        local p=id and C.pals[id]
        for _,stem in ipairs({"pick","male","female"}) do ui.widgets[stem..i].value=id end
        put("pick"..i,"",id==selected and "active" or "row",not id)
        picture("left"..i,id)
        put("name"..i,p and p.name or "")
        put("number"..i,p and "No. "..p.no or "","muted")
        put("male"..i,"수",C.has(s.owned,id,1) and "active" or "button",not id)
        put("female"..i,"암",C.has(s.owned,id,2) and "active" or "button",not id)
    end
    Panel.scanProgress(s)
    put("reset",editing and rows[e.focus].." 비우기" or s.confirm and "지우기 확인" or "표시 지우기")
    put("help1",s.tab==3 and not editing and "목표 설정 시 보유 팰을 자동 확인합니다" or editing and "목록에서 추가하고 슬롯을 눌러 빼세요" or "수 · 암 버튼으로 보유 성별을 표시하세요","muted")
    put("help2",editing and "효과는 마우스를 올려 확인하세요" or "표시는 현재 게임 세션에만 유지됩니다","muted")
end

local function updatePair(s,r)
    put("cross","×","muted")
    local p=r.c and C.pals[r.c]
    put("child","","active")
    ui.widgets.child.action=s.tab~=1 and p and "child" or "noop"
    picture("childIcon",r.c)
    put("childName",p and p.name or "결과 없음")
    if s.tab~=4 then
        put("childInfo",p and ("No. "..p.no.."   수 "..math.floor(p.male+.5).."%   암 "..(100-p.male).."%") or "부모를 확인하세요","mint")
    else
        ui.widgets.child.action="child"
        put("childInfo",s.editor.mutation and "일반 교배 시의 자식" or "목표 패시브   "..#s.editor.lists[3].." / 4","mint")
    end
    for sex=1,2 do
        local id=sex==1 and r.m or r.f
        local parent=id and C.pals[id]
        local selected=s.tab==2 and sex==s.side
        put("parent"..sex,"",selected and "active" or "row")
        picture("hero"..sex,id)
        local title=sex==1 and "수컷" or "암컷"
        if s.tab==4 then
            local selectedPal=s.editor.selected[sex]
            local group=s.editor.box[sex][id]
            title=title.."   ·   "..(selectedPal and Live.location(selectedPal) or "직접 입력")
            if group then title=title.."   ("..(selectedPal and selectedPal.index or 0).."/"..#group..")" end
        elseif selected then title=title.." 선택 중"
        elseif id and C.has(s.owned,id,sex) then title=title.."   ·   보유" end
        put("sex"..sex,title,sex==1 and "male" or "female")
        put("parentName"..sex,parent and parent.name or "—")
    end
end

local function updateRows(s)
    local forward=s.tab==2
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
        put(key.."Left",left and C.pals[left].name or "")
        put(key.."Right",right and C.pals[right].name or "")
        put(key.."Op",r and (forward and "→" or "×") or "","muted")
        local status,ink="","muted"
        if r then
            if forward then
                status=C.has(s.owned,r.f,2) and "암컷 보유" or "암컷 미표시"
            else
                status=(r.fixed and "성별 고정   " or "")..(r.score==2 and "둘 다 보유" or "보유 "..r.score.." / 2")
                ink=r.score==2 and "mint" or r.fixed and "amber" or "muted"
            end
        end
        put(key.."State",status,ink)
    end
end

local function updateTraits(s)
    local e=s.editor
    local r,goal=e.result,e.lists[3]
    local empty=#goal==0
    put("copy","부모 → 목표")
    put("subtitle","편집할 행을 고르고 왼쪽에서 추가하세요. 부모 카드를 누르면 상자 개체를 바꿉니다.","muted")
    for _,key in ipairs({"heading","hint","problem","page"}) do put(key,"") end
    for _,key in ipairs({"prev","next"}) do put(key,"",nil,true) end
    local _,seen=T.union(e.lists[1],e.lists[2])
    for i,l in ipairs(e.lists) do
        put("focus"..i,rows[i].."  "..#l.."/4",e.focus==i and "active" or "button")
        for j=1,4 do
            local key="slot"..i..j
            local id=l[j]
            local p=T.skills[id]
            local covered=i==3 and seen[id]
            put(key,p and p.name or "＋",covered and "active" or p and "button" or "row")
            tooltip(key,p)
        end
    end
    local message=empty and "목표가 비어 있어 패시브가 하나도 없는 자식의 확률을 표시합니다."
        or ("부모 중복 제외 "..r.n.."개    /    목표 "..(#goal-r.missing).."개 일치    /    부모에게 없는 목표 "..r.missing.."개")
    local invalid=not e.pair.c or not e.pair.m or not e.pair.f
    if invalid then message="부모 조합이 없습니다. 자식 예측에서 부모를 선택하세요." end
    put("summary",message,(invalid or r.missing>0) and "amber" or "muted")
    for i,name in ipairs({"일반 케이크","특제 케이크"}) do
        local a=r[i]
        local chance=(e.clean or empty) and a.clean or a.any
        local direct=e.mutation and "돌연변이 조건" or empty and "무패시브" or "직접 유전 "..T.percent(a.direct)
        put("cake"..i,name)
        put("chance"..i,invalid and "—" or T.percent(chance),"mint")
        put("odds"..i,invalid and "" or direct.."    ·    10회 내 성공 "..T.percent(1-(1-chance)^10),"muted")
    end
    put("clean",empty and "무패시브" or e.clean and "목표만 남기기" or "목표 모두 포함",e.clean and "active" or "button")
    ui.widgets.clean.action=empty and "noop" or "clean"
    put("mutation",e.mutation and "돌연변이 알 가정" or "일반 알",e.mutation and "active" or "button")
    local label=e.best and ("다음 추천   "..e.index.." / "..#e.best) or "상자에서 부모 추천"
    put("recommend",e.job and "추천 계산 중  ·  취소" or label,"active")
    put("register",e.focus==3 and "부모 등록" or rows[e.focus].." 등록 / 해제")
    local note=e.mutation and "돌연변이 알 기준 추정치입니다. 위 자식과 종이 달라질 수 있습니다."
        or "큰 숫자는 무작위 추가를 포함한 추정치입니다. 직접 유전은 목표 외 패시브를 허용합니다."
    put("note",s.note or note,s.note and "amber" or "muted")
end

local function hideSection(section)
    for _,key in ipairs(section.keys) do put(key,"",nil,true) end
    for _,key in ipairs(section.images) do picture(key,nil) end
end

function Panel.update(s)
    local tree=s.tab==3
    if tree then
        if ui.buildTree then ui.buildTree() end
    elseif ui.buildNormal then ui.buildNormal() end
    if (s.tab==4 or s.treeEdit) and ui.buildSkills then ui.buildSkills() end
    if s.tab==4 and ui.buildEditor then ui.buildEditor() end
    ui.visible=nil
    if ui.inTree~=tree then
        ui.inTree=tree
        hideSection(tree and ui.normal or ui.tree)
        for _,line in ipairs(ui.normal.lines) do line:SetVisibility(tree and 1 or 3) end
        if not tree and ui.forks then
            for _,lines in ipairs(ui.forks) do
                for _,line in ipairs(lines) do line:SetVisibility(1) end
                lines.show=false
            end
        end
    end
    local editing=s.tab==4 or s.treeEdit==true
    if ui.tab~=s.tab or ui.editing~=editing then
        for _,key in ipairs(ui.passiveKeys) do put(key,"",nil,true) end
        ui.tab=s.tab
    end
    local r=M.current(s)
    updateList(s,r)
    for i,name in ipairs(tabs) do
        put("tab"..i,name,s.tab==i and "active" or "button")
    end
    local forward=s.tab==2
    put("back","이전 목표",nil,s.tab~=1 or #s.history==0)
    if tree then return TreeView.update(ui,s,put,picture) end
    updatePair(s,r)
    updateRows(s)
    put("swap","성별 바꾸기",nil,not forward)
    put("lock",s.locked and "지정 해제" or s.choosing and "선택 취소" or "부모 지정",s.choosing and "active" or "button",s.tab~=1)
    put("ready",s.ready and "전체 조합 보기" or (forward and "보유 암컷만" or "보유 조합만"),s.ready and "active" or "button",s.tab==4)
    if s.tab==4 then return updateTraits(s) end
    local goal=C.pals[s.goal].name
    local sub,heading,hint
    if forward then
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
    print(("[PalBreedPlanner] Icons shown %d, fallback %d\n"):format(ui.hits,ui.misses))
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
    if next(ui.pending) and (not s.scan or ui.frame%2==0) then loadPicture() end
    if ui.frame%3==1 then
        local query=ui.search:GetText():ToString()
        if query~=s.query then return "search",query end
    end
    local x,y,scaledX,scaledY
    if ui.layout then
        local ok,px,py,sx,sy=pcall(pointer)
        if ok then x,y,scaledX,scaledY=px,py,sx,sy else ui.layout=nil end
    end
    -- Never lose a release after the pointer leaves the original button.
    local held=ui.held
    if held then
        if not held.hidden and held.button:IsPressed() then return end
        ui.held=nil
        if not held.hidden and held.button:IsHovered() then return held.action,held.value end
    end
    if not ui.visible then
        local list={}
        for _,b in ipairs(ui.buttons) do
            if not b.hidden and b.action~="noop" then list[#list+1]=b end
        end
        ui.visible,ui.lastX=list,nil
    end
    local candidates=ui.visible
    if x then
        if x~=ui.lastX or y~=ui.lastY or scaledX~=ui.lastSX or scaledY~=ui.lastSY then
            ui.lastX,ui.lastY,ui.lastSX,ui.lastSY=x,y,scaledX,scaledY
            local nearby=ui.nearby or {}
            local count=0
            for _,b in ipairs(ui.visible) do
                if nearButton(b,x,y) or (ui.dpi~=1 and nearButton(b,scaledX,scaledY)) then
                    count=count+1
                    nearby[count]=b
                end
            end
            for i=count+1,#nearby do nearby[i]=nil end
            ui.nearby=nearby
        end
        candidates=ui.nearby
    end
    for _,b in ipairs(candidates) do
        if b.button:IsPressed() then ui.held=b return end
    end
end
return Panel
