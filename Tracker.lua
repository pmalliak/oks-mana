local ADDON, ns = ...

-- Tracker: a display-only bar with every item of your mana and health steps (and,
-- if you want, your bar rows): how many you have, the one each step uses next (gold
-- edge, Big first / Small first decides), and the one the macro fires on your next
-- press (bright frame and arrow). It never uses anything, so it also updates in combat.

local frame, mover
local HiddenHere, ItemMenu -- below
local icons = {}
local GOLD = { 1, 0.82, 0, 1 }
local DIM = { 0.08, 0.08, 0.09, 1 }
-- next press colours (Tracker tab): blue for the mana macro, red for health by default
local COLORS = { blue = { 0.25, 0.6, 1, 1 }, red = { 1, 0.3, 0.25, 1 }, green = { 0.3, 0.9, 0.35, 1 },
    purple = { 0.7, 0.4, 1, 1 }, gold = { 1, 0.82, 0, 1 }, white = { 1, 1, 1, 1 } }
local function NextColor(key)
    local db = ns.db
    if key == "mana" then return db.trackMarkMana and (COLORS[db.trackManaColor] or COLORS.blue) end
    if key == "health" then return db.trackMarkHealth and (COLORS[db.trackHealthColor] or COLORS.red) end
end

local function Secret(v) return issecretvalue and issecretvalue(v) end

local function SavePosition()
    local point, _, rel, x, y = frame:GetPoint()
    ns.db.trackPoint = { point or "CENTER", rel or "CENTER", x or 0, y or 0 }
end

local function Make()
    frame = CreateFrame("Frame", "OKSManaTracker", UIParent)
    frame:SetSize(40, 40)
    local p = ns.db.trackPoint
    if p then frame:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else frame:SetPoint("CENTER", UIParent, "CENTER", 0, -300) end
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    -- a handle strip above the icons, so the icons still take right clicks while unlocked
    mover = CreateFrame("Frame", nil, frame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    mover:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, 2)
    mover:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, 2)
    mover:SetHeight(16)
    mover:SetFrameLevel(frame:GetFrameLevel() + 20)
    if mover.SetBackdrop then
        mover:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        mover:SetBackdropColor(0.96, 0.66, 0.46, 0.25)
        mover:SetBackdropBorderColor(0.96, 0.66, 0.46, 1)
    end
    mover.text = mover:CreateFontString(nil, "OVERLAY")
    mover.text:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    mover.text:SetPoint("CENTER", mover, "CENTER", 0, 0)
    mover.text:SetText("Tracker: drag here")
    mover:EnableMouse(true)
    mover:RegisterForDrag("LeftButton")
    mover:SetScript("OnDragStart", function() frame:StartMoving() end)
    mover:SetScript("OnDragStop", function() frame:StopMovingOrSizing(); SavePosition() end)
end

local function MakeIcon(i)
    local b = CreateFrame("Frame", nil, frame)
    b.edge = b:CreateTexture(nil, "BACKGROUND")
    b.edge:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints(b.icon)
    if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(true) end
    b.count = b:CreateFontString(nil, "OVERLAY")
    b.count:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE") -- a font string needs a font before SetText
    b.count:SetPoint("BOTTOMRIGHT", -1, 2)
    b.arrow = b:CreateFontString(nil, "OVERLAY")
    b.arrow:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    b.arrow:SetPoint("BOTTOM", b, "TOP", 0, 0)
    b.arrow:SetText("v")
    b.arrow:SetTextColor(1, 0.82, 0)
    b:EnableMouse(true)
    b:SetScript("OnEnter", function(self)
        if not self.itemId or not ns.db.trackTooltips then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        ns.TipFor(self.itemId)
        if self.isNext then GameTooltip:AddLine("Your next press of the macro uses this one", 1, 0.82, 0) end
        if HiddenHere(self.itemId) then GameTooltip:AddLine("Hidden here (shown because the tracker is unlocked)", 1, 0.4, 0.4) end
        GameTooltip:AddLine("Right click: where this item shows", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:SetScript("OnMouseUp", function(self, mouse) if mouse == "RightButton" then ItemMenu(self) end end)
    icons[i] = b
    return b
end

-- What the macro uses on your next press, as a set of item ids. Worn items (the robe)
-- have their own /use line: they count while off cooldown. The rest is the castsequence:
-- QueryCastSequence names its current entry; else #showtooltip's item (GetMacroItem).
local function IdFromLink(link)
    if type(link) ~= "string" or Secret(link) then return end
    return tonumber(link:match("item:(%d+)"))
end

local function MacroNext(key)
    local out = {}
    local text = ns.macroText and ns.macroText[key]
    if type(text) ~= "string" then return out end
    for id in text:gmatch("/use item:(%d+)") do
        id = tonumber(id)
        if (ns.CooldownLeft(id) or 0) <= 0 then out[id] = true end
    end
    local arg = text:match("/castsequence ([^\n]+)")
    if arg then
        local ids = {}
        for id in arg:gmatch("item:(%d+)") do ids[#ids + 1] = tonumber(id) end
        local found
        -- QueryCastSequence(the whole argument, reset= included) returns index, item, spell
        if QueryCastSequence then
            local ok, index = pcall(QueryCastSequence, arg)
            if ok and type(index) == "number" and not Secret(index) then found = ids[index] end
        end
        -- #showtooltip shows the first /use line when there is one, so only without one
        if not found and not text:find("/use ") and GetMacroItem then
            local ok, _, link = pcall(GetMacroItem, ns.LISTS[key].macro)
            if ok then found = IdFromLink(link) end
        end
        if found then out[found] = true end
    else
        for id in text:gmatch("item:(%d+)") do out[tonumber(id)] = true end
    end
    return out
end

-- Per item show rules (right click an icon): db.trackHide[id] = { off = true, world = true, ... }
-- Only the tracker reads them; the macros still use the item.
function HiddenHere(id)
    local h = ns.db.trackHide and ns.db.trackHide[id]
    if not h then return false end
    if h.off then return true end
    local place, group = ns.Context()
    return (h[place] or h[group]) and true or false
end
ns.TrackHiddenHere = HiddenHere

local function SetHide(id, key, on)
    ns.db.trackHide = ns.db.trackHide or {}
    local h = ns.db.trackHide[id] or {}
    h[key] = on or nil
    ns.db.trackHide[id] = next(h) and h or nil
    ns.TrackerUpdate()
    if ns.RefreshUI then ns.RefreshUI() end
end

function ItemMenu(owner)
    local id = owner.itemId
    if not id then return end
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        print("|cffffd100OKS Mana:|r this game version has no menus; use /okm tracker.")
        return
    end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle(ns.NameOf(id))
        local function H(key) return ns.db.trackHide and ns.db.trackHide[id] and ns.db.trackHide[id][key] end
        root:CreateCheckbox("Show in the tracker", function() return not H("off") end, function() SetHide(id, "off", not H("off")) end)
        root:CreateDivider()
        root:CreateTitle("Show it in")
        for _, set in ipairs({ ns.WHERE, ns.GROUPS }) do
            for _, kv in ipairs(set) do
                local key = kv[1]
                root:CreateCheckbox(kv[2], function() return not H(key) end, function() SetHide(id, key, not H(key)) end)
            end
        end
    end)
end

-- Rows: { { items = {...}, best = id, nextIds = { [id] = true } }, ... }
local function Groups()
    local db, out = ns.db, {}
    local lists = {}
    if db.trackMana then lists[#lists + 1] = "mana" end
    if db.trackHealth then lists[#lists + 1] = "health" end
    if db.trackBar then lists[#lists + 1] = "bar" end
    for _, key in ipairs(lists) do
        local color = NextColor(key)
        local nextIds = (color and ns.LISTS[key].macro) and MacroNext(key) or {}
        for _, step in ipairs(ns.Steps(key)) do
            if step.on then
                local items = {}
                for _, id in ipairs(step.items) do
                    if not ns.IsSpell(id) and (ns.Count(id) > 0 or db.trackEmpty)
                        and (not HiddenHere(id) or not db.trackLocked) then
                        items[#items + 1] = id
                    end
                end
                if #items > 0 then
                    local best = key == "bar" and ns.ItemFor(step) or ns.BestOf(step)
                    out[#out + 1] = { items = items, best = best, nextIds = nextIds, nextColor = color or GOLD }
                end
            end
        end
    end
    return out
end

local function Cooldown(b, id)
    local f = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
    if not f then return end
    local ok, start, duration = pcall(f, id)
    if not ok or Secret(start) or Secret(duration) or not start or not duration then return end
    if start > 0 and duration > 1.5 then b.cd:SetCooldown(start, duration) else b.cd:Clear() end
end

function ns.TrackerUpdate()
    local db = ns.db
    if not db then return end
    local fight = InCombatLockdown() or (UnitAffectingCombat and UnitAffectingCombat("player"))
    local show = db.trackShown and not (db.trackHideCombat and fight) and not (db.trackCombatOnly and not fight)
    if not show and db.trackLocked then
        if frame then frame:Hide() end
        return
    end
    if not frame then Make() end
    frame:Show()
    mover:SetShown(not db.trackLocked)
    frame:SetAlpha(math.max(10, math.min(100, tonumber(db.trackAlpha) or 100)) / 100)
    local size = math.max(16, tonumber(db.trackSize) or 28)
    local gap = math.max(0, tonumber(db.trackSpacing) or 3)
    local edge = math.max(0, math.min(4, tonumber(db.trackBorder) or 1))
    local font = (ns.FontPath and ns.FontPath(db.trackFont)) or STANDARD_TEXT_FONT
    local countSize = tonumber(db.trackCountSize) or 0
    if countSize <= 0 then countSize = math.max(9, math.floor(size * 0.38)) end
    local rowH = size + gap + (db.trackArrow and 8 or 0)
    local up = db.trackGrowY == "UP"
    local n, maxW, rowsUsed = 0, 0, 0
    local groups = show and Groups() or {}
    local x, row = 0, 0
    for gi, g in ipairs(groups) do
        if not db.trackOneLine and gi > 1 then row = row + 1; x = 0 end
        if db.trackOneLine and gi > 1 then x = x + gap * 2 end
        for _, id in ipairs(g.items) do
            n = n + 1
            local b = icons[n] or MakeIcon(n)
            b.itemId = id
            b.isNext = g.nextIds[id] and true or false
            b:SetSize(size, size)
            b:ClearAllPoints()
            local y = row * rowH + (db.trackArrow and 8 or 0)
            if up then b:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", x, row * rowH)
            else b:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y) end
            local e = b.isNext and math.max(2, edge) or edge
            b.icon:ClearAllPoints()
            b.icon:SetPoint("TOPLEFT", e, -e)
            b.icon:SetPoint("BOTTOMRIGHT", -e, e)
            b.icon:SetTexture(ns.IconOf(id))
            local count = ns.Count(id)
            b.count:SetFont(font, countSize, "OUTLINE")
            b.count:SetText(count)
            b.count:SetShown(db.trackShowCount)
            local hiddenHere = HiddenHere(id)
            b.icon:SetDesaturated(count == 0 or hiddenHere)
            b.icon:SetAlpha((count == 0 or hiddenHere) and 0.4 or 1)
            local isBest = db.trackGold and id == g.best
            local c = (b.isNext and g.nextColor) or (isBest and GOLD) or DIM
            b.edge:SetColorTexture(c[1], c[2], c[3], (isBest and not b.isNext) and 0.6 or 1)
            b.edge:SetShown(e > 0)
            b.arrow:SetTextColor(g.nextColor[1], g.nextColor[2], g.nextColor[3])
            b.arrow:SetFont(font, math.max(10, math.floor(size * 0.4)), "OUTLINE")
            b.arrow:SetShown(b.isNext and db.trackArrow)
            if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(not db.trackCdNumbers) end
            if db.trackCdShown then Cooldown(b, id) else b.cd:Clear() end
            b:Show()
            x = x + size + gap
            maxW = math.max(maxW, x - gap)
        end
        rowsUsed = row + 1
    end
    for i = n + 1, #icons do icons[i]:Hide() end
    frame:SetSize(math.max(40, maxW), math.max(24, rowsUsed * rowH))
    frame:SetShown(n > 0 or not db.trackLocked)
end

-- counts and the macro's next item change without anything else rebuilding: bags,
-- cooldowns, macro edits. All display only, so this also runs in combat.
local ev = CreateFrame("Frame")
for _, e in ipairs({ "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "UPDATE_MACROS", "PLAYER_EQUIPMENT_CHANGED",
    "ACTIONBAR_UPDATE_STATE", "SPELL_UPDATE_COOLDOWN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "GROUP_ROSTER_UPDATE", "PLAYER_UPDATE_RESTING" }) do
    ev:RegisterEvent(e)
end
local queued = false
ev:SetScript("OnEvent", function()
    if queued or not ns.db then return end
    queued = true
    C_Timer.After(0.1, function()
        queued = false
        local ok, err = pcall(ns.TrackerUpdate)
        if not ok and not ns.toldTrackError then
            ns.toldTrackError = true
            print("|cffffd100OKS Mana:|r tracker error: " .. tostring(err))
        end
    end)
end)
