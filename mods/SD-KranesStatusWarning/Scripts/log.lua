local L = { verbose = false }

function L.info(msg) print("[SD-KranesStatusWarning] " .. msg .. "\n") end

function L.debug(msg) if L.verbose then L.info("debug: " .. msg) end end

return L
