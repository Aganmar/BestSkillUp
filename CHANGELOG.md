# Changelog

## Unreleased
- Recipe data re-checked against Wowhead after the raid release (11 Dec). WoW: Forever has lowered many learn levels and reagent counts:
  - **Blacksmithing:** 89 recipes are learned earlier (often 15–25 points) with an orange range where they used to start yellow, e.g. Heavy Mithril Gauntlet 270 (was 295), Copper Chain Vest 55 (was 80); 32 Forever-only gear recipes need fewer reagents (e.g. Golden Pearls, Thorium Bars).
  - **Tailoring:** 100 Forever-only cloth recipes need fewer dyes, bolts and essences; 16 have new learn levels (several Shadoweave and Black Mageweave patterns now start at 200).
  - **Leatherworking:** new recipe Centaur Hoofwarmers (vendor, 165); 9 recipes learned earlier; 34 Forever-only recipes need fewer elementals and dyes.
  - **Enchanting:** 18 recipes need fewer rare reagents, shards and dyes; Minor Wizard Oil learned at 5.
  - **Alchemy, First Aid:** the Discolored Healing Potions, poultices and Alchemist's Stone are learned earlier.
  - **Engineering:** Stealthman 52 and Unsanctified Grenade have new reagents; Dimensional Ripper - Everlook and Ultrasafe Transporter - Gadgetzan learned at 260.
  - 42 recipes have newly listed sources.
- Three colour corrections waiting for in-game proof (Heavy Mithril Helm, Thorium Armor, Thorium Belt) are settled: Wowhead's new thresholds match what was seen in game.

## 0.17.0
- Tooltip totals: a Cost line (all reagents) above Back and Net; Back shows its source as D/E, D/E (salvager), vendor or AH, replacing the separate Arcane Salvager line.
- Tooltip: a reagent you'd craft or smelt yourself no longer shows a cost of its own; its materials are listed under it on » lines, each with its cost and where it comes from (nested reagents indent further).
- Disenchant value now takes only the AH cut off dust, essences and shards, not the sell-through rate: enchanting materials nearly always sell. Crafted items sold on the AH still use both.
- **Sortable columns:** click a column header to sort by it, click again to reverse; an arrow shows the current sort. Skill-up % sorts highest first, with cheaper cost per point first on ties; Cost per point cheapest first, with the higher skill-up chance first on ties. Works on the Profit and Recipes tabs too. Recipes with no price always stay at the bottom, and each tab remembers its sort.
- Recipe data updated from Wowhead (2 Dec):
  - Leatherworking: Blue Dragonscale Leggings now learned at 290 (was 300), Green Dragonscale Gauntlets 255 with yellow from 275 (was 280), Dragonscale Breastplate 230 with yellow from 250 (was 255).
  - Cooking: Skywall Souffle and Pincer Bites now use Mild Spices instead of Simple Flour, and Skywall Souffle needs 1 Small Egg instead of 2.
  - Engineering: SAF-T Tabs and SAF-T Copper Bomb use Linen Cloth; Wowhead previously listed a Linen Cloak, which made them look far too expensive.
  - 13 recipes have updated sources (mostly newly listed as drops).

## 0.16.0
- Fixed: switching professions could record one profession's recipes at another's skill level (e.g. new Leatherworking recipes as orange at your First Aid skill), which then showed wrong thresholds such as 1 146 146 146. Colours are now only recorded for the open profession's own recipes, when the window and your profession list agree on the skill, and impossible records already saved are removed when the add-on loads.
- **Arcane Salvager:** the bonus now follows the rule measured over 700 boosted disenchants: dust and essence amounts are rolled evenly from the normal minimum up to one more than the normal maximum (a 1–2 drop averages 2.0, a 2–5 drop 4.0), instead of a flat 30% chance of max + 1. Essences and 1–2 dust are worth a little more near a Salvager than before, 2–5 dust a little less.

## 0.15.0
- **Profit tab:** every recipe you can craft, ranked by profit per craft, at any skill (`/bsu profit`). At max skill (150/150, 300/300 ...) the Skill-ups tab is hidden and Profit shows instead; tick **Skill-ups at max** in Options (or `/bsu max`) to keep it.
- Column headers under the tabs: Item / Skill-up % / Cost per point, Item / Profit per craft, and Recipe / Learned at / Source.
- Recipe data re-checked against Wowhead: no recipes, colours, reagents or amounts changed. 44 recipes have updated sources, mostly newly listed as drops, so they now follow the Drop source filter (off by default for recipes you don't know).
- Enchanting wands and oils that Wowhead lists with an amount of 0 now count as making 1, like the other professions.

## 0.14.0
- New professions: **Alchemy**, **Tailoring** and **Engineering**. BestSkillUp now covers every crafting profession.
- **Specializations:** once you've learned Armorsmith or Weaponsmith (and a master weaponsmith school), a Leatherworking school, or Gnomish or Goblin Engineering, plans for the rival specializations are no longer suggested. Before you specialise, everything is still shown, with a "Needs ..." note in the tooltip.
- **Arcane Salvager:** a new option in Options. When ticked, disenchant values include the Salvager's bonus (a 30% chance that dust or essence comes out at one more than the normal maximum, measured in game).
- **Master Chef:** set your rank of the Legacy talent (Options, or `/bsu chef 0-5`) and cooking counts 10% more food per craft per rank.
- **Recipes tab:** switch from Skill-ups to Recipes at the top of the window to see every recipe of the profession, with where it's learned. Show All, Owned or Missing; Shift-click a recipe for its Wowhead link.
- Blacksmithing data refreshed from Wowhead and checked against the game: every recipe matches.
- Colour corrections now only move the thresholds your own scans contradict, instead of shifting the whole recipe.
- Picking a profession by clicking the title now sticks; the list only follows the crafting window when you open or change professions.

## 0.13.1
- Packaging fix: a testing file is no longer included in the download.

## 0.13.0
- New profession: **Leatherworking**.

## 0.12.0
- **Working Overtime:** set your rank of the Legacy talent (Options, or `/bsu overtime 0-5`). Each rank reduces the chance that a yellow or green craft gives no point by 4%.

## 0.11.0
- **Learns the real thresholds:** the recipe colours the game shows are remembered for all your characters and used to correct Wowhead's orange/yellow/green/grey levels where WoW: Forever differs.

## 0.10.3
- Item tooltips show the Auctionator price.

## 0.10.2
- The suggestion list scrolls, so you can see every option, not just the top 16.

## 0.10.1
- Disenchant values use item-level tables. Items made by Enchanting aren't counted, and bind-on-pickup items only count when the character has Enchanting.

## 0.10.0
- **Disenchant value:** green, blue and purple items you make are valued by what they disenchant into, whenever that beats selling them.

## 0.9.1
- Below Enchanting 60, Disenchant sits at the top of the Enchanting list at no cost.

## 0.9.0
- New profession: **Enchanting**.

## 0.8.0
- New professions: **Mining** (smelting) and **First Aid**.

## 0.7.2
- Licensed under the GNU GPL v3.

## 0.7.1
- New icon.

## 0.7.0
- Removed the built-in price sharing between characters. Prices come from Auctionator, so use an add-on that shares Auctionator prices, such as ScanShare.

## 0.6.0
- First public release: Blacksmithing and Cooking, ranked by cost per skill point with Auctionator prices.
