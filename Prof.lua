local ADDON, ns = ...

-- Profession cooldowns (Mooncloth, transmutes, ...) for the tracker: one tracker row,
-- the recipes with a cooldown that this character knows. Learned when a profession
-- window opens (any recipe with a base cooldown or a cooldown running), plus a fixed
-- list checked with IsPlayerSpell. Stored per character with the real-time clock, so
-- the time left survives logging out: db.profCds[char][spellID] = ready time (time()).

-- Forever spell IDs (cooldowns as listed for Forever: Mooncloth ~4 days, Arcanite ~2 days).
ns.PROF_COOLDOWNS = { 18560, 17187, 11479, 11480, 17559, 17560, 17561, 17562, 17563,
    17564, 17565, 17566, 22430, 25146, 1289305, 1317279 }
-- Transmutes share one cooldown (Forever, as NaowhForever lists them): one icon, one time.
local SHARED = {}
for _, sid in ipairs({ 17187, 17559, 17560, 17561, 17562, 17563, 17564, 17565, 17566, 22430, 25146, 1289305, 1317279 }) do
    SHARED[sid] = true
end

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Char()
    local n = UnitName and UnitName("player") or "?"
    local r = GetRealmName and GetRealmName() or "?"
    return tostring(n) .. "-" .. tostring(r)
end
local function Mine()
    local db = ns.db
    db.profCds = db.profCds or {}
    local k = Char()
    db.profCds[k] = db.profCds[k] or {}
    return db.profCds[k]
end

-- Seconds left on a spell's cooldown if the game says so now, else nil.
local function LiveLeft(sid)
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, info = pcall(C_Spell.GetSpellCooldown, sid)
        if ok and type(info) == "table" then
            local s, d = info.startTime, info.duration
            if type(s) == "number" and type(d) == "number" and not Secret(s) and not Secret(d) then
                if s > 0 and d > 1.5 then return math.max(0, s + d - GetTime()) end
                return 0
            end
        end
    elseif GetSpellCooldown then
        local ok, s, d = pcall(GetSpellCooldown, sid)
        if ok and type(s) == "number" and not Secret(s) and not Secret(d) then
            if s > 0 and d > 1.5 then return math.max(0, s + d - GetTime()) end
            return 0
        end
    end
end

local function Note(sid, left)
    local mine = Mine()
    local t = time() + math.floor((left or 0) + 0.5)
    if SHARED[sid] and (left or 0) > 0 then
        for other in pairs(SHARED) do if mine[other] then mine[other] = t end end
    end
    mine[sid] = t
end

-- Profession window open: every learned recipe with a cooldown.
function ns.ProfScan()
    local T = C_TradeSkillUI
    if not (T and T.GetAllRecipeIDs) or not ns.db then return end
    -- only your own window, fully loaded: not a link, a guild list or an NPC crafter
    if T.IsTradeSkillReady and not T.IsTradeSkillReady() then return end
    if (T.IsTradeSkillLinked and T.IsTradeSkillLinked()) or (T.IsTradeSkillGuild and T.IsTradeSkillGuild())
        or (T.IsNPCCrafting and T.IsNPCCrafting()) then return end
    local ok, ids = pcall(T.GetAllRecipeIDs)
    if not ok or type(ids) ~= "table" then return end
    local fixed = {}
    for _, sid in ipairs(ns.PROF_COOLDOWNS) do fixed[sid] = true end
    for _, rid in ipairs(ids) do
        local info = T.GetRecipeInfo and T.GetRecipeInfo(rid)
        if type(info) == "table" and info.learned then
            local cd = T.GetRecipeCooldown and select(1, T.GetRecipeCooldown(rid))
            local base = GetSpellBaseCooldown and GetSpellBaseCooldown(rid)
            if type(cd) ~= "number" or Secret(cd) then cd = nil end
            if type(base) ~= "number" or Secret(base) then base = nil end
            if fixed[rid] or (cd and cd > 0) or (base and base >= 3600000) then
                Note(rid, cd or LiveLeft(rid) or 0)
            end
        end
    end
end

-- The recipes this character has: learned ones plus fixed-list spells it knows.
function ns.ProfList()
    local mine = Mine()
    for _, sid in ipairs(ns.PROF_COOLDOWNS) do
        if not mine[sid] and IsPlayerSpell and IsPlayerSpell(sid) then Note(sid, LiveLeft(sid) or 0) end
    end
    local out, group = {}, nil
    for sid in pairs(mine) do
        if SHARED[sid] then
            if not group or sid < group then group = sid end -- one icon for all transmutes
        else
            out[#out + 1] = sid
        end
    end
    if group then out[#out + 1] = group end
    table.sort(out)
    return out
end

-- Seconds until ready (0 = ready). The live cooldown wins when the game gives it.
function ns.ProfLeft(sid)
    local live = LiveLeft(sid)
    local mine = Mine()
    if live and live > 0 then mine[sid] = time() + math.floor(live + 0.5); return live end
    local ready = mine[sid]
    if SHARED[sid] then
        for other in pairs(SHARED) do
            if mine[other] and (not ready or mine[other] > ready) then ready = mine[other] end
        end
    end
    if not ready then return 0 end
    return math.max(0, ready - time())
end

-- "3d", "18h", "42m", or "" when ready.
function ns.ProfText(left)
    if left <= 0 then return "" end
    if left >= 86400 then return math.floor(left / 86400 + 0.5) .. "d" end
    if left >= 3600 then return math.floor(left / 3600 + 0.5) .. "h" end
    return math.max(1, math.floor(left / 60 + 0.5)) .. "m"
end

-- Shown on the tracker when ready, or within db.trackProfBefore hours of it.
function ns.ProfShows(sid)
    local before = math.max(0, tonumber(ns.db.trackProfBefore) or 0) * 3600
    return ns.ProfLeft(sid) <= before
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "UNIT_SPELLCAST_SUCCEEDED", "SPELL_UPDATE_COOLDOWN" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event, unit, _, sid)
    if not ns.db then return end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if unit ~= "player" or type(sid) ~= "number" or Secret(sid) then return end
        local mine = Mine()
        local fixed = false
        for _, f in ipairs(ns.PROF_COOLDOWNS) do if f == sid then fixed = true end end
        if not (mine[sid] or fixed) then return end
        -- the cooldown starts now; read it a moment later when the game has it
        C_Timer.After(1, function()
            local left = LiveLeft(sid)
            if not left or left == 0 then
                local base = GetSpellBaseCooldown and GetSpellBaseCooldown(sid)
                left = (type(base) == "number" and not Secret(base) and base > 0) and base / 1000 or nil
            end
            if left then Note(sid, left) end
            if ns.TrackerUpdate then pcall(ns.TrackerUpdate) end
        end)
    elseif event == "SPELL_UPDATE_COOLDOWN" then
        return
    else
        pcall(ns.ProfScan)
        if ns.TrackerUpdate then pcall(ns.TrackerUpdate) end
    end
end)
-- ready times pass with no event: look once a minute
if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(60, function() if ns.db and ns.TrackerUpdate and not InCombatLockdown() then pcall(ns.TrackerUpdate) end end)
end
