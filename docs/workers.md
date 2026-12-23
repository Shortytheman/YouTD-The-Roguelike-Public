# Roguelike workers (ids 22-33)

Unlocked in id order, so they get harder to play well the further
down the line they are. The hooks are variables on `Builder`
(src/builders/builder.gd); each worker sets its own in `_init()`.

| Id | Worker | Upside | Downside |
|---|---|---|---|
| 22 | Miser | +50% interest cap | Building towers costs +10% |
| 23 | Tinkerer | 25% chance a recipe keeps one ingredient | -10% item chance |
| 24 | Wanderer | A free random element level every 10 waves | Research +25% |
| 25 | Collector | +1% damage per different item in the stash (max +40%) | -1 item slot |
| 26 | Choirmaster | +25% aura range | -10% attack damage |
| 27 | Strategist | The whole team sees its next boon offer | 1 choice less per offer |
| 28 | Rerolling Rogue | Starts with 3 boon rerolls | Merchant skips every other visit |
| 29 | Quartermaster | Extra tower every 5 waves (free build in Build mode) | -15 food cap |
| 30 | Fortune Teller | 1 more choice per boon offer | Creeps +20% health |
| 31 | Ascendant | Ascend at level 20, 4 choices | -30% damage until ascended |
| 32 | Scrambler | Rolls every element at highest level +2 | Mixed elements, research +50% |
| 33 | Last Defender | +25% attack speed, +50% item chance and quality | Team starts at 1% lives |

Portraits are cut from art/portraits/sheets/workers_2.jpg. Tested
by the "workers" and "worker_screens" roles of
src/tests/lan_smoke_test.gd.
