package.path = "PalCraftPlanner/Scripts/?.lua;" .. package.path
local Live,Plan,Store = require("pcp_live"),require("pcp_plan"),require("pcp_store")
local Model,View=require("pcp_model"),require("pcp_view")
local function valid() return true end
function FName(v) return {ToString=function() return v end} end
local function recipe(id,count,material,n)
    local r={Product_Id=FName(id),Product_Count=count,MapObjectId=FName(id)}
    for i=1,5 do
        r["Material"..i.."_Id"]=FName(i==1 and material or "None")
        r["Material"..i.."_Count"]=i==1 and n or 0
    end
    return r
end
local fixtures={
    DT_ItemRecipeDataTable_Common={
        MachineParts=recipe("MachineParts",2,"CopperIngot",1),
        Bad=recipe("Bad",0,"Stone",1),Cycle=recipe("Cycle",1,"Cycle",1),
        Test=recipe("Test",2,"MachineParts",3),
        TestAlt=recipe("Test",2,"Wood",5),Device=recipe("Device",1,"Test",3),
        BowGun=recipe("BowGun",1,"Wood",2),
    },
    DT_BuildObjectDataTable_Common={Home=recipe("Home",1,"Test",3)},
    DT_ItemNameText_Common={ITEM_NAME_Test={TextData=FName("시험 도구")}},
    DT_MapObjectNameText_Common={MAPOBJECT_NAME_Home={TextData=FName("가상 건물")}}
}
fixtures.DT_ItemDataTable_Common={Device={TypeA=3,TypeB=21,Rarity=2,IconName=FName("Armor_CopperArmor")}}
local capacity=0
local lib={IsValid=valid,CountLocalPlayerAndInsideBaseCampItemNum64=function(_,p,uid,id)
    assert(capacity==0 and uid and id:ToString()=="Wood")
    return 12
end,CountLocalPlayerInventoryItemNum64=function() assert(capacity<2) return 4 end}
local player={GetPlayerUId=function() return {} end}
function StaticFindObject(path)
    if path=="/Script/Pal.Default__PalItemUtility" then return lib end
    local tableRows=fixtures[path:match("%.([^%.]+)$")]
    if not tableRows then return end
    return { IsValid=valid,GetRowNames=function() return Plan.keys(tableRows) end,
        FindRow=function(_,id) return tableRows[id] end }
end
local d=Live.read()
assert(d.names.Test=="시험 도구" and d.names["build:Home"]=="가상 건물")
assert(d.icons.Device=="Armor_CopperArmor")
assert(d.groups[7].label=="방어구" and d.names.Device=="Device · 희귀")
assert(d.recipes.Test and d.loaded.MachineParts and not d.loaded.BowGun)
assert(not d.recipes.Bad and not d.recipes.Cycle)
assert(d.recipes["alt:TestAlt"].product=="Test")
local p=Plan.solve(d,{["build:Home"]=1,Device=1},{})
assert(p.raw.CopperOre==10 and p.need.Test==6)
local goals,routes={["build:Home"]=1},{Test="alt:TestAlt",Fiber=false}
assert(Plan.solve(d,goals,{},routes).raw.Wood==10)
local a,b=Store.decode(d,Store.encode(goals,routes))
assert(a["build:Home"]==1 and b.Test=="alt:TestAlt" and b.Fiber==false)
assert(not Store.decode(d,"PCP2\nG\tUnknown\t3\n"))
assert(not Store.decode(d,"PCP2\nG\tBowGun\t0\n"))
assert(not Store.decode(d,"PCP2\nR\tBowGun\tTest\n"))
local function count(mode)
    local stock,label,known=Live.counts(player,d,{Wood=true},mode)
    return stock.Wood,known
end
assert(count(1)==12 and count(2)==4)
capacity=1 assert(count(1)==4)
capacity=2 local n,known=count(1) assert(not n and not known)
local session=Model.new(d)
Model.search(session,"시험도구",0)
assert(#session.matches==2)
Model.search(session,"build:home",0)
assert(session.id=="build:Home")
Model.refresh(session,player)
Model.act(session,"route","Test")
Model.refresh(session,player)
assert(session.plan.raw.Wood==10)
Model.act(session,"manualQty",1)
Model.act(session,"manual","Wood")
Model.refresh(session,player)
assert(session.plan.missing.Wood==9)
for _,id in ipairs(d.all) do
    session.id=id
    Model.refresh(session,player)
    for tab=1,6 do session.tab=tab assert(View.render(session).title) end
end
print("PASS: live tables, localization, alternate routes, fallback, storage, counters, search and six tabs")
