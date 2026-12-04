# Wave 59 "Fresh Paint": people

Branch `w59-people`. Everyone you meet, redrawn by the generator, plus a proper walk cycle.

## What looked cheap (contact sheet of all 100 recipes first)
- Ordered Bayer dither over every shape: clothes, skin and hair all looked grainy, like a checkerboard.
- Each rectangle shaded as if it were a sphere, so every limb and torso was a little pillow with its own highlight.
- Faces were two 2x2 dots and a smudge; adults and children had the same face; beards painted over the eyes.
- Arms merged into the torso (same colour, no line between); no neck, no belt, no shoes worth the name.
- Hair was a flat cap with no shine; back views of heads were plain balls.
- Only 3 frames a direction (step, stand, step), the stand doubling as the passing pose. The breath lifted the
  whole sprite a pixel, feet and all.
- What someone carried (bagpipes, rod, staff) was drawn on top of their back when seen from behind.

## What changed
- `tools/spritegen/char_canvas.gd` (new, extends canvas.gd, which is left alone for creature icons): cel shading
  with no dither (a shadow band away from a top-left key light, thicker on wide shapes; a one-pixel lit edge on
  big shapes); hair shine that follows the crown and strands on long hair; contour lines where a shape sits in
  front of one of much the same colour (arms against a shirt, a coat over a coat); a selective outline, darker on
  the shadow side and tinted by the colour inside.
- `tools/spritegen/character.gd`: tapered torso with a neckline, a neck, waist creases and a belt (when no coat);
  arms angled off the body with cuffs; legs from hip/knee/foot geometry; shoes with toe caps; faces varied by id
  (eye styles dot/lidded/bright/lashes, brows, mouths, blush, nose shadow, elder lines; a recipe can pin them
  with `"face": {...}`), adults now with 3-row eyes; beards sit below the eyes; elders stoop a little in profile;
  props go behind the body in the back view.
- **Sheets are now 224x192: 7 columns** `contact_l, stand, contact_r, pass_l, pass_r, blink, breathe`
  (`Character.COLS`). Columns 0 to 2 are where they always were, so the stand at x=32 still works.
- `world/char_sprite.gd` (render's file; small additive edits in `setup`, `setup_recipe`, `_process`, `_apply`):
  hframes from the texture width; the walk plays `[0, 4, 2, 3]` (contact, passing, contact, passing); standing
  still uses the breath column instead of lifting the sprite, and blinks briefly every 3.7 s. A 3-column sheet
  still plays exactly as before (`WALK_OLD`, offset breathing).
- Readers that divided the width by 3 now take 32 px a frame: `ui/journey_scene.gd` (deck and Raven rider),
  `ui/battle_intro.gd`, `ui/keepers_tab.gd`. `ui/look_art.gd` comment and `tests/looks/test_looks.gd` width.
- Placeholder sheet is 7 columns too. Farmer recipe gains wellies.
- All 100 sheets regenerated (separate commit from the code): 30 s wall time on the shared Mac.
- Tools: `tools/spritegen/char_contact.gd` (contact sheets and 6x close-ups straight from the recipes, nothing
  written to art/) and `tools/spritegen/char_timing.gd` (ms a sheet).

## Tests run (own fragments only)
- `tools/test.sh test_char_walk` (new): 6 passed, validate 0 errors.
- `tools/test.sh test_spritegen` (sheet size, 7 columns, four distinct walk poses per row, blink/breath frames,
  feet on the line): 19 passed.
- `tools/test.sh test_looks`: first 1 failure on the old 96 px width; fixed to 224 and re-run: 24 passed.
- `tools/test.sh test_npc_life`: 17 passed. `tools/test.sh test_world_graphics`: 10 passed.

## Looked at
- Contact sheets of all 100 at 4x, before and through about a dozen rounds, plus 6x close-ups of front/side/back.
- `docs/screens/w59/people-before.png` / `people-after.png`: front and side of ten characters at 3x (contact
  sheets, not shot.sh).
- shot.sh used twice: one landed on the title (delay too short), then `docs/screens/w59/people-macclesfield.png`
  (`--boot=macclesfield@20,15 --clock=12:00 --weather=clear`, delay 25): sheets slice correctly in game.

## Left / risky for the integrator
- `world/char_sprite.gd` is the render session's file: merge by hand if their edits touch `setup`/`_apply`.
- Painting a sheet costs ~130 ms (was ~58 ms): LookArt paints the player's at runtime once per look change
  (wardrobe, name entry, shop try-on). Cached, never per frame, but a hat change may hitch on the iMac.
- `battle_intro` and `keepers_tab` still show column 0 (step-left) as the portrait, as before; column 1 (stand)
  would be nicer, left alone as it is not mine.
- Portrait drawings in `ui/folk_art.gd` (spectators) were not redrawn; `portrait_motion.gd` and `look_art.gd`
  draw no people of their own.
- Full suite and playtest not run (integrator).
