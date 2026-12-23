-- Core.lua: the mana steps, saved settings and the OKSMana macro.
--
-- A "step" is a set of items that share one cooldown (all mana potions, all mana gems,
-- the two demonic runes) or an item with a cooldown of its own (Robe of the Archmage).
-- From each switched-on step the macro takes the best item you have (the first one in
-- the step's list that is in your bags, or worn for gear), and uses the steps in your
-- order, one per key press (castsequence) or all at once.
local ADDON, ns = ...

-- Two macros, each with its own steps: OKSMana and OKSHealth.
ns.LISTS = {
    mana = { macro = "OKSMana", field = "steps", label = "Mana" },
    health = { macro = "OKSHealth", field = "healthSteps", label = "Health" },
}
ns.LISTS.bar = { field = "barItems", label = "Bar", isBar = true }
ns.LISTS.tracker = { field = "trackItems", label = "Tracker", isTracker = true } -- its own rows (TrackSync)
ns.ORDER = { "mana", "health" }        -- the lists that are macros
ns.TABS = { "mana", "health", "bar", "tracker" }  -- the window's tabs
ns.MACRO = "OKSMana"
ns.view = "mana" -- the list the window shows and edits
ns.VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata)(ADDON, "Version") or "?"

-- Item ids on WoW: Forever, best restore first inside each step.
ns.DEFAULT_STEPS = {
    { key = "robe", name = "Robe of the Archmage", on = true,
      items = { 14152 } },                                   -- 375-625 mana, 5 min, worn
    { key = "gems", name = "Mana gems", on = true,
      items = { 8008, 8007, 5513, 5514 } },                   -- Ruby, Citrine, Jade, Agate
    { key = "potions", name = "Mana potions", on = true,
      items = { 13444, 18253, 18841, 13443, 288897, 6149, 274935, 3827,
                3385, 287969, 2455, 287968, 2456 } },
    { key = "runes", name = "Demonic and Dark Runes", on = true,
      items = { 12662, 20520 } },                             -- 900-1500 mana, costs health
}

ns.DEFAULT_HEALTH = {
    { key = "stones", name = "Healthstones", on = true,
      items = { 19013, 9421, 19012, 19011, 5510, 19010, 19009, 5509, 19008,
                19007, 5511, 19006, 19005, 5512, 19004 } },
    { key = "hpots", name = "Healing potions", on = true,
      items = { 13446, 18839, 3928, 288896, 274935, 1710, 287977, 268883, 929,
                268882, 858, 287967, 268881, 118, 287966 } },
}
ns.LISTS.mana.defaults = ns.DEFAULT_STEPS
ns.LISTS.health.defaults = ns.DEFAULT_HEALTH

-- Consumable bar buttons: each one uses the first item of its group you have. hide[key]
-- = true hides it there (keys in ns.WHERE and ns.GROUPS, Bar.lua). These start raid-only.
local RAID_ONLY = { world = true, rest = true, dungeon = true, pvp = true }
ns.DEFAULT_BAR = {
    { key = "flask", name = "Flask", on = true, hide = RAID_ONLY,
      items = { 13512 } },                                    -- Flask of Supreme Power
    { key = "arcane", name = "Spell power elixir", on = true, hide = RAID_ONLY,
      items = { 13454, 9155 } },                              -- Greater Arcane, Arcane
    { key = "frostpower", name = "Frost power elixir", on = true, hide = RAID_ONLY,
      items = { 17708 } },                                    -- Elixir of Frost Power
    { key = "mageblood", name = "Mana regen elixir", on = true, hide = RAID_ONLY,
      items = { 20007 } },                                    -- Mageblood Elixir
    { key = "food", name = "Food", on = true, hide = RAID_ONLY,
      items = { 13931, 18254 } },                             -- Nightfin Soup, Runn Tum Tuber Surprise
}
ns.LISTS.bar.defaults = ns.DEFAULT_BAR

-- Defaults for your class: the Robe of the Archmage, mana gems and Frost power elixir
-- are mage things, so other classes start without them.
-- Warriors and rogues have no mana: no mana potions, runes or caster elixirs either.
local MAGE_ONLY = { robe = true, gems = true, frostpower = true }
local MANA_ONLY = { potions = true, runes = true, flask = true, arcane = true, mageblood = true }
local NO_MANA = { WARRIOR = true, ROGUE = true }
local function ForClass(list)
    local class
    if UnitClass then class = select(2, UnitClass("player")) end
    if class == "MAGE" or class == nil then return list end
    local out = {}
    for _, s in ipairs(list) do
        if not MAGE_ONLY[s.key] and not (NO_MANA[class] and MANA_ONLY[s.key]) then out[#out + 1] = s end
    end
    return out
end
ns.ForClass = ForClass

local DEFAULTS = {
    mode = "sequence",     -- "sequence": one step per press; "all": every ready step at once
    skipCooldown = true,   -- leave out steps on cooldown when the macro is rebuilt
    resetSeconds = 0,      -- castsequence reset timer, 0 = only when combat ends
    minimap = true,
    barShown = true, barLocked = false, barSize = 32, barPerRow = 12, barHideEmpty = true, barHideCombat = false,
    barSpacing = 3, barGrowX = "RIGHT", barGrowY = "DOWN", barFlyDir = "AUTO", barBorder = 1, barBorderColor = "black",
    barAlpha = 100, barBackdrop = false, barShowCount = true, barCountSize = 11, barFont = "Default",
    barCdNumbers = true, barCdSize = 0, barTooltips = true, barBuffWarn = 5,
    trackShown = true, trackMana = true, trackHealth = true, trackClick = false, trackProfBefore = 0, trackEmpty = false, trackSize = 28,
    trackSpacing = 3, trackBorder = 1, trackAlpha = 100, trackShowCount = true, trackCountSize = 0, trackFont = "Default",
    trackCdNumbers = false, trackCdShown = true, trackTooltips = true, trackOneLine = false, trackGrowY = "DOWN",
    trackMarkMana = true, trackMarkHealth = true, trackManaColor = "blue", trackHealthColor = "red",
    trackGold = true, trackArrow = true, trackLocked = true, trackHideCombat = false, trackCombatOnly = false,
    trackUseBar = true, trackPerRow = 12, trackGrowX = "RIGHT", trackBorderColor = "black", trackBackdrop = false,
    trackCdSize = 0, trackGroupRows = false,
    minimapAngle = 215,
}

local function CopySteps(src)
    local out = {}
    for i, s in ipairs(src) do
        local items = {}
        for j, id in ipairs(s.items) do items[j] = id end
        local hide
        if s.hide then hide = {} for k, v in pairs(s.hide) do hide[k] = v end end
        out[i] = { key = s.key, name = s.name, on = s.on, smallFirst = s.smallFirst, sumCount = s.sumCount, combat = s.combat, offHand = s.offHand, buffHide = s.buffHide, buff = s.buff, hide = hide, items = items }
    end
    return out
end
ns.CopySteps = CopySteps

-- Own order per place for the macros: db.placeSteps[list][place] is a full copy of the
-- steps (World, Dungeon or Raid). No copy = the Everywhere steps. Rest and BG count as World.
ns.PLACES = { { "world", "World" }, { "dungeon", "Dungeon" }, { "raid", "Raid" } }
ns.editPlace = nil -- the order the window edits: nil = Everywhere

function ns.MacroPlace()
    local place = ns.Context and ns.Context() or "world"
    if place == "dungeon" or place == "raid" then return place end
    return "world"
end

local function PlaceCopy(key, place)
    local all = ns.db and ns.db.placeSteps
    return place and all and all[key] and all[key][place]
end
ns.PlaceCopy = PlaceCopy

-- The steps of a list. ns.Steps() = what the window edits (the shown tab, the chosen
-- place); ns.Steps(key) = what the macro uses here and now (the current place's order).
function ns.Steps(key)
    local k = key or ns.view
    local list = ns.LISTS[k]
    local base = ns.db[list.field]
    if not list.macro then return base end
    local place
    if key then place = ns.MacroPlace() else place = ns.editPlace end
    return PlaceCopy(k, place) or base
end

-- Every step of a macro list, in any place's order (the tracker keeps rows for all).
function ns.AllSteps(key)
    local out, seen = {}, {}
    local function Add(list) for _, s in ipairs(list or {}) do if s.key and not seen[s.key] then seen[s.key] = true; out[#out + 1] = s end end end
    Add(ns.Steps(key))
    Add(ns.db[ns.LISTS[key].field])
    for _, p in ipairs(ns.PLACES) do Add(PlaceCopy(key, p[1])) end
    return out
end

-- Choose the order to edit; a place without its own order starts as a copy of Everywhere.
function ns.EditPlace(place)
    local key = ns.view
    if place and ns.LISTS[key].macro and not PlaceCopy(key, place) then
        ns.db.placeSteps = ns.db.placeSteps or {}
        ns.db.placeSteps[key] = ns.db.placeSteps[key] or {}
        ns.db.placeSteps[key][place] = CopySteps(ns.db[ns.LISTS[key].field])
    end
    ns.editPlace = place
    ns.Changed()
end

-- Back to the Everywhere order for a place.
function ns.DropPlace(key, place)
    local all = ns.db.placeSteps
    if all and all[key] then all[key][place] = nil end
    if ns.editPlace == place and ns.view == key then ns.editPlace = nil end
    ns.Changed()
end

function ns.ResetSteps(key)
    local list = ns.LISTS[key or ns.view]
    if list.isTracker then
        ns.db.trackItems = {}
        ns.TrackSync()
        ns.Changed()
        return
    end
    if list.macro and ns.editPlace and PlaceCopy(key or ns.view, ns.editPlace) then
        -- Defaults while editing a place: that place goes back to the Everywhere order
        ns.DropPlace(key or ns.view, ns.editPlace)
        return
    end
    ns.db[list.field] = CopySteps(ForClass(list.defaults))
    ns.Changed()
end

-- Keep a bar's corner where you put it: the corner it grows away from (TOPLEFT for
-- grow right + rows down, TOPRIGHT for grow left, ...) is anchored to the screen, so a
-- size change moves the other edges only. Saves { corner, "BOTTOMLEFT", x, y } in db[key].
function ns.PinCorner(f, corner, key)
    if f.moving then return end -- mid drag: SavePosition pins it when the drag ends
    local l, r, t, b = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
    if not (l and r and t and b) then return end
    local x = corner:find("RIGHT") and r or l
    local y = corner:find("TOP") and t or b
    f:ClearAllPoints()
    f:SetPoint(corner, UIParent, "BOTTOMLEFT", x, y)
    ns.db[key] = { corner, "BOTTOMLEFT", x, y }
end

-- Tracker rows (db.trackItems): your own rows { key, name, on, hide, items, smallFirst,
-- sumCount } and one row per Mana and Health step { ref = "mana", key = stepKey, on, hide }.
-- A ref row takes its items from that step; only its place and visibility are the tracker's.
-- New steps join after the last row of their tab, removed steps leave.
function ns.TrackSync()
    local db = ns.db
    if not db then return end
    if type(db.trackItems) ~= "table" then db.trackItems = {} end
    local rows, have = db.trackItems, {}
    for i = #rows, 1, -1 do
        local r = rows[i]
        if r.ref then
            local id = r.ref .. ":" .. tostring(r.key)
            if not ns.TrackSource(r, true) or have[id] then table.remove(rows, i) else have[id] = true end
        end
    end
    for _, key in ipairs(ns.ORDER) do
        for _, s in ipairs(ns.AllSteps(key)) do
            local id = key .. ":" .. tostring(s.key)
            if s.key and not have[id] then
                local at = #rows + 1
                for i, r in ipairs(rows) do if r.ref == key then at = i + 1 end end
                table.insert(rows, at, { ref = key, key = s.key, on = true, hide = {}, items = {} })
                have[id] = true
            end
        end
    end
    -- one row for profession cooldowns (Prof.lua), at the end when new
    if not have["prof:prof"] then rows[#rows + 1] = { ref = "prof", key = "prof", on = true, hide = {}, items = {} } end
end

function ns.RefLabel(ref)
    if ref == "prof" then return "Professions" end
    return ns.LISTS[ref] and ns.LISTS[ref].label or tostring(ref)
end

-- The step a tracker row reads its items from: the macro step for ref rows, else itself.
-- any = true: also a step that is only in another place's order (the tracker keeps its
-- row); without it, only the order the macro uses here.
function ns.TrackSource(row, any)
    if not row.ref then return row end
    if row.ref == "prof" then
        local items = {}
        for _, sid in ipairs(ns.ProfList and ns.ProfList() or {}) do items[#items + 1] = -sid end
        return { name = "Profession cooldowns", on = true, items = items }
    end
    if not ns.LISTS[row.ref] then return end
    for _, s in ipairs(any and ns.AllSteps(row.ref) or ns.Steps(row.ref)) do
        if s.key == row.key then return s end
    end
end

-- API wrappers: Forever has the C_ namespaced calls, older names kept as a fallback.
local C_Item = C_Item or {}
local function Count(id)
    local f = C_Item.GetItemCount or GetItemCount
    -- third argument: count uses (charges) for items that have them, like oils;
    -- items without charges still count one each
    return f and f(id, false, true) or 0
end
local function Equippable(id)
    local f = C_Item.IsEquippableItem or IsEquippableItem
    return f and f(id) and true or false
end
local function Equipped(id)
    local f = C_Item.IsEquippedItem or IsEquippedItem
    return f and f(id) and true or false
end
-- Seconds left on the item's cooldown, 0 when ready or unknown.
local function CooldownLeft(id)
    if type(id) == "number" and id < 0 then return 0 end
    local f = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
    if not f then return 0 end
    local ok, start, duration = pcall(f, id)
    if not ok or start == nil or duration == nil then return 0 end
    if issecretvalue and (issecretvalue(start) or issecretvalue(duration)) then return 0 end
    if start <= 0 or duration <= 1.5 then return 0 end -- 1.5 or less is the global cooldown
    local left = start + duration - GetTime()
    return left > 0 and left or 0
end
ns.CooldownLeft = CooldownLeft

-- Spells (bar only) are stored as negative numbers: -133 is spell 133.
function ns.IsSpell(id) return type(id) == "number" and id < 0 end

local function SpellKnown(sid)
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, sid)
        if ok and known then return true end
    end
    if IsPlayerSpell and IsPlayerSpell(sid) then return true end
    if IsSpellKnown and IsSpellKnown(sid) then return true end
    return false
end

function ns.SpellName(sid)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(sid) end
    if GetSpellInfo then return (GetSpellInfo(sid)) end
end

-- Name and icon of an item or a spell.
function ns.NameOf(id)
    if ns.IsSpell(id) then return ns.SpellName(-id) or ("spell " .. -id) end
    local name = C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    if not name and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
    return name or ("item " .. id)
end

function ns.IconOf(id)
    local icon
    if ns.IsSpell(id) then
        icon = (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(-id))
            or (GetSpellTexture and GetSpellTexture(-id))
    else
        icon = (C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or (GetItemIcon and GetItemIcon(id))
    end
    return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- Item or spell tooltip on the GameTooltip.
function ns.TipFor(id)
    if ns.IsSpell(id) then
        if GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(-id) else GameTooltip:SetHyperlink("spell:" .. -id) end
    elseif GameTooltip.SetItemByID then
        GameTooltip:SetItemByID(id)
    else
        GameTooltip:SetHyperlink("item:" .. id)
    end
end

-- Can the macro use this item now? Gear only when worn (/use on gear in the bags would
-- put it on), everything else when it is in the bags. Spells: when you know them.
function ns.Have(id)
    if ns.IsSpell(id) then return SpellKnown(-id) end
    if Equippable(id) then return Equipped(id) end
    return Count(id) > 0
end

function ns.Count(id)
    if ns.IsSpell(id) then return SpellKnown(-id) and 1 or 0 end
    if Equippable(id) then return Equipped(id) and 1 or 0 end
    return Count(id)
end

-- The item a step would use: the first one you have, nil without one.
-- With step.smallFirst the list is read from the end: the weakest item you have first.
function ns.BestOf(step)
    local items = step.items
    local from, to, by = 1, #items, 1
    if step.smallFirst then from, to, by = #items, 1, -1 end
    for i = from, to, by do
        if ns.Have(items[i]) then return items[i] end
    end
end

function ns.ToggleOffHand(index)
    local step = ns.Steps()[index]
    if step then step.offHand = not step.offHand; ns.Changed() end
end

function ns.ToggleBuffHide(index)
    local step = ns.Steps()[index]
    if step then step.buffHide = not step.buffHide; ns.Changed() end
end

-- Buff names or spell IDs to watch; empty = the item's own effect. Turns hiding on.
function ns.SetBuff(index, text)
    local step = ns.Steps()[index]
    if not step then return end
    text = text and text:match("^%s*(.-)%s*$") or ""
    step.buff = text ~= "" and text or nil
    step.buffHide = true
    ns.Changed()
end

-- Bar buttons: shown always (nil), only in combat ("in") or only out of combat ("out").
function ns.CycleCombat(index)
    local step = ns.Steps()[index]
    if not step then return end
    step.combat = (step.combat == nil and "in") or (step.combat == "in" and "out") or nil
    ns.Changed()
end

function ns.ToggleSumCount(index)
    local step = ns.Steps()[index]
    if step then step.sumCount = not step.sumCount; ns.Changed() end
end

function ns.ToggleSmallFirst(index)
    local step = ns.Steps()[index]
    if step then step.smallFirst = not step.smallFirst; ns.Changed() end
end

-- The macro's plan: { { step = s, item = id }, ... } in order, and the soonest time a
-- step that was left out for its cooldown comes back.
-- With ns.combatPlan (the macro written as a fight starts, the last chance before the
-- game locks macros) steps on cooldown are not left out but moved to the end, so they
-- are there once they come back mid-fight.
function ns.Plan(key)
    local plan, soonest, later = {}, nil, {}
    for _, step in ipairs(ns.Steps(key)) do
        if step.on then
            local id = ns.BestOf(step)
            if id then
                local left = ns.db.skipCooldown and CooldownLeft(id) or 0
                if left > 0 then
                    soonest = math.min(soonest or left, left)
                    if ns.combatPlan then later[#later + 1] = { step = step, item = id } end
                else
                    plan[#plan + 1] = { step = step, item = id }
                end
            end
        end
    end
    for _, p in ipairs(later) do plan[#plan + 1] = p end
    return plan, soonest
end

-- The base cooldown of an item's use effect in seconds (the robe 5 min, else 2 min).
local function BaseCooldown(id)
    local getSpell = C_Item.GetItemSpell or GetItemSpell
    if getSpell and GetSpellBaseCooldown then
        local ok, _, spellId = pcall(getSpell, id)
        if ok and type(spellId) == "number" then
            local ms = GetSpellBaseCooldown(spellId)
            if type(ms) == "number" and not (issecretvalue and issecretvalue(ms)) and ms > 1500 then
                return ms / 1000
            end
        end
    end
    return id == 14152 and 300 or 120
end
-- The game's number was seen too short in game (the robe read 60 s): never plan a step
-- sooner than 2 minutes, the robe never sooner than its 5.
local function PlanCooldown(id)
    if id == 14152 then return 300 end
    return math.max(120, BaseCooldown(id))
end

-- The fight's whole sequence, for the macro written as combat starts. A castsequence
-- can't skip a step or be changed in combat: after one round it went back to a gem
-- that was used up, or waited on the robe, and stopped. So the fight is played out
-- ahead: each press uses the step that is ready first (ties in your step order), with
-- the item you will still have (gems and potions get used up, the robe doesn't),
-- until the macro is full or 10 minutes are planned.
local function Timeline(key, room)
    local steps, worn = {}, {}
    for _, step in ipairs(ns.Steps(key)) do
        if step.on then
            local order, left = {}, {}
            local from, to, by = 1, #step.items, 1
            if step.smallFirst then from, to, by = #step.items, 1, -1 end
            for i = from, to, by do
                local id = step.items[i]
                if ns.Have(id) then
                    order[#order + 1] = id
                    left[id] = (Equippable(id) and math.huge) or ns.Count(id)
                end
            end
            if #order > 0 and Equippable(order[1]) then
                worn[#worn + 1] = "item:" .. order[1] -- used by its own /use line
            elseif #order > 0 then
                steps[#steps + 1] = { order = order, left = left, ready = CooldownLeft(order[1]),
                    cd = PlanCooldown(order[1]) }
            end
        end
    end
    local list, size, t = {}, 0, 0
    while true do
        local pick, item
        for _, st in ipairs(steps) do
            if not pick or st.ready < pick.ready then
                for _, id in ipairs(st.order) do
                    if st.left[id] > 0 then pick, item = st, id; break end
                end
            end
        end
        if not pick or pick.ready > 600 then break end
        local entry = "item:" .. item
        size = size + #entry + 2
        if size > (room or 200) then break end
        list[#list + 1] = entry
        pick.left[item] = pick.left[item] - 1
        t = math.max(t, pick.ready)
        pick.ready = t + pick.cd
    end
    return list, worn
end
ns.Timeline = Timeline

function ns.BuildMacro(key)
    -- the whole plan is written every time, not only at the pull: a rewrite as combat
    -- starts may come too late, and then the macro had only one round in it
    if ns.db.mode ~= "all" then
        local _, soonest = ns.Plan(key)
        -- worn items (the robe) are not in the sequence: their own /use line fires them
        -- whenever they are ready, so they never wait behind a gem or a potion
        local reset = tonumber(ns.db.resetSeconds) or 0
        local when = reset > 0 and ("combat/" .. reset) or "combat"
        local _, worn = Timeline(key, 0)
        local text = "#showtooltip"
        for _, w in ipairs(worn) do text = text .. "\n/use " .. w end
        -- the macro may hold 255 characters
        local list = Timeline(key, 255 - #text - #("\n/castsequence reset=" .. when .. " ") + 2)
        if #list == 1 then text = text .. "\n/use " .. list[1]
        elseif #list > 1 then
            text = text .. "\n/castsequence reset=" .. when .. " " .. table.concat(list, ", ")
        end
        return text, soonest
    end
    local plan, soonest = ns.Plan(key)
    if #plan == 0 then return "#showtooltip", soonest end
    local list = {}
    for i, p in ipairs(plan) do list[i] = "item:" .. p.item end
    if #list == 1 then return "#showtooltip\n/use " .. list[1], soonest end
    if ns.db.mode == "all" then
        return "#showtooltip\n/use " .. table.concat(list, "\n/use "), soonest
    end
    -- reset=N restarts the sequence when the macro is not pressed for N seconds. In a
    -- fight that sends it back to a step still on cooldown (a potion) while a later step
    -- (the robe) is ready, and the macro does nothing. So by default it only starts over
    -- when combat ends; a press on a step that is on cooldown simply waits for it.
    local reset = tonumber(ns.db.resetSeconds) or 0
    local when = reset > 0 and ("combat/" .. reset) or "combat"
    return "#showtooltip\n/castsequence reset=" .. when .. " " .. table.concat(list, ", "), soonest
end

-- Writing the macro ------------------------------------------------------------------

local written = {} -- [macro name] = text last written this session
local MAX_ACCOUNT = (Constants and Constants.MacroConsts and Constants.MacroConsts.MAX_ACCOUNT_MACROS)
    or MAX_ACCOUNT_MACROS or 120
local toldFull = {}

local function WriteMacro(name, text)
    if GetMacroInfo(name) == nil then
        if GetNumMacros() >= MAX_ACCOUNT then
            if not toldFull[name] then
                toldFull[name] = true
                print("|cffffd100OKS Mana:|r your general macros are full. Delete one and the " .. name .. " macro will be made.")
            end
            return false
        end
        CreateMacro(name, "INV_Misc_QuestionMark", text)
    elseif written[name] ~= text then
        EditMacro(name, name, nil, text)
    else
        return true
    end
    written[name] = text
    return true
end

local pending, armed, timer = false, false, nil

local function Flush()
    armed = false
    if not pending or InCombatLockdown() then return end
    pending = false
    local soonest
    ns.macroText = {}
    for _, key in ipairs(ns.ORDER) do
        local text, left = ns.BuildMacro(key)
        WriteMacro(ns.LISTS[key].macro, text)
        ns.macroText[key] = text
        if left then soonest = math.min(soonest or left, left) end
    end
    if timer and timer.Cancel then timer:Cancel() end
    timer = nil
    if soonest and C_Timer.NewTimer then
        timer = C_Timer.NewTimer(soonest + 0.2, function() timer = nil; ns.Update() end)
    end
    if ns.BarUpdate then ns.BarUpdate() end
    if ns.TrackerUpdate then pcall(ns.TrackerUpdate) end
    if ns.RefreshUI then ns.RefreshUI() end
end

-- The one way to rebuild the macro: once per frame, and after combat when asked in combat.
function ns.Update()
    pending = true
    if armed or InCombatLockdown() then return end
    armed = true
    C_Timer.After(0, Flush)
end

-- Settings changed: rebuild and redraw.
function ns.Changed()
    if ns.TrackSync then ns.TrackSync() end
    ns.Update()
    if ns.RefreshUI then ns.RefreshUI() end
end

-- Put the macro on the first empty action button (bars 1 to 6), out of combat.
function ns.PlaceMacro(key)
    if InCombatLockdown() then print("|cffffd100OKS Mana:|r out of combat only."); return end
    local name = ns.LISTS[key or ns.view].macro
    if not name or not PlaceAction or not HasAction then return end
    if GetMacroInfo(name) == nil then pending = true; Flush() end
    if not GetMacroInfo(name) then print("|cffffd100OKS Mana:|r the macro could not be made (macro slots full?)."); return end
    -- Bars you can see: the extra bars that are turned on, then the main bar.
    -- Slots 13-24 (main bar page 2) are never used: that page is not on screen.
    local BARS = { { 61, "bottom left bar" }, { 49, "bottom right bar" }, { 25, "right bar" }, { 37, "second right bar" } }
    local on = { GetActionBarToggles and GetActionBarToggles() }
    local order = {}
    for i, b in ipairs(BARS) do if on[i] then order[#order + 1] = b end end
    order[#order + 1] = { 1, "main bar" }
    local function Where(slot)
        for _, b in ipairs(BARS) do if slot >= b[1] and slot < b[1] + 12 then return b[2], slot - b[1] + 1 end end
        if slot <= 12 then return "main bar", slot end
        return "action slot " .. slot, nil
    end
    local index = GetMacroIndexByName and GetMacroIndexByName(name)
    -- a macro showing an item can report the item's id, so its name counts too
    if GetActionInfo then
        for slot = 1, 180 do
            local kind, id = GetActionInfo(slot)
            local text = GetActionText and GetActionText(slot)
            if kind == "macro" and ((index and index > 0 and id == index) or text == name) then
                local bar, n = Where(slot)
                print(("|cffffd100OKS Mana:|r %s is already on your %s%s."):format(name, bar, n and (", button " .. n) or ""))
                return
            end
        end
    end
    for _, b in ipairs(order) do
        for slot = b[1], b[1] + 11 do
            if not HasAction(slot) then
                ClearCursor()
                PickupMacro(name)
                PlaceAction(slot)
                ClearCursor()
                print(("|cffffd100OKS Mana:|r %s put on your %s, button %d."):format(name, b[2], slot - b[1] + 1))
                return
            end
        end
    end
    print("|cffffd100OKS Mana:|r no empty action button found; drag the macro onto a bar instead.")
end

function ns.PickupMacro(key)
    if InCombatLockdown() then return end
    local name = ns.LISTS[key or ns.view].macro
    if GetMacroInfo(name) == nil then pending = true; Flush() end
    if GetMacroInfo(name) then PickupMacro(name) end
end

-- Editing steps ------------------------------------------------------------------------

-- An item id (positive) or a spell (negative) from what was typed, linked or dropped:
-- "12345", an item link, a spell link, "s12345", or the name of a spell you know.
function ns.ItemIdFrom(text)
    if type(text) ~= "string" then return nil end
    local sid = text:match("spell:(%d+)") or text:match("^%s*[sS](%d+)%s*$")
    if sid then return -tonumber(sid) end
    local id = text:match("item:(%d+)") or text:match("^%s*(%d+)%s*$")
    if id then return tonumber(id) end
    local name = text:match("^%s*(.-)%s*$")
    if name ~= "" and C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, name)
        if ok and type(info) == "table" and info.spellID then return -info.spellID end
    end
    return nil
end

function ns.AddStep(id)
    local name = ns.NameOf(id)
    local hide = (ns.LISTS[ns.view].isBar or ns.LISTS[ns.view].isTracker) and {} or nil
    table.insert(ns.Steps(), { key = "custom" .. id .. "_" .. time(), name = name, on = true, hide = hide, items = { id } })
    ns.Changed()
end

function ns.AddToStep(index, id)
    local step = ns.Steps()[index]
    if not step then return end
    if step.ref then
        print("|cffffd100OKS Mana:|r this row fills itself (" .. ns.RefLabel(step.ref) .. "); add a new row for your own items.")
        return
    end
    for _, have in ipairs(step.items) do if have == id then return end end
    table.insert(step.items, id)
    ns.Changed()
end

function ns.RemoveItem(index, pos)
    local step = ns.Steps()[index]
    if not step or step.ref then return end
    table.remove(step.items, pos)
    if #step.items == 0 then table.remove(ns.Steps(), index) end
    ns.Changed()
end

function ns.MoveItem(index, pos, delta)
    local items = ns.Steps()[index] and not ns.Steps()[index].ref and ns.Steps()[index].items
    local to = pos + delta
    if not items or to < 1 or to > #items then return end
    items[pos], items[to] = items[to], items[pos]
    ns.Changed()
end

function ns.MoveStep(index, delta)
    local steps = ns.Steps()
    local to = index + delta
    if to < 1 or to > #steps then return end
    steps[index], steps[to] = steps[to], steps[index]
    ns.Changed()
end

function ns.RemoveStep(index)
    local step = ns.Steps()[index]
    if step and step.ref then return end -- mana and health rows: switch off instead
    table.remove(ns.Steps(), index)
    ns.Changed()
end

function ns.ToggleStep(index)
    local step = ns.Steps()[index]
    if step then step.on = not step.on; ns.Changed() end
end

-- Loading ------------------------------------------------------------------------------

local auraQueued = false
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON then return end
        OKSManaDB = OKSManaDB or {}
        ns.db = OKSManaDB
        for k, v in pairs(DEFAULTS) do if ns.db[k] == nil then ns.db[k] = v end end
        for _, list in pairs(ns.LISTS) do
            if list.defaults and type(ns.db[list.field]) ~= "table" then ns.db[list.field] = CopySteps(ForClass(list.defaults)) end
        end
        -- 0.4.9 split "rest" (towns, inns) from World: buttons hidden in the World start hidden there too
        if not ns.db.restSplit then
            for _, e in ipairs(ns.db.barItems or {}) do
                if e.hide and e.hide.world then e.hide.rest = true end
            end
            ns.db.restSplit = true
        end
        ns.db.trackBar = nil -- 0.5.7: the tracker has its own rows, bar buttons are no longer in it
        ns.TrackSync()
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        if ns.BuildMinimap then ns.BuildMinimap() end
        for _, e in ipairs({ "BAG_UPDATE_DELAYED", "BAG_UPDATE", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
                             "BAG_UPDATE_COOLDOWN", "GET_ITEM_INFO_RECEIVED",
                             "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "GROUP_ROSTER_UPDATE",
                             "SPELL_UPDATE_COOLDOWN", "SPELLS_CHANGED", "PLAYER_UPDATE_RESTING" }) do
            self:RegisterEvent(e)
        end
        if self.RegisterUnitEvent then
            self:RegisterUnitEvent("UNIT_AURA", "player")
            self:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
        else
            self:RegisterEvent("UNIT_AURA")
            self:RegisterEvent("UNIT_INVENTORY_CHANGED")
        end
        if C_Timer.NewTicker and ns.BuffTick then C_Timer.NewTicker(15, ns.BuffTick) end
        ns.Update()
    elseif event == "BAG_UPDATE_DELAYED" or event == "BAG_UPDATE" then
        -- the macros first: nothing on the bar may stop them from being rebuilt
        ns.Update()
        if ns.BarCounts then
            local ok, err = pcall(ns.BarCounts)
            if not ok and not ns.toldCountError then
                ns.toldCountError = true
                print("|cffffd100OKS Mana:|r bar count error: " .. tostring(err))
            end
        end
    elseif event == "UNIT_AURA" or event == "UNIT_INVENTORY_CHANGED" then
        -- only matters for bar buttons that hide while buffed; out of combat only
        if arg1 == "player" and InCombatLockdown() and ns.BuffRefresh then pcall(ns.BuffRefresh) end
        if arg1 ~= "player" or InCombatLockdown() or auraQueued then return end
        local any = false
        for _, e in ipairs(ns.Steps("bar")) do if e.buffHide then any = true; break end end
        if not any then return end
        auraQueued = true
        C_Timer.After(0.3, function()
            auraQueued = false
            if not InCombatLockdown() and ns.BarAuraChanged then ns.BarAuraChanged() end
        end)
    elseif event == "PLAYER_REGEN_DISABLED" then
        ns.inFight = true -- bar buttons set to "In combat" / "Out of combat" swap now
        if ns.BarCombatStart then ns.BarCombatStart() end
        -- fires just before combat lockdown: write the macros one last time, from the
        -- bags as they are now and with steps on cooldown kept (moved last)
        ns.combatPlan = true
        pending = true
        Flush()
        ns.combatPlan = false
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if ns.RefreshUI then ns.RefreshUI() end
    elseif event == "BAG_UPDATE_COOLDOWN" or event == "SPELL_UPDATE_COOLDOWN" then
        if ns.BarCooldowns then ns.BarCooldowns() end
        if event == "BAG_UPDATE_COOLDOWN" and ns.db.skipCooldown and not InCombatLockdown() then ns.Update() end
    else
        if event == "PLAYER_REGEN_ENABLED" then ns.inFight = false end
        ns.Update()
    end
end)

SLASH_OKSMANA1 = "/oksmana"
SLASH_OKSMANA2 = "/okm"
SlashCmdList.OKSMANA = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "macro" then
        ns.Update()
        for _, key in ipairs(ns.ORDER) do
            local text = ns.macroText and ns.macroText[key] or "(not built yet)"
            print("|cffffd100" .. ns.LISTS[key].macro .. ":|r " .. text:gsub("\n", " | "))
        end
    elseif msg == "why" then
        local place, group = ns.Context()
        print("|cffffd100OKS Mana:|r bar rows here (" .. tostring(place) .. ", " .. tostring(group) .. "):")
        for _, e in ipairs(ns.Steps("bar")) do
            local why = ns.WhyHidden and ns.WhyHidden(e, place, group)
            print("  " .. tostring(e.name or e.key) .. ": " .. (why and ("|cffff6060hidden|r, " .. why) or "|cff60ff60shown|r"))
        end
        if ns.WeaponInfo then print("  Weapon: " .. ns.WeaponInfo()) end
    elseif msg == "tracker" then
        ns.view = "tracker"; ns.editPlace = nil
        if ns.Show then ns.Show() end
    elseif msg == "minimap" then
        if ns.SetMinimap then ns.SetMinimap(not ns.db.minimap) end
    elseif msg == "reset" then
        ns.editPlace = nil
        ns.db.placeSteps = nil
        ns.ResetSteps("mana")
        ns.ResetSteps("health")
        ns.ResetSteps("bar")
        print("|cffffd100OKS Mana:|r steps reset to the defaults.")
    elseif msg == "health" or msg == "bar" then
        ns.view = msg; ns.editPlace = nil
        if ns.Show then ns.Show() end
    elseif msg == "lock" or msg == "unlock" then
        ns.db.barLocked = (msg == "lock")
        ns.db.trackLocked = (msg == "lock")
        ns.Changed()
    else
        if ns.Toggle then ns.Toggle() end
    end
end

function OKSMana_OnCompartmentClick()
    if ns.Toggle then ns.Toggle() end
end
