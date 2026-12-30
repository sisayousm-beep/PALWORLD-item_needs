local C,T,Tree=require("pb_calc"),require("pb_traits"),require("pb_tree")
local V={}
local genders={[0]="성별 무관","수컷","암컷"}
local function names(list)
    local out={}
    for _,id in ipairs(list) do out[#out+1]=T.skills[id].name end
    return #out==0 and "없음" or table.concat(out," · ")
end

function V.build(u,label,button,image,rect)
    local function action(key,x,y,w,h,name,v)
        button(key,x,y,w,h,"","tree",{name,v})
    end
    action("top",824,16,132,40,"root")
    button("mode",340,68,114,38,"","editGoal")
    for i=1,4 do button("goal"..i,460+(i-1)*156,68,152,38,"","goalSlot",i) end
    label("headline",340,116,740,13)
    u.forks={}
    local function fork(i,x,y,d)
        u.forks[i]={
            rect(x-1,y,2,13,"line"),rect(x-d,y+12,d*2,2,"line"),
            rect(x-d-1,y+12,2,14,"line"),rect(x+d-1,y+12,2,14,"line")}
    end
    fork(1,710,227,188)
    fork(2,522,326,94)
    fork(3,898,326,94)
    for i,pos in ipairs({{550,153,320},{372,252,300},{748,252,300},
                          {340,351,176},{528,351,176},{716,351,176},{904,351,176}}) do
        local x,y,w=table.unpack(pos)
        local key="branch"..i
        local small=i>=4
        action(key,x,y,w,small and 83 or 74,"node",i)
        image(key.."Icon",x+6,y+6,small and 39 or 48)
        label(key.."Title",x+(small and 49 or 64),y+4,w-54,small and 11 or 14)
        label(key.."From",x+(small and 49 or 64),y+28,w-54,small and 9 or 10)
        label(key.."Want",x+10,y+(small and 54 or 50),w-16,10)
    end
    label("reason",348,284,730,13)
    label("advice",348,323,730,11)
    label("keep",340,451,740,13)
    label("chanceLine",340,486,740,12)
    label("explain",340,517,740,10)
    action("prevStep",340,558,108,40,"step",-1)
    action("nextStep",454,558,108,40,"step",1)
    action("nextTodo",568,558,166,40,"todo")
    action("check",740,558,164,40,"done")
    action("home",910,558,170,40,"root")
end

local function source(p)
    if p.slot then return "상자 "..p.slot.."번" end
    return p.manual and "직접 등록" or "보유 표시"
end

local function range(lo,hi)
    if math.abs(lo-hi)<1e-9 then return T.percent(hi) end
    return T.percent(lo).." ~ "..T.percent(hi)
end

local function branch(ui,put,picture,t,key,p,goal)
    local isRoot=key=="branch1"
    local id=p and p.id or (isRoot and goal or nil)
    local done=p and t.done[p.n]
    local focused=p and p==t.inspect
    put(key,"",(isRoot or done or focused) and "active" or "row",not id)
    picture(key.."Icon",id)
    put(key.."Title",id and C.pals[id].name or "")
    local desc,want,tip="","",""
    if p then
        local who=p.n and (p.n.."단계"..(done and " 완료" or "")) or source(p)
        desc=who.."  ·  "..genders[p.sex]
        local indices={}
        for i=1,#t.goal do
            if p.need&(1<<(i-1))~=0 then indices[#indices+1]=i end
        end
        local parts={}
        for _,i in ipairs(indices) do parts[#parts+1]=i.." "..T.skills[t.goal[i]].name end
        want=table.concat(parts,"   ·   ")
        local maxChars=(key=="branch2" or key=="branch3" or isRoot) and 22 or 12
        if #parts==0 then want="패시브 무관"
        elseif utf8.len(want)>maxChars then want="목표   "..table.concat(indices," + ") end
        tip=desc.."\n"..(p.n and "남길 패시브   " or "보유 패시브   ")..names(p.skills)
    elseif id then desc="최종 목표" end
    put(key.."From",desc,p and p.sex==1 and "male" or p and p.sex==2 and "female" or "ink")
    put(key.."Want",want,p and p.need>0 and "mint" or "muted")
    local item=ui.widgets[key]
    if item.tip~=tip then
        item.tip=tip
        pcall(function() item.button:SetToolTipText(FText(tip)) end)
    end
end

function V.update(ui,s,put,picture)
    local t=s.plan
    local goal=s.editor.lists[3]
    local nodes=Tree.nodes(t)
    local focus=t and t.focus
    local steps=t and #t.steps or 0
    local count=0
    if t then for _ in pairs(t.done) do count=count+1 end end
    local title="목표   "..C.pals[s.goal].name
    if t then
        title=title..(steps==0 and "    /    이미 보유 중" or
            "    /    최소 "..t.root.gen.."세대    ·    교배 "..steps.."단계    ·    완료 "..count.." / "..steps)
    elseif s.job then title=title.."    /    "..(s.generation==0 and "보유 팰 확인 중" or s.generation.."세대 탐색 중") end
    put("headline",title)
    ui.widgets.top.value={s.job and "stop" or "retry"}
    put("top",s.job and "검색 중단" or "다시 찾기",nil,t~=nil)
    put("mode",s.treeEdit and "팰 선택" or "패시브 선택",s.treeEdit and "active" or "button")
    for i=1,4 do
        local skill=T.skills[goal[i]]
        put("goal"..i,i.."   "..(skill and skill.name or "＋"),skill and "active" or "row")
    end
    for i,lines in ipairs(ui.forks) do
        local show=nodes[i] and nodes[i].n~=nil or false
        if lines.show~=show then
            for _,line in ipairs(lines) do line:SetVisibility(show and 3 or 1) end
            lines.show=show
        end
    end
    for i=1,7 do branch(ui,put,picture,t,"branch"..i,nodes[i],s.goal) end
    put("reason",not t and s.scan and "팰 상자에서 개체와 패시브를 확인하는 중입니다…" or s.problem or "","amber")
    put("advice",not s.scan and s.problem and "패시브 목표가 있으면 상자에서 확인한 개체와 직접 등록한 개체만 사용합니다." or "","muted")
    local keep,chance,explain="","",""
    if t and (t.inspect or steps==0) then
        local p=t.inspect or focus
        keep=source(p).."    "..C.pals[p.id].name.."   ·   "..genders[p.sex]
        chance="보유 패시브    "..names(p.skills)
        explain=steps==0 and "이 개체가 목표를 이미 충족합니다." or "위쪽 단계 카드를 눌러 해당 단계로 이동하세요."
    elseif t then
        local n=focus
        keep=n.n.."단계    "..C.pals[n.id].name.."   ·   "..genders[n.sex].."    /    "..(#n.skills>0 and names(n.skills) or "패시브 무관")
        chance="성별 포함 직접 유전    일반  "..range(n.lowNormal,n.normal).."      특제  "..range(n.lowSpecial,n.special)
        explain="표시된 패시브를 모두 남기세요. 중간 팰의 추가 패시브 수에 따라 확률이 달라집니다."
    end
    put("keep",keep,"mint")
    put("chanceLine",chance)
    put("explain",explain,"muted")
    put("prevStep","‹  이전 단계",nil,steps<2)
    put("nextStep","다음 단계  ›",nil,steps<2)
    put("nextTodo","다음 할 일",nil,steps==0 or count==steps)
    put("check",focus and t.done[focus.n] and "완료 취소" or "이 단계 완료","active",steps==0 or t.inspect~=nil)
    put("home","최종 목표 보기",nil,steps==0)
    local hint=s.treeEdit and "왼쪽에서 목표를 추가하고 위쪽 슬롯을 눌러 빼세요. 추가 패시브는 허용합니다."
        or "아래에서 위로 교배합니다. 가지를 보려면 중간 팰을, 순서대로 보려면 다음 할 일을 누르세요."
    put("note",s.note or hint,s.note and "amber" or "muted")
end
return V
