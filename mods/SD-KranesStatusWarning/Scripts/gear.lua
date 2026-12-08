local levels = require("levels")

local gear = {}

local DESCEND = {
    ["Jig.PlayerSlot.PrimaryWeapon"] = true,
    ["Jig.PlayerSlot.SecondaryWeapon"] = true,
    ["Jig.PlayerSlot.SidearmWeapon"] = true,
    ["Jig.PlayerSlot.MeleeWeapon"] = true,
    ["Jig.PlayerSlot.Headwear"] = true,
    ["Jig.PlayerSlot.Facewear"] = true,
    ["Jig.PlayerSlot.Flashlight"] = true,
    ["Jig.PlayerSlot.BodyArmor"] = false,
}
local MAX_DEPTH = 3

function gear.percent(value, max)
    if value == nil or max == nil or max <= 0 then return nil end
    return math.max(0, math.min(100, value / max * 100))
end

local function kindOf(asset)
    if asset:find("Battery") then return "battery" end
    if asset:find("Filter") then return "filter" end
    return "repair"
end

function gear.collect(items, equipped)
    local inCont = {}
    for _, it in ipairs(items) do
        local list = inCont[it.cuid]
        if not list then list = {}; inCont[it.cuid] = list end
        list[#list + 1] = it
    end
    local out = {}
    local function add(it, holder)
        if (it.y or 0) > 0 then
            out[#out + 1] = { key = it.uid, uid = it.uid, value = it.x, max = it.y,
                              label = holder and (it.name .. " (" .. holder .. ")") or it.name, kind = kindOf(it.asset) }
        end
    end
    local function walk(it, depth)
        if depth > MAX_DEPTH then return end
        for _, sub in ipairs(it.subs) do
            for _, child in ipairs(inCont[sub] or {}) do
                add(child, it.name)
                walk(child, depth + 1)
            end
        end
    end
    for _, it in ipairs(items) do
        local descend = DESCEND[equipped[it.uid]]
        if descend ~= nil then
            add(it, nil)
            if descend then walk(it, 1) end
        end
    end
    return out
end

function gear.tick(state, readings, thresholds)
    local out = {}
    for _, r in ipairs(readings) do
        local st = state[r.key]
        if not st or st.uid ~= r.uid then
            st = { uid = r.uid }
            state[r.key] = st
        end
        local p = r.uid and gear.percent(r.value, r.max) or nil
        local tier = levels.step(st, levels.tierOf(thresholds, p))
        if tier > 0 then out[#out + 1] = { reading = r, pct = p, tier = tier } end
    end
    return out
end

function gear.reset(state)
    for k in pairs(state) do state[k] = nil end
end

function gear.advice(T, reading)
    return T.advice[reading.kind]
end

return gear
