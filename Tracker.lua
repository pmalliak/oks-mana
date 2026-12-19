local ADDON, ns = ...

-- Tracker: a display-only bar with every item of your mana and health steps (and,
-- if you want, your bar rows): how many you have, the one each step uses next (gold
-- edge, Big first / Small first decides), and the one the macro fires on your next
-- press (bright frame and arrow). It never uses anything, so it also updates in combat.

local frame, mover
local icons = {}
local GOLD = { 1, 0.82, 0, 1 }
local DIM = { 0.08, 0.08, 0.09, 1 }
-- next press: blue for the mana macro, red for the health macro
local NEXT = { mana = { 0.25, 0.6, 1, 1 }, health = { 1, 0.3, 0.25, 1 } }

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
    mover = CreateFrame("Frame", nil, frame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    mover:SetAllPoints()
    mover:SetFrameLevel(frame:GetFrameLevel() + 20)
    if mover.SetBackdrop then
        mover:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        mover:SetBackdropColor(0.96, 0.66, 0.46, 0.25)
        mover:SetBackdropBorderColor(0.96, 0.66, 0.46, 1)
    end
    mover.text = mover:CreateFontString(nil, "OVERLAY")
    mover.text:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    mover.text:SetPoint("BOTTOM", mover, "TOP", 0, 2)
    mover.text:SetText("OKS Mana tracker: drag to move, /okm lock")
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
    b.count:SetPoint("BOTTOMRIGHT", -1, 2)
    b.arrow = b:CreateFontString(nil, "OVERLAY")
    b.arrow:SetPoint("BOTTOM", b, "TOP", 0, 0)
    b.arrow:SetText("v")
    b.arrow:SetTextColor(1, 0.82, 0)
    b:EnableMouse(true)
    b:SetScript("OnEnter", function(self)
        if not self.itemId or not ns.db.barTooltips then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        ns.TipFor(self.itemId)
        if self.isNext then GameTooltip:AddLine("Your next press of the macro uses this one", 1, 0.82, 0) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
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
    local anyReady = false
    for id in text:gmatch("/use item:(%d+)") do
        id = tonumber(id)
        if (ns.CooldownLeft(id) or 0) <= 0 then out[id] = true; anyReady = true end
    end
    local seq = text:match("/castsequence [^\n]*")
    if seq then
        local list = seq:gsub("^/castsequence%s+reset=%S+%s+", ""):gsub("^/castsequence%s+", "")
        local ids = {}
        for id in list:gmatch("item:(%d+)") do ids[#ids + 1] = tonumber(id) end
        local found
        if QueryCastSequence then
            local ok, name = pcall(QueryCastSequence, list)
            if ok and type(name) == "string" and not Secret(name) then
                for _, id in ipairs(ids) do
                    if ns.NameOf(id) == name then found = id; break end
                end
            end
        end
        if not found and not anyReady and GetMacroItem then
            local ok, _, link = pcall(GetMacroItem, ns.LISTS[key].macro)
            if ok then found = IdFromLink(link) end
        end
        if found then out[found] = true end
    else
        for id in text:gmatch("item:(%d+)") do out[tonumber(id)] = true end
    end
    return out
end

-- Rows: { { items = {...}, best = id, nextIds = { [id] = true } }, ... }
local function Groups()
    local db, out = ns.db, {}
    local lists = {}
    if db.trackMana then lists[#lists + 1] = "mana" end
    if db.trackHealth then lists[#lists + 1] = "health" end
    if db.trackBar then lists[#lists + 1] = "bar" end
    for _, key in ipairs(lists) do
        local nextIds = ns.LISTS[key].macro and MacroNext(key) or {}
        for _, step in ipairs(ns.Steps(key)) do
            if step.on then
                local items = {}
                for _, id in ipairs(step.items) do
                    if not ns.IsSpell(id) and (ns.Count(id) > 0 or db.trackEmpty) then items[#items + 1] = id end
                end
                if #items > 0 then
                    local best = key == "bar" and ns.ItemFor(step) or ns.BestOf(step)
                    out[#out + 1] = { items = items, best = best, nextIds = nextIds, nextColor = NEXT[key] or GOLD }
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
    if not db.trackShown then
        if frame then frame:Hide() end
        return
    end
    if not frame then Make() end
    frame:Show()
    mover:SetShown(not db.barLocked)
    local size = math.max(16, tonumber(db.trackSize) or 28)
    local gap = 3
    local font = (ns.FontPath and ns.FontPath()) or STANDARD_TEXT_FONT
    local n, rowW, maxW = 0, 0, 0
    local groups = Groups()
    for r, g in ipairs(groups) do
        local x = 0
        for _, id in ipairs(g.items) do
            n = n + 1
            local b = icons[n] or MakeIcon(n)
            b.itemId = id
            b.isNext = g.nextIds[id] and true or false
            b:SetSize(size, size)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -(r - 1) * (size + gap + 6) - 8)
            b.icon:ClearAllPoints()
            b.icon:SetPoint("TOPLEFT", b.isNext and 2 or 1, b.isNext and -2 or -1)
            b.icon:SetPoint("BOTTOMRIGHT", b.isNext and -2 or -1, b.isNext and 2 or 1)
            b.icon:SetTexture(ns.IconOf(id))
            local count = ns.Count(id)
            b.count:SetFont(font, math.max(9, math.floor(size * 0.38)), "OUTLINE")
            b.count:SetText(count)
            b.icon:SetDesaturated(count == 0)
            b.icon:SetAlpha(count == 0 and 0.4 or 1)
            local isBest = id == g.best
            local c = (b.isNext and g.nextColor) or (isBest and GOLD) or DIM
            b.edge:SetColorTexture(c[1], c[2], c[3], (isBest and not b.isNext) and 0.6 or 1)
            b.arrow:SetTextColor(g.nextColor[1], g.nextColor[2], g.nextColor[3])
            b.arrow:SetFont(font, math.max(10, math.floor(size * 0.4)), "OUTLINE")
            b.arrow:SetShown(b.isNext)
            Cooldown(b, id)
            b:Show()
            x = x + size + gap
        end
        maxW = math.max(maxW, x - gap)
    end
    for i = n + 1, #icons do icons[i]:Hide() end
    frame:SetSize(math.max(40, maxW), math.max(24, #groups * (size + gap + 6) + 8))
    frame:SetShown(n > 0 or not db.barLocked)
end

-- counts and the macro's next item change without anything else rebuilding: bags,
-- cooldowns, macro edits. All display only, so this also runs in combat.
local ev = CreateFrame("Frame")
for _, e in ipairs({ "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "UPDATE_MACROS", "PLAYER_EQUIPMENT_CHANGED",
    "ACTIONBAR_UPDATE_STATE", "SPELL_UPDATE_COOLDOWN" }) do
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
