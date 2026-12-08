local levels = {}

levels.DEFAULTS = {
    warnAt = { health = 50, radiation = 50, hunger = 30, thirst = 30 },
    criticalAt = { health = 25, radiation = 25, hunger = 15, thirst = 15 },
}

levels.GEAR_DEFAULTS = { gearWarnAt = 20, gearCriticalAt = 10, gearFailingAt = 5, gearWarnings = true }

function levels.normalize(cfg)
    for set, defaults in pairs(levels.DEFAULTS) do
        cfg[set] = cfg[set] or {}
        for kind, v in pairs(defaults) do
            if cfg[set][kind] == nil then cfg[set][kind] = v end
        end
    end
    for k, v in pairs(levels.GEAR_DEFAULTS) do
        if cfg[k] == nil then cfg[k] = v end
    end
end

function levels.tierOf(thresholds, p)
    if p == nil then return 0 end
    for i = #thresholds, 1, -1 do
        if p <= thresholds[i] then return i end
    end
    return 0
end

function levels.levelOf(cfg, kind, p)
    return levels.tierOf({ cfg.warnAt[kind] or 0, cfg.criticalAt[kind] or 0 }, p)
end

function levels.gearThresholds(cfg)
    return { cfg.gearWarnAt, cfg.gearCriticalAt, cfg.gearFailingAt }
end

function levels.step(st, lvl)
    st.announced = st.announced or {}
    for t in pairs(st.announced) do
        if t > lvl then st.announced[t] = nil end
    end
    local announce = 0
    if lvl >= 1 and not st.announced[lvl] then announce = lvl end
    for t = 1, lvl do st.announced[t] = true end
    return announce
end

return levels
