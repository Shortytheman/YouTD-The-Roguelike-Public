# Towers compared with youtd.best

Compared on 2026-10-24 with https://youtd.best/towers/, which lists the original
YouTD towers with their stats, ability texts and original JASS scripts.

## Which towers

- The site has 676 towers (666 approved, 10 unapproved). We have all of them, also the
  10 unapproved ones.
- **Hell Bat, Nightmarish Bat, Infernal Bat** were missing: YouTD 2 disabled them because
  they depend on day and night, which the game doesn't have. They are back, balanced
  between their day and night values (see `src/towers/tower_behaviors/hell_bat.gd`).
- We have 17 towers the site doesn't list: Contraption (4 tiers), Portal to Swine
  Purgatory (3), Helicopter Zone, Mister Fireflies (3), Kraken, Greyfang and Fenced
  Flames (4). These were added by YouTD 2.

## Stats (damage, range, attack speed, cost, mana, element, rarity, attack type)

633 of 675 towers are the same. Differences:

- Damage written backwards on the site (min above max), we have it the right way:
  Chaos Warlock, Chaos Diabolist, Embershell Turtle (all 5 tiers).
- Off by one, probably typos on one side: Void Dragon (7769 vs 7669), Cumulonimbus
  Warrior, Spare Part Heap, Medium Astral Defender.
- Different on purpose or rebalanced by YouTD 2 (left as they are):
  - Necromantic Altar family: Energy attack, site has Decay
  - Harpy Witch, Harpy Queen: attack cooldown 2.5, site 2.4
  - Nature Sprites family: attack cooldown 2.5, site 1.2
  - Polar Bear Cub: attack cooldown 1.3, site 1.4
  - Shadow: range 800, site 830
  - Ray Blaster family: cheaper (70 / 235 / 695 / 1390 / 2640, site 150 / 800 / 1800 /
    2600 / 3200) and range 800 for all tiers (site 800-850)
  - Skink family: cheaper (75 / 280 / 800, site 150 / 350 / 850)
  - Toxic Acid Factory, Shrine of Fortuity: cost 400, site 480
  - Holy Eternal Light: cost 2799, site 2800
  - Frost Fire family: 25 mana for all tiers, site 30-45
  - Abominable Snowman family: lower damage range at every tier

## Ability logic

The numbers in every ability text on the site were compared with our ability texts,
and every difference was checked against the original script and our script.

Fixed in our code (typos when porting, each broke the pattern of its other tiers):

- Haunted Ruins: slow chance 15% -> 14% (tiers go 10, 12, 14, 16, 18%)
- Divine Priest: +648 -> +684 damage per level (every tier is 1.8x its base)
- Dark Storage: +0.3% -> +0.4% spell damage taken per level (tiers 0.2, 0.4, 0.6%)
- Crystal of Souls: +0.3% -> +0.4% link damage per level (original: 0.004)

Fixed in our tooltips (the code was right, the text wasn't):

- Area Roaster family: level bonus +1.4 / 2.8 / 5.6 damage (said 1.96 / 3.92 / 7.84)
- Adept Witch, Skilled Witch, Witch Queen: effects last 12 / 13 / 15 seconds (said 10),
  Skilled Witch's chance goes down by 8.5% (said 9%)
- Skilled Sniper, Sniper Nest, Fortified Sniper Nest: rocket hits 160 / 170 / 180 AoE
  (said 150)
- Haunted Ruins, Divine Priest, Dark Storage, Crystal of Souls: texts follow the fixes
  above

Right in our game, wrong on the site:

- Necromantic Shrine: level bonus +48/96/144 (site text says 192, its script does 144)
- Frozen Troll: Blizzard +3.3% damage per level (site text says +25, its script 0.033)

Left as they are:

- Undisturbed Crypt family: corpse explosion hits creeps in 500 range, site text says
  300. The original's value is in its map data, which the site doesn't show.
- Small/Holy Light and Astral Lantern families: their texts about invisible creeps are
  left out, the game has no invisible creeps.
- Small rounding differences (0.375% shown as 0.38%, 12% shown as 11.88%).
- Lich King and Northern Troll families: the code has a level bonus the tooltip doesn't
  mention (+0.8% debuff duration, +0.025% damage per 1% slow).
