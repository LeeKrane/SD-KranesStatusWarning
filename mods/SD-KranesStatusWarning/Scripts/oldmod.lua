local oldmod = {}

function oldmod.path(scriptDir)
    return scriptDir .. "../../SD-KranesVitalWarning/enabled.txt"
end

function oldmod.present(scriptDir)
    local f = io.open(oldmod.path(scriptDir), "r")
    if f then f:close() end
    return f ~= nil
end

return oldmod
