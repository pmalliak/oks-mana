# OKS Mana

A guild addon from **One Knight Stands** for WoW Forever. It keeps your mana and health macros up to date and gives you a consumable bar that shows the right buttons in the right place.

## Getting started

- Type `/okm`. On the Mana and Health tabs click **Put on my action bar**, or drag the big button onto a bar.
- **Add things by dragging**: drop an item or spell from your bags or spellbook on the add box (new row) or on a row (added to it). Shift+click works too while the window is open.
- **Class-aware defaults**: mages start with the Robe of the Archmage and mana gems; other classes start with potions and runes only.

## Macros

- **OKSMana**: one key for all your mana. Each press uses the next step in your order: Robe of the Archmage (only while you wear it), your best mana gem, your best mana potion, then Demonic or Dark Rune.
- **OKSHealth**: the same for health: your best healthstone, then your best healing potion.
- **Your order, your items**: switch steps off, move them up or down, add any item (a trinket, another potion) as a new step or to an existing one, or remove items.
- **Own order per place**: World, Dungeon and Raid can each have their own steps and order.
- **Big first or Small first** per step: use your strongest item, or burn the weak ones first.
- **Skips cooldowns**: steps on cooldown are left out and come back when ready. "All ready" mode uses every ready step on one press instead.
- The macros can't change in combat, so they are rebuilt as soon as combat ends.

## Consumable bar

- **One button per group**: put all your foods, or elixirs that give the same stat, in one group. The button uses the first one you have.
- **Pick another one**: right-click a button to choose another item of its group. A small arrow shows when there is more than one, and you choose which way the picker opens.
- **Show it where you need it**: each button can show or hide in the World, while resting (towns and inns), in Dungeons, Raids and BGs, and when you are Solo, in a Party or in a Raid group.
- **Hide while buffed**: a button can hide while you have its buff, for example an elixir or Arcane Intellect that is already up. Use the item's own buff or type the buff's name.
- **Weapon items**: oils, sharpening stones and mage weapon scrolls go on your main hand or off hand weapon by themselves.
- **Spells too**: add Conjure, Armor or Intellect spells by name, id, shift-click or drag from the spellbook. They are cast at your highest rank.
- **Sum counts**: show the total of a whole group when its items do the same thing.
- **Your style**: size, buttons per row, spacing, growth direction, border size and color (class color too), opacity, count font and size (LibSharedMedia fonts included), cooldown numbers, tooltips and background.

## Commands

- `/okm` or `/oksmana` opens the window
- `/okm bar`, `/okm health` open those tabs
- `/okm lock` / `/okm unlock` lock or move the bar
- `/okm macro` prints the macro, `/okm reset` puts the defaults back, `/okm minimap` shows or hides the minimap button

Drag the macro from the window to your action bar. The bar and macros only change out of combat; the game doesn't allow it in combat.
