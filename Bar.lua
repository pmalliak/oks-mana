-- Bar.lua: the consumable bar. One secure button per bar entry; each entry is a group
-- of items (different foods, elixirs with the same stat...) and the button uses the
-- first one you have, like a macro step. Each entry also says where it shows: by
-- place (world, dungeon, raid, battleground) and by group (solo, party, raid).
-- Buttons can only change out of combat; changes asked for in combat wait for it to end.
local ADDON, ns = ...

-- "rest" = resting outside instances (cities, inns); "world" = the rest of the world.
ns.WHERE = { { "rest", "Rest" }, { "world", "World" }, { "dungeon", "Dungeon" }, { "raid", "Raid" },
             { "pvp", "BG" } } -- Forever has no arenas
ns.GROUPS = { { "solo", "Solo" }, { "party", "Party" }, { "raidgroup", "Raid grp" } }

-- Where you are now: place key and group key.
function ns.Context()
    local place = "world"
    local inInstance, kind = IsInInstance()
    if inInstance then
        if kind == "raid" then place = "raid"
        elseif kind == "pvp" or kind == "arena" then place = "pvp"
        elseif kind == "party" or kind == "scenario" then place = "dungeon" end
    elseif IsResting and IsResting() then
        place = "rest"
    end
    local group = "solo"
    if IsInRaid and IsInRaid() then group = "raidgroup"
    elseif IsInGroup and IsInGroup() then group = "party" end
    return place, group
end

-- Hide while buffed ----------------------------------------------------------------
-- entry.buffHide: the button hides while you have the buff. entry.buff: buff names or
-- spell IDs, comma separated; empty = the spell of the group's items (their own effect).
-- Aura data can be secret in combat: those auras are skipped, and the bar only changes
-- out of combat anyway.

local function ItemSpell(id)
    if ns.IsSpell(id) then return ns.SpellName(-id), -id end
    local f = (C_Item and C_Item.GetItemSpell) or GetItemSpell
    if not f then return end
    local ok, name, sid = pcall(f, id)
    if ok then return name, sid end
end

local function Secret(v) return issecretvalue and issecretvalue(v) end

local function PlayerBuffs()
    local names, ids, durs = {}, {}, {}
    for i = 1, 255 do
        local name, sid, exp, dur
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local a = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
            if not a then break end
            name, sid, exp, dur = a.name, a.spellId, a.expirationTime, a.duration
        elseif UnitBuff then
            local r = { UnitBuff("player", i) }
            if not r[1] then break end
            name, sid, exp, dur = r[1], r[10], r[6], r[5]
        else
            break
        end
        -- value: when it runs out (GetTime clock), math.huge for no end or can't tell
        if type(exp) ~= "number" or Secret(exp) or exp <= 0 then exp = math.huge end
        if type(dur) == "number" and not Secret(dur) and dur > 0 and exp ~= math.huge then durs[exp] = dur end
        if type(name) == "string" and not Secret(name) then names[name:lower()] = exp end
        if type(sid) == "number" and not Secret(sid) then ids[sid] = exp end
    end
    return names, ids, durs
end

-- What the entry watches: numbers are spell IDs, strings are lower case buff names.
function ns.BuffWords(entry)
    local out = {}
    if entry.buff and entry.buff:match("%S") then
        for w in entry.buff:gmatch("[^,]+") do
            w = w:match("^%s*(.-)%s*$")
            if w ~= "" then out[#out + 1] = tonumber(w) or w:lower() end
        end
    else
        local weapon, food = false, false
        for _, id in ipairs(entry.items) do
            local name, sid = ItemSpell(id)
            if type(sid) == "number" then out[#out + 1] = sid end
            if type(name) == "string" and name ~= "" then
                name = name:lower()
                out[#out + 1] = name
                if name:find("food") or name:find("well fed") then food = true end
            end
            -- oils, sharpening stones, weightstones and mage imbue scrolls put no buff on
            -- you: they enchant the weapon, so watch the weapon instead
            local item = not ns.IsSpell(id) and ns.NameOf(id)
            if type(item) == "string" then
                item = item:lower()
                if item:find("%f[%a]oil%f[%A]") or item:find("sharpening stone") or item:find("weightstone")
                    or item:find("whetstone") or item:find("imbue") then
                    weapon = true
                end
            end
        end
        if weapon then out[#out + 1] = "weapon" end
        if food then out[#out + 1] = "well fed" end -- eating gives "Food", then Well Fed stays
    end
    return out
end

-- Effects on a weapon. On WoW Forever a weapon can carry an imbue (mage scrolls, shaman
-- imbues, poisons) AND a temporary enchant (oils, stones) at the same time, and the old
-- GetWeaponEnchantInfo() reports only one of them (the imbue). C_Item.GetWeaponEnchantInfo
-- (slot) lists them all. Returns a list of { id = enchantID or nil, kind = "imbue" or
-- "temp" or nil }, or nil when the game can't tell (secret values).
local function Readable(v) return v ~= nil and not Secret(v) end

local function HandEffects(offHand)
    local api = C_Item and C_Item.GetWeaponEnchantInfo
    local WS, ET = Enum and Enum.WeaponSlot, Enum and Enum.ItemEnchantType
    if api and WS and ET then
        local slot = offHand and WS.OffHand or WS.MainHand
        local ok, list = pcall(api, slot)
        if ok and type(list) == "table" and not Secret(list) then
            local out = {}
            for _, e in pairs(list) do
                if type(e) == "table" then
                    local has, kind, left = e.hasEnchant, e.enchantType, e.timeLeft
                    if not (Readable(has) and Readable(kind) and Readable(left)) then return nil end
                    if has and left > 0 then
                        local id = e.enchantID
                        if not Readable(id) or type(id) ~= "number" or id == 0 then id = nil end
                        out[#out + 1] = { id = id, ends = GetTime() + left / 1000,
                            kind = (kind == ET.Imbue and "imbue") or (kind == ET.Temporary and "temp") or nil }
                    end
                end
            end
            return out
        end
        if ok and type(list) == "table" then return nil end -- secret
    end
    -- older clients: one enchant per hand, type unknown
    if not GetWeaponEnchantInfo then return {} end
    local ok, hasMain, _, _, idMain, hasOff, _, _, idOff = pcall(GetWeaponEnchantInfo)
    if not ok then return {} end
    local has, id = hasMain, idMain
    if offHand then has, id = hasOff, idOff end
    if Secret(has) then return nil end
    if not has then return {} end
    if Secret(id) or type(id) ~= "number" or id == 0 then id = nil end
    return { { id = id } }
end

local function IdSet(list)
    local set = {}
    for _, e in ipairs(list or {}) do if e.id then set[e.id] = true end end
    return set
end

-- Imbue scrolls make imbues; oils and stones make temporary enchants.
local function WantKind(entry)
    for _, id in ipairs(entry.items) do
        local n = not ns.IsSpell(id) and ns.NameOf(id)
        if type(n) == "string" and n:lower():find("imbue") then return "imbue" end
    end
    return "temp"
end

-- Which enchant each oil/stone/scroll puts on the weapon is learned: you click it on the
-- bar, and the new enchant that shows up on that hand within 30 s is its own (db.enchantOf).
function ns.NoteWeaponUse(itemId, offHand)
    if not itemId or ns.IsSpell(itemId) then return end
    ns.lastWeaponUse = { id = itemId, offHand = offHand and true or false, kind = WantKind({ items = { itemId } }),
        before = IdSet(HandEffects(offHand)), t = GetTime() }
end

local function Learn()
    local u = ns.lastWeaponUse
    if not u then return end
    if GetTime() - u.t > 30 then ns.lastWeaponUse = nil; return end
    local list = HandEffects(u.offHand)
    if not list then return end
    local new
    local want = u.kind
    for _, e in ipairs(list) do
        if e.id and not u.before[e.id] and (e.kind == nil or want == nil or e.kind == want) then new = e.id end
    end
    if new then
        ns.db.enchantOf = ns.db.enchantOf or {}
        -- an enchant belongs to one item: forget it on any other item
        for item, e in pairs(ns.db.enchantOf) do if e == new then ns.db.enchantOf[item] = nil end end
        ns.db.enchantOf[u.id] = new
        ns.lastWeaponUse = nil
    end
end

-- Does the entry's hand (main, or off with entry.offHand) have this row's effect on it?
-- An effect learned for one of the row's items counts. An effect learned for another
-- item doesn't. Any other effect counts when its type fits the row (imbue for scrolls,
-- temporary for oils and stones; unknown type counts). Can't tell = hidden.
local function WeaponEnchanted(entry)
    Learn()
    local list = HandEffects(entry.offHand)
    if not list then return math.huge end
    local known = ns.db and ns.db.enchantOf or {}
    local mine, other = {}, {}
    for item, e in pairs(known) do other[e] = true end
    for _, item in ipairs(entry.items) do
        if known[item] then mine[known[item]] = true; other[known[item]] = nil end
    end
    local want = WantKind(entry)
    for _, e in ipairs(list) do
        if e.kind then
            -- the game says what kind it is: an imbue hides imbue scrolls, a temporary
            -- enchant hides oils and stones; what was learned doesn't matter
            if e.kind == want then return e.ends or math.huge end
        elseif e.id and mine[e.id] then return e.ends or math.huge
        elseif not (e.id and other[e.id]) then return e.ends or math.huge end
    end
    return false
end

-- For /okm why: the effects on each hand and what the bar learned.
function ns.WeaponInfo()
    local function Hand(off)
        local list = HandEffects(off)
        if not list then return "can't tell (secret)" end
        if #list == 0 then return "none" end
        local t = {}
        for _, e in ipairs(list) do t[#t + 1] = tostring(e.kind or "enchant") .. " " .. tostring(e.id or "?") end
        return table.concat(t, " + ")
    end
    local parts = {}
    for item, e in pairs(ns.db and ns.db.enchantOf or {}) do
        parts[#parts + 1] = tostring(ns.NameOf(item) or item) .. " = " .. tostring(e)
    end
    return ("main hand: %s, off hand: %s; learned: %s"):format(Hand(false), Hand(true),
        #parts > 0 and table.concat(parts, ", ") or "nothing yet")
end

-- When the entry's buff (or weapon effect) runs out, on the GetTime clock: math.huge
-- when it has no end or the game can't tell, nil when you don't have it.
function ns.BuffEnds(entry)
    local names, ids, durs = PlayerBuffs()
    local best
    for _, w in ipairs(ns.BuffWords(entry)) do
        local ends
        if w == "weapon" then ends = WeaponEnchanted(entry) or nil
        elseif type(w) == "number" then ends = ids[w]
        elseif type(w) == "string" then ends = names[w] end
        if ends and (not best or ends > best) then best = ends end
    end
    return best, best and durs[best]
end

-- Seconds before the end when the button shows again (Bar tab: "Show again under", minutes).
-- Short buffs (not much longer than the warning): a quarter of their length, so a
-- 5 minute buff still hides; longer buffs get the full warning.
local function WarnSeconds(dur)
    local w = math.max(0, tonumber(ns.db and ns.db.barBuffWarn) or 0) * 60
    if dur and dur > 0 and dur <= w * 1.5 then w = dur / 4 end
    return w
end

-- Hidden while buffed, unless the buff ends within the warning time: then the button is
-- back, with a countdown on it (ns.BuffSoon gives the end time).
function ns.Buffed(entry)
    if not entry.buffHide then return false end
    local ends, dur = ns.BuffEnds(entry)
    if not ends then return false end
    local warn = WarnSeconds(dur)
    if warn > 0 and ends ~= math.huge and ends - GetTime() <= warn then return false end
    return true
end
function ns.BuffSoon(entry)
    if not entry.buffHide then return nil end
    local ends, dur = ns.BuffEnds(entry)
    local warn = WarnSeconds(dur)
    if ends and ends ~= math.huge and warn > 0 and ends - GetTime() <= warn and ends > GetTime() then return ends end
end

-- Weapon oils and imbues run out with no event: look every 15 s (out of combat) and
-- redraw when a button's hidden-by-buff state changed.
local wasBuffed = setmetatable({}, { __mode = "k" }) -- not saved
function ns.BuffTick()
    if InCombatLockdown() or not ns.db then return end
    local changed = false
    for _, e in ipairs(ns.Steps("bar")) do
        local now = e.buffHide and ns.Buffed(e) or false
        if now ~= (wasBuffed[e] or false) then changed = true end
        wasBuffed[e] = now or nil
    end
    if changed then ns.BarAuraChanged() end
end

-- Should this entry show here? Hidden when its place or its group is switched off,
-- or while its buff is up.
local function Fighting() return ns.inFight or (InCombatLockdown and InCombatLockdown()) and true or false end
function ns.ShowsHere(entry, place, group)
    if not entry.on then return false end
    local hide = entry.hide or {}
    if hide[place] or hide[group] then return false end
    if entry.combat == "in" and not Fighting() then return false end
    if entry.combat == "out" and Fighting() then return false end
    return not ns.Buffed(entry)
end

-- Why a bar row is not on the bar (for /okm why). nil = it shows.
function ns.WhyHidden(entry, place, group)
    if not entry.on then return "switched off" end
    local hide = entry.hide or {}
    if hide[place] then return "hidden in " .. tostring(place) end
    if hide[group] then return "hidden in " .. tostring(group) end
    if entry.combat == "in" and not Fighting() then return "set to show in combat only" end
    if entry.combat == "out" and Fighting() then return "set to show out of combat only" end
    if entry.buffHide and ns.Buffed(entry) then
        local names, ids = PlayerBuffs()
        for _, w in ipairs(ns.BuffWords(entry)) do
            if w == "weapon" then
                if WeaponEnchanted(entry) then
                    return "Buff is on and your " .. (entry.offHand and "off hand" or "main hand")
                        .. " weapon already has an oil, stone or imbue on it"
                end
            elseif (type(w) == "number" and ids[w]) or (type(w) == "string" and names[w]) then
                return "Buff is on and you have the buff " .. tostring(w)
            end
        end
    end
    if not ns.ItemFor(entry) and ns.db.barHideEmpty then return "you have none (Hide empty is on)" end
end

local bar, mover, flyout, holder
local combatDriver = false
local auraWaiting = false -- a buff changed while the picker was open
local buttons = {}

-- The countdown text: plain text from a time saved out of combat, so it also runs in combat.
-- A buff renewed in a fight: the button can't change, but its countdown can.
-- Keeps the old time when the new one can't be read (secret in combat); at most twice a second.
local lastRefresh = 0
function ns.BuffRefresh()
    if GetTime() - lastRefresh < 0.5 then return end
    lastRefresh = GetTime()
    for _, b in ipairs(buttons) do
        if b:IsShown() and b.entry and b.entry.buffHide then
            local ends = ns.BuffEnds(b.entry)
            if ends and ends ~= math.huge then b.buffEnds = ns.BuffSoon(b.entry) end
        end
    end
    ns.BuffCountdown()
end

function ns.BuffCountdown()
    local now = GetTime()
    for _, b in ipairs(buttons) do
        local left = b.buffEnds and b.buffEnds - now
        if left and left > 0 and b:IsShown() then
            b.left:SetText(left >= 60 and ("%d:%02d"):format(math.floor(left / 60), math.floor(left % 60)) or ("%ds"):format(math.floor(left)))
            b.left:Show()
        else
            b.left:Hide()
        end
    end
end
if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(1, function() if ns.BuffCountdown then pcall(ns.BuffCountdown) end end) end

local flyButtons = {}

-- The item a bar button uses: the one you picked from its flyout while you still have
-- it, otherwise the first one of the group you have.
function ns.ItemFor(entry)
    local pick = entry.pick
    if pick and ns.Have(pick) then
        for _, id in ipairs(entry.items) do if id == pick then return pick end end
    end
    return ns.BestOf(entry)
end

-- Style ---------------------------------------------------------------------------------

ns.BORDER_COLORS = {
    { "black", "Black", { 0, 0, 0, 1 } },
    { "grey", "Grey", { 0.22, 0.23, 0.25, 1 } },
    { "peach", "Peach", { 0.96, 0.66, 0.46, 1 } },
    { "gold", "Gold", { 1, 0.82, 0, 1 } },
    { "class", "Class", nil },
}

local function BorderColor(which)
    local key = which or ns.db.barBorderColor
    for _, c in ipairs(ns.BORDER_COLORS) do
        if c[1] == key then
            if c[3] then return c[3] end
            local _, class = UnitClass("player")
            local cc = class and (C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(class)
                or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]))
            if cc then return { cc.r, cc.g, cc.b, 1 } end
        end
    end
    return { 0, 0, 0, 1 }
end
ns.BorderColorOf = BorderColor

-- Fonts: the game's own, plus every font LibSharedMedia knows (EllesmereUI and others add theirs).
function ns.FontNames()
    local names = { "Default" }
    local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
    if LSM and LSM.List then
        for _, n in ipairs(LSM:List("font")) do names[#names + 1] = n end
    end
    return names
end

local function FontPath(which)
    local name = which or ns.db.barFont
    local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
    if name and name ~= "Default" and LSM and LSM.Fetch then
        local path = LSM:Fetch("font", name, true)
        if path then return path end
    end
    return STANDARD_TEXT_FONT
end
ns.FontPath = FontPath

local cdFont
local function StyleButton(b, size)
    local db = ns.db
    local edge = math.max(0, math.min(4, tonumber(db.barBorder) or 1))
    b:SetSize(size, size)
    b.icon:ClearAllPoints()
    b.icon:SetPoint("TOPLEFT", edge, -edge)
    b.icon:SetPoint("BOTTOMRIGHT", -edge, edge)
    local c = BorderColor()
    b.edge:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
    b.edge:SetShown(edge > 0)
    b.count:SetFont(FontPath(), tonumber(db.barCountSize) or 11, "OUTLINE")
    b.count:SetShown(db.barShowCount)
    if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(not db.barCdNumbers) end
    -- cooldown numbers: your font, size from the option (0 = grows with the button)
    local n = tonumber(db.barCdSize) or 0
    if n <= 0 then n = math.floor(size * 0.45 + 0.5) end
    if b.cd.SetCountdownFont and CreateFont then
        -- a font object the cooldown uses for its numbers (how EllesmereUI does it)
        cdFont = cdFont or CreateFont("OKSManaCdFont")
        cdFont:SetFont(FontPath(), n, "OUTLINE")
        cdFont:SetTextColor(1, 1, 1)
        b.cd:SetCountdownFont("OKSManaCdFont")
    end
    local fs = b.cd.GetCountdownFontString and b.cd:GetCountdownFontString()
    if fs and fs.SetFont then fs:SetFont(FontPath(), n, "OUTLINE") end
end

local function ItemIcon(id) return ns.IconOf(id) end

-- Point a secure button at an item (used on the chosen weapon when it asks for one)
-- or at a spell (cast by name, so the highest rank you know).
local function SetAction(b, id, offHand)
    if ns.IsSpell(id) then
        b:SetAttribute("type", "spell")
        b:SetAttribute("spell", ns.SpellName(-id) or -id)
        b:SetAttribute("unit", "player") -- bar spells always go on you, whatever you target
        b:SetAttribute("item", nil)
        b:SetAttribute("target-slot", nil)
    else
        b:SetAttribute("type", "item")
        b:SetAttribute("spell", nil)
        b:SetAttribute("unit", nil)
        b:SetAttribute("item", "item:" .. id)
        b:SetAttribute("target-slot", offHand and 17 or 16)
    end
end

local function Corner()
    local db = ns.db
    return (db.barGrowY == "UP" and "BOTTOM" or "TOP") .. (db.barGrowX == "LEFT" and "RIGHT" or "LEFT")
end
local function SavePosition()
    ns.PinCorner(bar, Corner(), "barPoint")
end

local function MakeBar()
    -- The holder only exists for "Hide in combat": a state driver shows and hides it
    -- with the game's own combat state, which also works in combat (addon code can't).
    holder = CreateFrame("Frame", "OKSManaBarHolder", UIParent)
    holder:SetAllPoints(UIParent)
    bar = CreateFrame("Frame", "OKSManaBar", holder)
    bar:SetSize(40, 40)
    local p = ns.db.barPoint
    if p then bar:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else bar:SetPoint("CENTER", UIParent, "CENTER", 0, -220) end
    bar:SetMovable(true)
    bar:SetClampedToScreen(true)
    -- shown only while unlocked: drag handle over the buttons
    mover = CreateFrame("Frame", nil, bar, BackdropTemplateMixin and "BackdropTemplate" or nil)
    mover:SetAllPoints()
    mover:SetFrameLevel(bar:GetFrameLevel() + 20)
    if mover.SetBackdrop then
        mover:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        mover:SetBackdropColor(0.96, 0.66, 0.46, 0.25)
        mover:SetBackdropBorderColor(0.96, 0.66, 0.46, 1)
    end
    mover.text = mover:CreateFontString(nil, "OVERLAY")
    mover.text:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    mover.text:SetPoint("BOTTOM", mover, "TOP", 0, 2)
    mover.text:SetText("OKS Mana bar: drag to move, /okm lock")
    mover:EnableMouse(true)
    mover:RegisterForDrag("LeftButton")
    mover:SetScript("OnDragStart", function()
        if InCombatLockdown() then return end -- the bar holds secure buttons
        bar.moving = true
        bar:StartMoving()
    end)
    mover:SetScript("OnDragStop", function()
        if not bar.moving then return end
        bar.moving = nil
        bar:StopMovingOrSizing()
        SavePosition()
    end)
end

-- Where the item picker pops out: "UP", "DOWN", "LEFT" or "RIGHT".
-- "AUTO" pops out away from the bar's rows (up when rows grow down).
function ns.FlyDir()
    local dir = ns.db.barFlyDir or "AUTO"
    if dir == "AUTO" then dir = ns.db.barGrowY ~= "UP" and "UP" or "DOWN" end
    return dir
end

-- Tooltip on the side opposite the picker, so the two never overlap.
local TIP_POINT = {
    UP = { "TOP", "BOTTOM", 0, -4 },
    DOWN = { "BOTTOM", "TOP", 0, 4 },
    LEFT = { "LEFT", "RIGHT", 4, 0 },
    RIGHT = { "RIGHT", "LEFT", -4, 0 },
}
local function TipOwner(self)
    local p = TIP_POINT[ns.FlyDir()] or TIP_POINT.UP
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    GameTooltip:SetPoint(p[1], self, p[2], p[3], p[4])
end

local function MakeButton(i)
    local b = CreateFrame("Button", "OKSManaBarButton" .. i, bar, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetAttribute("type", "item")
    -- Oils, sharpening stones and mage weapon scrolls ask for a weapon after use: the
    -- secure button then uses it on this inventory slot (16 main hand, 17 off hand).
    -- Items that need no target ignore it.
    b:SetAttribute("target-slot", 16)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 1, -1)
    b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.edge = b:CreateTexture(nil, "BACKGROUND")
    b.edge:SetAllPoints()
    b.edge:SetColorTexture(0, 0, 0, 1)
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints(b.icon)
    b.count = b:CreateFontString(nil, "OVERLAY")
    b.count:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    b.count:SetPoint("BOTTOMRIGHT", -2, 2)
    -- buff running out: minutes:seconds left, top of the icon
    b.left = b:CreateFontString(nil, "OVERLAY")
    b.left:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    b.left:SetPoint("TOP", 0, -2)
    b.left:SetTextColor(1, 0.55, 0.2)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    -- small arrow on the edge the picker opens from: more than one item to choose
    b.more = b:CreateTexture(nil, "OVERLAY", nil, 7)
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("UI-HUD-ActionBar-Flyout") then
        b.more:SetAtlas("UI-HUD-ActionBar-Flyout")
    else
        b.more:SetTexture("Interface\\Buttons\\ActionBarFlyoutButton")
        b.more:SetTexCoord(0.625, 0.984375, 0.7421875, 0.828125)
    end
    b.more.tc = { b.more:GetTexCoord() } -- ULx, ULy, LLx, LLy, URx, URy, LRx, LRy
    b.more:Hide()
    -- right click does nothing secure (an empty macro) and opens the flyout instead
    b:SetAttribute("type2", "macro")
    b:SetAttribute("macrotext2", "")
    b:HookScript("PostClick", function(self, mouse, down)
        if mouse == "RightButton" and not down then ns.ToggleFlyout(self) end
        if mouse ~= "RightButton" and not down and self.entry and ns.Buffed and not InCombatLockdown() then
            for _, w in ipairs(ns.BuffWords(self.entry)) do
                if w == "weapon" then ns.NoteWeaponUse(self.itemId, self.entry.offHand); break end
            end
        end
    end)
    b:SetScript("OnEnter", function(self)
        if not self.itemId or not ns.db.barTooltips then GameTooltip:Hide(); return end
        TipOwner(self)
        ns.TipFor(self.itemId)
        if self.entry and #self.entry.items > 1 then
            GameTooltip:AddLine("Right click: choose another one of this group", 0.6, 0.6, 0.6)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    return b
end

-- Flyout ------------------------------------------------------------------------------
-- Right click a bar button: the group's other items you have pop out next to it. Click
-- one to use it; the button keeps using that one from then on. Out of combat only (the
-- game doesn't let addons show secure buttons in combat).

local function MakeFlyButton(i)
    local b = CreateFrame("Button", "OKSManaFlyButton" .. i, flyout, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetAttribute("type", "item")
    b.edge = b:CreateTexture(nil, "BACKGROUND")
    b.edge:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.count = b:CreateFontString(nil, "OVERLAY")
    b.count:SetPoint("BOTTOMRIGHT", -2, 2)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:HookScript("PostClick", function(self, mouse, down)
        if self.entry then self.entry.pick = self.itemId end
        if down then return end
        if self.entry and not InCombatLockdown() then
            for _, w in ipairs(ns.BuffWords(self.entry)) do
                if w == "weapon" then ns.NoteWeaponUse(self.itemId, self.entry.offHand); break end
            end
        end
        if not InCombatLockdown() then flyout:Hide() end
        ns.Update()
    end)
    b:SetScript("OnEnter", function(self)
        if not self.itemId or not ns.db.barTooltips then GameTooltip:Hide(); return end
        TipOwner(self)
        ns.TipFor(self.itemId)
        GameTooltip:AddLine("Click: use it, and keep using this one", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    return b
end

function ns.ToggleFlyout(owner)
    if InCombatLockdown() then return end
    if not flyout then
        flyout = CreateFrame("Frame", "OKSManaFlyout", UIParent)
        flyout:SetFrameStrata("DIALOG")
        flyout:Hide()
        flyout:SetScript("OnHide", function()
            if auraWaiting then
                auraWaiting = false
                C_Timer.After(0, function() ns.BarUpdate(); if ns.RefreshUI then ns.RefreshUI() end end)
            end
        end)
    end
    if flyout:IsShown() and flyout.owner == owner then flyout:Hide(); return end
    local entry = owner.entry
    if not entry then return end
    local have = {}
    for _, id in ipairs(entry.items) do
        if id ~= owner.itemId and ns.Have(id) then have[#have + 1] = id end
    end
    if #have == 0 then flyout:Hide(); return end
    local size = owner:GetWidth() or 32
    local gap = math.max(0, tonumber(ns.db.barSpacing) or 3)
    local dir = ns.FlyDir()
    local c = { 0, 0, 0, 1 }
    for i, id in ipairs(have) do
        local b = flyButtons[i] or MakeFlyButton(i)
        flyButtons[i] = b
        b.itemId, b.entry = id, entry
        SetAction(b, id, entry.offHand)
        b:SetSize(size, size)
        local edge = math.max(0, math.min(4, tonumber(ns.db.barBorder) or 1))
        b.icon:ClearAllPoints()
        b.icon:SetPoint("TOPLEFT", edge, -edge)
        b.icon:SetPoint("BOTTOMRIGHT", -edge, edge)
        b.icon:SetTexture(ItemIcon(id))
        b.edge:SetColorTexture(c[1], c[2], c[3], 1)
        b.count:SetFont(STANDARD_TEXT_FONT, tonumber(ns.db.barCountSize) or 11, "OUTLINE")
        local n = ns.Count(id)
        b.count:SetText(n > 1 and n or "")
        b:ClearAllPoints()
        local off = i * (size + gap)
        if dir == "UP" then b:SetPoint("BOTTOM", owner, "BOTTOM", 0, off)
        elseif dir == "DOWN" then b:SetPoint("TOP", owner, "TOP", 0, -off)
        elseif dir == "LEFT" then b:SetPoint("RIGHT", owner, "RIGHT", -off, 0)
        else b:SetPoint("LEFT", owner, "LEFT", off, 0) end
        b:Show()
    end
    for i = #have + 1, #flyButtons do flyButtons[i]:Hide() end
    flyout.owner = owner
    flyout:SetAllPoints(owner)
    flyout:Show()
end

local function Cooldown(b)
    if not b.itemId then return end
    if ns.IsSpell(b.itemId) then
        local sid = -b.itemId
        -- the button casts by name, so read the rank it really casts
        local name = ns.SpellName(sid)
        if name and C_Spell and C_Spell.GetSpellInfo then
            local ok, si = pcall(C_Spell.GetSpellInfo, name)
            if ok and type(si) == "table" and type(si.spellID) == "number" and not Secret(si.spellID) then sid = si.spellID end
        end
        local info
        if C_Spell and C_Spell.GetSpellCooldown then
            local ok, r = pcall(C_Spell.GetSpellCooldown, sid)
            if ok and type(r) == "table" then info = r end
        end
        -- In combat the start and duration can be secret, and SetCooldown refuses them.
        -- A duration object still works there (as EllesmereUI's bars do it).
        if info and C_Spell.GetSpellCooldownDuration and b.cd.SetCooldownFromDurationObject then
            local active, gcd = info.isActive, info.isOnGCD
            if Secret(active) then active = true end
            if Secret(gcd) then gcd = false end
            if active and not gcd then
                local ok, dur = pcall(C_Spell.GetSpellCooldownDuration, sid)
                if ok and dur and pcall(b.cd.SetCooldownFromDurationObject, b.cd, dur) then return end
            else
                if b.cd.Clear then b.cd:Clear() end
                return
            end
        end
        local start, duration
        if info then
            start, duration = info.startTime, info.duration
        elseif GetSpellCooldown then
            local ok, s, d = pcall(GetSpellCooldown, sid)
            if ok then start, duration = s, d end
        end
        if start and not Secret(start) and not Secret(duration) then pcall(b.cd.SetCooldown, b.cd, start, duration) end
        return
    end
    local f = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
    if not f then return end
    local ok, start, duration, enable = pcall(f, b.itemId)
    if ok and start then pcall(b.cd.SetCooldown, b.cd, start, duration) end
end

-- The arrow points up when drawn unrotated; it sits on the picker's side. The last
-- value says which original corner each new corner (UL, LL, UR, LR) shows: a turn of
-- 0, 180, 90 clockwise or 90 counterclockwise.
local MORE = {
    UP = { "TOP", 0, 2, { 1, 2, 3, 4 } },
    DOWN = { "BOTTOM", 0, -2, { 4, 3, 2, 1 } },
    LEFT = { "LEFT", -2, 0, { 3, 1, 4, 2 } },
    RIGHT = { "RIGHT", 2, 0, { 2, 4, 1, 3 } },
}
local function TurnArrow(tex, order)
    local tc = tex.tc
    if not tc or #tc < 8 then return end
    local out = {}
    for i, c in ipairs(order) do
        out[i * 2 - 1], out[i * 2] = tc[c * 2 - 1], tc[c * 2]
    end
    tex:SetTexCoord(unpack(out))
end
local function Marker(b)
    local other = false
    if b.entry and b.itemId then
        for _, id in ipairs(b.entry.items) do
            if id ~= b.itemId and ns.Have(id) then other = true; break end
        end
    end
    if not other then b.more:Hide(); return end
    local m = MORE[ns.FlyDir()] or MORE.UP
    local size = b:GetWidth() or 32
    local long, short = math.max(8, size * 0.5), math.max(4, size * 0.22)
    if m[1] == "LEFT" or m[1] == "RIGHT" then b.more:SetSize(short, long) else b.more:SetSize(long, short) end
    b.more:ClearAllPoints()
    b.more:SetPoint(m[1], b, m[1], m[2], m[3])
    TurnArrow(b.more, m[4])
    b.more:Show()
end

-- With entry.sumCount the button shows how many of all the group's items you have.
local function Count(b)
    if not b.itemId then return end
    local n = ns.Count(b.itemId)
    if b.entry and b.entry.sumCount then
        n = 0
        for _, id in ipairs(b.entry.items) do n = n + ns.Count(id) end
    end
    b.count:SetText(n > 1 and n or "")
    b.icon:SetDesaturated(n == 0)
    Marker(b)
end

-- Cooldown swipes and counts change any time, also in combat (no protected calls).
-- A buff changed (out of combat): redraw, unless the picker is open; then when it closes.
function ns.BarAuraChanged()
    if flyout and flyout:IsShown() then auraWaiting = true; return end
    ns.BarUpdate()
    if ns.RefreshUI then ns.RefreshUI() end
end

-- Called on PLAYER_REGEN_DISABLED, just before combat lockdown starts.
function ns.BarCombatStart()
    if flyout and flyout:IsShown() then flyout:Hide() end
    if bar and bar.moving then bar.moving = nil; bar:StopMovingOrSizing(); SavePosition() end
end

function ns.BarCooldowns()
    for _, b in ipairs(buttons) do if b:IsShown() then Cooldown(b) end end
end
function ns.BarCounts()
    for _, b in ipairs(buttons) do if b:IsShown() then Count(b) end end
end

local waiting = false

-- Which buttons show and which item each one uses. Out of combat only.
function ns.BarUpdate()
    if InCombatLockdown() then
        if not waiting then waiting = true; ns.Update() end -- runs again after combat
        return
    end
    waiting = false
    if not bar then MakeBar() end
    if flyout then flyout:Hide() end
    local db = ns.db
    local place, group = ns.Context()
    local list = {}
    if db.barShown then
        for _, entry in ipairs(ns.Steps("bar")) do
            if ns.ShowsHere(entry, place, group) then
                local id = ns.ItemFor(entry)
                if id or not db.barHideEmpty then
                    list[#list + 1] = { entry = entry, item = id or entry.items[1] }
                end
            end
        end
    end
    local size = math.max(16, tonumber(db.barSize) or 32)
    local perRow = math.max(1, tonumber(db.barPerRow) or 12)
    local gap = math.max(0, tonumber(db.barSpacing) or 3)
    local dx = db.barGrowX == "LEFT" and -1 or 1
    local dy = db.barGrowY == "UP" and 1 or -1
    local anchor = (dy < 0 and "TOP" or "BOTTOM") .. (dx > 0 and "LEFT" or "RIGHT")
    for i, e in ipairs(list) do
        local b = buttons[i] or MakeButton(i)
        buttons[i] = b
        b.itemId = e.item
        b.entry = e.entry
        SetAction(b, e.item, e.entry.offHand)
        b.icon:SetTexture(ItemIcon(e.item))
        StyleButton(b, size)
        b:ClearAllPoints()
        local col, row = (i - 1) % perRow, math.floor((i - 1) / perRow)
        b:SetPoint(anchor, bar, anchor, dx * col * (size + gap), dy * row * (size + gap))
        b:Show()
        Count(b)
        Cooldown(b)
        b.buffEnds = ns.BuffSoon(e.entry)
        b.left:SetFont(FontPath(), math.max(9, math.floor(size * 0.32)), "OUTLINE")
    end
    ns.BuffCountdown()
    for i = #list + 1, #buttons do
        buttons[i].itemId = nil
        buttons[i].buffEnds = nil
        buttons[i]:Hide()
    end
    local n = math.max(1, #list)
    local cols = math.min(n, perRow)
    local rowsN = math.ceil(n / perRow)
    -- grow away from the corner you placed; an older or other corner: size first so
    -- the full bar sits where it was, then pin the new corner
    local w, h = cols * (size + gap) - gap, rowsN * (size + gap) - gap
    local same = ns.db.barPoint and ns.db.barPoint[1] == anchor and ns.db.barPoint[2] == "BOTTOMLEFT"
    if same then ns.PinCorner(bar, anchor, "barPoint") end
    bar:SetSize(w, h)
    if not same then ns.PinCorner(bar, anchor, "barPoint") end
    bar:SetAlpha(math.max(10, math.min(100, tonumber(db.barAlpha) or 100)) / 100)
    if not bar.bg then
        bar.bg = bar:CreateTexture(nil, "BACKGROUND")
        bar.bg:SetPoint("TOPLEFT", -3, 3)
        bar.bg:SetPoint("BOTTOMRIGHT", 3, -3)
        bar.bg:SetColorTexture(0.055, 0.06, 0.065, 0.8)
    end
    bar.bg:SetShown(db.barBackdrop and #list > 0)
    if db.barHideCombat and RegisterStateDriver then
        if not combatDriver then RegisterStateDriver(holder, "visibility", "[combat] hide; show"); combatDriver = true end
    elseif combatDriver then
        UnregisterStateDriver(holder, "visibility")
        combatDriver = false
        holder:Show()
    end
    local unlocked = not db.barLocked
    mover:SetShown(unlocked and db.barShown)
    bar:SetShown(db.barShown and (#list > 0 or unlocked))
end
