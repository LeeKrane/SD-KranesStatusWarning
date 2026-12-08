local log = require("log")
local scriptDir = (debug.getinfo(1, "S").source:gsub("^@", "")):match("^(.*[/\\])") or ""
local levels = assert(loadfile(scriptDir .. "levels.lua"))()
local gear = require("gear")
local gearread = require("gearread")
local oldmod = require("oldmod")

local GFL_CDO = "/Game/Blueprints/GameFunctionLibrary.Default__GameFunctionLibrary_C"
local GPS_CDO = "/Script/Engine.Default__GameplayStatics"
local SOUNDS = {
    "/Game/Audio/Sounds/Wav/S_Beep.S_Beep",
    "/Game/Audio/SurvivalSoundPack/Cues/UI_click_sound_Cue.UI_click_sound_Cue",
}
local BEEP_PITCH = 0.4
local SECOND_BEEP_MS = 400
local HT_COMP = "Hunger&ThirstComponent"
local MAX_NAMES = {
    hunger = { "MaxHunger", "MaximumHunger", "HungerMax", "MaxHungerValue" },
    thirst = { "MaxThirst", "MaximumThirst", "ThirstMax", "MaxThirstValue" },
}
MAX_NAMES.radiation = { "MaxRadiation" }
local TEXTS = {
    de = {
        label = { health = "Leben", hunger = "Hunger", thirst = "Durst", radiation = "Strahlung" },
        advice = { health = "heil dich!", hunger = "iss etwas!", thirst = "trink etwas!",
                   radiation = "raus aus der Zone / Anti-Strahlen-Pillen!" },
        warn = "Achtung", crit = "KRITISCH", failing = "VERSAGT",
        gear = { advice = { repair = "reparieren oder ersetzen!", battery = "Akku tauschen!", filter = "Filter wechseln!" } },
        sickness = "Strahlenkrankheit - Anti-Strahlen-Pillen nehmen!",
        bleed = "Du blutest - Verband anlegen!",
        heavyBleed = "Starke Blutung - sofort verbinden!",
        brokenBone = "Knochenbruch - Schiene benutzen!",
        infection = "Infektion - Antibiotika nehmen!",
        oldMod = "Alte Vital-Warning-Mod gefunden - Mods/SD-KranesVitalWarning löschen, sonst kommt jede Warnung doppelt!",
    },
    en = {
        label = { health = "Health", hunger = "Hunger", thirst = "Thirst", radiation = "Radiation" },
        advice = { health = "heal up!", hunger = "eat something!", thirst = "drink something!",
                   radiation = "leave the zone / take anti-radiation pills!" },
        warn = "Warning", crit = "CRITICAL", failing = "FAILING",
        gear = { advice = { repair = "repair or replace!", battery = "swap the battery!", filter = "replace the filter!" } },
        sickness = "Radiation sickness - take anti-radiation pills!",
        bleed = "You are bleeding - apply a bandage!",
        heavyBleed = "Heavy bleeding - bandage now!",
        brokenBone = "Broken bone - use a splint!",
        infection = "Infection - take antibiotics!",
        oldMod = "Old Vital Warning mod found - delete Mods/SD-KranesVitalWarning, or every warning shows twice!",
    },
}
local L = TEXTS.de
local LABEL, ADVICE = L.label, L.advice
local ORDER = { "health", "radiation", "thirst", "hunger" }
local GRACE_S = 10

local cfg = {}
local state = {}
local medState = {}
local gearState = {}
local lastGearSig
local oldModPending = oldmod.present(scriptDir)
local pawnSeen, pawnSince = nil, 0
local gfl, gps, sound = nil, nil, nil
local soundTried = false
local dumped = false
local lastSig

local function loadConfig()
    local ok, res = pcall(function() return assert(loadfile(scriptDir .. "config.lua"))() end)
    if ok and type(res) == "table" then
        cfg = res
    else
        log.info("config.lua broken, using defaults: " .. tostring(res))
        cfg = {}
    end
    log.verbose = cfg.debug == true
    levels.normalize(cfg)
    cfg.soundVolume = tonumber(cfg.soundVolume) or 0.8
    cfg.messageSeconds = tonumber(cfg.messageSeconds) or 5
    if cfg.sound == nil then cfg.sound = true end
    local lang = tostring(cfg.language or "auto"):lower()
    if lang == "auto" then
        lang = "en"
        local ok, c = pcall(function()
            local r = StaticFindObject("/Script/Engine.Default__KismetInternationalizationLibrary"):GetCurrentLanguage()
            if type(r) == "string" then return r end
            return r:ToString()
        end)
        log.debug("game language: " .. tostring(ok and c))
        if ok and type(c) == "string" and c:lower():sub(1, 2) == "de" then lang = "de" end
    end
    L = TEXTS[lang] or TEXTS.en
    LABEL, ADVICE = L.label, L.advice
    if cfg.medicalWarnings == nil then cfg.medicalWarnings = true end
end

local function valid(o)
    if o == nil then return false end
    local ok, v = pcall(function() return o:IsValid() end)
    return ok and v == true
end

local function prop(o, name)
    if not valid(o) then return nil end
    local ok, v = pcall(function() return o[name] end)
    if ok then return v end
    return nil
end

local function num(v)
    if type(v) == "number" then return v end
    return nil
end

local function find(path)
    local ok, o = pcall(StaticFindObject, path)
    if ok and valid(o) then return o end
    return nil
end

local function className(o)
    local ok, n = pcall(function() return o:GetClass():GetFName():ToString() end)
    return ok and n or ""
end

local function localPC()
    local ok, all = pcall(FindAllOf, "PlayerController")
    if not ok or type(all) ~= "table" then return nil end
    for _, pc in ipairs(all) do
        if valid(pc) then
            local okl, isLocal = pcall(function() return pc:IsLocalController() end)
            if okl and isLocal then return pc end
        end
    end
    return nil
end

local function inGame(pc)
    local ok, hud = pcall(function() return pc:GetHUD() end)
    return ok and valid(hud) and className(hud) == "HUD_Game_C"
end

local function maxOf(comp, kind)
    for _, n in ipairs(MAX_NAMES[kind]) do
        local v = num(prop(comp, n))
        if v and v > 0 then return v end
    end
    return 100
end

local function readHealth(pawn)
    local bar = prop(prop(pawn, "InGameUI"), "HealthBar")
    local p = num(prop(bar, "CurrentPercent"))
    if p then return p * 100 end
    local med = prop(pawn, "MedicalComponent")
    local h, m = num(prop(med, "Health")), num(prop(med, "MaxHealth"))
    if h then return h / ((m and m > 0) and m or 100) * 100 end
    return nil
end

local BAR = { hunger = "HungerBar", thirst = "ThirstBar" }

local function readHT(pawn, field, kind)
    local p
    local bar = prop(prop(pawn, "InGameUI"), BAR[kind])
    local b = num(prop(bar, "CurrentPercent"))
    if b then
        p = b * 100
    else
        local comp = prop(pawn, HT_COMP)
        local v = num(prop(comp, field))
        if not v then return nil end
        p = v / maxOf(comp, kind) * 100
    end
    if cfg.invertHungerThirst then p = 100 - p end
    return p
end

local function readRadiation(pawn)
    local rt = prop(prop(pawn, "InGameUI"), "RadText")
    if valid(rt) then
        local ok, txt = pcall(function() return rt:GetText():ToString() end)
        local numText = ok and txt and txt:match("(%d+[%.,]?%d*)")
        local n = numText and tonumber((numText:gsub(",", ".")))
        log.debug("RadText = '" .. tostring(ok and txt) .. "'")
        if n then return math.max(0, math.min(100, n)) end
    end
    local comp = prop(pawn, "RadiationComponent")
    local v = num(prop(comp, "CurrentRadiation"))
    if not v then return nil end
    local p = v / maxOf(comp, "radiation") * 100
    return math.max(0, math.min(100, p))
end

local function readAll(pawn)
    return {
        health = readHealth(pawn),
        hunger = readHT(pawn, "CurrentHunger", "hunger"),
        thirst = readHT(pawn, "CurrentThirst", "thirst"),
        radiation = readRadiation(pawn),
    }
end

local function dumpOnce(pawn)
    if dumped or not log.verbose then return end
    dumped = true
    local comp = prop(pawn, HT_COMP)
    if not valid(comp) then log.debug("no Hunger&ThirstComponent on character " .. className(pawn)); return end
    local names = {}
    pcall(function()
        comp:GetClass():ForEachProperty(function(p)
            local n = p:GetFName():ToString()
            names[#names + 1] = n .. "=" .. tostring(prop(comp, n))
        end)
    end)
    log.debug("Hunger&ThirstComponent: " .. table.concat(names, ", "))
end

local DEFAULT_COLORS = {
    warn = { 1.0, 0.8, 0.1 },
    crit = { 1.0, 0.2, 0.15 },
}

local function colourOf(name)
    local c = (cfg.colors and cfg.colors[name]) or DEFAULT_COLORS[name] or DEFAULT_COLORS.warn
    return { R = c[1] or 1, G = c[2] or 1, B = c[3] or 1, A = 1 }
end

local ICON_WIDGET = { hunger = "HungerIcon", thirst = "ThirstIcon" }
local ICON_ASSETS = {
    health     = { "/Game/UI/Textures/Skills/HEALTH_REGEN.HEALTH_REGEN", "/Game/UI/Textures/Cross.Cross" },
    radiation  = { "/Game/UI/Textures/Medical/rad01.rad01", "/Game/UI/Textures/RadSymbolCentered.RadSymbolCentered" },
    hunger     = { "/Game/UI/Textures/hunger.hunger" },
    thirst     = { "/Game/UI/Textures/thirst.thirst" },
    bleed      = { "/Game/UI/Textures/Medical/bleed01.bleed01" },
    heavyBleed = { "/Game/UI/Textures/Medical/bleed02.bleed02" },
    brokenBone = { "/Game/UI/Textures/Medical/brokenbone.brokenbone" },
    infection  = { "/Game/UI/Textures/Medical/Infection.Infection", "/Game/UI/Textures/UI_Infection.UI_Infection" },
}
local iconCache, iconLoadTried = {}, {}

local function assetIcon(path)
    local t = find(path)
    if t then return t end
    if not iconLoadTried[path] and LoadAsset then
        iconLoadTried[path] = true
        pcall(LoadAsset, path:match("^([^%.]+)"))
        t = find(path)
    end
    return t
end

local function iconOf(pc, kind)
    if not kind then return nil end
    if valid(iconCache[kind]) then return iconCache[kind] end
    local res
    local wname = ICON_WIDGET[kind]
    if wname then
        local img = prop(prop(prop(pc, "Pawn"), "InGameUI"), wname)
        if valid(img) then
            local ok, r = pcall(function() return img.Brush.ResourceObject end)
            if ok and valid(r) then res = r end
        end
    end
    if not res then
        for _, path in ipairs(ICON_ASSETS[kind] or {}) do
            res = assetIcon(path)
            if res then break end
        end
    end
    if res then iconCache[kind] = res end
    log.debug("icon " .. kind .. ": " .. (res and className(res) or "none"))
    return res
end

local pendingColour = {}
local coloured = {}

local function colourPending()
    if #pendingColour == 0 then return end
    local now = os.clock()
    local ok, all = pcall(FindAllOf, "NotficationUI_C")
    if ok and type(all) == "table" then
        for _, w in ipairs(all) do
            local tb = prop(w, "Text")
            if valid(tb) then
                local okt, txt = pcall(function() return tb:GetText():ToString() end)
                if okt and txt then
                    for i = #pendingColour, 1, -1 do
                        local p = pendingColour[i]
                        local key = tostring(w:GetAddress()) .. "|" .. txt
                        if p.text == txt and not coloured[key] then
                            local c = p.colour
                            if pcall(function()
                                tb:SetColorAndOpacity({ SpecifiedColor = c, ColorUseRule = 0 })
                            end) then
                                coloured[key] = true
                                table.remove(pendingColour, i)
                                break
                            end
                        end
                    end
                end
            end
        end
    end
    for i = #pendingColour, 1, -1 do
        if now > pendingColour[i].untilT then table.remove(pendingColour, i) end
    end
    local n = 0
    for _ in pairs(coloured) do n = n + 1 end
    if n > 200 then coloured = {} end
end

local function notify(pc, text, style, kind)
    log.info(text)
    if not valid(gfl) then gfl = find(GFL_CDO) end
    if not valid(gfl) then return end
    local colour = colourOf(style)
    local icon = cfg.icons ~= false and iconOf(pc, kind) or nil
    local ok, err = pcall(function()
        gfl:CreateNotificationUI(FText(text), icon, colour, cfg.messageSeconds, true, pc)
    end)
    if not ok and icon then
        ok, err = pcall(function()
            gfl:CreateNotificationUI(FText(text), nil, colour, cfg.messageSeconds, true, pc)
        end)
    end
    if not ok then log.info("notification failed: " .. tostring(err)); return end
    if cfg.colorText ~= false then
        pendingColour[#pendingColour + 1] = { text = text, colour = colour, untilT = os.clock() + 4 }
        colourPending()
    end
end

local function getSound()
    if valid(sound) then return sound end
    for _, p in ipairs(SOUNDS) do
        local s = find(p)
        if s then sound = s; return s end
    end
    if not soundTried and LoadAsset then
        soundTried = true
        pcall(LoadAsset, SOUNDS[1]:match("^([^%.]+)"))
        sound = find(SOUNDS[1])
    end
    return sound
end

local beepPc, beepSound

local function beepOne()
    pcall(function() gps:PlaySound2D(beepPc, beepSound, cfg.soundVolume, BEEP_PITCH, 0.0, nil, nil, true) end)
end

local function beep(pc, count)
    if not cfg.sound then return end
    if not valid(gps) then gps = find(GPS_CDO) end
    local s = getSound()
    if not valid(gps) or not s then log.debug("no sound available"); return end
    beepPc, beepSound = pc, s
    log.debug("Beep x" .. count)
    beepOne()
    for i = 1, count - 1 do
        ExecuteInGameThreadWithDelay(SECOND_BEEP_MS * i, beepOne)
    end
end

local function levelOf(kind, p) return levels.levelOf(cfg, kind, p) end

local function pct(p) return p and string.format("%d %%", math.floor(p + 0.5)) or "?" end

local MED = {
    { "Bleed?", "bleed", "bleed" },
    { "HeavyBleed?", "heavyBleed", "heavyBleed" },
    { "BrokenBone?", "brokenBone", "brokenBone" },
    { "Infection?", "infection", "infection" },
}

local function tick()
    local pc = localPC()
    if not pc or not inGame(pc) then pawnSeen = nil; return end
    local pawn = prop(pc, "Pawn")
    if not valid(pawn) then pawnSeen = nil; return end

    local now = os.clock()
    local addr = tostring(pawn:GetAddress())
    if pawnSeen ~= addr then
        pawnSeen, pawnSince = addr, now
        state, medState = {}, {}
        gear.reset(gearState)
        log.debug("character found: " .. className(pawn))
    end
    if now - pawnSince < GRACE_S then return end
    dumpOnce(pawn)
    if oldModPending then
        oldModPending = false
        notify(pc, L.oldMod, "crit", nil)
        beep(pc, 2)
    end

    local v = readAll(pawn)
    local sig = string.format("health=%s hunger=%s thirst=%s radiation=%s", pct(v.health), pct(v.hunger), pct(v.thirst), pct(v.radiation))
    if sig ~= lastSig then lastSig = sig; log.debug(sig) end
    if v.health and v.health <= 0 then state, medState = {}, {}; gear.reset(gearState); return end

    local lines, deepest = {}, 0
    for _, kind in ipairs(ORDER) do
        local p = v[kind]
        local st = state[kind] or {}
        state[kind] = st
        local lvl = levels.step(st, levelOf(kind, p))
        if lvl > 0 then
            local head = lvl == 2 and L.crit or L.warn
            lines[#lines + 1] = { string.format("%s: %s %s - %s", head, LABEL[kind], pct(p), ADVICE[kind]),
                                  lvl == 2 and "crit" or "warn", kind }
            deepest = math.max(deepest, lvl)
        end
    end

    if cfg.gearWarnings then
        local ok, items, equipped = pcall(gearread.readAll, pawn)
        if ok then
            local readings = gear.collect(items, equipped)
            if log.verbose then
                local parts = {}
                for _, r in ipairs(readings) do parts[#parts + 1] = r.label .. "=" .. pct(gear.percent(r.value, r.max)) end
                local gsig = table.concat(parts, ", ")
                if gsig ~= lastGearSig then lastGearSig = gsig; log.debug("gear: " .. gsig) end
            end
            for _, a in ipairs(gear.tick(gearState, readings, levels.gearThresholds(cfg))) do
                local head = a.tier == 3 and L.failing or a.tier == 2 and L.crit or L.warn
                lines[#lines + 1] = { string.format("%s: %s %s - %s", head, a.reading.label, pct(a.pct), gear.advice(L.gear, a.reading)),
                                      a.tier == 1 and "warn" or "crit", nil }
                deepest = math.max(deepest, a.tier)
            end
        else
            log.debug("gear read failed: " .. tostring(items))
        end
    end

    if cfg.medicalWarnings then
        local sick = prop(prop(pawn, "RadiationComponent"), "RadiationSickness?")
        if sick == nil then sick = prop(prop(pawn, "MedicalComponent"), "RadiationSickness?") end
        sick = sick == true
        if sick and not medState.radSick then
            lines[#lines + 1] = { L.sickness, "crit", "radiation" }
        end
        medState.radSick = sick or nil
    end

    if cfg.medicalWarnings then
        local med = prop(pawn, "MedicalComponent")
        for _, m in ipairs(MED) do
            local on = prop(med, m[1]) == true
            if on and not medState[m[1]] then lines[#lines + 1] = { L[m[2]], "crit", m[3] } end
            medState[m[1]] = on or nil
        end
    end

    if #lines > 0 then
        for _, line in ipairs(lines) do notify(pc, line[1], line[2], line[3]) end
        beep(pc, math.max(deepest, 1))
    end
end

loadConfig()

local function safe(name, fn)
    return function()
        local ok, err = pcall(fn)
        if not ok then log.info(name .. ": " .. tostring(err)) end
    end
end

LoopInGameThreadWithDelay(1000, safe("tick", tick))
LoopInGameThreadWithDelay(100, safe("colour", colourPending))

log.info("loaded" .. (log.verbose and ", debug logging on" or ""))
if oldModPending then log.info(TEXTS.en.oldMod) end