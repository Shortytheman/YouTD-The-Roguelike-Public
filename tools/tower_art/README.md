# Tower art tools

Tools for replacing the placeholder tower sprites with generated art.
They run outside the game, so they never touch save files.

## Where the source images are

The game only needs the imported art. The source images (sprite
sheets, 2x2 animation images, originals) are kept outside the
repository in `art_sources/`, next to the project folder, with the
same folders as in the project (`art_sources/art/towers/animated/`
and so on). New sources go in the folders named below, which git
ignores. To import an old source again, copy it back into its folder
in the project first. Review images the tools make are ignored too.

## 1. Generate images

All tower art is made. For a new tower, write a prompt in the same
style as the earlier ones, generate an image on a solid magenta
background and save it as `art/towers/source/<file name>.png`. One
image is used for all tiers of a tower.

### Animated towers

Towers with an attack animation come as one image with up to 5
towers, one row per tower
with 4 frames (idle, wind-up, strike, follow-through). Save them
in `art/towers/animated_sheets/` and run the split tool, which
cuts every row into `art/towers/animated/<tower>.png` (a 2x2 grid
of its frames). A single tower can also be saved there directly
as a 2x2 image. The game shows the first
frame normally and plays the other three every time the tower
attacks. The attack for each tower is described in
`attack_animations.json`.

The importer lines up the 4 frames on the tower's foundation, so
small differences in where the image generator drew the tower in
each frame don't make it jitter.

## 2. Import

If you made sprite sheets or animation sheets, split them first:

```
godot --headless --script "<project>/tools/tower_art/split_tower_sheets.gd" -- "<project>"
```

Then import:

```
godot --headless --script "<project>/tools/tower_art/import_tower_sprites.gd" -- "<project>"
godot --headless --path "<project>" --import
```

The first command removes the magenta background, saves the result
to `art/towers/` and points every tier of the tower at the new image.
The second lets Godot import the new images (opening the project in
the editor does the same).

What the import does to every tower:

- **Size:** scaled so its stone platform fills the build tile,
  with the platform's lowest corner on the tile's lowest corner.
  How much it fills can be tuned with `PLATFORM_FILL` at the top
  of `import_tower_sprites.gd`.
- **Background:** the magenta is removed, including the pink or
  purple tint it leaves in see-through glows and mist (based on
  the element's glow colors, see `ELEMENT_TINT_LIMITS` in
  `tower_art.gd`).
- **Turning:** the tower mirrors to face its target. Which way it
  attacks in the art is found from the strike frame, towers with
  no clear direction face right (like nearly all generated art).
  If a tower attacks the wrong way in game, set it in
  `facing_overrides.json`: `1` for right, `-1` for left.
- **Frames:** if one frame is unusable, `frame_overrides.json`
  can reuse others, for example `[1, 2, 3, 1]` to use the idle
  frame as follow-through.

- **Cut-off effects:** a breath, beam or burst that reaches the
  edge of its frame fades out into a rounded tip (`CUT_FADE` in
  `tower_art.gd`). Frames that the image generator drew facing
  the other way are mirrored back, and drawn grid lines between
  frames are removed.
- **No platform:** if the image generator left out the stone
  platform, the whole tower is fitted to the tile instead (the
  import prints a note).

Run the import again after changing any of these.

To redo only some sheets or towers, list them after the project
folder (split, import and review all take the same names):

```
godot --headless --script "<project>/tools/tower_art/split_tower_sheets.gd" -- "<project>" iron_animated_3 iron_animated_4
godot --headless --script "<project>/tools/tower_art/import_tower_sprites.gd" -- "<project>" iron_animated_3 green_dragon_roost
```

To remake a single tower, generate it as a 2x2 image (4 frames)
and save it as `art/towers/remakes/<tower>.png`. It replaces that
tower's row of its sheet.

## 3. Review

```
godot --headless --script "<project>/tools/tower_art/review_tower_art.gd" -- "<project>" [sheet file names]
```

Draws every frame of each animation sheet as the game shows it,
on its build tile, plus the strike frame mirrored, to
`art/towers/review/<sheet>.png`. Check that platforms fill the
green tile, towers don't jump between frames, there are no parts
of neighbouring frames or pink edges, and the mirrored strike
attacks to the left.

To undo a tower, restore its sprite scenes with git:
`git checkout -- src/towers/tower_sprites/<file name>_*.tscn`

## Attack objects

The object of every tower is in `projectiles.json` (`point`: turns to where it flies,
`spin`: spins, `loop`: a creature with 4 looping frames). Save
the sheets in `art/projectiles/sheets/`, then:

```
godot --headless --script "<project>/tools/tower_art/import_projectiles.gd" -- "<project>" [sheet names]
```

It handles magenta or dark purple backgrounds (also mixed, and
lighter cells), drawn grid lines and objects that touch. Check
`art/projectiles/review/objects.png`: every tower's object in
order. If a sheet has an object too many, skip it in
`projectile_fixes.json` (`"skip": {"<sheet>.png": [number]}`,
counted left to right, top to bottom). Objects are shown
`DISPLAY_SIZE` pixels big, see
`src/projectiles/projectile_visuals/tower_projectile_visual.gd`.

## Video memory

After importing new art, run `tools/compress_art.gd` and import
again. It stores towers, attack objects and map art VRAM
compressed (4 times smaller in video memory), so the game runs
on weak laptops:

```
godot --headless --script "<project>/tools/compress_art.gd" -- "<project>"
godot --headless --path "<project>" --import
```
