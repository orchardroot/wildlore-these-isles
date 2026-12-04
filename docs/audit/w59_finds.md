# Wave 59 finds: detecting, fossils and a museum that fills up

Session `w59-finds`. New: `core/finds.gd`, `data/finds.json`, `story/finds_run.gd`, `ui/finds_screen.gd` (the dig),
`ui/museum_screen.gd` (the galleries), `ui/finds_art.gd` (drawings of finds), `data/dialogue/finds.json`,
`tests/core/test_finds.gd`, `tools/zones/w59_finds.py` + `w59_finds_spots.gd` (placing the locals).

## What exists that this builds on

- Poole's fossil hunter (`landsky_fossil_hunter`, script `landsky_anning`, part of Land and Sky) already told a short
  Mary Anning story and said she was off to Lyme Regis. Her script now tells it the first time (flag unchanged) and
  then offers the trips to Charmouth and Compton Bay; "Tell me about Mary Anning" gives the longer version.
- The Potteries Museum (`stoke_museum`) already has the Staffordshire Hoard quest. The Finds Liaison Officer stands
  in the same room, and the Leekfrith torcs (really in that museum) are what the Roaches hoard card tells.
- `fossil_curator` (Thurso) and the Pannett Park curator (Whitby) are untouched: their lines still stand.

## Where a player meets it

| kind | site | zone (local stands at) | notes |
|---|---|---|---|
| detect, hoard | Roaches torcs (Iron Age gold) | the_roaches (27,3) | Leekfrith, real 2016 torcs on the card |
| detect, hoard | Fen Edge silver (late Roman) | the_fens (39,56) | Mildenhall 1942, Hoxne 1992 on the card |
| detect, hoard | Wolds silver (Viking) | yorkshire_wolds (4,26) | Cuerdale 1840, Vale of York 2007 on the card |
| detect, hoard | Downs bronze hoard (Bronze Age) | south_downs (28,3) | prehistoric base metal groups are Treasure |
| detect | Galloway (Scots law) | galloway (30,48) | Galloway Hoard named in the intro; Treasure Trove Unit |
| detect | Kent, Cotswolds, Broads, Somerset | kent_downs (3,17), cotswolds (3,29), the_broads (3,33), somerset_levels (38,3) | ploughed fields |
| detect (beach) | Sefton, Northumberland, Gower | sefton_coast (14,100), northumberland_coast (55,4), gower (80,4) | the tide comes in |
| fossil (trip) | Charmouth, Compton Bay | poole, the existing fossil hunter (30,26) | Mary Anning |
| fossil | Whitby | whitby (8,8) | nodules: Hildoceras, Dactylioceras, jet |
| fossil (trip) | Hunstanton | norwich (3,45) | belemnites, chalk urchins |
| fossil (trip) | Kilve | somerset_levels (20,3) | the giant ammonites are photographed, not taken |
| fossil | Glamorgan coast | glamorgan_coast (12,24) | Gryphaea, Lias ammonites |
| fossil | Staffin / Duntulm | trotternish (38,5) | footprints photographed only |
| museum | Finds Liaison Officer | stoke_museum (8,4) | report Treasure, give finds, walk the galleries |

Spots were chosen by `w59_finds_spots.gd`: reachable on foot from the spawn, on the right ground, all eight tiles
round them free, so a standing NPC can't block a way through. The validator (`Finds.problems`) checks every site has a
local whose script runs it and the museum has the officer.

## How it plays

- **Detecting** (`finds:detect:<site>`): sweep the coil with the direction keys over a ploughed field (furrows,
  flints) or a beach. Synthesised beeps speed up and get louder near metal; the tone is a grunt for iron, a middle note
  for foil, ring-pulls, lead and gold, a high note for copper and silver, and the number (VDI) bounces more for a deep
  target. Gold and ring-pulls overlap on purpose, as on a real machine. Confirm digs: miss the spot and you lose three
  seconds filling in an empty hole. In the hole, Down is the spade (fast) and Confirm the trowel (slow); a pinpointer
  sings louder as you near the find, and a spade stroke through it nicks it (65%, 35% on easier games). The light
  goes (100 s, 140 easy), or on a beach the tide rises up the field and takes whatever it covers.
- **Fossils** (`finds:fossil:<site>`): walk the foreshore. Nodules (most empty, as in life; a fossil often shows a
  keel) are split by turning the chisel to the seam and striking as the power swings: too soft taps, off the seam only
  cracks, the sweet band opens it like a book, the red zone shatters it (a damaged find). The cliff foot is richer
  and now and then rumbles: a second and a half to step out, or the day ends. The tide climbs from the bottom.
- Three sweeps per site per real week (`visits_per_week`), counted per site.
- **Hoards** come up one piece per visit in order (4 or 5 pieces), always the deepest target. When complete they
  are reported to the Finds Liaison Officer: inquest, valuation, the museum buys it, the reward is split with the
  landowner (Scots law would pay the finder all; no Scottish hoard is in, but the rule and its test are). Nicked
  pieces take 10% each off the valuation. Two lone Treasure finds (a gold posy ring, a silver ring brooch) go the same
  way.
- **The museum**: seven rooms (Deep Time, Before Rome, Roman Britain, Saxons and Vikings, Medieval, Tudors to
  Georgians, Things in Fields), 51 cases in all including a double case for each of the four hoards. Give one of each kind; a case
  lights with a drawing of the object and a card (name, date, one good fact). A damaged gift shows a crack.
- **Rewards**: a small thank-you per gift (1 to 60), the finder's share of each hoard and lone Treasure find, and
  seven keepsakes for the home shelf (one per hoard, first gift, ten gifts, five fossils), through `HomeExtras`.

## Facts

Checked against sources during the session: Leekfrith torcs (Dec 2016, Hambleton and Kania, Potteries Museum), the
Galloway Hoard (2014, Balmaghie, about 100 objects, Scots law pays the finder), Hoxne (1992, Eric Lawes, a lost
hammer, 14,865 coins, £1.75 million shared with the farmer), Mildenhall (1942, ploughing at West Row), Cuerdale
(1840, Ribble bank, about 8,600 items, about 40 kg), Vale of York (2007, David and Andrew Whelan, 617 coins), the
Treasure Act (14 days to report, reward shared with the landowner), Duntulm sauropod tracks (described 2015, about
170 million years old), Mary Anning (1811 ichthyosaur with Joseph, 1823 plesiosaur, 1828 pterosaur, coprolites, the
Geological Society). Where a figure was not confirmed it was left out (no Vale of York price, no Galloway price).
Deliberately vague where unsure: "Norfolk reports more finds than almost anywhere"; Staffin ammonites are not named.
The prehistoric base-metal rule is given as "since 2003" (the 2002 Designation Order); worth a second look.

## Tests and checks

- `tools/test.sh test_finds`: 23 passed, 0 failed
- `tools/test.sh test_economy`: 8 passed, 0 failed
- `tools/test.sh home_extras`: 9 passed, 0 failed (the souvenir-table test now accepts a finds keepsake)
- `tools/test.sh all_scripts_parse`: 1 passed. `tools/test.sh test_story`: 4 passed. Validator 0 errors on every run.
- Shared-file fix: `StoryValidator` now reads an NPC's `script_file` when checking its script exists, as
  `world/npc.gd` already does at run time (no zone file used `script_file` before this).

## Economy sim (`tools/dev/economy_sim.gd -- 20`)

Daily earnings are unchanged (finds pay nothing daily). The once-only lumps go from 51,840 to 57,109 (+5,269: every
gift's thank-you, 50% of each hoard's valuation and of the two lone Treasure finds; `Finds.money_total()`).

| strategy | cash d90 before | after | cash d360 before | after |
|---|---|---|---|---|
| dailies | 19,408 | 22,927 | 12,641 | 19,245 |
| deed_rush | 59,154 | 81,989 | 2,448,407 | 2,525,011 |
| trader | 59,317 | 64,586 | 377,841 | 382,806 |
| cook | 26,598 | 32,467 | 142,795 | 147,903 |
| casino | 29,635 | 23,559 | 66,858 | 28,841 |
| everything | 89,404 | 95,496 | 2,886,241 | 2,892,212 |

The casino line falls because the extra lump lets the sim's casino player afford its tenth lease (9 leases before, 10
after, `lease_all` day 125 to 286 in the averages): spending, not lost income. Firsts are within a few days of before.

## Screenshots

Two, both through `tools/shot.sh` with `--menu`: `docs/screens/w59/finds_detect.png` (`finds:dev`, a sweep
over iron with two finds in the bag) and `docs/screens/w59/finds_museum.png` (`museum:dev`, Things in Fields with
four cases lit). After the museum shot the find drawings in the cases were scaled up (they were small); not re-shot.

## Left and risky for the integrator

- Shared files touched (small, additive): `story/commands.gd` (three commands), `data_api/story_validator.gd` (command
  list, a site check, the `script_file` fix), `core/scene_router.gd` (two menus), `core/home_extras.gd` (keepsakes),
  `core/economy_sim.gd` (one lump line), `tools/validate.gd` (one line), 18 zone files (one NPC each, appended as
  text) and `data/dialogue/poole.json` (the fossil hunter wrapped in an `if`). The summits session also adds a
  keepsake to `home_extras.gd`: expect a one-line merge next to mine.
- The galleries are a screen, not props in the museum zone: cases do not appear in the 3D room. A later pass could
  add `show_if` display cases to `stoke_museum`.
- Detector beeps are generated `AudioStreamWAV`s played through `Audio.play_stream` at sound-effect volume.
- Not played end to end in a real save: the story commands are covered by the validator and the rules by tests; the
  integrator's playtest will walk past the locals but not run the minigame.
- Content area: the dig stage is 1184x440 plus two lines of text; at Largest text the label may squeeze.
