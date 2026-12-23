# OKS Mana

## 0.5.29 (2026-12-23)

- Editing another place's order no longer marks every step "cooldown".
- The tracker shows a Mana or Health row only when the step is in the order the macro uses where you are; the row is kept and the Tracker tab says "not in this place's order".

## 0.5.28 (2026-12-23)

- Own steps and order per place for the Mana and Health macros: "Order for" dropdown (Everywhere, World, Dungeon, Raid). A place starts as a copy of Everywhere; places without their own order use Everywhere. Rest and BG use World. Defaults while a place is picked sets it back to the Everywhere order.
- The macro preview says which order it uses right now.

## 0.5.27 (2026-12-23)

- "Put on my action bar" also finds the macro by its name on any bar (bars 1 to 8), so it no longer adds a second copy when the bar shows the macro's item.

## 0.5.26 (2026-12-23)

- "Put on my action bar" uses bars you can see: the extra bars that are turned on, then the main bar. It never uses page 2 of the main bar, and it tells you where the macro already is instead of placing a second copy.
- Shift+click no longer adds an item while you type in another box (Auction House search, mail, other addons). The split-stack window that a shift+click on a bag stack opens is closed.
- The Tracker tab takes items only, like the macro tabs.
- Adding an item that is already in the row, or already has its own row, says so instead of adding it twice.
- Dropping on a row's icon or place chip adds to that row.
- Warriors and rogues start without mana potions, runes, flask and caster elixirs.

## 0.5.25 (2026-12-23)

- New characters get defaults for their class: the robe, mana gems and Frost power elixir only for mages. Saved settings are not changed; Defaults and `/okm reset` use the class list too.
- "Put on my action bar" button on the Mana and Health tabs puts the macro on the first empty action button.
- Drop an item or spell on the add box to add it as a new row straight away, or on a row to add it there.
- Shift+click an item or spell while the window is open adds it (the add box no longer needs focus).
- Short how-to text above the add box.

## 0.5.24 (2026-12-20)

- Bar: spells on the consumable bar always cast on you, whatever you have targeted.

## 0.5.23 (2026-12-20)

- Profession cooldowns: only your own profession window is read (not linked, guild or NPC windows, and only once it has loaded).
- Transmutes share one cooldown: one icon for all of them, with one time.
- Profession icons: no Sum, no hotkey or click hint (recipes are made in the profession window), time left always shown, settings row shows ready/greyed by the cooldown.

## 0.5.22 (2026-12-20)

- Tracker: profession cooldowns (Mooncloth, transmutes and any other recipe with a cooldown you know) as their own tracker row "Professions: Profession cooldowns", moved and hidden like the other rows. An icon shows when the cooldown is ready; Look page, "Profession cooldowns: show this many hours before ready" shows it earlier with the time left on it (3d, 18h, 42m). Open each profession window once so the addon learns your recipes and their timers. New file Prof.lua.

## 0.5.21 (2026-12-19)

- Buff warning: buffs longer than about 7 minutes get the full warning again (0.5.20 shortened it for buffs under 20 minutes); only short buffs use a quarter of their length.
- A countdown no longer disappears in combat when the game hides buff times; refresh is limited to twice a second.

## 0.5.20 (2026-12-19)

- Short buffs (5 minutes or less) hide their button again: the warning is at most a quarter of the buff's length.
- Renewing a buff in a fight updates the countdown (the button itself still changes after the fight).
- /okm why no longer calls a button hidden while its buff is running low.

## 0.5.19 (2026-12-19)

- Bar: buttons with Buff on come back when their buff (or weapon oil/imbue, or Well Fed) has under 5 minutes left, with a minutes:seconds countdown on top of the icon. Bar tab: "Buff buttons back with under (min, 0 = off)". The bar can only change out of combat, so a buff running low mid fight shows the button after the fight.

## 0.5.18 (2026-12-19)

- Tracker hotkeys: no more blocked action errors in fights with "Use items on click" off (bindings only change out of combat).
- Turning the tracker off turns its hotkeys off.
- A Sum row's icon takes a key set on any item of the row.
- The key window closes when a fight starts.
- Setting a key that already does something prints what it was bound to.

## 0.5.17 (2026-12-19)

- Tracker hotkeys: right click an item on the tracker, "Hotkey", then press a key (with Shift, Ctrl or Alt if you like; Backspace removes it). Needs "Use items on click". The key shows on the icon. Set out of combat.
- Bar and tracker no longer jump on the first load after 0.5.15/0.5.16: the full size bar is placed first, then its corner is pinned. Dragging is not interrupted by redraws.

## 0.5.16 (2026-12-19)

- 0.5.15 had a typo in UI.lua that stopped the settings window from loading. Fixed; same changes as 0.5.15.

## 0.5.15 (2026-12-19)

- Bar and tracker keep the corner you placed them by: with Grow Left the right edge stays put, with Rows Up the bottom edge. Adding or removing buttons only moves the other edges. Your saved spot converts on the first redraw.
- Settings rows: hover a row to read a long name in full. The combat button's tooltip says that "Hide in combat" hides the whole bar.

## 0.5.14 (2026-12-19)

- Bar tab: each button has "Any time / In combat / No combat" (click to switch). The bar swaps those buttons as a fight starts and ends; "/okm why" names the reason.

## 0.5.13 (2026-12-19)

- Tracker: "Use items on click" together with "Only in combat" now shows the tracker in combat (it never showed after a fresh load).

## 0.5.12 (2026-12-19)

- Tracker "Use items on click": clicks now work with the game's "cast on key down" setting.
- No blocked actions when the option is ticked or the UI reloads during a fight: the tracker waits for the fight to end.
- Moving the tracker or the bar is off in combat (a drag in progress stops when combat starts).
- After turning "Use items on click" off, the tracker still updates in combat.
- Sum rows keep their total and mark in combat even when the row's pick changes.

## 0.5.11 (2026-12-19)

- Tracker: new option "Use items on click" (Tracker tab, Show). Left click uses the item (oils and stones go on the main hand), right click still opens the where-it-shows menu. While it is on, the tracker can't move or change its icons in combat: counts, marks and cooldowns still update, new or used-up items show after the fight.
- Tracker cooldown numbers use the same font setup as the consumable bar, so "Cooldown numbers" and "Cooldown size" now show on the tracker too.

## 0.5.10 (2026-12-19)

- Tracker Look page: on/off settings (Tooltips, Count, Cooldown numbers, Background) showed ticked when the bar had them off. Fixed.

## 0.5.9 (2026-12-19)

- Tracker Look page shows the values the tracker really uses: the bar's while "Same look as the consumable bar" is ticked. Typing the same value again no longer gets lost.
- Unticking "Same look as the consumable bar" starts the tracker's own look from the bar's values, so old saved sizes don't come back.

## 0.5.8 (2026-12-19)

- Tracker Look page: changing size, spacing, font or any other look setting now switches off "Same look as the consumable bar" by itself, starting from the bar's values, so the change shows at once.
- Sum on a tracker row: the one icon gets the next press mark when the macro's next press is any item of that row.
- Mana and Health rows in the tracker: the item tooltip no longer offers shift/ctrl/right click (their items follow those tabs).

## 0.5.7 (2026-12-19)

- Tracker has its own rows and its own order (Tracker tab, Items page). Mana and Health steps are rows there you can move, switch off or hide by place, without touching the macros. Add any other item as a new row, like on the Bar tab.
- Consumable bar buttons are no longer in the tracker. Add an item to the tracker if you want it tracked.
- Each tracker row has the place chips (Rest, World, Dungeon, Raid, BG, Solo, Party, Raid grp) and Sum (one icon with the total).
- An item in two rows shows once. Next press marks show wherever the item sits.
- Tracker look follows the consumable bar by default ("Same look as the consumable bar"), with the same options when you untick it: per row, grow, border colour, background, cooldown size.
- Spacing 0 now really means no space: the arrow sits inside the icon. "New row for each group" is optional.

## 0.5.6 (2026-12-19)

- Tracker showed no items: its icons set text before a font, which the game refuses, so none were made. Fixed.

## 0.5.5 (2026-12-19)

- Tracker: when unlocked, you drag it by a strip above the icons, so right click on a greyed (hidden) item works and you can bring back one item at a time.
- The Tracker tab's window has the right height.
- /okm lock and /okm unlock move the tracker too.

## 0.5.4 (2026-12-19)

- Tracker: right click any item to choose where it shows: on or off, and Rest, World, Dungeon, Raid, BG, Solo, Party, Raid grp. Only the tracker uses these; your macros still use the item. While the tracker is unlocked, hidden items show greyed so you can click them. "Show every item everywhere again" in the Tracker tab clears it all. The tracker also redraws when you change zone or group, in combat too.

## 0.5.3 (2026-12-19)

- New Tracker tab in /okm (also /okm tracker) with its own settings: what it shows (mana steps, health steps, bar buttons, items you have none of), hide in combat or only in combat, size, spacing, border, opacity, count and its size, font, cooldown swipe and numbers, tooltips, rows or one line, grow up or down, the next-press marks for each macro with their colours, the arrow and the gold edge. It has its own lock, separate from the bar.

## 0.5.2 (2026-12-19)

- Tracker: the mana macro's next gem or potion is now really marked. The sequence position is read the way the game stores it (QueryCastSequence returns the step number, for the whole macro line), so it no longer falls back to marking the robe.

## 0.5.1 (2026-12-19)

- Tracker: the next press is marked in blue for the mana macro and red for the health macro (thicker edge and an arrow). It follows the macro's sequence position (QueryCastSequence), and the robe is marked only while it is ready. Items are matched by id, so two potions with the same name are no longer both marked.

## 0.5.0 (2026-12-19)

- New tracker bar: every item of your mana and health steps with how many you have (optionally your bar rows too, for flasks, elixirs, food and drink). A gold edge marks the item each step uses next (Big first / Small first decides), and a bright frame with an arrow marks what your next macro press uses. Display only, so it also updates in combat. Turn it on or off at the bottom of the /okm window or with /okm tracker. It moves with the bar when unlocked (/okm unlock).

## 0.4.26 (2026-12-19)

- The settings window no longer shrinks when you have many rows. It stays full size and the rows scroll with the mouse wheel (a thin bar on the right shows where you are).

## 0.4.25 (2026-12-18)

- Weapon rows: when the game says what kind an effect is, only the kind decides (imbues hide imbue scrolls, temporary enchants hide oils and stones). A wrongly learned enchant (the Flame imbue saved as the Wizard Oil's) kept the scroll button on the bar. Learning also only takes an effect of the item's own kind.

## 0.4.24 (2026-12-18)

- The fight plan never spaces gems and potions closer than 2 minutes or the robe closer than 5 (the game reported the robe as 60 s, so the plan was too optimistic).
- The macro is kept within 255 characters whatever the reset time or the number of worn items.

## 0.4.23 (2026-12-18)

- One step mode: worn items (the Robe of the Archmage) get their own /use line before the sequence, so a press uses the robe whenever it is ready instead of waiting behind a gem or potion in the plan. When the robe is ready, that press also uses the next gem or potion.

## 0.4.22 (2026-12-17)

- One step mode: the macro always holds the whole planned fight, not only once combat starts. The rewrite at the pull can come too late, and then the macro had only one round in it. Steps on cooldown are placed where they come back instead of being left out.

## 0.4.21 (2026-12-16)

- One step mode: the macro written as combat starts now plans the whole fight, not one round. Each press uses whatever is ready first: gems and potions every 2 minutes with the next item you still have (a used-up gem is replaced by your next gem), the robe every 5 minutes. Before, after one round the sequence went back to a used-up gem or waited on the robe and stopped.

## 0.4.20 (2026-12-16)

- One step mode: the macro no longer starts over on a timer by default (Start over after 0 = when combat ends). The timer sent the sequence back to a potion still on cooldown, so the robe was never used once it was ready again. A press on a step that is on cooldown now simply waits for it.

## 0.4.19 (2026-12-16)

- Weapon rows read every effect on the weapon (C_Item.GetWeaponEnchantInfo). On WoW Forever a weapon can carry a mage imbue and an oil at once, and the old call only reported the imbue, so the oil button never hid while Flame was on. Unlearned effects now count only when their type fits the row: imbues for imbue scrolls, temporary enchants for oils and stones.

## 0.4.18 (2026-12-16)

- Weapon rows: an enchant the bar hasn't learned yet always hides the row (a learned enchant of another item still doesn't). Learning an enchant moves it to the item used last, so a wrong guess fixes itself.
- /okm why also prints the enchant on each hand and what the bar has learned.

## 0.4.17 (2026-12-15)

- Weapon rows with Buff on (oils, stones, imbue scrolls) now learn which weapon enchant is their own: click the oil on the bar once, and from then on only that enchant hides it. Before, any temporary enchant on that hand hid every weapon row, so a Flame imbue hid the Wizard Oil.
- New /okm why: lists every bar row and why it is hidden here (switched off, place or group off, Buff on and the buff or weapon oil is already up, or you have none).

## 0.4.16 (2026-12-15)

- Macros are rebuilt on every bag change (also BAG_UPDATE), before the bar counts, so nothing on the bar can stop a rebuild after you loot potions. A bar count error is printed once instead of hidden.

## 0.4.15 (2026-12-15)

- Macros: rewritten one last time as a fight starts (the game locks macros in combat), from your bags at that moment. Steps on cooldown are no longer left out for the whole fight: they move to the end of the sequence, so a potion that comes back mid-fight is still in the macro.

## 0.4.14 (2026-12-15)

- Buff: only real weapon items watch the weapon (oil as a word, sharpening stone, weightstone, whetstone, imbue), so a Healthstone or Soulstone is not hidden by your weapon oil. "Food & Drink" items also watch Well Fed.

## 0.4.13 (2026-12-15)

- Counts show uses left for items with charges, like oils (2 oils with 5 uses show 10). Items without charges still show how many you have. This applies to every item with charges, in the bar and the picker.

## 0.4.12 (2026-12-15)

- Bar, Buff: oils, sharpening stones, weightstones and mage imbue scrolls hide while that hand's weapon has an oil or imbue on it (they give no buff on you). Food hides while you are Well Fed. You can also type "weapon" as the buff. Weapon enchants are checked every 15 seconds out of combat, since they run out without an event.

## 0.4.11 (2026-12-14)

- Bar tab: "Hide in combat" hides the whole bar while you are in combat and brings it back after. It uses the game's own combat state, so it works mid-fight.

## 0.4.10 (2026-12-14)

- Bar rows: place chips in the order Rest, World, Dungeon, Raid, BG; a little more room at the row's end.

## 0.4.9 (2026-12-14)

- Bar: new "Rest" place chip: resting outside instances (towns, inns) is separate from World. Buttons you had hidden in the World start hidden in Rest too. The weapon button now reads Main / Off.

## 0.4.8 (2026-12-14)

- CurseForge build from the linked GitHub repo. No changes in game from 0.4.7.

## 0.4.7 (2026-12-14)

- Bar: spell cooldowns show in combat too. The game hides spell cooldown times from addons there, so the bar now uses the game's cooldown duration object. It reads the rank the button really casts, and the global cooldown doesn't flash the swipe.

## 0.4.6 (2026-12-14)

- Bar: cooldown numbers also set through a font object (SetCountdownFont), so the size and font apply on clients without GetCountdownFontString.

## 0.4.5 (2026-12-14)

- Bar: cooldown numbers use the bar's font, and "Cooldown size" on the Bar tab sets their size. 0 (the default) grows them with the button size.

## 0.4.4 (2026-12-14)

- First CurseForge release. No changes in game from 0.4.3.

## 0.4.3 (2026-12-14)

- Bar: with Tooltips off, the right-click picker shows no tooltips either, and a tooltip left open by something else is closed when you hover a bar button.

## 0.4.2 (2026-12-14)

- Window: with many rows it shrinks to fit your screen. More room between the bar style options.

## 0.4.1 (2026-12-14)

- Window: wider (480). Long names are cut off before the row's buttons instead of running under them.
- Bar rows: the state ("hidden", "buff up", "none") moved to the icon line, and the show chips and Main hand button are wider, so "Dungeon" and "Raid grp" fit.

## 0.4.0 (2026-12-14)

- Bar: spells. Add them on the Bar tab with s + spell id, the spell name, shift+click or a drop from the spellbook. Cast by name (highest rank you know), with cooldown swipe and spell tooltip. Groups, show rules, the picker and Buff work for spells too (Buff with no name = the spell's own buff, so Mage Armor or Arcane Intellect hide while they are up).
- Bar: a buff change no longer closes the picker while you are choosing; the bar redraws when it closes.

## 0.3.7 (2026-12-14)

- Bar rows: "Buff" hides a button while you have its buff. Click: on/off. Right click: type the buff name or spell ID (comma separated); empty = the item's own effect. The row says "buff up" while it is hidden. Out of combat only.
- Bar: the picker arrow is turned with its own texture coordinates, so Left and Right are no longer stretched.

## 0.3.6 (2026-12-14)

- Bar tab: "Picker opens" chooses where the right-click item picker pops out: Auto (away from the bar's rows), Up, Down, Left or Right.
- Bar: item tooltips open on the side opposite the picker, so they no longer cover it.
- Bar: a small arrow on a button means its group has more than one item you can pick; it points where the picker opens.

## 0.3.5 (2026-12-14)

- Bar: the item you pick from the right-click menu is saved even with "cast on key down".
- Bar: the right-click menu closes when combat starts.

## 0.3.4 (2026-12-14)

- Bar: right click a button to choose another item of its group that you have. Click one
  to use it; the button keeps using it until you run out. Out of combat only.

## 0.3.3 (2026-12-14)

- Bar: weapon oils, sharpening stones and mage weapon scrolls go on your weapon by
  themselves, no extra click on the weapon. Each group has a Main hand / Off hand button.

## 0.3.2 (2026-12-14)

- Bar: "Sum" button on each group. Sum: on shows the total of every item in the group,
  for consumables with the same effect.

## 0.3.1 (2026-12-14)

- Bar: removed the Arena chip, Forever has no arenas.

## 0.3.0 (2026-12-14)

- Consumable bar (Bar tab in /okm). Each button is a group of items (foods, elixirs with
  the same stat...) and uses the first one you have; Big first / Small first per button.
- Per button, choose where it shows: World, Dungeon, Raid, BG, Arena, and Solo, Party,
  Raid group. Starts with raid-only flask, elixirs and food for a mage.
- Bar style: button size, buttons per row, spacing, grow left or right and up or down,
  border size and color (black, grey, peach, gold, class), opacity, count text size and
  font (LibSharedMedia fonts when loaded), cooldown numbers, tooltips, bar background.
- /okm bar, /okm lock, /okm unlock. The bar changes out of combat only.

## 0.2.0 (2026-12-11)

- New OKSHealth macro with its own steps: healthstones, then healing potions. Mana and
  Health tabs in the window; each macro is separate.
- "Big first / Small first" button on each step: use the strongest or the weakest item
  you have from that step.

## 0.1.0 (2026-12-11)

- First version. Keeps the OKSMana macro: Robe of the Archmage, mana gems, mana potions,
  Demonic and Dark Runes, in your order.
- Window to switch steps on or off, reorder them, add any item as a new step or to a step,
  and remove items. One step per press, or all ready steps at once.
- Steps on cooldown are left out and come back when ready (out of combat).
- Round minimap button like the other OKS addons.
