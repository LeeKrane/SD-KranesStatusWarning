package.path = "./?.lua;" .. package.path
local levels = require("levels")

local function fresh(t)
    local c = t or {}
    levels.normalize(c)
    return c
end

local cfg = fresh()
local cases = {
    { "health", 51, 0 }, { "health", 50, 1 }, { "health", 26, 1 }, { "health", 25, 2 }, { "health", 0, 2 },
    { "radiation", 51, 0 }, { "radiation", 50, 1 }, { "radiation", 26, 1 }, { "radiation", 25, 2 },
    { "hunger", 31, 0 }, { "hunger", 30, 1 }, { "hunger", 16, 1 }, { "hunger", 15, 2 },
    { "thirst", 100, 0 }, { "thirst", 31, 0 }, { "thirst", 30, 1 }, { "thirst", 16, 1 }, { "thirst", 15, 2 },
}
for _, c in ipairs(cases) do
    local got = levels.levelOf(cfg, c[1], c[2])
    assert(got == c[3], string.format("%s %d: want %d got %d", c[1], c[2], c[3], got))
end
assert(levels.levelOf(cfg, "health", nil) == 0)

local function seq(...)
    local st, out = {}, {}
    for _, lvl in ipairs({ ... }) do out[#out + 1] = levels.step(st, lvl) end
    return table.concat(out, ",")
end
assert(seq(0, 1, 1, 1) == "0,1,0,0")
assert(seq(0, 2, 2, 2) == "0,2,0,0")
assert(seq(1, 2, 2, 1, 1) == "1,2,0,0,0")
assert(seq(2, 1, 2) == "2,0,2")
assert(seq(1, 0, 1) == "1,0,1")
assert(seq(2, 0, 2, 1, 0, 1) == "2,0,2,0,0,1")

local g = levels.gearThresholds(fresh())
assert(g[1] == 20 and g[2] == 10 and g[3] == 5)
for _, c in ipairs({ {21,0},{20,1},{11,1},{10,2},{6,2},{5,3},{0,3} }) do
    assert(levels.tierOf(g, c[1]) == c[2], "gear tier " .. c[1])
end
assert(levels.tierOf(g, nil) == 0)
assert(seq(1, 2, 3, 3) == "1,2,3,0")
assert(seq(0, 3, 2, 3) == "0,3,0,3")
assert(seq(3, 0, 1) == "3,0,1")
assert(seq(2, 1, 0, 3) == "2,0,0,3")
local shippedGear = dofile("config.lua")
assert(shippedGear.gearWarnAt == 20 and shippedGear.gearCriticalAt == 10 and shippedGear.gearFailingAt == 5 and shippedGear.gearWarnings == true)

local gear = require("gear")
local function r(key, uid, value, max) return { key = key, uid = uid, value = value, max = max, label = key, kind = "repair" } end
assert(gear.percent(15, 60) == 25)
assert(gear.percent(5, 0) == nil and gear.percent(nil, 100) == nil)
assert(gear.percent(150, 100) == 100 and gear.percent(-1, 100) == 0)
local gst = {}
local function tiers(list)
    local t = {}
    for _, a in ipairs(gear.tick(gst, list, g)) do t[#t + 1] = a.reading.key .. "=" .. a.tier end
    table.sort(t)
    return table.concat(t, " ")
end
assert(tiers({ r("nvg", "a", 15, 100) }) == "nvg=1")
assert(tiers({ r("nvg", "a", 15, 100) }) == "")
assert(tiers({ r("nvg", "a", 4, 100) }) == "nvg=3")
assert(tiers({ r("nvg", "b", 100, 100) }) == "")
assert(tiers({ r("nvg", "c", 8, 100) }) == "nvg=2")
assert(tiers({}) == "")
assert(tiers({ r("nvg", "c", 8, 100) }) == "", "missed read does not re-announce")
assert(tiers({ r("nvg", "c", 100, 100) }) == "")
assert(tiers({ r("nvg", "c", 15, 100) }) == "nvg=1", "repair re-arms the same item")
assert(tiers({ r("nvg", nil, 0, 100) }) == "")
assert(tiers({ r("armor", "x", 0, 0) }) == "")
assert(tiers({ r("primary", "p", 2, 50), r("armor", "y", 9, 100), r("helmet", "h", 50, 100) }) == "armor=2 primary=3")
assert(tiers({ r("primary", "p", 2, 50), r("armor", "y", 9, 100), r("helmet", "h", 50, 100) }) == "")
gear.reset(gst)
assert(tiers({ r("primary", "p", 2, 50) }) == "primary=3")

local function item(uid, cuid, asset, name, x, y, subs) return { uid = uid, cuid = cuid, asset = asset, name = name, x = x, y = y, subs = subs or {} } end
local inv = {
    item("gun", "c0", "DA_Crusher", "Crusher", 97, 100, { "gs1", "gs2" }),
    item("light", "gs1", "DA_TacticalLight", "Tactical Light", 0, 0, { "ls" }),
    item("bat1", "ls", "DA_Battery", "Battery", 59, 100),
    item("sup", "gs2", "DA_ProfessionalSuppressor", "Professional Suppressor", 45, 100),
    item("mag", "gs2", "DA_M2010Mag", "Mag", 0, 0, { "ms" }),
    item("armor", "c1", "DA_PlateCarrier", "Plate Carrier", 96, 100, { "pouch" }),
    item("kit", "pouch", "DA_ArmorRepairKit", "Armor Repair Kit", 50, 100),
    item("mask", "c2", "DA_MilitaryRespirator", "Military Respirator", 0, 0, { "fs" }),
    item("filter", "fs", "DA_RadiationFilter", "Radiation Filter", 30, 100),
    item("torch", "c3", "DA_HighPoweredFlashlight", "High Powered Flashlight", 0, 0, { "tb" }),
    item("loose", "bag", "DA_Battery", "Battery", 5, 100),
    item("jacket", "c4", "DA_Jacket", "Jacket", 10, 100, { "jp" }),
}
local eq = { gun = "Jig.PlayerSlot.PrimaryWeapon", armor = "Jig.PlayerSlot.BodyArmor", mask = "Jig.PlayerSlot.Facewear",
             torch = "Jig.PlayerSlot.Flashlight", jacket = "Jig.PlayerSlot.Torso" }
local got = {}
for _, rd in ipairs(gear.collect(inv, eq)) do got[#got + 1] = rd.key .. "|" .. rd.label .. "|" .. rd.kind .. "|" .. rd.value end
table.sort(got)
assert(table.concat(got, ";") == "armor|Plate Carrier|repair|96;bat1|Battery (Tactical Light)|battery|59;filter|Radiation Filter (Military Respirator)|filter|30;gun|Crusher|repair|97;sup|Professional Suppressor (Crusher)|repair|45", table.concat(got, ";"))
local T = { advice = { repair = "R", battery = "B", filter = "F" } }
assert(gear.advice(T, { kind = "battery" }) == "B" and gear.advice(T, { kind = "filter" }) == "F" and gear.advice(T, { kind = "repair" }) == "R")

local part = fresh({ warnAt = { health = 60 } })
assert(part.warnAt.health == 60 and part.warnAt.thirst == 30 and part.criticalAt.radiation == 25)

local shipped = fresh(dofile("config.lua"))
for _, set in ipairs({ "warnAt", "criticalAt" }) do
    for kind, v in pairs(levels.DEFAULTS[set]) do
        assert(shipped[set][kind] == v, "config.lua " .. set .. "." .. kind)
    end
end

assert(dofile("config.lua").debug == false, "debug off by default")

local log = require("log")
local out = {}
local realPrint = print
print = function(s) out[#out + 1] = s end
log.debug("hidden")
log.verbose = true
log.debug("shown")
log.info("info")
print = realPrint
local all = table.concat(out)
assert(not all:find("hidden", 1, true), "debug quiet when off")
assert(all:find("] debug: shown", 1, true), "debug printed when on")
assert(all:find("] info", 1, true), "info printed")
assert(all:find("[SD-KranesStatusWarning] info", 1, true), "log prefix")

local oldmod = require("oldmod")
assert(oldmod.path("x/Scripts/") == "x/Scripts/../../SD-KranesVitalWarning/enabled.txt")
local tmp = os.tmpname()
os.remove(tmp)
os.execute("mkdir -p " .. tmp .. "/a/b/Scripts " .. tmp .. "/a/SD-KranesVitalWarning")
local marker = tmp .. "/a/SD-KranesVitalWarning/enabled.txt"
io.open(marker, "w"):close()
assert(oldmod.present(tmp .. "/a/b/Scripts/") == true, "old mod found")
os.remove(marker)
assert(oldmod.present(tmp .. "/a/b/Scripts/") == false, "old mod gone")
os.execute("rm -rf " .. tmp)

for _, n in ipairs({ "main.lua" }) do
    local f = assert(io.open(n, "rb"))
    local s = f:read("*a")
    f:close()
    for _, p in ipairs({ "LoopAsync", "ExecuteWithDelay", "ExecuteInGameThread%(%s*function" }) do
        assert(not s:find(p), n .. " runs Lua off the game thread or passes an inline callback: " .. p)
    end
end

print("selftest ok")
