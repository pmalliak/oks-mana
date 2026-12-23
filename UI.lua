-- UI.lua: the OKS Mana window. Flat dark look (EllesmereUI style): charcoal panels,
-- 1 pixel grey edges, peach accent.
local ADDON, ns = ...

local WHITE = "Interface\\Buttons\\WHITE8X8"
local TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil
local BG = { 0.055, 0.06, 0.065, 0.96 }
local PANEL = { 0.085, 0.09, 0.1, 0.95 }
local EDGE = { 0.22, 0.23, 0.25, 1 }
local ACCENT = { 0.96, 0.66, 0.46, 1 }
local BTN = { 0.1, 0.105, 0.115, 1 }
local BTN_HOVER = { 0.15, 0.155, 0.17, 1 }
local FONT = STANDARD_TEXT_FONT

local WIDTH, ROW_H, ICON = 506, 50, 20

local win, selected, input = nil, nil, nil
local rowsBy = {} -- [view] = rows
local BAR_ROW_H = 72
local function Val(field) -- false is a real value, so no "and/or" here
    if ns.TrackFieldValue then return ns.TrackFieldValue(field) end
    return ns.db[field]
end
local function BarLike() return ns.LISTS[ns.view].isBar or ns.LISTS[ns.view].isTracker end
local function RowH() return BarLike() and BAR_ROW_H or ROW_H end
local tabs, drag = {}, nil
local trackOpts, trackLook, trackPages, listParts = nil, nil, {}, {}
ns.trackPage = "items" -- Tracker tab: "items" or "look"
local modeSeq, modeAll, skipBox, minimapBox, resetBox, preview, listHolder, listScroll, listThumb
local macroOpts, barOpts, pvLabel, stepsLabel
local barChecks, barNums, barCycles, growBtns = {}, {}, {}, {}

local function Flat(f, c, edge)
    if not f.SetBackdrop then return end
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    c = c or PANEL
    f:SetBackdropColor(c[1], c[2], c[3], c[4] or 1)
    edge = edge or EDGE
    f:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge[4] or 1)
end

local function Text(parent, size, r, g, b)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size or 12, "")
    fs:SetTextColor(r or 0.86, g or 0.86, b or 0.86)
    fs:SetJustifyH("LEFT")
    return fs
end

local function Button(parent, label, w, h, onClick, tip)
    local b = CreateFrame("Button", nil, parent, TEMPLATE)
    b:SetSize(w, h or 22)
    Flat(b, BTN)
    b.label = Text(b, 12)
    b.label:SetPoint("CENTER")
    b.label:SetText(label)
    b:SetScript("OnEnter", function(self)
        if self.SetBackdropColor then self:SetBackdropColor(BTN_HOVER[1], BTN_HOVER[2], BTN_HOVER[3], 1) end
        if tip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(tip, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        if self.SetBackdropColor then self:SetBackdropColor(BTN[1], BTN[2], BTN[3], 1) end
        GameTooltip_Hide()
    end)
    b:SetScript("OnClick", onClick)
    function b:SetOn(on)
        local c = on and ACCENT or EDGE
        if self.SetBackdropBorderColor then self:SetBackdropBorderColor(c[1], c[2], c[3], 1) end
        if on then self.label:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3]) else self.label:SetTextColor(0.86, 0.86, 0.86) end
    end
    return b
end

-- A small square check box with a label.
local function Check(parent, label, onClick)
    local b = CreateFrame("Button", nil, parent, TEMPLATE)
    b:SetSize(14, 14)
    Flat(b, BTN)
    b.mark = b:CreateTexture(nil, "OVERLAY")
    b.mark:SetPoint("TOPLEFT", 3, -3)
    b.mark:SetPoint("BOTTOMRIGHT", -3, 3)
    b.mark:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
    if label then
        b.label = Text(b, 12)
        b.label:SetPoint("LEFT", b, "RIGHT", 6, 0)
        b.label:SetText(label)
    end
    b:SetScript("OnClick", onClick)
    function b:SetChecked(on) self.mark:SetShown(on and true or false) end
    return b
end

local function ItemName(id) return ns.NameOf(id) end
local function ItemIcon(id) return ns.IconOf(id) end

-- One item icon inside a step row.
local function MakeIcon(row)
    local b = CreateFrame("Button", nil, row, TEMPLATE)
    b:SetSize(ICON, ICON)
    Flat(b, BTN)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetPoint("TOPLEFT", 1, -1)
    b.tex:SetPoint("BOTTOMRIGHT", -1, 1)
    b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.count = Text(b, 10, 1, 1, 1)
    b.count:SetPoint("BOTTOMRIGHT", 0, 1)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    -- a drop on an icon counts as a drop on its row
    b:SetScript("OnReceiveDrag", function() local f = row:GetScript("OnReceiveDrag"); if f then f(row) end end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        ns.TipFor(self.id)
        GameTooltip:AddLine(" ")
        local row = ns.Steps()[self.step]
        if row and row.ref then
            GameTooltip:AddLine("Order and items: " .. (row.ref == "prof" and "filled from your professions" or ("change them on the " .. ns.RefLabel(row.ref) .. " tab")), 0.6, 0.6, 0.6)
            GameTooltip:Show()
            return
        end
        GameTooltip:AddLine("Shift+click: try it earlier in this step", 0.6, 0.6, 0.6)
        GameTooltip:AddLine("Ctrl+click: try it later", 0.6, 0.6, 0.6)
        GameTooltip:AddLine("Right click: remove it", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:SetScript("OnClick", function(self, mouse)
        if mouse == "RightButton" then ns.RemoveItem(self.step, self.pos)
        elseif IsShiftKeyDown() then ns.MoveItem(self.step, self.pos, -1)
        elseif IsControlKeyDown() then ns.MoveItem(self.step, self.pos, 1)
        else selected = self.step; ns.RefreshUI() end
    end)
    return b
end

local function Chip(r, key, label)
    local c = Button(r, label, 50, 16, function()
        local entry = ns.Steps()[r.index]
        if not entry then return end
        entry.hide = entry.hide or {}
        entry.hide[key] = not entry.hide[key] or nil
        ns.Changed()
    end, "Click to show or hide this button there.")
    c.label:SetFont(FONT, 10, "")
    c.key = key
    return c
end

-- Right click on a row's Buff button: type the buff to watch.
StaticPopupDialogs["OKSMANA_BUFF"] = {
    text = "Hide this button while you have this buff.\nBuff names or spell IDs, comma separated.\nLeave empty for the item's own effect.",
    button1 = OKAY or "OK",
    button2 = CANCEL or "Cancel",
    hasEditBox = true,
    editBoxWidth = 260,
    OnShow = function(self, data)
        local eb = self.editBox or self.EditBox
        if eb then eb:SetText(data and data.text or ""); eb:SetFocus() end
    end,
    OnAccept = function(self, data)
        local eb = self.editBox or self.EditBox
        if eb and data then ns.SetBuff(data.index, eb:GetText()) end
    end,
    EditBoxOnEnterPressed = function(self, data)
        local parent = self:GetParent()
        data = data or (parent and parent.data)
        if data then ns.SetBuff(data.index, self:GetText()) end
        if parent then parent:Hide() end
    end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

function ns.AskBuff(index)
    local step = ns.Steps()[index]
    if not step then return end
    StaticPopup_Show("OKSMANA_BUFF", nil, nil, { index = index, text = step.buff or "" })
end

local function MakeRow(i, isBar)
    local h = isBar and BAR_ROW_H or ROW_H
    local r = CreateFrame("Button", nil, listHolder, TEMPLATE)
    r:SetSize(WIDTH - 24, h - 4)
    r:SetPoint("TOPLEFT", 0, -(i - 1) * h)
    Flat(r, PANEL)
    r.check = Check(r, nil, function() ns.ToggleStep(r.index) end)
    r.check:SetPoint("TOPLEFT", 6, -6)
    r.num = Text(r, 12, ACCENT[1], ACCENT[2], ACCENT[3])
    r.num:SetPoint("LEFT", r.check, "RIGHT", 6, 0)
    r.name = Text(r, 12)
    r.name:SetPoint("LEFT", r.num, "RIGHT", 4, 0)
    r.state = Text(r, 11, 0.6, 0.6, 0.6)
    r.state:SetJustifyH("RIGHT")
    r.del = Button(r, "x", 18, 16, function() ns.RemoveStep(r.index); selected = nil end, "Remove this step")
    r.del:SetPoint("TOPRIGHT", -4, -4)
    r.down = Button(r, "v", 18, 16, function() ns.MoveStep(r.index, 1); selected = r.index + 1 end, "Later in the macro")
    r.down:SetPoint("RIGHT", r.del, "LEFT", -2, 0)
    r.up = Button(r, "^", 18, 16, function() ns.MoveStep(r.index, -1); selected = r.index - 1 end, "Earlier in the macro")
    r.up:SetPoint("RIGHT", r.down, "LEFT", -2, 0)
    r.order = Button(r, "Big first", 70, 16, function() ns.ToggleSmallFirst(r.index) end,
        "Big first: the strongest one you have. Small first: the weakest one you have.")
    r.order:SetPoint("RIGHT", r.up, "LEFT", -6, 0)
    r.state:SetPoint("RIGHT", r.order, "LEFT", -6, 0)
    if isBar then
        r.sum = Button(r, "Sum: off", 52, 16, function() ns.ToggleSumCount(r.index) end,
            "Sum: off shows how many of the item in use you have. Sum: on adds up every item of the group.")
        r.sum.label:SetFont(FONT, 10, "")
        r.sum:SetPoint("RIGHT", r.order, "LEFT", -4, 0)
        r.buff = Button(r, "Buff", 36, 16, function(_, mouse)
            if mouse == "RightButton" then ns.AskBuff(r.index) else ns.ToggleBuffHide(r.index) end
        end, "Hide this button while you have its buff. Click: on/off. Right click: type the buff "
            .. "name (or spell ID), or weapon. Empty = the item's own effect: oils, stones and imbue scrolls "
            .. "watch your weapon, food watches Well Fed. Changes out of combat only.")
        r.buff:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r.buff.label:SetFont(FONT, 10, "")
        r.buff:SetPoint("RIGHT", r.sum, "LEFT", -4, 0)
        r.fight = Button(r, "Any time", 62, 16, function() ns.CycleCombat(r.index) end,
            "Any time, In combat only, or Out of combat only. Click for the next. The bar swaps as a fight starts and ends. "
            .. "Hide in combat at the top hides the whole bar in fights, In combat buttons too.")
        r.fight.label:SetFont(FONT, 10, "")
        r.fight:SetPoint("RIGHT", r.buff, "LEFT", -4, 0)
        -- bar rows: the state sits on the icon line, the name runs up to the Buff button
        r.state:ClearAllPoints()
        r.state:SetPoint("BOTTOMRIGHT", -8, 30)
        r.name:SetPoint("RIGHT", r.fight, "LEFT", -6, 0)
    else
        r.name:SetPoint("RIGHT", r.state, "LEFT", -6, 0)
    end
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    r.icons = {}
    r.iconY = 4
    if isBar then
        r.iconY = 26
        r.chips = {}
        local x = 6
        for _, set in ipairs({ ns.WHERE, ns.GROUPS }) do
            for _, kv in ipairs(set) do
                local c = Chip(r, kv[1], kv[2])
                c:SetPoint("BOTTOMLEFT", x, 5)
                x = x + 52
                r.chips[#r.chips + 1] = c
                c:SetScript("OnReceiveDrag", function() local f = r:GetScript("OnReceiveDrag"); if f then f(r) end end)
            end
            x = x + 4
        end
        r.hand = Button(r, "Main", 44, 16, function() ns.ToggleOffHand(r.index) end,
            "Main hand or Off hand. Oils, stones and weapon scrolls go on this weapon by themselves. Click for the other hand.")
        r.hand.label:SetFont(FONT, 10, "")
        r.hand:SetPoint("BOTTOMLEFT", x, 5)
    end
    r:SetScript("OnClick", function()
        local id = ns.CursorId and ns.CursorId()
        if id then ClearCursor(); selected = r.index; ns.AddId(id, true); return end -- dropped on a row: add to it
        selected = r.index; ns.RefreshUI()
    end)
    r:SetScript("OnReceiveDrag", function()
        local id = ns.CursorId and ns.CursorId()
        if id then ClearCursor(); selected = r.index; ns.AddId(id, true) end
    end)
    r:SetScript("OnEnter", function(self) -- full name when the row cuts it off
        if not self.fullName then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self.fullName, 1, 1, 1)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", GameTooltip_Hide)
    return r
end

local function RefreshRows()
    local isTracker = ns.LISTS[ns.view].isTracker
    if isTracker and ns.trackPage ~= "items" then
        for _, list in pairs(rowsBy) do for _, r in ipairs(list) do r:Hide() end end
        return
    end
    if isTracker then ns.TrackSync() end
    local steps = ns.Steps()
    local isBar = BarLike()
    local planned = {}
    if isTracker then
        local place, group = ns.Context()
        for _, entry in ipairs(steps) do
            local hide = entry.hide or {}
            if not (hide[place] or hide[group]) then planned[entry] = true end
        end
    elseif isBar then
        local place, group = ns.Context()
        for _, entry in ipairs(steps) do
            if ns.ShowsHere(entry, place, group) then planned[entry] = true end
        end
    else
        for _, p in ipairs(ns.Plan(ns.view)) do planned[p.step] = p.item end
    end
    for view, list in pairs(rowsBy) do
        if view ~= ns.view then for _, r in ipairs(list) do r:Hide() end end
    end
    rowsBy[ns.view] = rowsBy[ns.view] or {}
    local rows = rowsBy[ns.view]
    for i, row in ipairs(steps) do
        local step = row
        local r = rows[i] or MakeRow(i, isBar)
        rows[i] = r
        r.index = i
        r:Show()
        r.check:SetChecked(row.on)
        r.num:SetText(i .. ".")
        if row.ref then
            -- a Mana or Health step: items, order and name come from that tab
            step = ns.TrackSource(row) or ns.TrackSource(row, true) or { items = {} }
            r.notHere = row.ref ~= "prof" and not ns.TrackSource(row)
            r.name:SetText(ns.RefLabel(row.ref) .. ": " .. (step.name or "?"))
        else
            r.name:SetText(step.name or "?")
        end
        r.fullName = r.name:GetText()
        r.del:SetShown(not row.ref)
        r.order.label:SetText(step.smallFirst and "Small first" or "Big first")
        r.order:SetShown(#step.items > 1 and not row.ref)
        if r.hand and isTracker then
            r.hand:Hide()
            r.buff:Hide()
        elseif r.hand then
            r.hand.label:SetText(step.offHand and "Off" or "Main")
            local items = false
            for _, id in ipairs(step.items) do if not ns.IsSpell(id) then items = true end end
            r.hand:SetShown(items)
        end
        if r.buff and not isTracker then r.buff:Show(); r.buff:SetOn(step.buffHide) end
        if r.fight then
            r.fight:SetShown(not isTracker)
            r.fight.label:SetText(step.combat == "in" and "In combat" or step.combat == "out" and "No combat" or "Any time")
            r.fight:SetOn(step.combat ~= nil)
        end
        if r.sum then
            r.sum.label:SetText(row.sumCount and "Sum: on" or "Sum: off")
            r.sum:SetOn(row.sumCount)
            r.sum:SetShown(#step.items > 1 and row.ref ~= "prof")
        end
        local best = ns.BestOf(step)
        if not row.on then r.state:SetText("off")
        elseif row.ref and r.notHere then r.state:SetText("not in this place's order")
        elseif row.ref and not step.on then r.state:SetText("off in " .. ns.RefLabel(row.ref))
        elseif isTracker and not planned[row] then r.state:SetText("hidden here")
        elseif row.ref == "prof" then r.state:SetText(#step.items == 0 and "open a profession window" or "")
        elseif not best then r.state:SetText("none")
        elseif isTracker then r.state:SetText("")
        elseif isBar and ns.Buffed(step) then r.state:SetText("buff up")
        elseif not isBar and not isTracker and ns.Steps() ~= ns.Steps(ns.view) then
            r.state:SetText("") -- editing another place's order: no live state for it
        elseif not planned[step] then r.state:SetText(isBar and "hidden" or "cooldown")
        else r.state:SetText("") end
        local edge = (selected == i) and ACCENT or EDGE
        if r.SetBackdropBorderColor then r:SetBackdropBorderColor(edge[1], edge[2], edge[3], 1) end
        for j, id in ipairs(step.items) do
            local b = r.icons[j] or MakeIcon(r)
            r.icons[j] = b
            b:ClearAllPoints()
            b:SetPoint("BOTTOMLEFT", 26 + (j - 1) * (ICON + 3), r.iconY)
            b.id, b.step, b.pos = id, i, j
            b.tex:SetTexture(ItemIcon(id))
            local n = ns.Count(id)
            if row.ref == "prof" and ns.ProfLeft then n = ns.ProfLeft(-id) > 0 and 0 or 1 end
            b.count:SetText(n > 1 and n or "")
            b.tex:SetDesaturated(n == 0)
            b:SetAlpha(n == 0 and 0.45 or 1)
            local c = (id == best and step.on) and ACCENT or EDGE
            if b.SetBackdropBorderColor then b:SetBackdropBorderColor(c[1], c[2], c[3], 1) end
            b:Show()
        end
        for j = #step.items + 1, #r.icons do r.icons[j]:Hide() end
        if r.chips then
            local hide = row.hide or {}
            for _, c in ipairs(r.chips) do c:SetOn(not hide[c.key]) end
        end
    end
    for i = #steps + 1, #rows do rows[i]:Hide() end
    listHolder:SetHeight(math.max(1, #steps) * RowH())
end

function ns.RefreshUI()
    if not win or not win:IsShown() then return end
    if ns.placeBtn then
        local macroTab = ns.LISTS[ns.view].macro and true or false
        ns.placeBtn:SetShown(macroTab)
        drag:SetWidth(macroTab and (WIDTH - 24 - 154) or (WIDTH - 24))
        drag:SetOn(macroTab)
    end
    if selected and not ns.Steps()[selected] then selected = nil end
    RefreshRows()
    for key, t in pairs(tabs) do t:SetOn(key == ns.view) end
    local isBar = ns.LISTS[ns.view].isBar
    local isTracker = ns.LISTS[ns.view].isTracker
    macroOpts:SetShown(not isBar and not isTracker)
    barOpts:SetShown(isBar)
    local trackItemsPage = isTracker and ns.trackPage == "items"
    trackOpts:SetShown(isTracker)
    trackLook:SetShown(isTracker and not trackItemsPage)
    for page, b in pairs(trackPages) do b:SetOn(page == ns.trackPage) end
    for _, part in ipairs(listParts) do part:SetShown(not isTracker or trackItemsPage) end
    if isBar or isTracker then
        if isTracker then
            drag.label:SetText(ns.db.trackLocked and "Unlock the tracker to move it" or "Lock the tracker")
        else
            drag.label:SetText(ns.db.barLocked and "Unlock the bar to move it" or "Lock the bar")
        end
        for field, c in pairs(barChecks) do c:SetChecked(Val(field)) end
        for field, e in pairs(barNums) do if not e:HasFocus() then e:SetText(tostring(Val(field) or "")) end end
        for field, b in pairs(barCycles) do
            local list = type(b.choices) == "function" and b.choices() or b.choices
            local text = tostring(Val(field))
            for _, c in ipairs(list) do if c[1] == Val(field) then text = c[2] end end
            b.label:SetText(text)
        end
        for _, g in ipairs(growBtns) do g:SetOn(Val(g.field) == g.value) end
    else
        drag.label:SetText("Drag me to an action bar: " .. ns.LISTS[ns.view].macro .. " macro")
    end
    modeSeq:SetOn(ns.db.mode ~= "all")
    modeAll:SetOn(ns.db.mode == "all")
    skipBox:SetChecked(ns.db.skipCooldown)
    minimapBox:SetChecked(ns.db.minimap)
    if not resetBox:HasFocus() then resetBox:SetText(tostring(ns.db.resetSeconds or 0)) end
    if isTracker and not trackItemsPage then
        win:SetHeight(60 + 100 + 420 + 40)
        win:SetScale(1)
        return
    end
    if isTracker then
        pvLabel:SetText("Mana and Health rows:")
        preview:SetText("They follow those tabs (items, Big first, on/off there). Here you only move them, "
            .. "switch them off or choose where they show. Your own rows work like the Bar tab.")
    elseif isBar then
        local place, group = ns.Context()
        local names = {}
        for _, set in ipairs({ ns.WHERE, ns.GROUPS }) do
            for _, kv in ipairs(set) do if kv[1] == place or kv[1] == group then names[#names + 1] = kv[2] end end
        end
        pvLabel:SetText("You are now in:")
        preview:SetText(table.concat(names, ", ") .. ". Bright chips = shown there.")
    else
        pvLabel:SetText("Macro right now, " .. ns.PlaceName(ns.PlaceCopy(ns.view, ns.MacroPlace()) and ns.MacroPlace() or nil) .. " order (rebuilt out of combat):")
        preview:SetText(ns.BuildMacro(ns.view) or "")
    end
    if ns.addLabel then ns.addLabel:SetText(isBar and ns.addLabel.bar or ns.addLabel.macro) end
    if isTracker then ns.addLabel:SetText(ns.addLabel.macro) end
    local top = isTracker and 178 or (isBar and 304 or 170)
    stepsLabel:ClearAllPoints()
    stepsLabel:SetPoint("TOPLEFT", 12, -(top - 18))
    stepsLabel:SetText(isTracker and "Tracker rows, in tracker order (^ v). Chips: where each one shows."
        or isBar and "Bar buttons. Chips: where each one shows (bright = shown)."
        or ((ns.editPlace and (ns.PlaceName(ns.editPlace) .. " steps") or "Steps") .. ", in macro order. Each step uses the first item you have (gold edge)."))
    if ns.placeDrop then
        local own = ns.editPlace and ns.PlaceCopy(ns.view, ns.editPlace)
        ns.placeDrop.label:SetText(ns.PlaceName(ns.editPlace) .. "  v")
        ns.placeDrop:SetOn(own and true or false)
    end
    listScroll:ClearAllPoints()
    listScroll:SetPoint("TOPLEFT", 12, -top)
    -- the window stays full size; past the screen height the rows scroll instead
    local content = math.max(1, #ns.Steps()) * RowH()
    local screen = tonumber(UIParent:GetHeight()) or 768
    local room = math.floor((screen * 0.92 - top - 190) / RowH()) * RowH()
    local view = math.min(content, math.max(2 * RowH(), room))
    listScroll:SetHeight(view)
    local height = top + view + 190
    win:SetHeight(height)
    win:SetScale(math.min(1, screen * 0.95 / height))
    if ns.ListThumb then ns.ListThumb() end
end

local function AddId(id, toStep)
    if ns.IsSpell(id) and not ns.LISTS[ns.view].isBar then
        print("|cffffd100OKS Mana:|r only the Bar tab takes spells; the macros and the tracker use items.")
        return
    end
    if toStep then
        if not selected then print("|cffffd100OKS Mana:|r click a row first, then add the item to it."); return end
        local step = ns.Steps()[selected]
        if not step or step.ref then ns.AddToStep(selected, id); return end -- ref rows explain themselves
        for _, have in ipairs(step.items) do
            if have == id then print("|cffffd100OKS Mana:|r " .. tostring(ns.NameOf(id)) .. " is already in that row."); return end
        end
        ns.AddToStep(selected, id)
    else
        for i, step in ipairs(ns.Steps()) do
            if not step.ref and #step.items == 1 and step.items[1] == id then
                selected = i; ns.RefreshUI()
                print("|cffffd100OKS Mana:|r " .. tostring(ns.NameOf(id)) .. " already has its own row.")
                return
            end
        end
        ns.AddStep(id)
        selected = #ns.Steps()
    end
    print("|cffffd100OKS Mana:|r added " .. tostring(ns.NameOf(id)) .. " to the " .. ns.LISTS[ns.view].label .. " tab.")
    ns.RefreshUI()
end
ns.AddId = AddId

-- What is on the cursor (dragged from bags or the spellbook): item or spell id.
local function CursorId()
    local kind, id, _, spellId = GetCursorInfo()
    if kind == "item" and id then return id end
    if kind == "spell" and (spellId or id) then return -(spellId or id) end
end
ns.CursorId = CursorId

local function AddFromInput(toStep)
    local id = ns.ItemIdFrom(input:GetText())
    if not id then
        print("|cffffd100OKS Mana:|r type an item id, shift+click an item or spell, or drop one on the box.")
        return
    end
    if ns.IsSpell(id) and not ns.LISTS[ns.view].isBar then
        print("|cffffd100OKS Mana:|r spells go on the Bar tab; the macros use items only.")
        return
    end
    if toStep then
        if not selected then
            print("|cffffd100OKS Mana:|r click a step first, then add the item to it.")
            return
        end
        ns.AddToStep(selected, id)
    else
        ns.AddStep(id)
        selected = #ns.Steps()
    end
    input:SetText("")
    input:ClearFocus()
    ns.RefreshUI()
end

local function Build()
    win = CreateFrame("Frame", "OKSManaFrame", UIParent, TEMPLATE)
    win:SetSize(WIDTH, 500)
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    Flat(win, BG)
    tinsert(UISpecialFrames, "OKSManaFrame")

    local title = Text(win, 14, 1, 0.82, 0)
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("OKS |cffffffffMana|r")
    local ver = Text(win, 11, 0.5, 0.5, 0.5)
    ver:SetPoint("LEFT", title, "RIGHT", 8, -1)
    ver:SetText("v" .. ns.VERSION)
    local close = Button(win, "x", 20, 20, function() win:Hide() end)
    close:SetPoint("TOPRIGHT", -6, -6)

    local prev
    for _, key in ipairs(ns.TABS) do
        local k = key
        local t = Button(win, ns.LISTS[k].label, 56, 20, function() ns.view = k; ns.editPlace = nil; selected = nil; ns.RefreshUI() end,
            ns.LISTS[k].macro and ("Steps of the " .. ns.LISTS[k].macro .. " macro")
                or (ns.LISTS[k].isTracker and "The tracker: what you carry and what the macros use next") or "The consumable bar")
        if prev then t:SetPoint("LEFT", prev, "RIGHT", 4, 0) else t:SetPoint("TOPRIGHT", -268, -6) end
        tabs[k] = t
        prev = t
    end
    -- macro tabs: "Put on my action bar" next to the drag button
    local place = Button(win, "Put on my action bar", 150, 24, function() ns.PlaceMacro() end,
        "Puts the macro on the first empty action button of bars 1 to 6. Or drag the big button on the left onto any bar.")
    place:SetPoint("TOPRIGHT", -12, -36)
    place:SetOn(true)
    ns.placeBtn = place
    drag = Button(win, "Drag the macro to your bars", WIDTH - 24, 24, function()
        if ns.LISTS[ns.view].isTracker then ns.db.trackLocked = not ns.db.trackLocked; ns.Changed()
        elseif ns.LISTS[ns.view].isBar then ns.db.barLocked = not ns.db.barLocked; ns.Changed() else ns.PickupMacro() end
    end, "Macro tabs: drop the macro on an action bar. Bar tab: lock or unlock the bar.")
    drag:SetPoint("TOPLEFT", 12, -36)
    drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart", function() if ns.LISTS[ns.view].macro then ns.PickupMacro() end end)

    macroOpts = CreateFrame("Frame", nil, win)
    macroOpts:SetPoint("TOPLEFT", 0, -60)
    macroOpts:SetSize(WIDTH, 84)
    barOpts = CreateFrame("Frame", nil, win)
    barOpts:SetPoint("TOPLEFT", 0, -60)
    barOpts:SetSize(WIDTH, 204)

    local optParent = barOpts
    local function BarCheck(label, x, y, field)
        local c = Check(optParent, label, function()
            if field == "trackUseBar" and ns.db.trackUseBar and ns.TrackOwnLook then
                ns.TrackOwnLook() -- own look starts from the bar's values
            else
                local v = not Val(field)
                if ns.TrackLookEdit then ns.TrackLookEdit(field) end
                ns.db[field] = v
            end
            ns.Changed()
        end)
        c:SetPoint("TOPLEFT", x, y)
        barChecks[field] = c
    end
    local function NumBox(label, x, y, field, lo, hi)
        local l = Text(optParent, 12)
        l:SetPoint("TOPLEFT", x, y)
        l:SetText(label)
        local e = CreateFrame("EditBox", nil, optParent, TEMPLATE)
        e:SetSize(36, 20)
        e:SetPoint("LEFT", l, "RIGHT", 6, 0)
        e:SetAutoFocus(false)
        e:SetNumeric(true)
        e:SetFont(FONT, 12, "")
        e:SetTextInsets(4, 4, 0, 0)
        Flat(e, BTN)
        local function Store(self)
            local n = tonumber(self:GetText())
            if n and n ~= Val(field) then
                if ns.TrackLookEdit then ns.TrackLookEdit(field) end
                ns.db[field] = math.max(lo, math.min(hi, n))
            end
        end
        e:SetScript("OnEnterPressed", function(self) Store(self); self:ClearFocus(); ns.Changed() end)
        e:SetScript("OnEditFocusLost", function(self) Store(self); ns.Changed() end)
        e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        barNums[field] = e
    end
    -- a button that steps through a list of { key, label } choices
    local function Cycle(label, x, y, w, field, choices)
        local l = Text(optParent, 12)
        l:SetPoint("TOPLEFT", x, y)
        l:SetText(label)
        local b
        b = Button(optParent, "", w, 20, function()
            local list = type(choices) == "function" and choices() or choices
            local at = 1
            for i, c in ipairs(list) do if c[1] == Val(field) then at = i end end
            if ns.TrackLookEdit then ns.TrackLookEdit(field) end
            ns.db[field] = list[at % #list + 1][1]
            ns.Changed()
        end, "Click for the next choice.")
        b:SetPoint("LEFT", l, "RIGHT", 6, 0)
        b.choices, b.field = choices, field
        barCycles[field] = b
    end
    local function Pair(label, x, y, field, a, b)
        local l = Text(optParent, 12)
        l:SetPoint("TOPLEFT", x, y)
        l:SetText(label)
        local prev = l
        for _, kv in ipairs({ a, b }) do
            local v = kv[1]
            local btn = Button(optParent, kv[2], 50, 20, function()
                if Val(field) ~= v and ns.TrackLookEdit then ns.TrackLookEdit(field) end
                ns.db[field] = v; ns.Changed()
            end)
            btn:SetPoint("LEFT", prev, "RIGHT", 6, 0)
            btn.field, btn.value = field, v
            growBtns[#growBtns + 1] = btn
            prev = btn
        end
    end
    local function FontChoices()
        local out = {}
        for _, n in ipairs(ns.FontNames()) do out[#out + 1] = { n, n } end
        return out
    end
    local colors = {}
    for _, c in ipairs(ns.BORDER_COLORS) do colors[#colors + 1] = { c[1], c[2] } end

    BarCheck("Show the bar", 12, -10, "barShown")
    BarCheck("Hide buttons with none in bags", 150, -10, "barHideEmpty")
    NumBox("Size", 12, -34, "barSize", 16, 80)
    NumBox("Per row", 110, -34, "barPerRow", 1, 40)
    NumBox("Spacing", 226, -34, "barSpacing", 0, 20)
    Pair("Grow", 12, -60, "barGrowX", { "RIGHT", "Right" }, { "LEFT", "Left" })
    Pair("Rows", 196, -60, "barGrowY", { "DOWN", "Down" }, { "UP", "Up" })
    NumBox("Border", 12, -86, "barBorder", 0, 4)
    Cycle("Color", 110, -86, 60, "barBorderColor", colors)
    NumBox("Opacity %", 260, -86, "barAlpha", 10, 100)
    BarCheck("Count", 12, -112, "barShowCount")
    NumBox("Size", 90, -112, "barCountSize", 6, 24)
    Cycle("Font", 190, -112, 180, "barFont", FontChoices)
    BarCheck("Cooldown numbers", 12, -138, "barCdNumbers")
    BarCheck("Tooltips", 180, -138, "barTooltips")
    BarCheck("Bar background", 290, -138, "barBackdrop")
    Cycle("Picker opens", 12, -162, 60, "barFlyDir",
        { { "AUTO", "Auto" }, { "UP", "Up" }, { "DOWN", "Down" }, { "LEFT", "Left" }, { "RIGHT", "Right" } })
    NumBox("Cooldown size (0 = auto)", 180, -162, "barCdSize", 0, 40)
    BarCheck("Hide in combat", 12, -186, "barHideCombat")
    NumBox("Buff buttons back with under (min, 0 = off)", 180, -186, "barBuffWarn", 0, 60)

    -- Tracker tab: Show switches on top, then the Items page (its own rows) or the Look page
    trackOpts = CreateFrame("Frame", nil, win)
    trackOpts:SetPoint("TOPLEFT", 0, -60)
    trackOpts:SetSize(WIDTH, 100)
    optParent = trackOpts
    local marks = { { "blue", "Blue" }, { "red", "Red" }, { "green", "Green" }, { "purple", "Purple" }, { "gold", "Gold" }, { "white", "White" } }
    local function Head(parent, text, y)
        local h = Text(parent, 12, ACCENT[1], ACCENT[2], ACCENT[3])
        h:SetPoint("TOPLEFT", 12, y)
        h:SetText(text)
    end
    Head(trackOpts, "Show", -6)
    BarCheck("Show the tracker", 12, -26, "trackShown")
    BarCheck("Mana rows", 150, -26, "trackMana")
    BarCheck("Health rows", 260, -26, "trackHealth")
    BarCheck("Items you have none of", 12, -48, "trackEmpty")
    BarCheck("Hide in combat", 200, -48, "trackHideCombat")
    BarCheck("Only in combat", 330, -48, "trackCombatOnly")
    BarCheck("Use items on click", 370, -26, "trackClick")
    local prevPage
    for _, kv in ipairs({ { "items", "Items" }, { "look", "Look" } }) do
        local page = kv[1]
        local b = Button(trackOpts, kv[2], 80, 20, function() ns.trackPage = page; selected = nil; ns.RefreshUI() end,
            page == "items" and "What the tracker shows and in which order" or "Size, spacing, font and marks")
        if prevPage then b:SetPoint("LEFT", prevPage, "RIGHT", 4, 0) else b:SetPoint("TOPLEFT", 12, -74) end
        trackPages[page] = b
        prevPage = b
    end
    trackOpts:Hide()

    trackLook = CreateFrame("Frame", nil, win)
    trackLook:SetPoint("TOPLEFT", 0, -160)
    trackLook:SetSize(WIDTH, 420)
    optParent = trackLook
    Head(trackLook, "Look", 0)
    BarCheck("Same look as the consumable bar (untick to set the tracker's own)", 12, -20, "trackUseBar")
    NumBox("Size", 12, -44, "trackSize", 16, 80)
    NumBox("Per row", 110, -44, "trackPerRow", 1, 40)
    NumBox("Spacing", 226, -44, "trackSpacing", 0, 20)
    Pair("Grow", 12, -70, "trackGrowX", { "RIGHT", "Right" }, { "LEFT", "Left" })
    Pair("Rows", 196, -70, "trackGrowY", { "DOWN", "Down" }, { "UP", "Up" })
    NumBox("Border", 12, -96, "trackBorder", 0, 4)
    Cycle("Color", 110, -96, 60, "trackBorderColor", colors)
    NumBox("Opacity %", 260, -96, "trackAlpha", 10, 100)
    BarCheck("Count", 12, -122, "trackShowCount")
    NumBox("Size", 90, -122, "trackCountSize", 0, 30)
    Cycle("Font", 190, -122, 180, "trackFont", FontChoices)
    BarCheck("Cooldown numbers", 12, -148, "trackCdNumbers")
    NumBox("Cooldown size (0 = auto)", 180, -148, "trackCdSize", 0, 40)
    BarCheck("Tooltips", 12, -174, "trackTooltips")
    BarCheck("Background", 110, -174, "trackBackdrop")
    BarCheck("Cooldown swipe", 226, -174, "trackCdShown")
    BarCheck("New row for each group", 350, -174, "trackGroupRows")
    Head(trackLook, "Marks", -204)
    BarCheck("Mana macro's next press", 12, -224, "trackMarkMana")
    Cycle("Color", 210, -224, 60, "trackManaColor", marks)
    BarCheck("Health macro's next press", 12, -248, "trackMarkHealth")
    Cycle("Color", 210, -248, 60, "trackHealthColor", marks)
    BarCheck("Arrow on the next press", 12, -272, "trackArrow")
    BarCheck("Gold edge: each row's pick", 210, -272, "trackGold")
    local note = Text(trackLook, 11, 0.6, 0.6, 0.6)
    note:SetPoint("TOPLEFT", 12, -300)
    note:SetWidth(WIDTH - 24)
    note:SetWordWrap(true)
    note:SetText("Marks show on an item wherever it sits in the tracker. Use the button above to unlock and drag the tracker. Right click an item on the tracker to choose where it shows; while unlocked, hidden items show greyed so you can still click them.")
    local unhide = Button(trackLook, "Show every item everywhere again", 230, 20, function()
        ns.db.trackHide = nil
        for _, row in ipairs(ns.db.trackItems or {}) do row.hide = {} end
        ns.Changed()
    end, "Clears the right click choices and the chips of every tracker row.")
    unhide:SetPoint("TOPLEFT", 12, -356)
    NumBox("Profession cooldowns: show this many hours before ready (0 = when ready)", 12, -388, "trackProfBefore", 0, 240)
    trackLook:Hide()

    local modeLabel = Text(macroOpts, 12)
    modeLabel:SetPoint("TOPLEFT", 12, -12)
    modeLabel:SetText("Each press:")
    modeSeq = Button(macroOpts, "One step", 90, 20, function() ns.db.mode = "sequence"; ns.Changed() end,
        "One step per key press, in your order: robe, then gem, then potion, and so on. Applies to both macros.")
    modeSeq:SetPoint("LEFT", modeLabel, "RIGHT", 8, 0)
    modeAll = Button(macroOpts, "All ready", 90, 20, function() ns.db.mode = "all"; ns.Changed() end,
        "Every ready step on the same key press.")
    modeAll:SetPoint("LEFT", modeSeq, "RIGHT", 4, 0)

    skipBox = Check(macroOpts, "Leave out steps on cooldown", function() ns.db.skipCooldown = not ns.db.skipCooldown; ns.Changed() end)
    skipBox:SetPoint("TOPLEFT", 12, -40)

    -- Order per place: a dropdown of Everywhere, World, Dungeon, Raid
    local placeLabel = Text(macroOpts, 12)
    placeLabel:SetPoint("TOPLEFT", 268, -42)
    placeLabel:SetText("Order for:")
    local function PlaceName(p)
        if not p then return "Everywhere" end
        for _, kv in ipairs(ns.PLACES) do if kv[1] == p then return kv[2] end end
        return p
    end
    local placeBtn
    placeBtn = Button(macroOpts, "Everywhere  v", 150, 20, function()
        local key = ns.view
        local function Label(p)
            if not p then return "Everywhere" end
            return PlaceName(p) .. (ns.PlaceCopy(key, p) and "  (own order)" or "  (same as Everywhere)")
        end
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(placeBtn, function(_, root)
                root:CreateTitle("Steps and order to edit")
                root:CreateRadio(Label(nil), function() return ns.editPlace == nil end, function() ns.EditPlace(nil) end)
                for _, kv in ipairs(ns.PLACES) do
                    local p = kv[1]
                    root:CreateRadio(Label(p), function() return ns.editPlace == p end, function() ns.EditPlace(p) end)
                end
                if ns.editPlace and ns.PlaceCopy(key, ns.editPlace) then
                    root:CreateDivider()
                    local p = ns.editPlace
                    root:CreateButton(PlaceName(p) .. ": use the Everywhere order again", function() ns.DropPlace(key, p) end)
                end
            end)
        else -- no menu API: step through the places
            local order, at = { nil, "world", "dungeon", "raid" }, 1
            for i = 1, 4 do if order[i] == ns.editPlace then at = i end end
            ns.EditPlace(order[at % 4 + 1])
        end
    end, "World, Dungeon and Raid can each have their own steps and order (Rest and BG use World). "
        .. "Pick one to edit it; it starts as a copy of Everywhere. Places without their own order use Everywhere.")
    placeBtn:SetPoint("LEFT", placeLabel, "RIGHT", 8, 0)
    ns.placeDrop = placeBtn
    ns.PlaceName = PlaceName
    minimapBox = Check(win, "Minimap button", function() ns.SetMinimap(not ns.db.minimap) end)
    minimapBox:SetPoint("BOTTOMLEFT", 12, 10)

    local resetLabel = Text(macroOpts, 12)
    resetLabel:SetPoint("TOPLEFT", 12, -64)
    resetLabel:SetText("Start over after (seconds, 0 = when combat ends):")
    resetBox = CreateFrame("EditBox", nil, macroOpts, TEMPLATE)
    resetBox:SetSize(48, 20)
    resetBox:SetPoint("LEFT", resetLabel, "RIGHT", 8, 0)
    resetBox:SetAutoFocus(false)
    resetBox:SetNumeric(true)
    resetBox:SetFont(FONT, 12, "")
    resetBox:SetTextInsets(4, 4, 0, 0)
    Flat(resetBox, BTN)
    local function SaveReset(self)
        ns.db.resetSeconds = tonumber(self:GetText()) or 0
        self:ClearFocus()
        ns.Changed()
    end
    resetBox:SetScript("OnEnterPressed", SaveReset)
    resetBox:SetScript("OnEditFocusLost", function(self) ns.db.resetSeconds = tonumber(self:GetText()) or 0; ns.Update() end)
    resetBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    stepsLabel = Text(win, 11, 0.6, 0.6, 0.6)
    stepsLabel:SetPoint("TOPLEFT", 12, -172)
    stepsLabel:SetText("Steps, in macro order. Each step uses the first item you have (gold edge).")

    -- the rows scroll (mouse wheel) instead of the window shrinking to fit them
    listScroll = CreateFrame("ScrollFrame", nil, win)
    listScroll:SetPoint("TOPLEFT", 12, -190)
    listScroll:SetSize(WIDTH - 24, ROW_H)
    listHolder = CreateFrame("Frame", nil, listScroll)
    listHolder:SetSize(WIDTH - 24, ROW_H)
    listScroll:SetScrollChild(listHolder)
    listThumb = listScroll:CreateTexture(nil, "OVERLAY")
    listThumb:SetColorTexture(0.96, 0.66, 0.46, 0.7)
    listThumb:SetWidth(3)
    listThumb:Hide()
    local function Thumb()
        local range = listScroll:GetVerticalScrollRange() or 0
        local view = listScroll:GetHeight() or 1
        if range <= 0 then listThumb:Hide(); return end
        local h = math.max(20, view * view / (view + range))
        local y = (listScroll:GetVerticalScroll() or 0) / range * (view - h)
        listThumb:ClearAllPoints()
        listThumb:SetPoint("TOPRIGHT", listScroll, "TOPRIGHT", 3, -y)
        listThumb:SetHeight(h)
        listThumb:Show()
    end
    ns.ListThumb = Thumb
    listScroll:EnableMouseWheel(true)
    listScroll:SetScript("OnMouseWheel", function(self, delta)
        local range = self:GetVerticalScrollRange() or 0
        local v = (self:GetVerticalScroll() or 0) - delta * RowH()
        self:SetVerticalScroll(math.max(0, math.min(range, v)))
        Thumb()
    end)
    listScroll:SetScript("OnScrollRangeChanged", function(self)
        local range = self:GetVerticalScrollRange() or 0
        if (self:GetVerticalScroll() or 0) > range then self:SetVerticalScroll(range) end
        Thumb()
    end)

    -- add items
    local addLabel = Text(win, 12)
    addLabel:SetPoint("TOPLEFT", listScroll, "BOTTOMLEFT", 0, -8)
    addLabel:SetText("To add: drag an item onto this box or a row, or shift+click it in your bags.")
    addLabel.bar = "To add: drag an item or spell (bags, spellbook) onto this box or a row, or shift+click it."
    addLabel.macro = "To add: drag an item onto this box or a row, or shift+click it in your bags."
    ns.addLabel = addLabel
    input = CreateFrame("EditBox", "OKSManaInput", win, TEMPLATE)
    input:SetSize(WIDTH - 24, 22)
    input:SetPoint("TOPLEFT", addLabel, "BOTTOMLEFT", 0, -4)
    input:SetAutoFocus(false)
    input:SetFont(FONT, 12, "")
    input:SetTextInsets(6, 6, 0, 0)
    Flat(input, BTN)
    input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    input:SetScript("OnEnterPressed", function() AddFromInput(false) end)
    -- dropped on the box: added straight away as a new row
    local function Drop(self)
        local id = ns.CursorId()
        if id then ClearCursor(); ns.AddId(id, false) end
    end
    input:SetScript("OnReceiveDrag", Drop)
    input:SetScript("OnMouseDown", Drop)

    local addNew = Button(win, "Add as new step", 128, 22, function() AddFromInput(false) end,
        "Macros: a new step with its own cooldown, like a trinket. Bar: a new button.")
    addNew:SetPoint("TOPLEFT", input, "BOTTOMLEFT", 0, -6)
    local addTo = Button(win, "Add to selected step", 140, 22, function() AddFromInput(true) end,
        "Add it to the step or button you clicked: another potion or gem, or another food or elixir with the same stat.")
    addTo:SetPoint("LEFT", addNew, "RIGHT", 4, 0)
    local reset = Button(win, "Defaults", 70, 22, function() selected = nil; ns.ResetSteps() end,
        "Macro tabs: put the default steps back. Bar: the default buttons. Tracker: only the Mana and Health rows.")
    reset:SetPoint("LEFT", addTo, "RIGHT", 4, 0)

    pvLabel = Text(win, 11, 0.6, 0.6, 0.6)
    pvLabel:SetPoint("TOPLEFT", addNew, "BOTTOMLEFT", 0, -10)
    pvLabel:SetText("Macro right now (rebuilt out of combat):")
    preview = Text(win, 11, 0.75, 0.85, 0.75)
    preview:SetPoint("TOPLEFT", pvLabel, "BOTTOMLEFT", 0, -4)
    preview:SetWidth(WIDTH - 24)
    preview:SetWordWrap(true)

    for _, part in ipairs({ stepsLabel, listScroll, addLabel, input, addNew, addTo, reset, pvLabel, preview }) do
        listParts[#listParts + 1] = part
    end
    win:SetScript("OnShow", function() ns.RefreshUI() end)
    win:Hide()
end

-- Shift+click an item while the box has focus puts its link in the box.
-- Shift+click with the window open and no chat box open: adds it as a new row.
local lastLink, lastAt
local function OnLink(link)
    if type(link) ~= "string" or not win or not win:IsShown() then return end
    -- one click can reach both hooks (old name calls the new one)
    local now = GetTime()
    if link == lastLink and lastAt and now - lastAt < 0.2 then return end
    lastLink, lastAt = link, now
    local id = ns.ItemIdFrom(link)
    if not id then return end
    if input and input:HasFocus() then
        input:SetText(ns.IsSpell(id) and ("s" .. -id) or tostring(id))
        return
    end
    -- typing somewhere else (Auction House search, mail, another addon): leave it alone
    local focus = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
    if focus then return end
    local chat = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
    if chat and chat:IsShown() then return end
    if ns.LISTS[ns.view].isTracker and ns.trackPage ~= "items" then return end
    ns.AddId(id, false)
    -- a shift+click on a bag stack also opens the split window; close it
    if C_Timer then
        C_Timer.After(0, function() if StackSplitFrame and StackSplitFrame:IsShown() then StackSplitFrame:Hide() end end)
    end
end
if hooksecurefunc then
    if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", OnLink) end
    if ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, "InsertLink", OnLink) end
end

function ns.Show()
    if not win then Build() end
    if win:IsShown() then ns.RefreshUI() else win:Show() end
end

function ns.Toggle()
    if not win then Build() end
    win:SetShown(not win:IsShown())
end
