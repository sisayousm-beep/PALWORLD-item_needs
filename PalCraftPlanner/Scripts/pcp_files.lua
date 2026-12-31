-- Standalone copy for PalCraftPlanner. Only read bounded text, never execute it.
local Files={}
local folder="../../../Mods/NativeMods/UE4SS/Mods/PalCraftPlanner/"
if debug and debug.getinfo then
    local path=debug.getinfo(1,"S").source:gsub("\\","/")
    folder=path:match("^@?(.+/)[Ss]cripts/[^/]+$") or folder
end
local limit=512*1024
local damaged={}

function Files.read(name,decode)
    local failure
    for _,suffix in ipairs({"",".bak"}) do
        local ok,value=pcall(function()
            local file=io.open(folder..name..suffix,"rb")
            if not file then return end
            local content=file:read(limit+1)
            file:close()
            assert(content and #content<=limit)
            return assert(decode(content))
        end)
        if ok and value then
            damaged[name]=failure
            return value,suffix~=""
        end
        if not ok then failure=true end
    end
    damaged[name]=failure
    return nil,failure
end

function Files.write(name,content)
    if #content>limit then return false end
    local ok=pcall(function()
        local path=folder..name
        local tmp=path..".tmp"
        local file=assert(io.open(tmp,"wb"))
        local written=file:write(content)
        local closed=file:close()
        assert(written and closed)
        -- Keep the good backup when recovering from a damaged primary.
        local old=io.open(path,"rb")
        if old then
            old:close()
            local backup=path..(damaged[name] and ".bad" or ".bak")
            os.remove(backup)
            assert(os.rename(path,backup))
            if not os.rename(tmp,path) then
                os.rename(backup,path)
                error("replace failed")
            end
        else
            assert(os.rename(tmp,path))
        end
        damaged[name]=nil
    end)
    return ok
end
return Files
