# Wave 59: Fresh Paint (target 5.8.0)

The owner (2026-12-04): "I want the sprites and graphics to improve a lot and I want more general stuff to do.
Use creative liberty." Five sessions make the game look a good deal better; two add new things to do.

Base branch `int-w59` (from main at 5.7.2). Each session works in its own worktree `.claude/worktrees/w59-<name>` on
branch `w59-<name>`, commits small and often, and pushes (`git -c http.postBuffer=524288000 push -u origin w59-<name>`).
Open graphics issues #158 to #170 came from an earlier rendering read-through; the session named on each owns it and
closes it in its commit message (`Fixes #163`) only when it is really fixed.

## House rules (all sessions)
- Read CONTRIBUTING.md first. UK English (Irish English in Ireland), warm and a bit wry, no em-dashes in anything a
  player reads. Rated 16+. Real places and real facts only: if you are not sure, leave it out.
- Code reads like the code around it. Small additive edits to shared files; new logic in new files. 60 fps on a 2013
  iMac (GTX 680MX, Compatibility renderer, Godot 4.7.2). Never break a save (absent flag = the old behaviour).
  Low quality must stay as cheap as it is now; spend new GPU on Medium/High.
- Keep each JSON file's formatting; change only what you own. Scripts the validator loads must not name autoloads.
- **You share a 4-core Mac with six other sessions.** One Godot process of yours at a time; never `pkill` Godot or
  tests. Run only your own test fragments (`tools/test.sh <fragment>`, foreground, long timeout) and the validator.
  NEVER the full suite or the playtest: the integrator runs both after merging.
- **Seeing your work.** Generated sprites are PNG files: render them headless and look at them with the Read tool
  (contact sheets are best: one PNG with many sprites). In-game screenshots only through `tools/shot.sh` (it now
  queues on a lock and never steals focus), at most SIX per session, 1280x720, and say in your notes which you took.
  Never launch a windowed Godot any other way. Art sessions: put a small before/after pair for your best change in
  `docs/screens/w59/` (that counts toward the six).
- After merging or adding a `class_name`, run `"$(tools/get_godot.sh)" --headless --path . --import` before a shot.
- Regenerated art: commit the generator change and the regenerated PNGs in separate commits, so a reviewer can read
  the code. Keep `.import` files consistent (the render session sets importer defaults; don't fight them).
- Do the work yourself; if you hand anything to a sub-agent, read every line it returns.
- Finish: write `docs/audit/w59_<name>.md` (what changed, what you looked at, what is left), commit, push, stop. No
  HANDOFF.md, CHANGELOG, README or version edits.

## Art sessions

### render: the picture as a whole
Owns `project.godot` (rendering and importer sections), `art/shaders/char_sprite.gdshader`, `world/char_sprite.gd`
(except the `creature:` icon branch, which the creatures session may change), `world/sky_and_light.gd`, the
Environment/post set-up, `tools/make_theme.gd` and the theme it writes, fonts, `ui/title.gd` (+ title scene).
- Issues #158 importer defaults, #159 anti-aliased texel sampling, #161 tilt-shift, #162 double shadows, #164 MSAA,
  #165 fonts, #166 rounded corners, #169 a real title wordmark, #170 Low-quality dim sprites.
- Then the big lift: light and colour. Golden hour that glows, a proper blue hour, night that is dark but readable,
  overcast that looks overcast; tonemapping and a gentle colour grade per time of day and weather; fog/haze with
  distance for depth; glow where Compatibility supports it. Look at what HD-2D games do (soft depth of field, warm
  bloom, deep shadows) and get as close as the iMac allows on Medium/High.
- UI polish where it is the theme's job: panels, focus highlights, the dialogue box, a nicer cursor and buttons.
- Tests: whatever quality-setting tests exist stay green; add a test for anything with logic.

### creatures: two hundred monsters, redrawn better
Owns `tools/spritegen/creature.gd`, `smooth_canvas.gd`, `blend.gd`, `sheets.gd` (creature parts), `art/recipes/creatures`,
`art/sprites/creatures/*`, the `creature:` branch of `world/char_sprite.gd`, and the icon users in `ui/*`.
- Read the generator and the recipes, make a contact sheet of thirty varied species first, and write down what
  makes them look cheap (flat fills, the same face on everything, weak silhouettes, no texture, no light).
- Raise the whole generator: form shading with a consistent top-left key light, a cool bounce/rim, soft ambient
  occlusion where parts meet, surface texture by body covering (fur strokes, feathers, scales, bark, stone, slime,
  water), more face variety (eye shapes, pupils, highlights, brows, mouths by temperament), a cleaner tapered
  outline, and per-type accents (a Hearth creature glows a little, a Tide one is glossy). Every species must still
  read as itself: same shape and colours, just better made. Back sheets too.
- Issues #160 and #167, and #168 with the direction "keep the painted battle art, make everything else match it":
  64px icons drawn from the fine art with a crisp outline and linear filtering, and an overworld creature that is
  not a muddy 32px blob. Regenerate all sheets; time the run and say how long it took.
- Tests: any sprite/sheet tests stay green; add one that every species has front, back and icon at the new sizes.

### people: everyone you meet, redrawn better
Owns `tools/spritegen/character.gd`, `canvas.gd`, `placeholders.gd`, `art/recipes/chars`, `art/sprites/chars/*`,
the portrait art in `ui/portrait_motion.gd`/`ui/look_art.gd`/`ui/folk_art.gd` if they draw people.
- Same method: a contact sheet of the 200 characters first, notes on what looks cheap, then raise the generator:
  better proportions and heads, readable faces at 32x48, hair with highlights, cloth folds and two-tone shading,
  a dark selective outline, and clothes that say who someone is (a fisher, a shepherd, a Keeper, a centurion).
- Walking: if characters have fewer frames than a proper walk cycle in each direction, add them (and an idle
  breathe/blink) in the generator and wherever the frames are played. The player and Kit first, then everyone.
- Keep the 32x48 footprint unless you are sure everything that places a character still lines up.
- Tests: sheet sizes/frame counts; nothing that reads a frame index breaks.

### world: the places themselves
Owns `world/zone_builder.gd`, `art/shaders/ground.gdshader` and any new world shaders, `world/meshes.gd`,
`world/dressing.gd`, `world/ambient_life.gd`, `world/weather_wild.gd`, `world/seasonal.gd`, `world/place_props.gd`.
(Not the `landmarks_*` files: change those only for a shared helper, and say so.)
- Issue #163 (the chessboard grass) first. Then: ground that reads as ground (grass with soft colour variation and
  tufts, paths with worn edges, a little height and bevel at tile edges, shorelines with foam), water that moves
  and catches the light, trees and bushes with more than one shape per kind and a sway in the wind, flowers and
  heather in drifts not dots, dry-stone walls and hedges with some character, chimney smoke, birds and
  butterflies by season, rain and snow that look like weather. Buildings: windows lit at night, roofs that differ.
- Everything must keep its footprint and collisions (tests on solidity and paths must stay green; POIs stay off
  paths). Watch draw calls: use MultiMesh for anything there are hundreds of.
- Tests: the world-consistency validator and the zone build tests you touch.

### battle: the fights
Owns `battle_ui/*` (not `battle_ui/hud.gd` text layout beyond what an effect needs) and `battle/` only if an effect
needs an event it doesn't get.
- Battle backdrops that belong to where you are (moor, coast, wood, town, cave, mountain, water, night) instead of
  one meadow; the weather of the zone in the backdrop.
- Creatures that live: idle breathing/bobbing, a lunge for a physical hit, a cast pose for a special, a recoil and
  flash on taking a hit, a proper faint, an entrance from the ball/lantern equivalent, a shadow on the ground.
- Move effects by type that look like the type (a Hearth move has embers, Tide splashes, Weather has rain or wind),
  a crit that feels like a crit, screen shake that is gentle and switchable off by the existing accessibility
  setting. Keep the event playback order rules (tests/battle_ui/test_playback_plates.gd) green.

## New things to do

### finds: detecting, fossils and the museum
Owns new `core/finds.gd`, `data/finds.json`, a new minigame screen, and zone/dialogue additions it needs.
First grep what exists (`fossil_curator` is a script somewhere; museums appear in dialogue) and build on it rather
than beside it.
- **Metal detecting** on ploughed fields and beaches in a dozen real places: a short dig minigame (sweep, listen
  for the tone, dig carefully or break it), finds from ring-pulls to real-period objects. A few true hoards to
  reconstruct over many visits, named for the real ones only where the place is right (Staffordshire, Mildenhall,
  Hoxne, Cuerdale, Galloway), and the real law: you report treasure to the coroner, and the reward is shared with
  the landowner.
- **Fossil hunting** on the coasts where it really happens (Lyme Regis and Charmouth, Whitby, Hunstanton, the Isle
  of Wight, Skye's dinosaur prints, Kilve): split nodules at low tide, Mary Anning's story told properly.
- **A museum that fills up.** A curator takes what you donate; a room per period that visibly gains cases; a card
  for each object with one good fact. Rewards are keepsakes and modest one-off money. Weekly limits on digging.
- Run `tools/dev/economy_sim.gd -- 20` before and after; record both. Tests: the dig logic, the hoard progress,
  donations, old saves.

### summits: hill bagging
Owns new `core/summits.gd`, `data/summits.json`, an Almanac page, trig-point props in the zones it uses.
- Real hills that sit in zones the game already has (a Munro, a Wainwright, a Welsh 3000er, an Irish county top,
  Snowdon/Yr Wyddfa, Scafell Pike, Ben Nevis, Slieve Donard, Cadair Idris...): touch the trig point (or the cairn)
  to bag it. A summit card with the height, the real view on a clear day, and something true about the hill.
- The weather matters: a clear-day view bonus, a clag-and-compass moment, a few summits that need a Stone's field
  move to reach. A tick list in the Almanac with the classic lists named (Munros, Wainwrights, Hewitts, county
  tops), titles at milestones, a keepsake for the shelf, and a Summit regular at the pub who keeps score.
- Must never be a sequence break: trig points sit where you can already stand. Tests: bagging, titles, old saves.
