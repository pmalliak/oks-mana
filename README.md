# OKS Mana

One macro for all your mana on WoW: Forever. Made for One Knight Stands.

The addon keeps a macro called **OKSMana** up to date. Each press uses the next step,
in your order:

1. Robe of the Archmage (only while you wear it; 375 to 625 mana, 5 min cooldown)
2. Your best mana gem (Ruby, Citrine, Jade, Agate)
3. Your best mana potion
4. Demonic Rune or Dark Rune (they cost health)

Mages get those four steps. Other mana users start with potions and runes only (no robe, no
gems), warriors and rogues without mana items, and only mages get Frost power elixir on the bar.

**Getting started:** open the window with `/okm`. On the Mana and Health tabs, click
"Put on my action bar" to place the macro on your first empty action button, or drag the
big button onto any bar. To add an item or spell, drag it from your bags or spellbook onto
the add box (it becomes a new row) or onto a row (it joins that row), or shift+click it
while the window is open.

A second macro, **OKSHealth**, works the same way: your best healthstone, then your best
healing potion. Switch between them with the Mana and Health tabs.

World, Dungeon and Raid can each have their own steps and order: pick the place in the
"Order for" dropdown and change it there (it starts as a copy of Everywhere). Rest and BG
use World. The macro switches when you change zones, out of combat.

Each step has a "Big first / Small first" button: use the strongest item you have from
that step, or burn the weakest ones first.

The **consumable bar** (Bar tab) has one button per group of items, for example all your
foods, or elixirs that give the same stat. Each button uses the first item of its group you
have, and you choose where it shows: Rest (towns and inns), World, Dungeon, Raid, BG,
Solo, Party or Raid group. Its look is yours too: size, per row, spacing, growth direction, border, opacity,
count font and size, cooldown numbers, tooltips and background. Unlock it to move it.

Spells go on the bar too (Bar tab only): type `s` and the spell id, the spell's name,
shift+click it or drop it from your spellbook. They are cast by name, so you get your
highest rank. Right click a button to pick another item or spell of its group (a small
arrow shows when there is one), and the "Buff" button on a row hides it while you have
its buff (the item's or spell's own effect, or a buff name you type).

The **tracker** has its own rows and its own order (Tracker tab, Items page): one row per
mana and health step, plus any items you add. Moving rows there never changes the macros
or the bar. Each row has the bar's place chips and Sum. A gold edge marks the item each row
uses next, a coloured frame and arrow mark what your next macro press uses. It is display
only, so it updates in combat. Its look follows the consumable bar unless you untick that. Profession cooldowns (Mooncloth, transmutes) get their own tracker row, shown when ready or a set number of hours before. With "Use items on click" its icons use the item (layout fixed during combat).

Everything is yours to change: switch steps off, move them up or down, add any item
(a trinket, another potion) as a new step or to an existing step, or remove items.
Steps on cooldown are left out when the macro is rebuilt, and it comes back once ready.
"All ready" mode uses every ready step on one press instead.

Commands: `/oksmana` or `/okm` opens the window, `/okm macro` prints the macro,
`/okm health` and `/okm bar` open those tabs, `/okm lock` / `/okm unlock` lock or move the bar and the tracker, `/okm reset` puts the default steps back, `/okm minimap` shows or hides the minimap button, `/okm tracker` opens the tracker settings, `/okm why` says why a bar row is hidden.

Macros can't be changed in combat, so the macro is rebuilt as soon as combat ends.

## Development

Tests run the addon in a stubbed WoW API with Lua 5.1: `pip install lupa`, then
`python3 tests/run.py`. Releases: put a new `## X.Y.Z` heading at the top of
CHANGELOG.md and the same version in OKSMana.toc, then merge to main; the Tag release
workflow tags `vX.Y.Z` for the CurseForge packager.
