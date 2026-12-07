local L = { verbose = false }

function L.info(msg) print("[SD-KranesVitalWarning] " .. msg .. "\n") end

function L.debug(msg) if L.verbose then L.info("debug: " .. msg) end end

return L
