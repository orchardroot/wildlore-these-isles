# Wave 59 summits: hill bagging

## What a player meets

- **A marker on the top of twenty-one real hills**, in zones the game already had: a whitewashed trig pillar, a
  cairn, Tryfan's two stones or Carrauntoohil's steel cross. Face it and press confirm to bag the hill.
- **The summit card** at the top of the screen (ui/summit_card.gd): the name and its other name, the height in metres
  and feet, where it is, the lists it counts for, and BAGGED the first time. The lines below it give the real view if
  the day is clear (`clear` or `sunshine`), a weather line if it is wet, windy or frosty, and always one true thing
  about the hill. Then "Bagged. That's 4 of 21. It counts for the Munros." and any title earned.
- **The clag and the compass**: in fog you get a two-way choice, "Map, then red in the shed" or "Follow your nose".
  Either way you get down; the right one is remembered (`summit_compass`).
- **Three tops want Fell-scramble** (the Stone Stone, Keeper Eluned in Llanberis): Yr Wyddfa (the map already puts its
  summit behind scree), Tryfan (every route to Adam and Eve is a scramble) and the Stiperstones (the trig point sits on
  Manstone Rock itself). Without it you are told so, by name, and nothing is bagged.
- **Titles with keepsakes for Mum's shelf** (HomeExtras): 3 Hill Bagger (enamel summit badge), 8 Peak Bagger (hazel
  walking stick), 14 Summiteer (Kendal Mint Cake tin), 21 Compleatist (model trig pillar).
- **The Almanac's Summits page** (sprouts with the first hill): the tick list with a star per hill bagged, the title and
  the next one, tallies for the classic lists (Munros, Wainwrights, Hewitts, Welsh 3000s, county tops, each "x of y
  here", with the real list's size where it has one), and the focused hill's card. The fact and view stay hidden until
  you have bagged it and had the view.
- **Morag, the Summit regular**, sits in the Nevis Inn in Fort William (new NPC in `fw_nevisinn`). She keeps the book:
  your count, your title, how many to the next, and one hill you have not done yet.

## The hills

| Hill | Zone | Marker at | Height | Lists | Needs |
|---|---|---|---|---|---|
| Yr Wyddfa (Snowdon) | yr_wyddfa | 37,12 | 1,085 | Welsh 3000s, Hewitts, county top | Fell-scramble |
| Tryfan | ogwen | 53,31 | 917 | Welsh 3000s, Hewitts | Fell-scramble |
| Pen y Fan | beacons | 44,14 | 886 | Hewitts, county top | |
| Corn Du | beacons | 34,16 | 873 | | |
| Scafell Pike | lake_district | 12,16 | 978 | Wainwrights, Hewitts, county top | |
| Cairn Gorm | cairngorms | 41,19 | 1,245 | Munros | |
| Ben Nevis | fort_william | 16,7 | 1,345 | Munros, county top | |
| Slieve Donard | mournes | 52,16 | 850 | Hewitts, county top | |
| Errigal | glenveagh | 13,11 | 751 | Hewitts, county top | |
| Ben Lomond | loch_lomond | 58,4 | 974 | Munros | |
| Pendle Hill | pendle_hill | 33,8 | 557 | | |
| The Roaches | the_roaches | 55,26 | 505 | | |
| Shining Tor | goyt_valley | 50,11 | 559 | county top (Cheshire) | |
| Ditchling Beacon | south_downs | 34,22 | 248 | county top (East Sussex) | |
| Arthur's Seat | edinburgh | 57,52 | 251 | | |
| Nine Standards Rigg | swaledale | 22,6 | 662 | Hewitts | |
| Carrauntoohil | ring_of_kerry | 49,37 | 1,038 | Hewitts, county top | |
| Benbaun | connemara | 14,12 | 729 | Hewitts, county top | |
| Stiperstones (Manstone Rock) | shropshire_hills | 9,33 | 536 | | Fell-scramble |
| Long Mynd (Pole Bank) | shropshire_hills | 47,25 | 516 | | |
| Eildon Hill (Mid Hill) | scottish_borders | 42,44 | 422 | | |

## How the tops were chosen

A headless script (not committed) loaded every outdoor zone, worked out what is reachable from the arrival tile with
no field moves, with Fell-scramble only and with every move, and printed each candidate's high ground beside its signs.
A hill went in only where the zone already names it (a sign or plaque) and its high ground is in the zone; each marker
sits on or beside that high ground, next to a tile you can already reach. Left out: Ben Macdui (the sign is by the
bothy, not the top), Bidean nam Bian and Glencoe, Benbulben and the Cuillin (their tops are not reachable on any
ability), Skiddaw (seen from Keswick, not in it), the Merrick, Lugnaquilla, the Clisham and Cadair Idris (no zone has
them). Pen yr Ole Wen is signed in `ogwen` but only at the zone's low northern edge, so it was left out too.

`Summits.problems` (in the validator) checks every marker: real zone, in bounds, not on the arrival tile, a warp, a
sign, a resident or a prop, not on a poi or field-spot tile, cutting off no tile you could reach before, and with a
reachable, standable tile beside it (with the hill's `needs` move, if any).

## Facts

Heights, views and facts were checked against Wikipedia's pages for each hill (and Richard Towneley's, and the
Ordnance Survey trig pillar page) on 2026-12-04. Where a page did not confirm something (Snowdon's trig point,
Scafell Pike's, Errigal's twin tops, a Ditchling memorial, a Long Mynd toposcope) it was left out of the text. The
Cairn Gorm gust is the official 173 mph of 20 March 1986, not the unverified 2008 figure.

## Code

New: `core/summits.gd` (pure), `data/summits.json`, `world/summit_scene.gd` (meshes and the interaction),
`ui/summit_card.gd`, `ui/summits_tab.gd`, `tests/core/test_summits.gd`.
Small additive edits: `core/almanac.gd` (the page), `ui/almanac_screen.gd` (opens the tab), `core/home_extras.gd`
(keepsakes on the shelf), `story/script_hooks.gd` (Morag's hook), `world/overworld.gd` (dress and interact, one line
each), `tools/validate.gd` (one line), `data/zones/fw_nevisinn.json` and `data/dialogue/fw_nevisinn.json` (Morag).

Saves: flags only (`summit_<id>` = date bagged, `summit_view_<id>`, `summit_compass`, `summit_titles`). An old save
has bagged nothing, and the page simply has not sprouted.

## Tests run

Fragments only, as the house rules ask (each run also runs the validator):

- `tools/test.sh test_summits`: 14 passed, 0 failed, validate 0 errors. Covers the data and every marker's placement
  (and that a bad placement is caught), bagging once with the date, list tallies, metres and feet, the view only on a
  clear day, the compass, the Fell-scramble tops, titles announced once, keepsakes unlocking on the shelf, the Almanac
  page sprouting, the Almanac card hiding the fact until bagged, Morag's score, and an old save round trip.
- `test_almanac` 11/0, `test_layout_fit` 4/0, `test_w57_champions` 23/0, all validate 0 errors.
- `test_home_extras` failed 4 on the first run (its souvenir-table check knew only towns, projects and League titles);
  extended to accept a hill-bagging title, then 9 passed, 0 failed.

Screenshots: two taken with `tools/shot.sh` (`--boot=yr_wyddfa@37,13` and `--boot=ogwen@53,32`, clear, 7 s delay).
Both caught the title screen: 7 s was too short for the boot. They were deleted, not committed, and no more were taken
(this session's cap was two). **Nobody has yet seen the markers or the summit card in the game.** Worth one shot with
a 30 s delay, e.g. `tools/shot.sh x.png 30 --boot=yr_wyddfa@37,13 --clock=12:00 --weather=clear`.

## Left, and risky for the integrator

- The world session owns `zone_builder.gd` and the ground; markers are placed with `ZoneBuilder.ground_y`, so if
  ground heights change they follow. If any of the 21 zones' rows change under the markers, the validator will say so.
- `world/overworld.gd`, `core/almanac.gd`, `core/home_extras.gd` and `story/script_hooks.gd` each got a line or two
  next to the wave 57 lines; a merge with another session editing the same spot is a trivial conflict.
- Ben Lomond's marker sits on a scree tile (58,4) at the end of the summit path, touched from the path below it: the
  only free tile beside the summit sign that blocks nothing.
- Unseen in game (see above): the marker meshes' sizes and the card's layout are by reckoning, not by eye.
- Not done: a map mark for summits, and Morag is not a Regular (no gifts or letters); she only keeps score.
