# Hybrid towers (dual-element)

Towers made of two elements, like the dual towers in Element TD. They
reward splitting research between two elements instead of maxing one.

21 element pairs, each with a **purple** (rare) family and a **unique**
family: 42 new families.

## Rules

- **Requirements.** A purple hybrid needs **both** of its elements at
  level 10 or higher (its second tier needs both at the level its cost
  asks for, 13). A unique hybrid needs both at **15**. The wave
  requirement comes from the cost, like for every tower.
- **Counts as both elements.** Auras, items, boons and abilities that
  affect "Fire towers" also affect a Fire + Ice hybrid, and so do
  effects for Ice towers. The first element of the pair is its main
  element: the tower's glow, projectile color and the element filter
  it's sorted under first. In the tower stash it shows under both
  element filters.
- **Build mode.** A hybrid shows up in the build menu once both
  elements reach the level, like any other tower.
- **Random modes.** After a wave, besides the normal per-element
  rolls, each pair whose elements are both 10 or higher gets a small
  roll of its own: about 3% for a purple hybrid, rising by 0.5% per
  level the lower of the two elements is above 10. Unique hybrids roll
  only when both elements are 15, about 2%.
- **Unlocking uniques.** Unique hybrids are locked in the profile like
  other unique towers. Winning a game where two elements both reached
  10 or higher unlocks that pair's unique hybrid (if it's still
  locked). The victory screen shows it among the unlocks.
- **Roguelike.** Boons and relics that name an element (Pyromaniac,
  ...) count hybrids as both their elements.
- **Look.** Each hybrid mixes the colors and materials of both
  elements in its art. Its icon frame uses the rarity color like
  every tower.

## Numbers

Guidelines from the existing towers at the same levels:

| | Cost | Element levels | Base damage per second |
|---|---|---|---|
| Purple, tier 1 | 1900 | 10 + 10 | about 1500 |
| Purple, tier 2 | 2800 | 13 + 13 | about 2500 |
| Unique | 4000 | 15 + 15 | about 3000, plus strong abilities |

Attack ranges 800 to 1200. All numbers below are starting values for
play-testing.

## Batches

The 21 pairs are built in 3 batches of 7. Each batch is a cycle
through the elements, so every element is in exactly 2 pairs per
batch and gets new hybrids in every batch.

- **Batch 1:** Fire + Ice, Ice + Storm, Storm + Iron, Iron + Nature,
  Nature + Darkness, Darkness + Astral, Astral + Fire
- **Batch 2:** Fire + Storm, Ice + Iron, Storm + Nature,
  Iron + Darkness, Nature + Astral, Darkness + Fire, Astral + Ice
- **Batch 3:** Fire + Iron, Ice + Nature, Storm + Darkness,
  Iron + Astral, Nature + Fire, Darkness + Ice, Astral + Storm

Batch 1 also builds the hybrid system itself (requirements, both
elements, rolls, unlocks, stash filters).


# Batch 1

## Fire + Ice: steam

**Steam Vent / Scalding Geyser** (purple, 2 tiers, elemental, range
900, attack every 1.2s)
A cracked vent of black rock and blue ice, hissing steam.
- *Chill:* attacks slow the target by 12% for 3s.
- *Thermal Shock:* hitting a chilled creep bursts into scalding steam:
  25% (tier 2: 35%) of the damage again to creeps within 200 of it.

**The Boiling Glacier** (unique, elemental, range 1000, attack every
1.5s)
A huge glacier block on a bed of magma, steam pouring out of its
cracks.
- *Fire and Ice:* every 4th attack is a Frost Shard (splash 250, stuns
  for 0.6s), every other 4th one a Magma Bolt (splash 300, burns for
  60% of the damage over 3s).
- *Shatter:* a creep that is stunned and burning at the same time
  takes 2.5x damage from this tower.

## Ice + Storm: blizzard

**Hailcaller Totem / Hailstorm Totem** (purple, 2 tiers, energy, range
1100, attack every 1.0s)
A totem of frozen copper and blue stone, hail swirling around it.
- *Hail Chain:* attacks bounce to 3 more creeps (tier 2: 4).
- *Biting Cold:* every hit slows by 6%, stacking up to 36%, for 3s.

**Eye of the Blizzard** (unique, energy, range 1100, attack every
1.2s)
A spinning storm cloud of ice and lightning above a frozen pillar.
- *Blizzard (every 8s):* a blizzard sits on the densest group of
  creeps for 4s. Every 0.4s lightning strikes a random creep in it,
  dealing 40% of the tower's damage and freezing it for 0.3s.
- *Storm Feeds on Cold:* +4% attack speed for every slowed creep in
  range, up to +40%.

## Storm + Iron: tesla

**Tesla Coil / Tesla Array** (purple, 2 tiers, energy, range 950,
attack every 0.8s)
Copper coils on a riveted steel frame, sparks jumping between them.
- *Arc:* attacks chain to 2 more creeps (tier 2: 3).
- *Overcharge:* every 5th attack chains twice as far and deals 50%
  more damage.

**The Dynamo Foundry** (unique, energy, range 1000, attack every
0.6s)
A dwarven foundry with a huge spinning dynamo wheel and lightning
rods.
- *Charge:* every attack adds 1 charge. At 60 charges it discharges
  into every creep in range for 300% of its damage.
- *Conductive Gear:* the discharge deals +15% damage for every item
  the tower carries, and creeps killed by it have +25% item quality.

## Iron + Nature: clockwork garden

**Thornspitter Engine / Thornspitter Battery** (purple, 2 tiers,
physical, range 850, attack every 1.4s)
A wooden machine with brass gears, overgrown with thorny vines.
- *Multishot:* attacks 3 targets at once (tier 2: 4).
- *Gilded Thorns:* hits poison for 30% of the damage over 4s. A creep
  that dies while poisoned gives +2 gold (tier 2: +3).

**The Clockwork Treant** (unique, physical, range 900, attack every
1.3s)
A tree whose trunk is full of turning gears and steel plates.
- *Growth:* +1% damage for every 10 kills, up to +120%.
- *Gear Snare (every 6s):* drops a snare of roots and gears on the
  road under a creep. The first 3 creeps that walk over it are rooted
  for 1s.

## Nature + Darkness: blight

**Blight Mire / Blight Bog** (purple, 2 tiers, decay, range 850,
attack every 1.1s)
A rotting swamp pool with bones and black fungus.
- *Rot:* hits add a stack of Rot (up to 8): poison for 4% of the
  damage per second per stack, and -1 armor per stack, for 5s.
- Tier 2 also hits a second target.
- Every 15 waves of Attunement it shoots 1 more projectile, up to 5
  (see Growth).

**The Corpse Bloom** (unique, decay, range 950, attack every 1.4s)
A giant black flower growing out of a pile of bones.
- *Feast:* +6% damage against a creep for every Rot stack on it
  (it applies Rot like the Blight Mire).
- *Carrion Flowers:* a creep dying in range leaves a corpse flower for
  4s. Creeps walking past it get 3 Rot stacks.

## Darkness + Astral: constellations of souls

The souls of slain creeps become stars in the sky above the tower.
The longer the game goes, the brighter its sky, and the towers around
it share in the light.

**Star Reliquary / Star Sanctum** (purple, 2 tiers, arcane, range
1000, attack every 1.2s)
A dark stone reliquary with a dome of night sky above it, small stars
glowing in it.
- *Soul Stars:* every 5 creeps killed in its range light a star above
  it, up to 20 (tier 2: 30). Each star gives towers within 450 +1%
  attack damage and +1% spell damage. The stars stay for the whole game (they're lost if the tower
  is sold; an upgrade keeps them).
- *Starlit Bolts:* its own attacks deal +4% damage per star. Base
  damage 1800 / 3000.

**The Night Sky** (unique, arcane, range 1100, attack every 1.3s)
A floating sphere of deep blue night sky full of stars and glowing
constellation lines, on a black and gold altar.
- *Constellations:* every 25 creeps killed in its range complete a
  constellation. Each one adds a lasting aura for towers within 500,
  in this order: +5% damage, +4% crit chance, +5% attack speed, +60
  range, +8% item chance, then the order repeats, up to 15
  constellations.
- *Shooting Stars:* every 4th attack, a star falls on the target:
  150% damage in 250, +10% per constellation.

## Astral + Fire: solar

**Sun Prism / Sun Lens** (purple, 2 tiers, arcane, range 1200, attack
every 1.5s)
A golden lens on a marble stand, focusing a beam of sunlight.
- *Focus:* each hit on the same creep deals 10% more damage than the
  last, up to +100% (tier 2: +150%). Changing target starts over.
- *Radiance:* kills give towers within 400 +8% attack speed for 3s.

**The Solar Throne** (unique, arcane, range 1100, attack every 1.4s)
A throne of white marble and gold under a small burning sun.
- *Sunbeam:* every 3rd attack calls a sunbeam on the target: splash
  300, and it burns for 50% of the damage over 3s.
- *Solar Blessing:* towers within 500 get +6% crit chance.


# Batch 2

## Fire + Storm: plasma

**Plasma Brazier / Plasma Crucible** (purple, 2 tiers, energy, range
950, attack every 1.0s)
An iron brazier with a ball of crackling purple-orange plasma.
- *Arcing Flames:* attacks bounce to 2 more creeps; every bounce
  explodes for 30% of the damage in 150.
- *Overheat:* crits bounce 2 more times.

**The Storm Caldera** (unique, energy, range 1100, attack every
1.2s)
A small volcano crater with storm clouds and lightning above it.
- *Building Storm:* each attack on the same wave gives +2% attack
  speed, up to +60%. Resets each wave.
- *Meteor Bolt:* every 20th attack drops a burning meteor wrapped in
  lightning: 600% damage in 350, stuns for 1s.

## Ice + Iron: cryo engineering

**Frost Cannon / Frost Mortar** (purple, 2 tiers, physical, range
950, attack every 1.8s)
A steel cannon with frozen pipes, frost on its barrel.
- *Cryo Shell:* splash 200; creeps hit are slowed by 15% for 2s.
- *Brittle:* slowed creeps take +20% physical damage (tier 2: +30%).

**The Cryo Vault** (unique, physical, range 1000, attack every 1.4s)
A steel vault door covered in ice, cold mist leaking out.
- *Cold Storage:* every kill stores an ice block (up to 30). Every
  10s it fires all stored blocks at random creeps in range, each for
  150% damage.
- *Preserved Loot:* creeps killed while slowed get +30% item chance.

## Storm + Nature: monsoon

**Rainmaker Shrine / Monsoon Shrine** (purple, 2 tiers, elemental,
range 1000, attack every 1.1s)
A mossy stone shrine with a small rain cloud over it.
- *Downpour:* attacks 2 targets at once (tier 2: 3).
- *Soaked:* hits make creeps wet for 4s. Wet creeps take +20% damage
  from Storm towers.

**The Thunderbird Nest** (unique, elemental, range 1200, attack every
1.3s)
A huge nest of branches on a cliff, a great storm bird spreading its
wings.
- *Thunder Wings:* attacks chain to 4 more creeps; every hit adds a
  poison stack (up to 8), each 10% of the hit's damage per second for
  4s. Base damage 3400.
- *Fledging:* +0.1% attack speed for every kill, up to +50%.

## Iron + Darkness: necro-engine

**Iron Maiden / Spiked Maiden** (purple, 2 tiers, physical, range
850, attack every 1.0s)
A spiked iron coffin standing open, chains and dark runes on it.
- *Spikes:* hits reduce armor by 1, stacking up to 6 (tier 2: 9),
  for 5s.
- *Grim Tithe:* creeps killed by it have +15% item chance.

**The Soul Engine** (unique, decay, range 950, attack every 1.2s)
A furnace of black iron with ghostly souls swirling in glass tanks.
- *Harvest:* every creep killed in range gives 1 soul.
- *Grind (every 6s):* hits the strongest creep in range for 50% damage
  per 10 souls (souls are kept). +1 gold per 25 souls when it hits.

## Nature + Astral: fey

**Moonpetal Grove / Moonpetal Glade** (purple, 2 tiers, essence,
range 950, attack every 1.0s)
A ring of glowing white flowers around a small moonlit tree.
- *Petals:* attacks 2 targets at once.
- *Fey Blessing:* towers within 400 gain +15% experience (tier 2:
  +25%).

**The World Tree** (unique, essence, range 1000, attack every 1.4s)
An ancient tree with golden leaves and roots full of starlight.
- *Rooting:* the first time a creep enters its range, it's rooted for
  0.8s.
- *Gift of Ages:* at the end of each wave, towers within 500 gain 20
  experience.

## Darkness + Fire: hellfire

**Hellfire Pit / Hellfire Chasm** (purple, 2 tiers, decay, range
900, attack every 1.3s)
A pit of green hellfire with chains hanging into it.
- *Hellfire:* hits curse (+10% damage taken, 4s) and burn for 40% of
  the damage over 4s.
- *Damnation:* the burn deals 50% more on cursed creeps.

**The Gate of Torment** (unique, decay, range 1000, attack every 1.5s)
A demonic gate of black stone with hellfire burning in its arch.
- *Torment:* creeps dying in range explode for 8% of their max health
  in 250.
- *Damned Souls:* each explosion adds a soul; +1% explosion damage
  per soul, up to +100%.

## Astral + Ice: moonlight

**Moonstone Spire / Moonstone Needle** (purple, 2 tiers, arcane,
range 1200, attack every 1.4s)
A tall pale blue crystal spire glowing like the moon.
- *Moonlight:* hits slow by 20% for 2s.
- *Clarity:* kills of slowed creeps give +100% experience.

**The Frozen Star** (unique, arcane, range 1100, attack every 1.5s)
A small star frozen inside a floating block of ice.
- *Stop Time (every 12s):* all creeps in range freeze for 1.5s.
- *Frozen Moment:* frozen creeps take +50% damage from this tower.


# Batch 3

## Fire + Iron: forge

**Blast Furnace / Blast Furnace Battery** (purple, 2 tiers, physical,
range 900, attack every 1.6s)
A brick furnace with a cannon barrel, glowing hot.
- *Molten Shot:* splash 200, burns for 30% of the damage over 3s.
- *Smelted Gold:* crits that kill give +3 gold.

**The Great Forge** (unique, physical, range 950, attack every 1.2s)
A dwarven forge with a giant anvil, bellows and molten metal.
- *Heat:* every kill adds heat (+1% damage); heat cools by 1% per
  second. At 100 heat it overheats: 5s of 3x attack speed, then the
  heat resets.
- *Master Smith:* creeps it kills get +20% item quality.

## Ice + Nature: frost bloom

**Frostbloom / Frostbloom Thicket** (purple, 2 tiers, essence, range
900, attack every 1.0s)
A bush of blue ice flowers and frosted leaves.
- *Frost Petals:* attacks 2 targets at once (tier 2: 3).
- *Rimeroot:* 12% chance to root the target for 0.6s.

**The Winter Garden** (unique, essence, range 1000, attack every 1.3s)
A frozen garden with an ice fountain and frosted roses.
- *Ice Lilies (every 5s):* plants an ice lily on the road. Creeps
  walking over it are slowed by 30% and poisoned for 4s.
- *Thaw and Grow:* +1% damage per 15 kills, up to +100%.

## Storm + Darkness: void storm

**Black Thundercloud / Black Stormcloud** (purple, 2 tiers, energy,
range 1100, attack every 1.1s)
A dark storm cloud over a black stone, purple lightning.
- *Dark Lightning:* attacks chain to 3 more creeps.
- *Cursed Bolts:* every creep hit loses 2 armor for 4s (stacks to
  -10).

**The Void Tempest** (unique, energy, range 1200, attack every 1.3s)
A whirling void of purple lightning above a broken altar.
- *Growing Storm:* its chains deal 15% MORE damage per bounce instead
  of less, bouncing to 5 more creeps.
- *Void Bolt:* a creep killed by a chain releases 2 more bolts.

## Iron + Astral: holy machine

**Gilded Sentinel / Gilded Guardian** (purple, 2 tiers, physical,
range 900, attack every 1.2s)
A golden armored statue with a glowing hammer.
- *Valor:* kills give it +50% experience.
- *Treasure Sense:* +12% item chance for creeps it kills (tier 2:
  +18%).

**The Golden Colossus** (unique, physical, range 1000, attack every
1.0s)
A giant golden statue knight with a holy hammer.
- *Hammer of Light:* every 3s the hammer falls on the target: 400%
  damage in 300.
- *Patron:* towers within 500 get +10% item chance and +10%
  experience.

## Nature + Fire: wildfire

**Ember Thicket / Ember Brambles** (purple, 2 tiers, elemental, range
850, attack every 1.1s)
A burning thorn bush that never burns up.
- *Burning Thorns:* hits burn and poison: 40% of the damage over 4s.
- *Spreading Fire:* a creep dying while burning sets the closest
  creep on fire.

**The Cinder Oak** (unique, elemental, range 1000, attack every 1.4s)
A huge oak with glowing ember leaves and a burning heart.
- *Wildfire:* every burning creep in range sets one more nearby creep
  on fire every second.
- *Ash Growth:* +1% damage per 10 creeps it burned to death, up to
  +100%.

## Darkness + Ice: frozen souls

**Rime Crypt / Rime Mausoleum** (purple, 2 tiers, decay, range 900,
attack every 1.2s)
A frozen tomb with blue ghost light behind its iron door.
- *Grave Cold:* hits slow by 15% for 3s.
- *Death's Chill:* slowed creeps take +15% damage from Darkness
  towers (tier 2: +22%).

**The Lich's Phylactery** (unique, decay, range 1000, attack every
1.4s)
A floating dark crystal in an iron cage, frost and souls around it.
- *Frost Nova:* every kill in range releases a frost nova: 100%
  damage in 250, slows by 30% for 2s.
- *Soul Frost:* +2% nova damage per kill, up to +200%.

## Astral + Storm: aurora

**Aurora Pillar / Aurora Spire** (purple, 2 tiers, arcane, range
1100, attack every 1.2s)
A pillar of white stone with bands of green and violet light.
- *Lights:* attacks chain to 2 more creeps (tier 2: 3).
- *Clear Mind:* towers within 400 get +20% mana regeneration.

**The Starbound Conductor** (unique, arcane, range 1200, attack every
1.1s)
A floating conductor of crystal and gold, calling down starlight.
- *Starlight Chain:* attacks chain to 3 more creeps; each hit gives
  towers within 400 +1% attack speed for 4s (up to +20%).
- *Starfall:* every 30th attack, stars fall on every creep in range
  for 250% damage.

## Growth (all hybrids)

- *Level scaling:* ability damage and damage over time grow +3% per
  tower level (HybridTowerHelpers.spell()).
- *Attunement:* every wave on the map gives +1% damage and spell
  damage (+2% for uniques), no cap, kept through upgrades.
- *Spread:* every 15 waves of Attunement, towers that spread their
  attacks spread them further (Tower._apply_attunement_spread()):
  - multishot (Thornspitter, Blight, Moonpetal, Hellfire, Frostbloom):
    +1 projectile, up to 5 (at least +2 for towers that start at 4);
  - bounce (Hailcaller, Tesla, Plasma, Black Thundercloud,
    Thunderbird, Void Tempest, Starbound): +1 bounce, up to +3;
  - splash (Frost Cannon, Moonstone, Blast Furnace, Rime Crypt): +10%
    splash radius, up to +30%;
  - the Rainmaker keeps its own rule (+1 target, up to +3).

## Balance pass (2026-11-02)

Changes after playtesting, which override the entries above:
- Moonpetal: multishot 3/4, more damage; Fey Blessing also gives
  +10%/+15% attack speed (experience +20%/+30%).
- Sun Prism: Focus +15% per hit, attacks every 1.2s; Radiance is an
  aura, towers within 400 deal +8%/+12% damage.
- Moonstone Spire: splash. Rime Crypt: splash. Hellfire: multishot 2/3.
- Aurora: no bounce, single target with more damage; Clear Mind is
  +30%/+40% mana regeneration and +10%/+15% spell damage.
- The Winter Garden: up to 6 lilies, creeps that die poisoned seed new
  ones, withering lilies burst into frost (150% damage, freeze).
- Rainmaker: Soaked also boosts Nature damage.
- Thornspitter: the poison stacks 3/5 times.
- Frost Cannon: Brittle scales with how much the creep is slowed.
- Iron Maiden: Grim Tithe 15%/25% plus 1% per tower level.
- Abilities that only repeated the multishot/bounce/splash text are
  gone; the tower info already shows those.

## Balance pass (2026-11-06)

From the damage benchmark (--lan-test=benchmark: level 25, 40
Attunement, 1000 kills, 22 oils and 6 items, against 1 creep, 15
mass creeps and a boss), compared to Chaining Storm, Greyfang,
Death Knight and other original carries:
- Star Reliquary: own damage 1.5% per star (was 4%).
- Sun Prism: Focus 6% per hit (was 15%).
- Plasma Brazier: bounce explosions 15% (was 30%).
- Night Sky: Shooting Star 100% +5% per constellation (was 150% +10%).
- Soul Engine: Grind 20% per 10 souls (was 50%), counting at most
  2000 souls.
- Frost Cannon, Moonstone Spire, Rime Crypt: splash 70% within 100
  (was 100%), and 35% / 28% to 200.
- Clockwork Treant: +0.3% damage per kill up to +360%; snares deal
  200% of the attack damage.
- Great Forge: hits add 1 heat, kills 5; +2% damage per heat.
- Cinder Oak: burn 120%; +1% damage per 5 burned, up to +200%.
- World Tree: wave gift 50 experience.
- Cryo Vault: every 3rd hit also stores an ice block.
- Second round: Plasma Brazier explosions 8%; Moonstone Spire and
  Rime Crypt outer splash 20%; Sun Prism Focus up to 7 / 10 stacks;
  Star Reliquary 0.75% per star (aura and own); Great Forge base
  damage 4550 and overheated hits splash 50% within 250.
- Third round: Rime Crypt / Mausoleum splash 50% within 100 and 15%
  to 200, Mausoleum base damage 2500 (was 3000); Plasma bounces lose
  25% per bounce (was 15%), Crucible base damage 1700 (was 2000);
  base damage up for the weakest unique carries: Frostheart Colossus
  5800, Starfall Observatory 5200 (meteor 6000 +240 per level),
  Soul Reaper 5200 (Souls up to 60, 3% damage each).
