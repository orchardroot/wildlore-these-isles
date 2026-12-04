# Wave 59 "Fresh Paint": creatures

Branch `w59-creatures`. All 478 creature recipes (plus every dimorphic sex sheet) redrawn by a better generator;
icons now come from the painting. Issues #160, #167 and #168 (direction: keep the painted battle art, make the rest
match it).

## What looked cheap (first contact sheet, thirty varied species)

- Every part was a separately lit balloon: three flat tones per ellipse, dark lines round every part, no sense that
  parts touch or overlap.
- No surface: fur, feathers, stone and steel were all the same smooth plastic. The only texture was the recipes'
  `speckle`, which reads as sand.
- One face on everything: round black eyes and a blush, the same on a dragon and a dormouse.
- A uniform outline the same thickness all round, black-ish whatever the colour.
- Backs: the automatic countershading saddle was a speckled oval with a hard edge, so most backs looked gritty.
- Icons were a naive 32 px average of the 96 px recipe with no relation to the battle painting, drawn nearest in the
  UI and as a muddy blob on the overworld.

## What changed

Generator (`tools/spritegen/smooth_canvas.gd`, `creature.gd`, `sheets.gd`):
- **A finish per recipe**: `"finish": {"coat", "types", "mood"}` in every `art/recipes/creatures/*.json`, derived
  once from the species data (types, line stage and stats, the real animal in `data/taxa.json`) with hand overrides
  for folklore, machines and places, then hand-tunable. Absent finish = plain, as before (old recipes, tests).
- **Coat textures** (15 coverings): fur strokes in slowly turning clumps with tufted silhouettes, feathers and scales
  as overlapping rows of tips with a dark line under each, skin mottling, shell growth bands, faceted cracked stone,
  metal with a reflected horizon and brushed streaks, wood grain, leafy plant mottling, cloth weave, ghost wisps,
  water ripples, jelly and ceramic gloss. Textures are tinted with each colour's own shadow and highlight tones, so
  palettes are unchanged. Fields are worked out once per coat and cached, and frame two looks them up through the
  breathing transform so the texture moves with the body instead of swimming.
- **Light**: the same top-left key light, plus a bounce light into the lower-right shadow side coloured by type
  (warm orange for Hearth, cyan for Tide, lavender for spirit, violet for night...), gloss by coat and type, soft
  contact shadows where a part overlaps another, and lighter part lines on the lit side.
- **Outline**: tapered (about half an art unit on the lit side, one and a half on the shadow side) and selective (the
  part's own hue, deepened) instead of a uniform dark ring.
- **Eyes**: socket shadow, depth in dark eyes, a dark ring and pale lower half on coloured irises, and eyelids by mood
  (gentle: none; bold, fierce, sly, sleepy), sloped toward the face's middle. Babies are mostly gentle, final forms
  bold or fierce, dormice and tortoises sleepy, foxes and cats sly.
- **Glow**: a soft halo for Hearth, spirit and fae creatures (alpha under 0.5, so it never counts as the body and is
  dropped from icons).
- **Backs**: the saddle is now a soft-edged darker area, no grain.
- **Icons (#160)**: 64x64, made from the front painting (first frame) cropped square, Lanczos on premultiplied
  colour, then hardened with a crisp one-pixel outline in its own darkened colour. `Creature.ICON` = 64.

Users of the art:
- `ui/anim_sprite.gd`, `ui/title_cat.gd`, `ui/fruit_screen.gd`: linear filtering for icons bigger than 32 px.
- `world/char_sprite.gd` (`creature:` branch, #168): the billboard takes its pixel size from the icon height, so a
  64 px creature stands one tile tall as before, filtered with mipmaps; 32 px pixel art unchanged.
- `ui/gene_art.gd`, `ui/crossbreed_art.gd`: icon scaling by real size; runtime sheets get mipmaps.
- `battle_ui/creature_actor.gd` (**battle session's file, one line**): fine sheets use
  `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` (#167).
- Imports: `mipmaps/generate=true` on every creature sheet and icon (not the placeholders), `compress/mode=0` kept.
- `tools/spritegen/sheets.gd`: contact sheets now take the whole fine frame (they were cropping the top-left quarter
  of the 192 px frames) and handle 64 px icons.

## Regeneration

`godot --headless --path . -s res://tools/spritegen.gd -- <all 478 creature ids>` (ids given so the people session's
character sheets are not touched): **336 s** on the shared 4-core Mac. Rendering is about 2x slower per species than
before (0.9 s against 0.45 s here), which also applies to hybrids and crossbreeds drawn in the game at preview/hatch.

## Tests (fragments only, foreground)

- `tools/test.sh test_spritegen`: 23 passed, 0 failed; `validate: 0 error(s)`. New: every species and sex has
  front, back and icon at the new sizes and a known coat and mood; coats texture the body; fur tufts the edge; the
  four moods draw different lids and fierce slopes toward the nose; Hearth glows, kin does not, icons have no halo;
  frame two carries its texture with the body.
- `test_gene_art` 12/0 (icon size now `ICON`), `test_crossbreeds` 19/0, `test_creature_art` 2/0, `test_sexes` 10/0,
  `test_coat` 9/0, `test_form` 15/0, `test_char_sprite` 1/0, `test_fruit` 4/0, `test_follower` 25/0, `test_eggs` 16/0,
  `test_family_cat` 38/0, `test_portrait_motion` 4/0, `test_npc_life` 17/0.

## What I looked at

Headless contact sheets read with the Read tool, about six rounds (scratch, not committed): thirty varied species
before, then fronts, backs, icons and 2x zooms after each change (feathers were first too fishy and then too faint,
stone first looked like crazed pottery, fur first rained), then all 478 fronts in chunks of 60.

Screenshots via `tools/shot.sh` (4 of the 6 allowed):
1. a battle at 8 s (caught the transition; overwritten),
2. `docs/screens/w59/creatures-battle.png`: `--battle=pyredrey:30 --lead=brockmoor`, 18 s,
3. `docs/screens/w59/creatures-party-icons.png`: `--menu=party`, 10 s,
4. `docs/screens/w59/creatures-overworld.png`: `--boot=macc_forest --lead=kindlet --quality=high`, 20 s (follower and
   roaming creatures at one tile, 64 px icons).

Before/after pair (headless, from the committed PNGs): `docs/screens/w59/creatures-before.png`,
`docs/screens/w59/creatures-after.png` (six fronts and their icons).

## Left, and risks for the integrator

- **Repo size**: creature PNGs grew from 41 MB to 65 MB (texture compresses less well). The export grows too.
- `art/shaders/char_sprite.gdshader` (render's) samples with `filter_nearest`, so on Medium/High the 64 px overworld
  creature is point-sampled (Low gets the mipmapped linear filter). It looks fine at one tile; a
  `filter_linear_mipmap` sampler for creatures would be nicer, render's call.
- `CoatArt.recolour` treats a 64 px icon as 1:1 art pixels, so roan and tortoiseshell patches on icons are finer than
  before. Harmless, not touched.
- `docs/screens/t4-creatures*.png` and `t4-icons.png` were not regenerated: at full detail they are 3 to 6 MB each.
  `spritegen --sheets` would also rewrite the people session's `t4-chars.png`.
- Mood and coat were derived by rule for 478 species; a few may want a hand tweak in their recipe (`finish.mood`,
  `finish.coat`, or per layer `"coat": "none"` for a flat marking, `"ao": false`, `"fuzz": false`).
- If the render session changes creature importer defaults, the per-file `mipmaps/generate=true` here should stay.
