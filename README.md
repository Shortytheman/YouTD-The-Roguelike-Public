# YouTD - The Roguelike

A LAN co-op roguelike tower defense game, based on YouTD, the Warcraft 3
map by geX and the YouTD community, and built on YouTD 2.

Start with one unique tower per element and a single worker. Win runs
to unlock more unique towers, workers and longer game modes (80, 120,
240, 360 waves and Infinite). When there is nothing left to unlock,
wins give paragon points for permanent start bonuses.

## Getting started

1. Install [Godot 4.7.2](https://godotengine.org/download/archive/).
2. Clone this repository.
3. Open `project.godot` in Godot and wait for the import to finish.
   All the game's art is in the repository.
4. Press Play.
5. Optional, once per clone: `git config core.hooksPath .githooks`. After
   every pull or branch switch that changes scripts or art, it updates
   Godot's cache, so new scripts don't make the game hang on the loading
   screen. It looks for Godot in `../godot/` or in `toolkit.json`, or set
   `GODOT=<path>`. Close the editor while pulling.

## Playing together over LAN

- One player hosts: Multiplayer → Create.
- The other player joins with the IP address shown in the host's
  lobby.
- Both PCs need to allow Godot through Windows Firewall (port 8910).

Each player has their own profile with their own unlocks. Profiles are
stored in `%APPDATA%\Godot\app_userdata\YouTD - The Roguelike\progression.json`.

## Automated tests

The game has a built-in test bot, started with command line arguments
after `--`:

| Arguments | What it tests |
|---|---|
| `--lan-test=host` and `--lan-test=client` | LAN match between two instances on one PC, checks for desyncs |
| `--lan-test=ui` | Profiles, unlocks, wave modes, paragon, menus |
| `--lan-test=win` | Win rewards |
| `--lan-test=newtowers` | Every new tower in a fight, checking its ability |
| `--lan-test=ability_tooltips` | Every tower's abilities and tooltips |
| `--lan-test=infinite` | Infinite mode wave generation and scoreboard |
| `--lan-test=screenshot` | Saves screenshots and clicks the top bar (needs a window) |

Test runs use separate save files and never touch real profiles. See
`src/tests/lan_smoke_test.gd`.

## Credits and licensing

- YouTD is the original Warcraft 3 map, by geX and the YouTD community.
  Its players designed most of the towers and items. The game shows the
  author on each tower and item.
- The towers, items and their logic, names and descriptions come from
  [YouTD 2](https://github.com/Praytic/youtd2) by Kvel2D, Praytic and
  contributors, changed and extended for this game. The game engine and
  menus are also built on YouTD 2.
- The roguelike mode, boons, merchant and hybrid towers are made for
  this game.
- The art is made for this game. YouTD 2's art and sounds are not used.
  The monsters, blood, explosions and much of the land around the
  roads are made in
  [Blender](https://www.blender.org).
- Sounds are mixed from recordings by [Kenney](https://kenney.nl) and
  [rubberduck](https://opengameart.org/content/80-cc0-rpg-sfx). The
  victory fanfare is by
  [Spring Spring](https://opengameart.org/content/just-a-random-fanfare).
  All are CC0, see `assets/sfx/CREDITS.txt`.
- Fonts: Marcellus and Cinzel (SIL Open Font License), see
  `assets/fonts`.
- Made with the [Godot Engine](https://godotengine.org) (MIT).
- This is a free fan project. It is not affiliated with Blizzard
  Entertainment, the YouTD authors or the YouTD 2 team.

## License

The source code is under the MIT license, see `LICENSE`. The YouTD 2
code in it is Copyright (c) 2023 Icob2Games.

The texts from YouTD 2, changed in places, are under
[CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/), see
`assets/LICENSE.md`. This game is for non-commercial use only.
