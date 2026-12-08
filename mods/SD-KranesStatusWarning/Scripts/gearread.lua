local gearread = {}

local F_ITEMS = "ContainerItems_16_16E3D87B4C0AC5D6C9C861B96B5ABA8B"
local F_USID = "UniqueServerID_37_C49AE0DA449ACAE3BE4633A263303B68"
local F_INFO = "ItemInfo_25_937A083B4BD3D9B590E0A69C76A4F6F7"
local F_ITEMID = "ItemID_28_01CA27D84AF7D1014D9E2E83894C1848"
local F_DUR = "Durability_22_A3557C454274D193D47AB9B71FB0C0CA"
local F_CONT_UID = "ReplicationUID_23_EB27D09649B6E02591DCA98708B06332"
local F_SUBS = "SubContainers_35_9B8F8C174A191BE2B5DAE19C1EB3FAAE"
local F_SUB_ID = "UniqueID_9_C5CA265F40546A19DEB2539CEC625BC7"

local function gs(g) return string.format("%d:%d:%d:%d", g.A, g.B, g.C, g.D) end

local names = {}

local function readItem(item, cuid)
    local info = item[F_INFO]
    local d = info[F_DUR]
    local uid = gs(item[F_USID])
    local n = names[uid]
    if not n then
        local da = info[F_ITEMID]
        n = { asset = da:GetFName():ToString(), name = da.Name:ToString() }
        names[uid] = n
    end
    local e = { uid = uid, cuid = cuid, subs = {}, x = d.X, y = d.Y, asset = n.asset, name = n.name }
    local subs = item[F_SUBS]
    for i = 1, #subs do e.subs[i] = gs(subs[i][F_SUB_ID]) end
    return e
end

local function readCont(cont, items)
    local cuid = gs(cont[F_CONT_UID])
    local list = cont[F_ITEMS]
    for i = 1, #list do
        local ok, e = pcall(readItem, list[i], cuid)
        if ok then items[#items + 1] = e end
    end
end

function gearread.readAll(pawn)
    local items, equipped = {}, {}
    pawn.BP_JigHelperComp.EquipmentUIDs:ForEach(function(k, v)
        local uid = gs(v:get())
        if uid ~= "0:0:0:0" then equipped[uid] = k:get().TagName:ToString() end
    end)
    local conts = pawn.BP_JigMultiplayer.MainJigContainers
    for i = 1, #conts do pcall(readCont, conts[i], items) end
    return items, equipped
end

return gearread
