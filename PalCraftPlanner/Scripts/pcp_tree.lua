local T,Plan=require("pcp_language"),require("pcp_plan")
local Tree={}

-- The tree isolates one goal. Other tabs and the HUD keep the shared inventory plan.
function Tree.build(s)
    local shared=s.plan
    local id=s.combined and s.focus or shared.target
    if not shared.goals[id] then id=shared.target end
    local p=shared
    if #shared.targets>1 then
        p=Plan.solve(s.data,{[id]=shared.goals[id]},s.stock,s.routes)
    end
    local position=1
    for i,key in ipairs(shared.targets) do if key==id then position=i end end
    local tree={id=id,plan=p,position=position,count=#shared.targets,rows={}}
    local expanded,lines={},{}
    local function walk(key,n,depth,last)
        local step=p.steps[key]
        local branch=step and next(step.inputs)~=nil
        local duplicate=expanded[key]
        local folded=s.folded and s.folded[key]
        local have,total=p.used[key],p.need[key]
        local need=total-have
        local status,color
        if s.known and need==0 then status,color=T("확보 완료","In stock"),"mint"
        elseif duplicate then status,color=T("공통 부품","Shared"),"muted"
        elseif step then
            local ready=s.known
            for part in pairs(step.inputs) do
                if p.shortage[part]>0 then ready=false end
            end
            status=step.batches..(ready and T("회 제작 가능"," runs ready") or T("회 제작"," runs"))
            color=ready and "mint" or "ink"
        else
            status=need..(s.known and T("개 부족"," missing") or T("개 수집"," to find"))
            color=s.known and "gold" or "ink"
        end
        local row={s.data.names[key],n,s.known and (have.." / "..total) or ("— / "..total),status,
            id=key,depth=depth,last=last,lines={},color=color,progress=s.known and have/total,
            shared=total>n,branch=branch and not duplicate,folded=folded}
        for i=1,depth-1 do row.lines[i]=lines[i] end
        if row.branch then row.toggle=key end
        tree.rows[#tree.rows+1]=row
        if not branch or duplicate then return end
        expanded[key]=true
        if folded then return end
        lines[depth]=not last
        local children=Plan.keys(step.inputs)
        table.sort(children,function(a,b)
            local aa,bb=p.steps[a]~=nil,p.steps[b]~=nil
            if aa~=bb then return aa end
            return s.data.names[a]<s.data.names[b]
        end)
        for i,part in ipairs(children) do walk(part,step.inputs[part],depth+1,i==#children) end
    end
    walk(id,p.goals[id],0,true)
    return tree
end
return Tree
