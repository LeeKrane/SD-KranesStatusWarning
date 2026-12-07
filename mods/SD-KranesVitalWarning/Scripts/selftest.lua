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

print("selftest ok")
