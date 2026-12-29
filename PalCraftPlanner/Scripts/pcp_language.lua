-- Choose "ko" or "en" and restart the game. Additional game item names use the game's language.
local language = "ko"
return function(ko,en)
    if language == "en" then return en end
    return ko
end
