local T,Plan=require("pcp_language"),require("pcp_plan")
local Tree={columns=5}
local center,width=706,732

local function children(s,p,id)
    local step=p.steps[id]
    if not step then return {} end
    local list=Plan.keys(step.inputs)
    table.sort(list,function(a,b)
        local aa,bb=p.steps[a]~=nil,p.steps[b]~=nil
        if aa~=bb then return aa end
        return s.data.names[a]<s.data.names[b]
    end)
    return list
end

local function connect(tree,parent,group)
    if #group==0 then return end
    local top=parent.y+parent.h
    local mid=(top+group[1].y)//2
    local function line(x,y,w,h)
        tree.lines[#tree.lines+1]={x=x,y=y,w=w,h=h}
    end
    local left=math.min(parent.cx,group[1].cx)
    local right=math.max(parent.cx,group[#group].cx)
    line(parent.cx-1,top,2,mid-top+1)
    if right>left then line(left-1,mid,right-left+2,2) end
    for _,node in ipairs(group) do line(node.cx-1,mid,2,node.y-mid) end
end

function Tree.build(s)
    local shared=s.plan
    local id=s.combined and s.focus or shared.target
    if not shared.goals[id] then id=shared.target end
    local p=shared
    if #shared.targets>1 then
        if s.singleOf~=shared or s.singleId~=id then
            s.single=Plan.solve(s.data,{[id]=shared.goals[id]},s.stock,s.routes)
            s.singleOf,s.singleId=shared,id
        end
        p=s.single
    end
    local tree={id=id,plan=p,position=1,count=#shared.targets,nodes={},lines={},pages=1}
    for i,key in ipairs(shared.targets) do if key==id then tree.position=i end end
    local trail=s.trail or {}
    local current=id
    -- Stock changes can satisfy a branch while the player is inspecting it.
    for i,key in ipairs(trail) do
        if not (p.steps[current] and p.steps[current].inputs[key] and p.steps[key] and next(p.steps[key].inputs)) then
            for j=#trail,i,-1 do trail[j]=nil end
            break
        end
        current=key
    end
    tree.depth=#trail
    local function node(key,parent,level,cx,w)
        local amount=parent and p.steps[parent].inputs[key] or p.goals[key]
        local total,have,missing=p.need[key],p.used[key],p.shortage[key]
        local branch=p.steps[key] and next(p.steps[key].inputs)~=nil
        local state=not s.known and T("필요 ","Need ")..total or missing==0 and T("확보 완료","Ready")
            or T("부족 ","Short ")..missing
        local n={id=key,level=level,amount=amount,total=total,have=have,missing=missing,shared=total>amount,
            status=state,color=not s.known and "ink" or missing==0 and "mint" or "gold",
            branch=branch,progress=s.known and have/total,cx=cx,w=w,x=cx-w//2,
            y=({148,258,408})[level+1],h=level==0 and 80 or 120}
        tree.nodes[#tree.nodes+1]=n
        return n
    end
    local root=node(id,nil,0,center,300)
    if not root.branch then return tree end
    root.action=#trail>0 and "unfold" or "fold"
    if s.folded[id] then root.collapsed=true return tree end

    local list=children(s,p,current)
    local limit=Tree.columns
    tree.pages=math.max(1,math.ceil(#list/limit))
    local start=(math.min(s.page,tree.pages)-1)*limit+1
    local groups,used={},0
    for i=start,math.min(start+limit-1,#list) do
        local key=list[i]
        local parts=#trail==0 and children(s,p,key) or {}
        local span=math.max(1,#parts)
        groups[#groups+1]={key=key,parts=parts,span=span}
        used=used+span
    end
    -- Reserve horizontal space for siblings before expanding wide subtrees.
    if used>limit then
        used=#groups
        for _,g in ipairs(groups) do
            if used+g.span-1>limit then g.parts,g.span={},1 end
            used=used+g.span-1
        end
    end
    local step=math.min(228,width//used)
    local left=center-(step*used)//2
    local cardWidth=math.min(200,step-10)
    local parent=root
    if #trail>0 then
        parent=node(current,trail[#trail-1] or id,1,center,232)
        parent.action="up"
        connect(tree,root,{parent})
    end
    local direct={}
    for _,g in ipairs(groups) do
        local n=node(g.key,current,parent.level+1,left+(step*g.span)//2,cardWidth)
        direct[#direct+1]=n
        if n.branch then n.action="branch" end
        local lower={}
        for i,part in ipairs(g.parts) do
            local child=node(part,g.key,2,left+(i-1)*step+step//2,cardWidth)
            if child.branch then child.action="branch" child.via=g.key end
            lower[#lower+1]=child
        end
        connect(tree,n,lower)
        left=left+step*g.span
    end
    connect(tree,parent,direct)
    return tree
end
return Tree
