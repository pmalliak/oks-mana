local ADDON, ns = ...

-- Tracker: a display-only bar with its own rows (Tracker tab): your mana and health
-- steps and any items you add, in its own order: how many you have, the one each step uses next (gold
-- edge, Big first / Small first decides), and the one the macro fires on your next
-- press (bright frame and arrow). It never uses anything, so it also updates in combat.

local frame, mover
local HiddenHere, ItemMenu -- below
local icons = {}      -- plain icons (display only, free to change in combat)
local sicons = {}     -- clickable icons (secure, "Use items on click"): fixed while in combat
local secure = false  -- a clickable icon exists: the tracker can't move or resize in combat
local driver          -- visibility state driver in use, if any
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
    local L = ns.TrackLook
    ns.PinCorner(frame, (L("GrowY") == "UP" and "BOTTOM" or "TOP") .. (L("GrowX") == "LEFT" and "RIGHT" or "LEFT"), "trackPoint")
end

-- "Same look as the consumable bar" off: start the tracker's own look from the bar's.
local LOOK_KEYS = { "Size", "PerRow", "Spacing", "GrowX", "GrowY", "Border", "BorderColor", "Alpha", "Backdrop",
    "ShowCount", "CountSize", "Font", "CdNumbers", "CdSize", "Tooltips" }
-- A look field of the tracker was changed in the window: it now uses its own look.
function ns.TrackLookEdit(field)
    for _, k in ipairs(LOOK_KEYS) do if field == "track" .. k then ns.TrackOwnLook(); return end end
end
-- The value a settings field shows: the bar's while the tracker uses the bar's look.
function ns.TrackFieldValue(field)
    local db = ns.db
    if db.trackUseBar then
        for _, k in ipairs(LOOK_KEYS) do
            if field == "track" .. k then
                local v = db["bar" .. k]
                if v ~= nil then return v end
            end
        end
    end
    return db[field]
end
function ns.TrackOwnLook()
    local db = ns.db
    if not db.trackUseBar then return end
    for _, k in ipairs(LOOK_KEYS) do
        if db["bar" .. k] ~= nil then db["track" .. k] = db["bar" .. k] end
    end
    db.trackUseBar = false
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
    mover:SetScript("OnDragStart", function()
        if InCombatLockdown() then return end -- it may hold secure buttons
        frame.moving = true
        frame:StartMoving()
    end)
    mover:SetScript("OnDragStop", function()
        if not frame.moving then return end
        frame.moving = nil
        frame:StopMovingOrSizing()
        SavePosition()
    end)
end

local function MakeIcon(i, click)
    local b
    if click then
        b = CreateFrame("Button", "OKSManaTrackerButton" .. i, frame, "SecureActionButtonTemplate")
        b:RegisterForClicks("AnyUp")
        b:SetAttribute("useOnKeyDown", false) -- else ActionButtonUseKeyDown ignores the up click
        b:SetAttribute("type1", "item")
        secure = true
    else
        b = CreateFrame("Frame", nil, frame)
    end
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
    b.key = b:CreateFontString(nil, "OVERLAY")
    b.key:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    b.key:SetPoint("TOPLEFT", 2, -2)
    b.arrow = b:CreateFontString(nil, "OVERLAY")
    b.arrow:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    b.top = CreateFrame("Frame", nil, b)
    b.top:SetAllPoints()
    b.top:SetFrameLevel(b.cd:GetFrameLevel() + 2)
    b.arrow:SetParent(b.top)
    b.arrow:SetPoint("TOP", b, "TOP", 0, 2)
    b.arrow:SetText("v")
    b.arrow:SetTextColor(1, 0.82, 0)
    b:EnableMouse(true)
    b:SetScript("OnEnter", function(self)
        if not self.itemId or not ns.TrackLook("Tooltips") then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        ns.TipFor(self.itemId)
        if self.isNext then GameTooltip:AddLine("Your next press of the macro uses this one", 1, 0.82, 0) end
        if HiddenHere(self.itemId) then GameTooltip:AddLine("Hidden here (shown because the tracker is unlocked)", 1, 0.4, 0.4) end
        if self.click and not ns.IsSpell(self.itemId) then GameTooltip:AddLine("Click: use it", 0.6, 0.6, 0.6) end
        GameTooltip:AddLine("Right click: where this item shows", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    if click then
        b.click = true
        b:HookScript("PostClick", function(self, mouse) if mouse == "RightButton" then ItemMenu(self) end end)
        sicons[i] = b
    else
        b:SetScript("OnMouseUp", function(self, mouse) if mouse == "RightButton" then ItemMenu(self) end end)
        icons[i] = b
    end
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

-- Hotkeys for tracker items (with "Use items on click"): press a key to bind it.
local capture -- the key window, made on first use
local MODS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, UNKNOWN = true }
function ns.SetTrackKey(id, key)
    local keys = ns.db.trackKeys or {}
    ns.db.trackKeys = keys
    if key then for other, k in pairs(keys) do if k == key then keys[other] = nil end end end
    keys[id] = key
    ns.Changed()
    if ns.TrackerUpdate then ns.TrackerUpdate() end
end
local function CaptureKey(id)
    if InCombatLockdown() then print("|cffffd100OKS Mana:|r hotkeys can be set out of combat only."); return end
    if not capture then
        capture = CreateFrame("Frame", "OKSManaKeyCapture", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        capture:SetSize(300, 60)
        capture:SetPoint("CENTER")
        capture:SetFrameStrata("FULLSCREEN_DIALOG")
        if capture.SetBackdrop then
            capture:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
            capture:SetBackdropColor(0.06, 0.06, 0.07, 0.95)
            capture:SetBackdropBorderColor(0.96, 0.66, 0.46, 1)
        end
        capture.text = capture:CreateFontString(nil, "OVERLAY")
        capture.text:SetFont(STANDARD_TEXT_FONT, 12, "")
        capture.text:SetPoint("CENTER")
        capture.text:SetWidth(280)
        capture:EnableKeyboard(true)
        if capture.SetPropagateKeyboardInput then capture:SetPropagateKeyboardInput(false) end
        capture:SetScript("OnKeyDown", function(self, key)
            if MODS[key] then return end
            self:Hide()
            if key == "ESCAPE" then return end
            if key == "BACKSPACE" or key == "DELETE" then ns.SetTrackKey(self.id, nil); return end
            local k = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
            local was = GetBindingAction and GetBindingAction(k)
            if was and was ~= "" then
                print("|cffffd100OKS Mana:|r " .. k .. " was bound to " .. was .. "; the tracker takes it while it shows.")
            end
            ns.SetTrackKey(self.id, k)
        end)
    end
    capture.id = id
    capture.text:SetText("Press a key for " .. tostring(ns.NameOf(id)) .. "\n(Esc: cancel, Backspace: no key)")
    capture:Show()
end
ns.CaptureTrackKey = CaptureKey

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
        local key = ns.db.trackKeys and ns.db.trackKeys[id]
        if not ns.IsSpell(id) then -- recipes can't be used from the tracker
            root:CreateButton("Hotkey: " .. (key or "none") .. (ns.db.trackClick and "" or " (needs Use items on click)"), function() CaptureKey(id) end)
            if key then root:CreateButton("Remove the hotkey", function() ns.SetTrackKey(id, nil) end) end
        end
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

-- Groups: one per shown tracker row, in the tracker's own order:
-- { items = {...}, best = id, sum = n or nil, dim = true when hidden here (unlocked only) }.
-- next[id] = colour of the macro whose next press uses it, on whichever row it sits.
local function Groups()
    local db, out = ns.db, {}
    local nextBy = {}
    for _, key in ipairs(ns.ORDER) do
        local color = NextColor(key)
        if color then
            for id in pairs(MacroNext(key) or {}) do nextBy[id] = nextBy[id] or color end
        end
    end
    ns.TrackSync()
    local place, group = ns.Context()
    local seen = {}
    for _, row in ipairs(db.trackItems or {}) do
        local src = ns.TrackSource(row)
        local use = row.on and src and true or false
        if use and row.ref == "prof" then
            use = true
        elseif use and row.ref then
            use = src.on and ((row.ref == "mana" and db.trackMana) or (row.ref == "health" and db.trackHealth)) and true or false
        end
        local hide = row.hide or {}
        local here = not (hide[place] or hide[group])
        if use and (here or not db.trackLocked) then
            local items, total = {}, 0
            for _, id in ipairs(src.items or {}) do
                if row.ref == "prof" then
                    -- profession cooldowns: shown when ready (or within the hours set)
                    if not seen[id] and ns.ProfShows(-id) and (not HiddenHere(id) or not db.trackLocked) then
                        seen[id] = true
                        items[#items + 1] = id
                    end
                elseif not ns.IsSpell(id) and not seen[id] then
                    seen[id] = true
                    local n = ns.Count(id)
                    total = total + n
                    if (n > 0 or db.trackEmpty) and (not HiddenHere(id) or not db.trackLocked) then
                        items[#items + 1] = id
                    end
                end
            end
            local best = ns.BestOf(src)
            local sum
            local next = nextBy
            if row.sumCount and #items > 1 and row.ref ~= "prof" then
                local one = best or items[1]
                -- one icon for the row: marked when the macro's next press is any of its items
                local mark
                for _, id in ipairs(items) do mark = mark or nextBy[id] end
                -- every item of the row carries the mark, so the icon keeps it in combat
                -- even when the row's pick changes and the icon can't
                next = {}
                for _, id in ipairs(items) do next[id] = mark end
                setmetatable(next, { __index = nextBy })
                items, sum = { one }, total
            end
            if #items > 0 then
                out[#out + 1] = { items = items, best = best, sum = sum, dim = not here, next = next, row = row }
            end
        end
    end
    return out
end

local function Cooldown(b, id)
    local f = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
    if not f then return end
    local ok, start, duration = pcall(f, id)
    -- secret in combat: keep the swipe that is already running
    if not ok or Secret(start) or Secret(duration) or not start or not duration then return end
    if start > 0 and duration > 1.5 then pcall(b.cd.SetCooldown, b.cd, start, duration) else b.cd:Clear() end
end

-- "SHIFT-F1" -> "sF1", like action bars
function ns.ShortKey(k)
    return (k:gsub("ALT%-", "a"):gsub("CTRL%-", "c"):gsub("SHIFT%-", "s"):gsub("MOUSEWHEELUP", "MwU"):gsub("MOUSEWHEELDOWN", "MwD"):gsub("BUTTON", "M"))
end

local cdFont
-- Everything on an icon that may change in combat: picture, count, edge, mark, cooldown.
local function Paint(b, id, g, P)
    local db = ns.db
    local nextColor = g.next[id]
    b.isNext = nextColor and true or false
    local e = b.isNext and math.max(2, P.edge) or P.edge
    b.icon:ClearAllPoints()
    b.icon:SetPoint("TOPLEFT", e, -e)
    b.icon:SetPoint("BOTTOMRIGHT", -e, e)
    b.icon:SetTexture(ns.IconOf(id))
    local count = ns.Count(id)
    b.count:SetFont(P.font, P.countSize, "OUTLINE")
    b.count:SetText(g.sum or count)
    if ns.IsSpell(id) and ns.ProfLeft then
        -- profession cooldown: time left instead of a count, grey until ready
        local left = ns.ProfLeft(-id)
        b.count:SetText(ns.ProfText(left))
        count = left > 0 and 0 or 1
    end
    b.count:SetShown(ns.TrackLook("ShowCount") or ns.IsSpell(id))
    local hiddenHere = HiddenHere(id) or g.dim
    b.icon:SetDesaturated(count == 0 or hiddenHere)
    b.icon:SetAlpha((count == 0 or hiddenHere) and 0.4 or 1)
    local isBest = db.trackGold and id == g.best
    local c = (b.isNext and nextColor) or (isBest and GOLD) or P.border
    b.edge:SetColorTexture(c[1], c[2], c[3], (isBest and not b.isNext) and 0.8 or (c[4] or 1))
    b.edge:SetShown(e > 0)
    local ac = nextColor or GOLD
    b.arrow:SetTextColor(ac[1], ac[2], ac[3])
    b.arrow:SetFont(P.font, math.max(10, math.floor(P.size * 0.4)), "OUTLINE")
    b.arrow:SetShown(b.isNext and db.trackArrow)
    if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(not ns.TrackLook("CdNumbers")) end
    -- cooldown numbers: a font object, as the consumable bar does it
    if b.cd.SetCountdownFont and CreateFont then
        cdFont = cdFont or CreateFont("OKSManaTrackCdFont")
        cdFont:SetFont(P.font, P.cdSize, "OUTLINE")
        cdFont:SetTextColor(1, 1, 1)
        b.cd:SetCountdownFont("OKSManaTrackCdFont")
    end
    local fs = b.cd.GetCountdownFontString and b.cd:GetCountdownFontString()
    if fs and fs.SetFont then fs:SetFont(P.font, P.cdSize, "OUTLINE") end
    if db.trackCdShown and not ns.IsSpell(id) then Cooldown(b, id) else b.cd:Clear() end
end

-- Look: the consumable bar's own settings while "Same look as the consumable bar" is on,
-- else the tracker's.
local LOOK = { Size = 32, PerRow = 12, Spacing = 3, GrowX = "RIGHT", GrowY = "DOWN", Border = 1, BorderColor = "black",
    Alpha = 100, Backdrop = false, ShowCount = true, CountSize = 11, Font = "Default", CdNumbers = true, CdSize = 0,
    Tooltips = true }
function ns.TrackLook(name)
    local db = ns.db
    local v
    if db.trackUseBar then v = db["bar" .. name] else v = db["track" .. name] end
    if v == nil then v = LOOK[name] end
    return v
end
local L = ns.TrackLook

-- Combat visibility for clickable icons: a state driver, since the tracker can't be
-- shown or hidden by code in combat once it holds secure buttons.
local function Driver(want)
    if not RegisterStateDriver or want == driver then return end
    if driver then UnregisterStateDriver(frame, "visibility") end
    if want then RegisterStateDriver(frame, "visibility", want) end
    driver = want
end

function ns.TrackerUpdate()
    local db = ns.db
    if not db then return end
    local lockdown = InCombatLockdown and InCombatLockdown()
    local fight = lockdown or (UnitAffectingCombat and UnitAffectingCombat("player"))
    -- secure icons (or about to make some): paint only, no layout or show/hide
    local fixed = lockdown and (secure or db.trackClick)
    local size = math.max(16, tonumber(L("Size")) or 32)
    local P = { size = size, edge = math.max(0, math.min(4, tonumber(L("Border")) or 1)),
        border = (ns.BorderColorOf and ns.BorderColorOf(L("BorderColor"))) or DIM,
        font = (ns.FontPath and ns.FontPath(L("Font"))) or STANDARD_TEXT_FONT }
    P.countSize = tonumber(L("CountSize")) or 0
    if P.countSize <= 0 then P.countSize = math.max(9, math.floor(size * 0.38)) end
    P.cdSize = tonumber(L("CdSize")) or 0
    if P.cdSize <= 0 then P.cdSize = math.floor(size * 0.45 + 0.5) end
    if fixed then
        if not frame then return end
        local byId, byRow = {}, {}
        for _, g in ipairs(Groups()) do
            byRow[g.row] = g
            for _, id in ipairs(g.items) do byId[id] = byId[id] or g end
        end
        local none = { next = {} }
        for _, pool in ipairs({ icons, sicons }) do
            for _, b in ipairs(pool) do
                if b:IsShown() and b.itemId then
                    local g = (b.row and byRow[b.row] and byRow[b.row].sum and byRow[b.row]) or byId[b.itemId] or none
                    Paint(b, b.itemId, g, P)
                end
            end
        end
        return
    end
    local useDriver = (secure or db.trackClick) and db.trackShown and db.trackLocked
        and ((db.trackHideCombat and "[combat] hide; show") or (db.trackCombatOnly and "[combat] show; hide")) or nil
    local show = db.trackShown and (useDriver and true or (not (db.trackHideCombat and fight) and not (db.trackCombatOnly and not fight)))
    if not show and db.trackLocked then
        if frame then
            if not lockdown and ClearOverrideBindings then ClearOverrideBindings(frame) end -- hidden: keys off
            Driver(nil); frame:Hide()
        end
        return
    end
    if not frame then Make() end
    Driver(useDriver)
    if not useDriver then frame:Show() end
    mover:SetShown(not db.trackLocked)
    frame:SetAlpha(math.max(10, math.min(100, tonumber(L("Alpha")) or 100)) / 100)
    local gap = math.max(0, tonumber(L("Spacing")) or 3)
    local perRow = math.max(1, tonumber(L("PerRow")) or 12)
    local dx = L("GrowX") == "LEFT" and -1 or 1
    local dy = L("GrowY") == "UP" and 1 or -1
    local anchor = (dy < 0 and "TOP" or "BOTTOM") .. (dx > 0 and "LEFT" or "RIGHT")
    local click = db.trackClick and true or false
    local pool, other = click and sicons or icons, click and icons or sicons
    for _, b in ipairs(other) do b:Hide() end
    local n, col, row, cols, rows = 0, 0, 0, 0, 0
    local groups = show and Groups() or {}
    for gi, g in ipairs(groups) do
        if db.trackGroupRows and gi > 1 and col > 0 then col = 0; row = row + 1 end
        for _, id in ipairs(g.items) do
            if col >= perRow then col = 0; row = row + 1 end
            n = n + 1
            local b = pool[n] or MakeIcon(n, click)
            b.itemId, b.row = id, g.row
            if click and ns.IsSpell(id) then
                b:SetAttribute("type1", nil); b:SetAttribute("item", nil) -- recipes are crafted in the profession window
            elseif click then
                b:SetAttribute("type1", "item"); b:SetAttribute("item", "item:" .. id); b:SetAttribute("target-slot", 16)
            end -- oils go on the main hand, as on the bar
            b:SetSize(size, size)
            b:ClearAllPoints()
            b:SetPoint(anchor, frame, anchor, dx * col * (size + gap), dy * row * (size + gap))
            Paint(b, id, g, P)
            b:Show()
            col = col + 1
            cols = math.max(cols, col)
            rows = row + 1
        end
    end
    for i = n + 1, #pool do pool[i]:Hide() end
    -- hotkeys: override bindings that click the icon holding the item (out of combat only)
    local canBind = not lockdown and ClearOverrideBindings
    if canBind then ClearOverrideBindings(frame) end
    local keys = db.trackKeys or {}
    for _, pb in ipairs(pool) do
        -- a Sum row's icon takes any key set on an item of its row
        local k = pb:IsShown() and keys[pb.itemId]
        if pb:IsShown() and not k and pb.row then
            local src = ns.TrackSource(pb.row)
            if src and pb.row.sumCount then for _, id in ipairs(src.items or {}) do k = k or keys[id] end end
        end
        pb.key:SetText(k and ns.ShortKey(k) or "")
        pb.key:SetShown(k and true or false)
        if canBind and k and click and SetOverrideBindingClick then SetOverrideBindingClick(frame, true, k, pb:GetName(), "LeftButton") end
    end
    -- grow away from the corner you placed (old or other corner: size first, then pin)
    local same = db.trackPoint and db.trackPoint[1] == anchor and db.trackPoint[2] == "BOTTOMLEFT"
    if same then ns.PinCorner(frame, anchor, "trackPoint") end
    frame:SetSize(math.max(40, cols * (size + gap) - gap), math.max(24, rows * (size + gap) - gap))
    if not same then ns.PinCorner(frame, anchor, "trackPoint") end
    if not frame.bg then
        frame.bg = frame:CreateTexture(nil, "BACKGROUND")
        frame.bg:SetPoint("TOPLEFT", -3, 3)
        frame.bg:SetPoint("BOTTOMRIGHT", 3, -3)
        frame.bg:SetColorTexture(0.055, 0.06, 0.065, 0.8)
    end
    frame.bg:SetShown(L("Backdrop") and n > 0)
    if not useDriver then frame:SetShown(n > 0 or not db.trackLocked) end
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
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" and capture and capture:IsShown() then capture:Hide() end
    if event == "PLAYER_REGEN_DISABLED" and frame and frame.moving then
        frame.moving = nil
        frame:StopMovingOrSizing()
        SavePosition()
    end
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

-- The item ids the tracker shows right now, in order (for /okm why and tests).
function ns.TrackerItems()
    local out = {}
    for _, pool in ipairs({ icons, sicons }) do
        for _, b in ipairs(pool) do if b:IsShown() then out[#out + 1] = b.itemId end end
    end
    return out
end
