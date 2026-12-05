local levels = {}

levels.DEFAULTS = {
    warnAt = { health = 50, radiation = 50, hunger = 30, thirst = 30 },
    criticalAt = { health = 25, radiation = 25, hunger = 15, thirst = 15 },
}

function levels.normalize(cfg)
    for set, defaults in pairs(levels.DEFAULTS) do
        cfg[set] = cfg[set] or {}
        for kind, v in pairs(defaults) do
            if cfg[set][kind] == nil then cfg[set][kind] = v end
        end
    end
end

function levels.levelOf(cfg, kind, p)
    if p == nil then return 0 end
    if p <= (cfg.criticalAt[kind] or 0) then return 2 end
    if p <= (cfg.warnAt[kind] or 0) then return 1 end
    return 0
end

function levels.step(st, lvl)
    if lvl < 1 then st.warned = false end
    if lvl < 2 then st.crit = false end
    local announce = 0
    if lvl >= 1 and not st.warned then announce = lvl end
    if lvl == 2 and not st.crit then announce = 2 end
    if lvl >= 1 then st.warned = true end
    if lvl == 2 then st.crit = true end
    return announce
end

return levels
