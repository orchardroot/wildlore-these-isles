# Wave 59 perf: paying for Fresh Paint

Branch `w59-perf` (from `int-w59`, all seven wave 59 branches merged). The new look cost too much on the owner's 2013
iMac (GTX 680MX, reported as a 775M under OCLP; Compatibility renderer) at its native 2560x1440 on High.

All numbers are `tools/dev/fps_bench.sh` (uncapped, average of the last 25 s), Macclesfield square at noon, clear
(`--boot=macclesfield@20,12 --clock=12:00 --weather=clear`) unless the row says otherwise. Six other sessions share the
Mac (load average about 3.5 on 4 cores), so a run wobbles by 2 to 3 fps; two Medium runs of the same code gave 82 and 85.

## Measurements

| Change | Quality, size | FPS | Draws | Primitives |
|---|---|---|---|---|
| main 5.7.2 (owner's figure) | High 2560x1440 | 77 | 168 | 536k |
| int-w59 (owner's figure) | High 2560x1440 | 53 | 177 | 1.17M |
| int-w59, re-measured here | High 2560x1440 | 56 | 177 | 1.17M |
| 1. props and turf in 12-tile squares | High 2560x1440 | 69 | 205 | 263k |
| experiment: post pass blur from mipmaps, 4 taps (not kept) | High 2560x1440 | 68 | 205 | 263k |
| experiment: post pass hidden (not kept) | High 2560x1440 | 75 | 204 | 263k |
| 2. blobs without their zero-area pole triangles | High 2560x1440 | 71 | 205 | 217k |
| experiment: post pass with no blur, 1 tap (not kept) | High 2560x1440 | 73 | 205 | 217k |
| after 2 | Medium 2560x1440 | 79 | 164 | 175k |
| experiment: ground shader detail off (not kept) | Medium 2560x1440 | 83 | 164 | 175k |
| 3. ground value noise from a texture table | Medium 2560x1440 | 81 | 164 | 175k |
| 4. squares of 8 tiles instead of 12 | Medium 2560x1440 | 83 | 184 | 168k |
| after 4 | High 2560x1440 | 73 | 223 | 195k |
| experiment: no sun shadows at all (not kept) | Medium 2560x1440 | 99 | 98 | 78k |
| experiment: oaks cast no shadow (not kept) | Medium 2560x1440 | 85 | 150 | 108k |
| 5. 2048 shadow map on Medium (High keeps 4096) | Medium 2560x1440 | 85 (82 to 87 over three runs) | 184 | 168k |
| **final** | **High 2560x1440** | **77** | 223 | 195k |
| **final** | **Medium 2560x1440** | **85** | 184 | 168k |
| final (int-w59: 122, main: 176) | Medium 1280x720 | 193 | 183 | 167k |
| final (int-w59: 69) | High 2560x1440, macc_forest@10,10 17:30 rain | 82 | 151 | 95k |
| int-w59 | Low 2560x1440 | 141 | 64 | 252k |
| final | Low 2560x1440 | 163 | 85 | 74k |

High is back where 5.7.2 was (77) with the new look; Medium is at the 85 target, just (it is the noisiest number).

## What changed
1. **Props in squares** (`ZoneBuilder.chunked`, `world/zone_builder.gd`). A MultiMesh is culled as one box, so each
   prop kind was one zone-wide MultiMesh: all 452 of Macclesfield's oaks went to the GPU for the camera and again for
   each of High's four shadow splits (1.17M primitives). Kinds with 3000+ triangles in all (trees, hedges, flowers,
   turf) are now split into 8x8-tile squares, so the camera and each split only draw the squares they can see.
   Light kinds stay one MultiMesh. Names: the first square keeps `Props_<kind>_<variant>` (and `Turf`), the rest add
   `c1`, `c2`... (`Turf1`...), so `SignSight` still reads the kind and tests that sum instances by prefix still work;
   each square has its own `xforms` meta. `ZoneBuilder.turf` now returns an Array. No visual change.
2. **Blobs** (`Meshes.blob`): the top and bottom bands met at a pole, so half of each of their quads had no area;
   those halves are skipped (48 -> 36 triangles a blob, same colours, same rng draws). No visual change.
3. **Ground noise** (`art/shaders/ground.gdshader`, `Meshes.noise_texture`): `vnoise` reads a 256x256 table of random
   bytes with one bilinear fetch (nudged to the same smoothstep curve) instead of four sin-hashes and three mixes.
   Same kind of noise, different random values (and it repeats every 256 cells, which at these scales is many tiles);
   the grass looks the same in the bench shots. Only Medium/High run that code.
4. **Medium shadow map 2048** (`SkyAndLight.shadow_size_for`, set in `apply_quality`). Shadows were the biggest single
   cost left on Medium (2 ms; geometry was a small part of it, the fill was most). At 2048 the lamp post's shadow
   is a touch softer; I compared the pair at full size and could only tell from the lamp's head. High keeps 4096.

## What I looked at and left alone
- **Post pass.** At 2560x1440 the whole pass costs about 6 fps on High, but only 2 of those are the 13-tap blur; the
  rest is the screen copy and a full-screen pass, which the old pass paid too. A mipmap version (the Compatibility
  renderer does build a Gaussian mip chain for `filter_linear_mipmap` screen textures: it worked and looked a little
  smoother) cost the same as the 13 taps, so I kept the render session's shader unchanged.
- **MSAA** stays 4x on High and 2x on Medium; **trees' own triangles** beyond the blob fix, and wall/roof detail, were
  not worth it once culling worked (oak shadows off entirely only gained 2 fps on Medium).
- Foliage is `cull_disabled`; trees could use a cull-back copy, but every caller sets uniforms on `Meshes.foliage`, so a
  second material is fiddly for a small gain.

## Tests
- New `tests/world/test_w59_perf.gd` (5): Macclesfield's oaks are in squares, each a square in size, with every tree
  kept and each square's xforms; light props stay one MultiMesh; a blob has 36 triangles and none of zero area; the
  shadow map size by quality; the ground has its noise table.
- Fragments run: test_w59_perf, test_w59_world, test_world_graphics, test_w59, test_signage, test_visual_qa,
  test_dressing, test_keeper_venues; validator 0 errors. Full suite and playtest not run (integrator's).
- `tools/dev/tri_count.gd -- <zone>`: triangles per prop kind for a zone, headless.

## Screens
Bench shots only (no `tools/shot.sh` launches). `docs/screens/w59/perf-high-before.png` (int-w59) and
`perf-high-after.png` (final), High at 2560x1440 scaled to 1280: the same picture, people mid-walk aside.
