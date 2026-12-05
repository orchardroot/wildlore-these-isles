# Wave 59 perf: paying for Fresh Paint

Branch `w59-perf` (from `int-w59`, all seven wave 59 branches merged). The new look cost too much on the owner's 2013
iMac (GTX 680MX, reported as a 775M under OCLP; Compatibility renderer) at its native 2560x1440 on High.

All numbers are `tools/dev/fps_bench.sh` (uncapped, average of the last 25 s), Macclesfield square at noon, clear:
`--boot=macclesfield@20,12 --clock=12:00 --weather=clear`, unless the row says otherwise. Six other sessions share the
Mac, so a run wobbles by about 2 fps.

## Measurements

| Change | Quality, size | FPS | Draws | Primitives |
|---|---|---|---|---|
| main 5.7.2 (owner's figure) | High 2560x1440 | 77 | 168 | 536k |
| int-w59 (owner's figure) | High 2560x1440 | 53 | 177 | 1.17M |
| int-w59, re-measured here | High 2560x1440 | 56 | 177 | 1.17M |
| 1. props and turf in 12-tile squares | High 2560x1440 | 69 | 205 | 263k |
| experiment: post pass from mipmaps, 4 taps (not kept) | High 2560x1440 | 68 | 205 | 263k |
| experiment: post pass hidden (not kept) | High 2560x1440 | 75 | 204 | 263k |
| 2. blobs without their zero-area pole triangles | High 2560x1440 | 71 | 205 | 217k |
