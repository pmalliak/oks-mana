EDITS = EDITS or 0
local ns = NS
local function starts(a, b, msg) if type(a) ~= "string" or a:sub(1, #b) ~= b then error((msg or "") .. "\nexpected start: " .. tostring(b) .. "\n     got: " .. tostring(a), 2) end end
local function eq(a, b, msg) if a ~= b then error((msg or "") .. "\nexpected: " .. tostring(b) .. "\n     got: " .. tostring(a), 2) end end
Fire("ADDON_LOADED", "OKSMana")
Fire("PLAYER_LOGIN")
RunTimers()
eq(MACROS.OKSMana, "#showtooltip", "empty bags"); eq(MACROS.OKSHealth, "#showtooltip")
-- robe in bags only: not used (would equip it)
BAGS[14152] = 1; BAGS[13444] = 3; BAGS[8008] = 1; BAGS[8007] = 1; BAGS[12662] = 2
Fire("BAG_UPDATE_DELAYED"); RunTimers()
starts(MACROS.OKSMana, "#showtooltip\n/castsequence reset=combat item:8008, item:13444, item:12662", "robe in bags")
EQUIPPED[14152] = true; BAGS[14152] = nil
Fire("PLAYER_EQUIPMENT_CHANGED"); RunTimers()
starts(MACROS.OKSMana, "#showtooltip\n/use item:14152\n/castsequence reset=combat item:8008, item:13444, item:12662", "robe worn")
-- robe on cooldown: left out, timer set
CD[14152] = { NOW - 10, 300 }
Fire("BAG_UPDATE_COOLDOWN"); RunTimers()
starts(MACROS.OKSMana, "#showtooltip\n/use item:14152\n/castsequence reset=combat item:8008, item:13444, item:12662", "robe cd")
assert(LASTTIMER and math.abs(LASTTIMER.d - 290.2) < 0.01, "timer")
CD[14152] = nil
-- in combat: no edit until regen
COMBAT = true; local before = EDITS
Fire("BAG_UPDATE_DELAYED"); RunTimers(); eq(EDITS, before, "no edit in combat")
COMBAT = false; Fire("PLAYER_REGEN_ENABLED"); RunTimers()
starts(MACROS.OKSMana, "#showtooltip\n/use item:14152\n/castsequence reset=combat item:8008, item:13444, item:12662")
-- all mode
ns.db.mode = "all"; ns.Changed(); RunTimers()
eq(MACROS.OKSMana, "#showtooltip\n/use item:14152\n/use item:8008\n/use item:13444\n/use item:12662")
ns.db.mode = "sequence"
-- reorder, disable, custom reset
ns.MoveStep(4, -1); ns.MoveStep(3, -1); ns.MoveStep(2, -1); ns.ToggleStep(3); ns.db.resetSeconds = 60; ns.Changed(); RunTimers()
starts(MACROS.OKSMana, "#showtooltip\n/use item:14152\n/castsequence reset=combat/60 item:12662, item:13444")
-- custom step and item add/remove
BAGS[99999] = 1; ns.AddStep(99999); RunTimers()
assert(MACROS.OKSMana:find("item:99999"), MACROS.OKSMana)
ns.AddToStep(1, 20520); eq(#ns.Steps()[1].items, 2, "no dup"); ns.AddToStep(1, 99998); eq(#ns.Steps()[1].items, 3)
ns.RemoveItem(5, 1); eq(#ns.Steps(), 4, "empty step removed")
eq(ns.ItemIdFrom("|cffffffff|Hitem:14152::::|h[Robe]|h|r"), 14152); eq(ns.ItemIdFrom(" 123 "), 123)
-- secret cooldown ignored
issecretvalue = function(v) return v == "S" end
C_Container.GetItemCooldown = function() return "S", "S", 1 end
ns.ResetSteps(); RunTimers()
starts(MACROS.OKSMana, "#showtooltip\n/use item:14152\n/castsequence reset=combat/60 item:8008, item:13444, item:12662")
-- UI builds and refreshes
SlashCmdList.OKSMANA(""); assert(OKSManaFrame:IsShown())
ns.RefreshUI()
SlashCmdList.OKSMANA("macro")
-- macros full
MACROS = {}; NMACROS = 120; ns.Changed(); RunTimers(); eq(MACROS.OKSMana, nil)

-- health macro, separate
MACROS = {}; NMACROS = 0
BAGS[19013] = 1; BAGS[13446] = 2; BAGS[118] = 5
ns.Changed(); RunTimers()
starts(MACROS.OKSHealth, "#showtooltip\n/castsequence reset=combat/60 item:19013, item:13446")
-- small first on potions
ns.view = "health"; ns.ToggleSmallFirst(2); RunTimers()
starts(MACROS.OKSHealth, "#showtooltip\n/castsequence reset=combat/60 item:19013, item:118")
ns.view = "mana"; BAGS[2455] = 4; ns.ToggleSmallFirst(3); RunTimers()
starts(MACROS.OKSMana, "#showtooltip\n/use item:14152\n/castsequence reset=combat/60 item:8008, item:2455, item:12662")
ns.ToggleSmallFirst(2); RunTimers()
starts(MACROS.OKSMana, "#showtooltip\n/use item:14152\n/castsequence reset=combat/60 item:8007, item:2455, item:12662")
-- reorder: potion before gem
ns.MoveStep(3, -1); RunTimers()
starts(MACROS.OKSMana, "#showtooltip\n/use item:14152\n/castsequence reset=combat/60 item:2455, item:8007, item:12662")
ns.ResetSteps("mana"); RunTimers(); eq(ns.Steps("mana")[2].smallFirst, nil)
ns.ResetSteps("health"); eq(ns.Steps("health")[2].smallFirst, nil)
SlashCmdList.OKSMANA("health"); eq(ns.view, "health"); ns.RefreshUI()
SlashCmdList.OKSMANA("macro")
print("scenario done")
-- consumable bar
local function shownItems()
  local out = {}
  for i = 1, 20 do local b = _G["OKSManaBarButton" .. i]; if b and b:IsShown() then out[#out+1] = b:GetAttribute("item") end end
  return table.concat(out, ",")
end
MACROS = {}; NMACROS = 0
ns.ResetSteps("bar"); BAGS[13512] = 1; BAGS[9155] = 3; BAGS[13454] = 1; BAGS[18254] = 2
RunTimers(); eq(shownItems(), "", "world: raid-only buttons hidden")
INSTANCE = { true, "raid" }; GROUP = "raid"; Fire("ZONE_CHANGED_NEW_AREA"); RunTimers()
eq(shownItems(), "item:13512,item:13454,item:18254", "raid")
eq(OKSManaBar:IsShown(), true)
-- group order small first, hide empty off
ns.view = "bar"; ns.ToggleSmallFirst(2); ns.db.barHideEmpty = false; ns.Changed(); RunTimers()
eq(shownItems(), "item:13512,item:9155,item:17708,item:20007,item:18254")
-- hide flask in raid
ns.Steps("bar")[1].hide.raid = true; ns.Changed(); RunTimers()
eq(shownItems(), "item:9155,item:17708,item:20007,item:18254")
-- combat: no change until it ends
COMBAT = true; ns.Steps("bar")[1].hide.raid = nil; ns.Changed(); RunTimers()
eq(shownItems(), "item:9155,item:17708,item:20007,item:18254", "combat waits")
ns.BarCooldowns(); ns.BarCounts()
COMBAT = false; Fire("PLAYER_REGEN_ENABLED"); RunTimers()
eq(shownItems(), "item:13512,item:9155,item:17708,item:20007,item:18254", "after combat")
-- new custom button shows everywhere
BAGS[777] = 1; ns.AddStep(777); RunTimers()
assert(shownItems():find("item:777$"), shownItems())
INSTANCE = { false, "none" }; GROUP = "solo"; ns.db.barHideEmpty = true; Fire("ZONE_CHANGED_NEW_AREA"); RunTimers()
eq(shownItems(), "item:777", "world solo")
-- style options apply without errors
ns.db.barGrowX = "LEFT"; ns.db.barGrowY = "UP"; ns.db.barBorderColor = "class"; ns.db.barBackdrop = true; ns.db.barBorder = 0; ns.Changed(); RunTimers()
SlashCmdList.OKSMANA("bar"); ns.RefreshUI()
SlashCmdList.OKSMANA("lock"); RunTimers(); eq(ns.db.barLocked, true)
local names = ns.FontNames(); eq(names[1], "Default")
print("bar done")
-- summed count
ns.view = "bar"; INSTANCE = { true, "raid" }; GROUP = "raid"; ns.ResetSteps("bar"); RunTimers()
BAGS[13931] = 3; BAGS[18254] = 2; ns.Changed(); RunTimers()
local function foodBtn() for i = 1, 20 do local b = _G["OKSManaBarButton" .. i]; if b and b:IsShown() and b:GetAttribute("item") == "item:13931" then return b end end end
eq(foodBtn().count._text, 3)
ns.ToggleSumCount(5); RunTimers(); eq(foodBtn().count._text, 5)
ns.RefreshUI()
print("sum done")
-- weapon target slot
local fb = foodBtn(); eq(fb:GetAttribute("target-slot"), 16)
ns.ToggleOffHand(5); RunTimers(); eq(foodBtn():GetAttribute("target-slot"), 17)
ns.RefreshUI()
print("hand done")
-- flyout: pick another food
ns.ToggleOffHand(5); RunTimers()
local fb2 = foodBtn(); eq(fb2:GetAttribute("type2"), "macro")
fb2._hooks.PostClick(fb2, "RightButton", false)
eq(OKSManaFlyout:IsShown(), true); eq(OKSManaFlyButton1:GetAttribute("item"), "item:18254")
OKSManaFlyButton1._hooks.PostClick(OKSManaFlyButton1, "LeftButton", false); RunTimers()
eq(ns.Steps("bar")[5].pick, 18254)
local found
for i = 1, 20 do local b = _G["OKSManaBarButton" .. i]; if b and b:IsShown() and b:GetAttribute("item") == "item:18254" then found = b end end
assert(found, "bar now uses the picked food")
BAGS[18254] = nil; ns.Changed(); RunTimers(); assert(foodBtn(), "falls back when the pick runs out")
COMBAT = true; foodBtn()._hooks.PostClick(foodBtn(), "RightButton", false); COMBAT = false
print("flyout done")
-- picker direction + tooltip opposite
local fb3 = foodBtn()
for _, d in ipairs({ "UP", "DOWN", "LEFT", "RIGHT", "AUTO" }) do
    ns.db.barFlyDir = d
    eq(ns.FlyDir() ~= "AUTO", true)
    fb3:GetScript("OnEnter")(fb3)
end
print("flydir done")
-- "more" arrow: shown when the group has another owned item
ns.Steps("bar")[5].pick = nil; BAGS[18254] = 3; ns.Changed(); RunTimers()
local fb4 = foodBtn(); eq(fb4.more:IsShown(), true)
BAGS[18254] = nil; ns.Changed(); RunTimers()
eq(foodBtn().more:IsShown(), false)
print("marker done")
-- hide while buffed (item's own effect, then a typed name)
ns.Steps("bar")[5].pick = nil; BAGS[13931] = 3; ns.Changed(); RunTimers()
ns.ToggleBuffHide(5); RunTimers(); assert(foodBtn(), "no buff yet: shown")
AURAS = { { name = "spell", spellId = 113931 } }; ns.Changed(); RunTimers()
assert(not foodBtn(), "own effect up: hidden")
AURAS = {}; ns.Changed(); RunTimers(); assert(foodBtn())
ns.SetBuff(5, " Magical Awareness "); eq(ns.Steps("bar")[5].buff, "Magical Awareness")
AURAS = { { name = "Magical Awareness", spellId = 1 } }; ns.Changed(); RunTimers()
assert(not foodBtn(), "typed buff up: hidden")
ns.RefreshUI()
ns.AskBuff(5); eq(POPUP.data.text, "Magical Awareness")
StaticPopupDialogs.OKSMANA_BUFF.OnAccept({ editBox = { GetText = function() return "" end } }, POPUP.data)
eq(ns.Steps("bar")[5].buff, nil); eq(ns.Steps("bar")[5].buffHide, true)
ns.ToggleBuffHide(5); AURAS = {}; RunTimers()
print("buff done")
-- spells on the bar
eq(ns.ItemIdFrom("s6117"), -6117); eq(ns.ItemIdFrom("|Hspell:1459|h[x]|h"), -1459); eq(ns.ItemIdFrom("12345"), 12345)
KNOWN[6117] = true; eq(ns.ItemIdFrom("Mage Armor"), -6117); eq(ns.ItemIdFrom("Nope"), nil)
ns.view = "mana"; local nMana = #ns.Steps("mana")
ns.view = "bar"; local nBar = #ns.Steps("bar")
ns.AddStep(-6117); RunTimers()
local armor = ns.Steps("bar")[nBar + 1]; eq(armor.name, "Mage Armor")
local function spellBtn(name) for i = 1, 30 do local b = _G["OKSManaBarButton" .. i]; if b and b:IsShown() and b:GetAttribute("spell") == name then return b end end end
local sb = spellBtn("Mage Armor"); assert(sb, "spell button shown")
eq(sb:GetAttribute("type"), "spell"); eq(sb:GetAttribute("item"), nil); eq(sb:GetAttribute("target-slot"), nil)
sb:GetScript("OnEnter")(sb)
-- group: two ranks, only the known one is used; picker offers the other once known
ns.AddStep(-1459); local ai = #ns.Steps("bar"); ns.AddToStep(ai, -10157); RunTimers()
assert(not spellBtn("Arcane Intellect"), "unknown spells hide (hide empty)")
KNOWN[10157] = true; ns.Changed(); RunTimers(); assert(spellBtn("Arcane Intellect"))
-- buff hide with the spell's own effect
ns.ToggleBuffHide(nBar + 1); AURAS = { { name = "Mage Armor", spellId = 6117 } }; ns.Changed(); RunTimers()
assert(not spellBtn("Mage Armor"), "own buff up: hidden")
AURAS = {}; ns.Changed(); RunTimers(); assert(spellBtn("Mage Armor"))
ns.RefreshUI()
-- a spell can't go into a macro list
ns.view = "mana"; ns.RefreshUI(); eq(#ns.Steps("mana"), nMana)
ns.view = "bar"
print("spells done")
-- spell cooldown through a duration object (combat-safe path)
local DUR = 0
C_Spell.GetSpellCooldown = function(s) return { startTime = 1, duration = 8, isActive = true, isOnGCD = false } end
C_Spell.GetSpellCooldownDuration = function(s) DUR = DUR + 1; return {} end
ns.BarCooldowns(); assert(DUR > 0, "duration object used")
C_Spell.GetSpellCooldown = function(s) return { startTime = 0, duration = 0, isActive = false } end
ns.BarCooldowns()
print("spell cd done")
-- Rest place: towns and inns apart from the World
INSTANCE = { false, "none" }; RESTING = true; local p = ns.Context(); eq(p, "rest"); RESTING = false; eq((ns.Context()), "world")
print("rest done")
-- hide in combat: a visibility state driver on the holder
ns.db.barHideCombat = true; ns.Changed(); RunTimers(); eq(DRIVERS[OKSManaBarHolder], "[combat] hide; show")
ns.db.barHideCombat = false; ns.Changed(); RunTimers(); eq(DRIVERS[OKSManaBarHolder], nil)
print("hide combat done")
-- weapon oils hide while the weapon is enchanted; food watches Well Fed
C_Item.GetItemNameByID = function(id) if id == 20750 then return "Wizard Oil" end return "Item" .. id end
ns.view = "bar"; BAGS[20750] = 2; ns.AddStep(20750); local oil = #ns.Steps("bar"); ns.ToggleBuffHide(oil); RunTimers()
local function oilBtn() for i = 1, 30 do local b = _G["OKSManaBarButton" .. i]; if b and b:IsShown() and b:GetAttribute("item") == "item:20750" then return b end end end
assert(oilBtn(), "oil shown, no enchant")
WEAPON = { true, false }; TICKER(); RunTimers(); assert(not oilBtn(), "main hand enchanted: hidden")
ns.ToggleOffHand(oil); RunTimers(); assert(oilBtn(), "off hand not enchanted: shown")
WEAPON = { false, false }; TICKER(); RunTimers(); assert(oilBtn())
ns.ToggleOffHand(oil); WEAPON = { true, false }
local why = ns.WhyHidden(ns.Steps("bar")[oil], ns.Context()); assert(why and why:find("main hand"), "why: " .. tostring(why))
WEAPON = { false, false }; assert(ns.WhyHidden(ns.Steps("bar")[oil], ns.Context()) == nil)
SlashCmdList.OKSMANA("why")
-- learned enchants: a Flame imbue (2001) no longer hides the oil once the oil's (25) is known
ns.db.enchantOf = { [20750] = 25 }
WEAPON = { true, false, 2001 }; TICKER(); RunTimers(); assert(not oilBtn(), "unclaimed enchant: oil hidden")
ns.db.enchantOf[277500] = 2001; TICKER(); RunTimers(); assert(oilBtn(), "scroll's enchant: oil shown")
WEAPON = { true, false, 25 }; TICKER(); RunTimers(); assert(not oilBtn(), "own enchant: oil hidden")
-- learning from a bar click
ns.db.enchantOf = {}; WEAPON = { false, false }; TICKER(); RunTimers()
local b = oilBtn(); b._hooks.PostClick(b, "LeftButton", false)
NOW = NOW + 3; WEAPON = { true, false, 26 }; TICKER(); RunTimers()
eq(ns.db.enchantOf[20750], 26); assert(not oilBtn())
-- relearning moves an enchant to the item that made it last
ns.db.enchantOf[277500] = 26; ns.db.enchantOf[20750] = nil; WEAPON = { false, false }; TICKER(); RunTimers()
b = oilBtn(); b._hooks.PostClick(b, "LeftButton", false); NOW = NOW + 3; WEAPON = { true, false, 26 }; TICKER(); RunTimers()
eq(ns.db.enchantOf[20750], 26); eq(ns.db.enchantOf[277500], nil); assert(not oilBtn(), "relearned: hidden")
print(ns.WeaponInfo())
ns.db.enchantOf[277500] = 2001; WEAPON = { true, false, 2001 }; TICKER(); RunTimers(); assert(oilBtn(), "scroll's enchant: oil shown")
WEAPON = { false, false }; TICKER(); RunTimers()
local words = ns.BuffWords({ items = { 13931 } })
C_Item.GetItemSpell = function(id) return "Food", id + 100000 end
local fw = ns.BuffWords({ items = { 13931 } }); local hasWF = false
for _, w in ipairs(fw) do if w == "well fed" then hasWF = true end end
assert(hasWF, "food watches well fed")
-- Forever list API: imbue + oil on the same hand
Enum = Enum or {}; Enum.WeaponSlot = { MainHand = 0, OffHand = 1 }; Enum.ItemEnchantType = { Imbue = 1, Temporary = 2 }
local HANDS = { [0] = {}, [1] = {} }
C_Item.GetWeaponEnchantInfo = function(slot) return HANDS[slot] end
ns.db.enchantOf = { [20750] = 2627, [277500] = 8716 }
HANDS[0] = { { hasEnchant = true, enchantType = 1, enchantID = 8716, timeLeft = 2855934 } }
TICKER(); RunTimers(); assert(oilBtn(), "only Flame on: oil shown")
HANDS[0][2] = { hasEnchant = true, enchantType = 2, enchantID = 2627, timeLeft = 1000000 }
TICKER(); RunTimers(); assert(not oilBtn(), "Flame + oil: oil hidden")
ns.db.enchantOf = {}; HANDS[0] = { { hasEnchant = true, enchantType = 1, enchantID = 8716, timeLeft = 5 } }
TICKER(); RunTimers(); assert(oilBtn(), "nothing learned, only an imbue: oil (temp) shown")
HANDS[0][2] = { hasEnchant = true, enchantType = 2, enchantID = 2627, timeLeft = 3600000 }
TICKER(); RunTimers(); assert(not oilBtn(), "nothing learned, temp enchant: oil hidden")
-- under 5 minutes left: the button is back with a countdown
HANDS[0][2].timeLeft = 200000; TICKER(); RunTimers(); assert(oilBtn(), "oil running out: shown")
ns.BuffCountdown(); assert(oilBtn().left:GetText():find("^3:"), "countdown " .. tostring(oilBtn().left:GetText()))
ns.db.barBuffWarn = 0; TICKER(); RunTimers(); assert(not oilBtn(), "warning off: hidden"); ns.db.barBuffWarn = 5
HANDS[0][2].timeLeft = 3600000
-- a 4 minute buff still hides (warning = a quarter of its length)
AURAS = { { name = "Short Buff", spellId = 4242, expirationTime = NOW + 200, duration = 240 } }
assert(ns.Buffed({ items = {}, buff = "Short Buff", buffHide = true }), "short buff hides")
AURAS[1].expirationTime = NOW + 30; assert(not ns.Buffed({ items = {}, buff = "Short Buff", buffHide = true }), "last quarter shows")
AURAS[1] = { name = "Short Buff", spellId = 4242, expirationTime = NOW + 400, duration = 900 }
assert(ns.Buffed({ items = {}, buff = "Short Buff", buffHide = true }), "15 min buff, 6:40 left: hidden")
AURAS[1].expirationTime = NOW + 250; assert(not ns.Buffed({ items = {}, buff = "Short Buff", buffHide = true }), "15 min buff: full 5 min warning")
AURAS = {}
-- wrongly learned (oil = the imbue's id): the game's kinds still decide
ns.db.enchantOf = { [20750] = 8716 }
HANDS[0] = { { hasEnchant = true, enchantType = 2, enchantID = 2627, timeLeft = 3600000 }, { hasEnchant = true, enchantType = 1, enchantID = 8716, timeLeft = 3600000 } }
TICKER(); RunTimers(); assert(not oilBtn(), "oil hidden by temp")
local gn = C_Item.GetItemNameByID; C_Item.GetItemNameByID = function(id) if id == 277500 then return "Scroll of Imbue Greater Flame" end return gn(id) end
assert(ns.Buffed({ items = { 277500 }, buffHide = true }), "scroll hidden by imbue")
HANDS[0] = { { hasEnchant = true, enchantType = 1, enchantID = 8716, timeLeft = 5 } }
TICKER(); RunTimers(); assert(oilBtn(), "only imbue: oil shown")
print(ns.WeaponInfo())
HANDS[0] = {}; TICKER(); RunTimers(); assert(oilBtn())
C_Item.GetWeaponEnchantInfo = nil
print("weapon/food buff done")
-- combat start: macro rewritten with steps on cooldown moved last, not dropped
COMBAT = false; ns.db.mode = "sequence"; ns.db.skipCooldown = true
ns.ResetSteps("mana"); EQUIPPED[14152] = true; BAGS[13444] = 3; BAGS[8008] = 1; CD[8008] = { NOW - 10, 120 }
C_Container.GetItemCooldown = function(id) local c = CD[id]; if c then return c[1], c[2], 1 end return 0, 0, 1 end
ns.Update(); RunTimers()
assert(MACROS.OKSMana:find("item:13444") < (MACROS.OKSMana:find("item:8008") or 0), "gem on cooldown placed later: " .. MACROS.OKSMana)
Fire("PLAYER_REGEN_DISABLED")
local m = MACROS.OKSMana
assert(m:find("item:8008"), "gem kept at combat start: " .. m)
assert(m:find("item:13444") < m:find("item:8008"), "cooldown step moved last: " .. m)
CD[8008] = nil
-- whole fight planned: gems used up, robe every 5 min, potions every 2 min
for k in pairs(BAGS) do BAGS[k] = nil end
EQUIPPED[14152] = true; BAGS[8008] = 1; BAGS[8007] = 1; BAGS[13444] = 3; ns.ResetSteps("mana"); ns.db.resetSeconds = 0
Fire("PLAYER_REGEN_DISABLED"); m = MACROS.OKSMana; print(m)
eq(m, "#showtooltip\n/use item:14152\n/castsequence reset=combat item:8008, item:13444, item:8007, item:13444, item:13444")
for k, t in pairs(MACROS) do assert(#t <= 255, k .. " too long: " .. #t) end
print("combat plan done")
-- tracker: every item you have per step, gold edge on the one each step uses
ns.db.trackShown = true; ns.TrackerUpdate()
assert(OKSManaTracker and OKSManaTracker:IsShown(), "tracker shown")
GetMacroItem = function(name) if name == "OKSMana" then return "Item8008" end end
ns.TrackerUpdate()
local qarg; QueryCastSequence = function(a) qarg = a; return 2, "item:13444", nil end; ns.TrackerUpdate()
assert(qarg and qarg:find("^reset=combat"), "whole argument: " .. tostring(qarg))
SlashCmdList.OKSMANA("tracker"); RunTimers(); eq(ns.view, "tracker"); ns.RefreshUI()
ns.db.trackOneLine = true; ns.db.trackGrowY = "UP"; ns.db.trackLocked = false; ns.TrackerUpdate()
ns.db.trackLocked = true; ns.db.trackOneLine = false; ns.db.trackGrowY = "DOWN"
ns.db.trackHide = { [8008] = { off = true } }; assert(ns.TrackHiddenHere(8008)); ns.TrackerUpdate()
ns.db.trackHide = { [8008] = { world = true } }; INSTANCE = { false, "none" }; assert(ns.TrackHiddenHere(8008) == (ns.Context() == "world"))
ns.db.trackHide = nil
-- 0.5.7: the tracker's own rows and order
ns.db.trackShown = true; ns.db.trackLocked = true; ns.db.trackEmpty = false
local rows = ns.db.trackItems
local refs = 0; for _, r in ipairs(rows) do if r.ref and r.ref ~= "prof" then refs = refs + 1 end end
eq(refs, #ns.Steps("mana") + #ns.Steps("health"), "one row per macro step")
for _, r in ipairs(rows) do assert(r.ref, "no bar rows in the tracker") end
local function T() ns.TrackerUpdate(); return table.concat(ns.TrackerItems(), ",") end
local before = T(); print("tracker before: " .. before)
local manaFirst = ns.Steps("mana")[1].key
ns.view = "tracker"; ns.trackPage = "items"; ns.RefreshUI()
ns.MoveStep(1, 1); RunTimers()
eq(ns.Steps("mana")[1].key, manaFirst, "moving in the tracker leaves the macro alone")
assert(T() ~= before or #ns.TrackerItems() < 2, "tracker order changed")
ns.MoveStep(2, -1); RunTimers(); eq(T(), before, "moved back")
-- ref rows: no delete, no item edits
local n = #rows; ns.RemoveStep(1); eq(#ns.db.trackItems, n, "ref rows are not deleted")
ns.AddToStep(1, 777); eq(#ns.db.trackItems[1].items, 0)
-- own row
BAGS[13512] = 2; ns.AddStep(13512); RunTimers()
eq(#ns.db.trackItems, n + 1); assert(not ns.db.trackItems[n + 1].ref)
assert(T():find("13512"), "own item shown")
-- same item twice shows once
BAGS[13444] = 3; ns.AddStep(13444); RunTimers()
local count = 0; for _, id in ipairs(ns.TrackerItems()) do if id == 13444 then count = count + 1 end end
eq(count, 1, "shown once")
ns.RemoveStep(#ns.db.trackItems); RunTimers()
-- row chips hide a row here
local place = ns.Context(); ns.db.trackItems[n + 1].hide = { [place] = true }
assert(not T():find("13512"), "hidden here"); ns.db.trackItems[n + 1].hide = {}
-- sum: one icon with the total
BAGS[13511] = 1; ns.AddToStep(n + 1, 13511); ns.ToggleSumCount(n + 1); RunTimers()
local ids = ns.TrackerItems(); local has = 0
for _, id in ipairs(ids) do if id == 13512 or id == 13511 then has = has + 1 end end
eq(has, 1, "sum shows one icon")
-- new mana step joins the tracker, removed step leaves
ns.view = "mana"; BAGS[55555] = 1; ns.AddStep(55555); RunTimers()
local found; for _, r in ipairs(ns.db.trackItems) do if r.ref == "mana" and ns.TrackSource(r).items[1] == 55555 then found = true end end
assert(found, "new step tracked")
ns.RemoveStep(#ns.Steps("mana")); RunTimers()
for _, r in ipairs(ns.db.trackItems) do assert(not r.ref or ns.TrackSource(r), "stale ref left") end
-- mana rows off
ns.db.trackMana = false; T(); for _, id in ipairs(ns.TrackerItems()) do assert(id ~= 8008, "mana off") end
ns.db.trackMana = true
-- look page and reset
ns.view = "tracker"; ns.trackPage = "look"; ns.RefreshUI(); ns.trackPage = "items"; ns.RefreshUI()
ns.db.trackUseBar = true; ns.db.barSize = 40; ns.TrackLookEdit("trackSpacing")
eq(ns.db.trackUseBar, false, "own look after an edit"); eq(ns.db.trackSize, 40, "starts from the bar's look")
ns.db.trackUseBar = true; ns.db.trackSize = 80; eq(ns.TrackFieldValue("trackSize"), 40, "field shows the bar's value")
ns.TrackOwnLook(); eq(ns.db.trackSize, 40, "unticking copies the bar's look")
-- clickable icons: secure buttons with the item, fixed in combat, driver for combat hiding
ns.db.trackClick = true; T()
eq(OKSManaTrackerButton1:GetAttribute("type1"), "item"); starts(OKSManaTrackerButton1:GetAttribute("item"), "item:")
local shownBefore = #ns.TrackerItems()
COMBAT = true; BAGS[13512] = 0; ns.TrackerUpdate(); eq(#ns.TrackerItems(), shownBefore, "no layout change in combat")
COMBAT = false; ns.db.trackHideCombat = true; ns.TrackerUpdate(); eq(DRIVERS[OKSManaTracker], "[combat] hide; show")
ns.db.trackHideCombat = false; ns.TrackerUpdate(); eq(DRIVERS[OKSManaTracker], nil)
ns.db.trackCombatOnly = true; ns.TrackerUpdate(); eq(DRIVERS[OKSManaTracker], "[combat] show; hide"); assert(#ns.TrackerItems() > 0, "icons made for combat")
ns.db.trackCombatOnly = false; ns.TrackerUpdate()
eq(OKSManaTrackerButton1:GetAttribute("useOnKeyDown"), false)
ns.db.trackClick = false; T(); BAGS[13512] = 2
COMBAT = true; ns.TrackerUpdate(); COMBAT = false -- plain icons painted too after click mode was on
ns.ResetSteps("tracker"); RunTimers(); for _, r in ipairs(ns.db.trackItems) do assert(r.ref) end
ns.db.trackShown = false; ns.db.trackLocked = true; ns.TrackerUpdate(); assert(not OKSManaTracker:IsShown())
ns.view = "mana"; ns.RefreshUI()
-- hotkeys
ns.db.trackShown = true
ns.SetTrackKey(8008, "SHIFT-1"); eq(ns.db.trackKeys[8008], "SHIFT-1"); ns.SetTrackKey(8007, "SHIFT-1"); eq(ns.db.trackKeys[8008], nil, "one item per key")
eq(ns.ShortKey("CTRL-SHIFT-F1"), "csF1"); ns.db.trackClick = true; ns.TrackerUpdate()
local shownId = ns.TrackerItems()[1]; ns.SetTrackKey(shownId, "F5"); ns.TrackerUpdate(); starts(BINDS["F5"], "OKSManaTrackerButton", "hotkey bound")
ns.db.trackShown = false; ns.TrackerUpdate(); eq(BINDS["F5"], nil, "hidden tracker: keys off"); ns.db.trackShown = true
local cleared = false; local realClear = ClearOverrideBindings; ClearOverrideBindings = function() cleared = true end
ns.db.trackClick = false; ns.TrackerUpdate(); COMBAT = true; cleared = false; ns.TrackerUpdate(); COMBAT = false
eq(cleared, false, "no binding calls in combat"); ClearOverrideBindings = realClear; ns.db.trackClick = false; ns.db.trackKeys = nil; ns.TrackerUpdate(); ns.db.trackShown = false
-- profession cooldowns: one tracker row, shown when ready or within the hours set
ns.db.trackShown = true; ns.db.trackLocked = true
ns.db.profCds = nil; ns.ProfList()
local me; for k in pairs(ns.db.profCds) do me = k end
ns.db.profCds[me][18560] = time() + 3 * 3600
local function hasMoon() for _, id in ipairs(ns.TrackerItems()) do if id == -18560 then return true end end end
ns.TrackerUpdate(); assert(not hasMoon(), "mooncloth on cooldown: hidden")
ns.db.trackProfBefore = 4; ns.TrackerUpdate(); assert(hasMoon(), "within 4 hours: shown"); eq(ns.ProfText(ns.ProfLeft(18560)), "3h")
ns.db.trackProfBefore = 0; ns.db.profCds[me][18560] = time() - 5; ns.TrackerUpdate(); assert(hasMoon(), "ready: shown")
-- transmutes: one icon, shared time
ns.db.profCds[me] = { [17187] = time() + 100, [17559] = time() - 5 }
local tl = ns.ProfList(); local nT = 0; for _, sid in ipairs(tl) do if sid == 17187 or sid == 17559 then nT = nT + 1 end end
eq(nT, 1, "one transmute icon"); assert(ns.ProfLeft(17559) > 0, "shared cooldown")
ns.db.profCds = nil; ns.db.trackShown = false; ns.TrackerUpdate()
print("tracker done")
-- bar buttons: in combat only / out of combat only, swapped as the fight starts
Fire("PLAYER_REGEN_ENABLED"); ns.view = "bar"; ns.ResetSteps("bar"); RunTimers()
local e1 = ns.Steps("bar")[1]; e1.hide = {}; BAGS[e1.items[1]] = 1
local place, group = ns.Context()
ns.CycleCombat(1); eq(e1.combat, "in"); assert(not ns.ShowsHere(e1, place, group), "in combat only")
Fire("PLAYER_REGEN_DISABLED"); assert(ns.ShowsHere(e1, place, group), "shown in the fight")
ns.CycleCombat(1); eq(e1.combat, "out"); assert(not ns.ShowsHere(e1, place, group))
Fire("PLAYER_REGEN_ENABLED"); assert(ns.ShowsHere(e1, place, group))
ns.CycleCombat(1); eq(e1.combat, nil); ns.RefreshUI(); ns.view = "mana"
for i = 1, 30 do local b = _G["OKSManaBarButton" .. i]; if b and b:GetAttribute("type") == "spell" then eq(b:GetAttribute("unit"), "player", "spells on me") end end
print("combat buttons done")
-- corner pinning: grow left keeps the right edge
local pinned = {}
local fake = { GetLeft = function() return 100 end, GetRight = function() return 300 end,
    GetTop = function() return 500 end, GetBottom = function() return 460 end,
    ClearAllPoints = function() end, SetPoint = function(_, ...) pinned = { ... } end }
ns.PinCorner(fake, "TOPRIGHT", "testPoint")
eq(pinned[1], "TOPRIGHT"); eq(pinned[4], 300); eq(pinned[5], 500); eq(ns.db.testPoint[3], 300)
ns.PinCorner(fake, "BOTTOMLEFT", "testPoint"); eq(pinned[4], 100); eq(pinned[5], 460); ns.db.testPoint = nil


-- class-aware defaults: no robe, gems or frost power for other classes
local ForClass = ns.ForClass
UnitClass = function() return "Priest", "PRIEST" end
local keys = {}
for _, s in ipairs(ForClass(ns.DEFAULT_STEPS)) do keys[s.key] = true end
assert(not keys.robe and not keys.gems and keys.potions and keys.runes, "priest mana defaults")
keys = {}
for _, s in ipairs(ForClass(ns.DEFAULT_BAR)) do keys[s.key] = true end
assert(not keys.frostpower and keys.flask, "priest bar defaults")
UnitClass = function() return "Mage", "MAGE" end
eq(#ForClass(ns.DEFAULT_STEPS), #ns.DEFAULT_STEPS)

-- Put on my action bar: first empty slot
local ACT = { [1] = true, [2] = true }
HasAction = function(s) return ACT[s] end
PlaceAction = function(s) ACT[s] = PICKED end
COMBAT = false
ns.PlaceMacro("mana")
eq(ACT[3], "OKSMana")

-- 0.5.26: already placed, visible bars first, no page 2
GetMacroIndexByName = function(n) return n == "OKSHealth" and 7 or 0 end
GetActionInfo = function(s) if s == 5 then return "macro", 7 end end
ACT = {}
ns.PlaceMacro("health"); assert(next(ACT) == nil, "already on a bar")
GetActionInfo = function() end
GetActionBarToggles = function() return true, false, false, false end
ns.PlaceMacro("health"); eq(ACT[61], "OKSHealth")
GetActionBarToggles = nil
ACT = {}; for s = 1, 12 do ACT[s] = true end
ns.PlaceMacro("health"); assert(ACT[13] == nil, "page 2 never used")
UnitClass = function() return "Warrior", "WARRIOR" end
keys = {}
for _, s in ipairs(ForClass(ns.DEFAULT_STEPS)) do keys[s.key] = true end
assert(not keys.potions and not keys.runes and keys.stones == nil, "warrior mana defaults")
keys = {}
for _, s in ipairs(ForClass(ns.DEFAULT_BAR)) do keys[s.key] = true end
assert(not keys.flask and keys.food and not keys.arcane and not keys.mageblood, "warrior bar defaults")
UnitClass = function() return "Mage", "MAGE" end

-- macro reporting its item id: matched by name
GetActionInfo = function(s) if s == 9 then return "macro", 13444 end end
GetActionText = function(s) if s == 9 then return "OKSMana" end end
ACT = {}
ns.PlaceMacro("mana"); assert(next(ACT) == nil, "found by name")
GetActionInfo, GetActionText = nil, nil

-- 0.5.28: own order per place
ns.view = "mana"; ns.editPlace = nil; ns.db.placeSteps = nil
local base = ns.Steps()
ns.EditPlace("raid")
assert(ns.Steps() ~= base, "raid copy")
eq(#ns.Steps(), #base)
ns.MoveStep(2, -1)
local raidFirst = ns.Steps()[1].key
assert(raidFirst ~= base[1].key, "raid order changed")
local oldII = IsInInstance
IsInInstance = function() return true, "raid" end
eq(ns.MacroPlace(), "raid"); eq(ns.Steps("mana")[1].key, raidFirst)
IsInInstance = function() return true, "party" end
eq(ns.Steps("mana")[1].key, base[1].key)
IsInInstance = oldII
ns.ResetSteps() -- Defaults on a place = back to Everywhere
assert(ns.PlaceCopy("mana", "raid") == nil and ns.editPlace == nil, "dropped")
ns.TrackSync()

-- 0.5.29: tracker uses only the live place's steps
ns.view = "mana"; ns.EditPlace("raid")
local rs = ns.Steps(); local gone = table.remove(rs, 1)
ns.Changed()
local oldII2 = IsInInstance
IsInInstance = function() return true, "raid" end
local row
for _, r in ipairs(ns.db.trackItems) do if r.ref == "mana" and r.key == gone.key then row = r end end
assert(row, "row kept")
assert(ns.TrackSource(row) == nil and ns.TrackSource(row, true), "not live in raid")
IsInInstance = oldII2
assert(ns.TrackSource(row), "live in world")
ns.DropPlace("mana", "raid")
