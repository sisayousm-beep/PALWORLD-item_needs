package.path="PalBreedPlanner/Scripts/?.lua;"..package.path
collectgarbage("collect")
local before=collectgarbage("count")
local C=require("pb_calc")
collectgarbage("collect")
print(("pb_calc + data    %.1f KiB"):format(collectgarbage("count")-before))
assert(C.child(C.ids.foxmage,C.ids.catmage)==C.ids.catmage_fire)
