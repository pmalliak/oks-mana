-- Minimal WoW API stub for OKSMana tests
STANDARD_TEXT_FONT = "font"
NOW = 1000
function GetTime() return NOW end
function time() return 12345 end
function tinsert(t, v) table.insert(t, v) end
UISpecialFrames = {}
COMBAT = false
function InCombatLockdown() return COMBAT end
TIMERS = {}
C_Timer = { NewTicker = function(s, f) TICKER = f end, After = function(d, f) TIMERS[#TIMERS+1] = f end,
  NewTimer = function(d, f) local t = { d = d, f = f, Cancel = function(s) s.cancelled = true end }; LASTTIMER = t; return t end }
function RunTimers() local t = TIMERS; TIMERS = {}; for _, f in ipairs(t) do f() end end
BAGS = {}      -- [id] = count
EQUIPPED = {}  -- [id] = true
GEAR = { [14152] = true }
CD = {}        -- [id] = {start, duration}
C_Item = {
  GetItemCount = function(id) return BAGS[id] or 0 end,
  IsEquippableItem = function(id) return GEAR[id] or false end,
  IsEquippedItem = function(id) return EQUIPPED[id] or false end,
  GetItemNameByID = function(id) return "Item" .. id end,
  GetItemIconByID = function(id) return 1 end,
  GetItemSpell = function(id) return "spell", id + 100000 end,
}
function GetSpellBaseCooldown(s) if s == 114152 then return 300000 end if s == 108008 then return 120000 end return 0 end
C_Container = { GetItemCooldown = function(id) local c = CD[id]; if c then return c[1], c[2], 1 end return 0, 0, 1 end }
C_AddOns = { GetAddOnMetadata = function() return "0.1.0" end }
MACROS = {}; NMACROS = 0
function GetMacroInfo(n) return MACROS[n] and n or nil end
function GetNumMacros() return NMACROS, 0 end
function CreateMacro(n, i, t) MACROS[n] = t; NMACROS = NMACROS + 1; EDITS = (EDITS or 0) + 1 end
function EditMacro(n, nn, i, t) MACROS[n] = t; EDITS = (EDITS or 0) + 1 end
function PickupMacro(n) PICKED = n end
function GetCursorInfo() return CURSOR_KIND, CURSOR_ID end
function ClearCursor() CURSOR_KIND = nil end
function IsShiftKeyDown() return SHIFT end
function IsControlKeyDown() return CTRL end
function GameTooltip_Hide() end
function GetMinimapShape() return "ROUND" end
function GetCursorPosition() return 0, 0 end
SlashCmdList = {}
local function obj(parent)
  local o = { _shown = true, _scripts = {}, _parent = parent, _events = {} }
  setmetatable(o, { __index = function(t, k)
    if type(k) ~= "string" or not k:match("^%u") then return nil end
    local f = function() return nil end; rawset(t, k, f); return f end })
  o.Show = function(s) local was = s._shown; s._shown = true; if not was and s._scripts.OnShow then s._scripts.OnShow(s) end end
  o.Hide = function(s) s._shown = false end
  o.SetShown = function(s, v) if v then s:Show() else s:Hide() end end
  o.IsShown = function(s) return s._shown end
  o.SetScript = function(s, n, f) s._scripts[n] = f end
  o.HookScript = function(s, n, f) s._hooks = s._hooks or {}; s._hooks[n] = f end
  o.GetScript = function(s, n) return s._scripts[n] end
  o.RegisterEvent = function(s, e) s._events[e] = true; EVENTFRAMES[s] = true end
  o.UnregisterEvent = function(s, e) s._events[e] = nil end
  o.CreateTexture = function(s) return obj(s) end
  o.CreateMaskTexture = function(s) return obj(s) end
  o.CreateFontString = function(s) local fs = obj(s); fs.SetText = function(f, t) f._text = t end; fs.GetText = function(f) return f._text end; return fs end
  o.SetText = function(s, t) s._text = t end
  o.GetText = function(s) return s._text or "" end
  o.HasFocus = function(s) return s._focus end
  o._attr = {}
  o.SetAttribute = function(s, k, v) s._attr[k] = v end
  o.GetAttribute = function(s, k) return s._attr[k] end
  o.GetWidth = function() return 140 end
  o.GetHeight = function() return 140 end
  o.GetFrameLevel = function() return 1 end
  o.Click = function(s, b) if s._scripts.OnClick then s._scripts.OnClick(s, b or "LeftButton") end end
  return o
end
EVENTFRAMES = {}
function CreateFrame(kind, name, parent) local o = obj(parent); o._kind = kind; o._name = name; o.GetName = function(s) return s._name end; if name then _G[name] = o end; return o end
UIParent = obj(); Minimap = obj(); GameTooltip = obj()
function Fire(e, ...) for f in pairs(EVENTFRAMES) do if f._events[e] and f._scripts.OnEvent then f._scripts.OnEvent(f, e, ...) end end end
INSTANCE = { false, "none" }
function IsInInstance() return INSTANCE[1], INSTANCE[2] end
GROUP = "solo"
function IsInRaid() return GROUP == "raid" end
function IsInGroup() return GROUP ~= "solo" end
function UnitClass() return "Mage", "MAGE" end
RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
-- auras and popups (0.3.7)
AURAS = {}     -- list of { name = , spellId = }
C_UnitAuras = { GetAuraDataByIndex = function(u, i) return AURAS[i] end }
StaticPopupDialogs = {}
function StaticPopup_Show(which, a, b, data) POPUP = { which = which, data = data } end
-- spells (0.4.0)
KNOWN = {}     -- [spellId] = true
SPELLNAMES = { [1459] = "Arcane Intellect", [6117] = "Mage Armor", [10157] = "Arcane Intellect" }
C_SpellBook = { IsSpellKnown = function(s) return KNOWN[s] or false end }
C_Spell = {
  GetSpellName = function(s) return SPELLNAMES[s] end,
  GetSpellTexture = function(s) return 2 end,
  GetSpellCooldown = function(s) return { startTime = 0, duration = 0 } end,
  GetSpellInfo = function(n) for id, name in pairs(SPELLNAMES) do if name == n and KNOWN[id] then return { spellID = id, name = name } end end end,
}
function CreateFont(name) local f = setmetatable({}, {__index=function() return function() end end}); rawset(_G, name, f); return f end
function IsResting() return RESTING end
DRIVERS = {}
function RegisterStateDriver(f, kind, rule) DRIVERS[f] = rule end
function UnregisterStateDriver(f, kind) DRIVERS[f] = nil end
WEAPON = { false, false }
function GetWeaponEnchantInfo() return WEAPON[1], 0, 0, WEAPON[3] or 0, WEAPON[2], 0, 0, WEAPON[4] or 0 end
BINDS = {}
function ClearOverrideBindings(f) BINDS = {} end
function SetOverrideBindingClick(f, prio, key, name, button) BINDS[key] = name end
