# Wave 59 "Fresh Paint": world

Branch `w59-world`. Owned files touched: `world/zone_builder.gd`, `world/meshes.gd`, `world/ambient_life.gd`,
`art/shaders/ground.gdshader`, `art/shaders/foliage.gdshader`, `art/shaders/water.gdshader`; new `world/turf.gd`
and `tests/world/test_w59_world.gd`. No `landmarks_*` file, no `sky_and_light.gd`, no project settings.

## What changed

**Ground (#163, fixed).** The grid came from every tile owning its own four vertex colours (the per-tile random
drift and the legend patches stopped dead at each edge). Now grass of every kind is one sward and paths, roads,
sand, scree and bog each blend with their own kind: each corner takes the mean colour of the matching tiles that
meet there at the same height (`ZoneBuilder.corner_colour`). Cobbles and floors keep their stone-by-stone pattern.
`base_colours` draws on the zone rng exactly as the old single pass did (tested). This part is baked, so it shows
on Low too at no cost. On Medium and High (`detail` on) the ground shader adds:
- grass blades brushed in short upright strokes, plus short 3D tufts over open grass (`Turf`, one MultiMesh,
  2 per plain grass tile, no shadows, hidden on Low, none indoors or under props);
- paths and sand that grass frays onto with a ragged edge 0 to 0.2 of a tile wide, only along the sides that
  meet grass (UV2.x is a side mask, UV2.y the packed colour across the edge), a trodden shade beside it, and a
  scatter of small stones on paths. (A first try with a shared corner field made one-tile paths blotchy; fixed.)
- damp, darker ground where land meets water (vertex alpha 0.5 at those corners; hard stays alpha 0);
- puddles on paving and paths in the rain with raindrop rings in them;
- a lighter top edge on every bank's lip (baked, all qualities).

**Trees.** Oaks in five shapes (round, tall, broad, twin-stemmed, young) with flared trunks, branch stubs and
crowns of top-lit clumps over a dark core; conifers in four (spruce, tall spruce, Scots pine with its red upper
bark, young). On Medium and High the foliage shader varies each tree's green, darkens the undersides and, in
winter, bares broadleaf crowns to a purple-brown twiggy haze with less rime (the old pale grey read as paper).

**Hedges and walls.** Hedges are rounded hawthorn masses on a woody core; dry-stone walls batter in course by
course, carry a through-stone, a row of coping stones on edge, and a little moss and lichen.

**Flowers and heather in drifts.** Flower tiles pick one of five drifts (buttercups, ox-eye daisies with a yellow
eye, red campion, bluebells, a mixed meadow) by a slow noise, so neighbours share; heather density does the same.
Long grass is dark at the root and light at the tip.

**Water.** On Medium and High three crossing swells roll the surface normal so sun and lamps break into glints;
lighter over the shallows by the bank, deeper in the middle.

**Buildings** (generic styles only; the Landmarks/Streets styles are other files). Each roof weathers its own
way (lighter/darker, warmer/cooler, some mossy), with slate courses, ridge tiles, chimney pots (smoke now rises
from the pots), glazing bars that show against lit windows at night, and sills. Footprint unchanged (tested).

**Life.** Butterflies (small tortoiseshell, peacock, red admiral, brimstone, small white) about the player on
fine days April to September; swallows join the birds April to September; a skein of geese October to March.
All by the zone's local month, all off on Low and indoors, as before.

## Tests
- `tools/test.sh w59_world` and direct runs: 13 passed, 0 failed (new file: corner blending, paving pattern,
  heights, wear masks, colour packing, damp shore, mesh UV2/alpha, rng order, tree shapes, drifts, turf,
  seasonal birds and butterflies, roof footprint). Shaders compile clean in the headless run (a water shader
  redefinition was caught that way and fixed).
- `test_w` fragment (all world tests whose names start test_w: world graphics, w47, w55 roads, w56 POI off path,
  weather, etc.): 484 passed, 0 failed. Validator: 0 errors.
- Full suite and playtest not run (integrator's job).

## Screenshots (six launches of `tools/shot.sh`, one wasted on the title with a too-short delay)
- `docs/screens/w59/world-macclesfield-before.png` / `world-macclesfield-after.png`: the before/after pair
  (`--boot=macclesfield@7,13 --clock=11:00 --weather=clear --quality=medium`). No grid, frayed path edges,
  textured grass with tufts, varied and darker winter trees.
- `docs/screens/w59/world-moor-golden.png`: Cat and Fiddle moor at 18:15, legend patches melted together,
  heather drifts, coped walls (a story card sits over the bottom).
- `docs/screens/w59/world-whitby-night-rain.png`: Whitby harbour at 21:45 in a downpour (taken before the
  puddle tweak that followed it, so its puddles are darker than the final ones).

## Left, risky or for the integrator
- **Performance not measured on the iMac.** Trees are roughly 1.8x the triangles they were (about 340 a broadleaf),
  plus one Turf MultiMesh (a few thousand 7-blade tufts in a big zone, one draw call) and a few more ground-shader
  noise taps on Medium/High. Low adds no shader work and no turf; the only Low costs are the tree triangles.
  Worth a look with `--fps` on Medium in a wooded zone (Macclesfield's tree belt) after merging.
- Tree, flower and heather variant counts changed, so every zone's trees reshuffle their shapes once (positions,
  footprints and collisions are unchanged: they are grid-based).
- Turf reads Settings/Bus by node path (`/root/Settings`), so ZoneBuilder stays loadable by the validator. The
  title and postcard scenes build zones too and get turf unless Low, which is the intent.
- Falling rain and snow particles live in `sky_and_light.gd` (render's); I did the ground's side (puddles, rings,
  damp) and left the particles alone. There is no snow weather in the game to dress.
- Not done: building windows already light at night (unchanged), heather/hedge seasonal berries, a bevel in
  geometry (only the lip's colour gradient).
