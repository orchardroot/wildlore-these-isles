# Wave 59, critic: finds and summits as a player and a fact-checker

Read-only pass over the code and data on `int-w59` (no Godot, no tests, no screenshots: the GPU was being benchmarked).
Read `core/finds.gd`, `story/finds_run.gd`, the dig and museum screens' strings, `data/finds.json`, the finds lines in
`poole.json`, `the_roaches.json`, `stoke_museum.json` and the 18 zones; `core/summits.gd`, `data/summits.json`, the
summit card and Almanac tab strings, and Morag in `fw_nevisinn`. Every hoard story, museum card, law text, Anning line,
height, list and summit fact was read against what I know; where I could not be sure it is marked **check** below,
not asserted.

## Text fixed in this branch (20 string edits, JSON re-parsed, no logic touched)
1. `data/finds.json` Charmouth intro: "east along the beach towards Lyme". Lyme Regis is **west** of Charmouth (Black
   Ven is between them). Now "west".
2. `data/finds.json` England and Wales law: "two or more old coins together" is only true of gold or silver coins;
   base-metal coins need ten in one find. Now "a group of old coins (two if they're gold or silver, ten if they're
   bronze)".
3. `data/finds.json` Anning line 3 and `data/dialogue/poole.json`: "the first [complete] ichthyosaur anyone had
   seen" overclaims (fragments were known before 1811, and the 1811/12 skeleton was not complete). Both now say it
   set the scientists in London talking. Poole's opening also said "Off to Lyme Regis on the first bus tomorrow" and
   then offered a trip on the spot; now "Off to Charmouth and Lyme Regis on the first bus ... Come along if you like."
4. `data/finds.json` Hunstanton intro now models the code: pick belemnites off the beach, leave the protected cliff
   face be (Hunstanton Cliffs are an SSSI).
5. `data/finds.json` Staffin intro said "on this coast you hunt with a camera", but the site also gives loose
   belemnites to keep. Now adds "A loose belemnite on the shingle is another matter."
6. `data/finds.json` pre-decimal penny: "twelve pennies to the shilling became a hundred new pence to the pound"
   compared two different things. Now "two hundred and forty old pennies to the pound became a hundred new pence".
7. `data/finds.json` musket ball: a round one is as likely dropped as missed; Elizabeth I sixpence dated "1561 to
   1602" (was "1560s to 1600"); "La Tene" is now "La Tène" (the font already draws ô, â and ó elsewhere).
8. `data/summits.json` Arthur's Seat: seventeen coffins were found but only eight survive; "They are in the National
   Museum" now says the eight that survive are.
9. `data/summits.json` Corn Du: "Walkers use the obelisk to find their way in mist" was unsourced. Now the true and
   better-known part: he was found high on the ridge where the obelisk stands, and nobody worked out how a boy that
   small climbed so far alone.
10. `data/summits.json` Nine Standards Rigg area: the summit is in Cumbria, not on the county line. Now "The Pennines,
    above Kirkby Stephen, Cumbria".
11. `story/finds_run.gd` (three strings): the first hoard piece always said "Gold doesn't just lie about on its own",
    including for the Roman spoon, the Viking ingot and the Bronze Age axe; now "Nobody drops a thing like that on its
    own". "Weeks pass" before the inquest is now "Months pass" (real Treasure cases take months to years). "Split with
    the landowner, as the law says" is the Code of Practice, not the Act; now "half each, as is usual".
12. Nudges (see item 3 below): `data/zones/goyt_valley.json` + its generator `tools/zones/england_north.py`, the
    Shining Tor sign now ends "Touch the trig pillar on top and the hill is bagged." `data/dialogue/the_roaches.json`,
    the old Staffordshire Hoard detectorist now points to "the club up the top end" (the new finds local) and to the
    finds officer at the Potteries Museum, in both of his states.

## Findings, ranked (what a player hits, file, fix, size)

1. **A Scottish lone Treasure find is sent to an English coroner.** `posy_ring` and `silver_brooch` have no `sites`,
   only `where: plough`, so they can come up at Galloway. `_settle` then says "Scots law: we report all of it to the
   Treasure Trove Unit" and, two lines later, "That's Treasure ... has to go to the coroner within 14 days. Take it to
   the Finds Liaison Officer at the Potteries Museum", and `Finds.report` pays it out as `"ew"` (half to the
   landowner). Scotland has no coroners and no landowner share. Fix: in `Finds.record`, tag the treasure entry with
   the site's law (or simply skip `treasure` finds at `law: scot` sites by giving both rings `"sites"` excluding
   galloway); in `_settle` pick the Scots line when `law_for_site(sid) == "scot"`. One function and one test. S.
2. **Two NPCs called "Detectorist" stand in the Roaches**, the old Hoard-quest one (`roaches_detectorist`, 9,12) and
   the new club one (`finds_roaches`, 27,3). The Potteries quest says "find the detectorist", and a player who talks
   to the old one gets no sweep. The pointer line above helps; better to rename the new one "Club Detectorist" in
   `data/zones/the_roaches.json` (name) and `data/finds.json` `sites.roaches.who`, and its zone generator
   `tools/zones/w59_finds.py`. S.
3. **How a player finds out either feature exists.** Finds: 18 locals stand in zones with no rumour, board or
   Journal line; the only early lead is the Staffordshire Hoard quest's detectorist (now pointing up the lane) and
   Poole's fossil hunter. Summits: the Almanac page only sprouts after the first hill, and Morag is in Fort William,
   far off the main road. Fix: one `Rumours` or Wireless line each ("the detectorists' club is out below the Roaches";
   "there's a trig pillar on Shining Tor, and a woman in Fort William who keeps count"), and an Intros card the first
   time a summit marker comes on screen ("Touch it to bag the hill"). Shining Tor, a short walk from Macclesfield, is
   the natural first hill: its sign now says so. S.
4. **The first sweep drops you into a lot at once**: coil, tone by metal, a jumpy number, pinpointer, spade vs trowel,
   light timer, three-second penalty for an empty hole, and (on a beach) a tide. The rules are all in "How does it
   work?", but that is an optional menu item after "Want a go with my spare?". Fix: in `FindsRun.detect`, play the
   two "How does it work?" lines automatically before the first sweep at any site (a flag `fnd_howto`), and the same
   for "How do I split one?" before the first fossil trip. S.
5. **Second copies of lone Treasure.** `Finds.report` for a second posy ring pays a quarter "(the museum has one, it
   goes back to you to sell on)", but the dialogue still says "the Potteries Museum raises the money to buy it" and
   "It'll go in the cases". Fix: a second-copy branch in `_report` ("The museum has one already. It's disclaimed and
   comes back to you: a dealer gives you %s."). S.
6. **The Potteries Museum buys everything.** A Roman fen hoard or Viking Wolds silver would in life go to a museum
   near the find (Ipswich, Cambridge, the Yorkshire Museum, or the British Museum). Fine as a game convention, but
   one line in `_report` for non-Staffordshire hoards would keep it honest: "It'll go on loan to the Yorkshire Museum
   one day, but the Potteries got there first." S.
7. **Summit facts worth a second look (check, not known wrong):**
   - Pen y Fan: "The cist now holds a National Trust sign". I could not confirm what sits in the cist now. If unsure,
     end at "with a stone cist in the middle".
   - Slieve Donard: "the highest known [passage tomb] in Britain and Ireland" (I believe the claim is made for Ireland;
     check the wider one) and "Dublin Bay to the south" from the top.
   - Errigal: "In 2009 it was voted Ireland's most iconic mountain": check the year and the poll.
   - Scafell Pike: "a summit cairn over three metres high", and the Cheviot in the view.
   - Yr Wyddfa: the toposcope "names a hundred places", and Slieve Donard (about 170 km) in the view.
   - Ben Nevis: "about 350 million years ago" (the volcanic complex is usually put in the Devonian, which ends 359
     million years ago; "about 400" may be closer), and the Model T taking "one [day] to come down".
   - Ben Lomond: designated 1995, "opened on Armistice Day 1997": check the 1997 date.
   - Long Mynd: Amy Johnson a member "from 1937 to 1939".
   - The Roaches: Snowdon "on the very best days", and wallabies "in the 1930s" (usually given as 1939 or the
     wartime release from Swythamley).
   - Ditchling Beacon: which sides the ramparts show on, and the 5.5 hectares.
8. **List memberships.** All the ones in the data hold (Munro, Wainwright, Hewitt, Welsh 3000s, county tops), and
   Tryfan's 917 m converts to 3,009 ft, so it really is over 3,000 feet. Two arguable gaps: Ben Lomond is also the
   county top of historic Stirlingshire, and most of these hills are **Marilyns** (150 m of drop all round; check
   each, Corn Du and Eildon Mid Hill are likely not), a list the prompt named that the game does not track. Fix: add `marilyns` to `lists` with the ones that are (a `check` per hill in the
   data comment). S.
9. **Kilve is a trip from the Somerset Levels** and Hunstanton a trip from Norwich: fine, but the site `place` text
   does not say "a trip" the way Poole's does. Fix: "Go to" already shows in the menu; add the bus or the car to the
   intro ("It's an hour on the bus to Kilve..."). S.
10. **Chalk urchin "about 90 million years old"** at Hunstanton: the white chalk there is low in the Chalk
    (Cenomanian, about 94 to 100 million). Fix: "about 95 million years old". Check. S.
11. **Long lines.** The hoard `story` fields run to 380 to 470 characters (Fen silver, Wolds silver) and Anning line 6
    is about 300; they page, nothing is cut, but they are three presses each. Fix: split each story into two `say`s
    in data (the `story` could be an array). S.

Smaller: "Stone Stone" reads as a typo in the Fell-scramble refusal unless you already know the badge (it is the
game's real name; maybe "the Stone Stone badge"). Morag's script is one line plus the hook; when she has nothing to
say beyond the score she could tell one hill story. The museum's empty hoard case says "RESERVED", nicely, but no
case tells you where the hoard is (e.g. "Somewhere below the Roaches"), which would be a second nudge.

## Facts that hold (checked from knowledge, not re-sourced)
- Treasure Act 1996 covers England, Wales and Northern Ireland; 14 days to report; reward normally split 50/50 with
  the landowner under the Code of Practice. The Treasure (Designation) Order 2002 came into force on 1 January 2003 and
  added prehistoric base-metal assemblages (two or more objects, not coins) and single prehistoric objects with any
  gold or silver: "since 2003" is right. Single coins are not Treasure; gold rings over 300 years old are.
- Scots law: all archaeological finds reported to the Treasure Trove Unit; the Crown (the King's and Lord Treasurer's
  Remembrancer) may claim; the ex gratia reward goes to the finder, the landowner has no share; unclaimed finds go back
  to the finder.
- Leekfrith torcs (Dec 2016, Hambleton and Kania, three neck torcs and a bracelet, about 400 to 250 BC, Potteries
  Museum); Mildenhall (Gordon Butcher, West Row, great dish over 8 kg); Hoxne (1992, Eric Lawes, lost hammer, 14,865
  coins, £1.75 million shared, the hammer in the BM); Cuerdale (1840, Ribble bank, about 8,600 items, 40 kg); Vale of
  York (2007, the Whelans, 617 coins and a silver-gilt cup, Yorkshire Museum and BM); Galloway (2014, Balmaghie, over
  100 objects); Trewhiddle 1774; Constantine at York 306; decimal day 15 February 1971; Matchbox 1953; William Britain
  hollow-casting 1893; cartwheel penny 1797 at Soho; Edward I's 1279 recoinage.
- Mary Anning: born 1799; the lightning in 1800 that killed three women; father Richard died 1810 leaving debts;
  Joseph's skull 1811, Mary's skeleton 1812; plesiosaur 1823 and Cuvier's doubt and retraction; Dimorphodon 1828,
  the first pterosaur outside Germany; coprolites, named by Buckland in 1829; Tray killed in 1833; died 1847; the
  Geological Society admitted women in 1919; the statue in Lyme in 2022 after Evie Swire's campaign.
- Fossil sites: Charmouth/Lyme (collecting from the beach encouraged under the West Dorset code), Whitby (loose
  nodules on the scars), Isle of Wight (loose material, prints left), Kilve (SSSI, nothing taken from the ledges),
  Glamorgan Lias, Staffin and Duntulm (prints protected, photograph only; Duntulm sauropods described 2015, about
  170 million years). The text models the code at each.
- Summits: every height in metres is the current OS/OSi figure (Ben Nevis 1,345 since 2016, Cairn Gorm 1,245, Tryfan
  917); feet are computed (`FEET_PER_METRE`) and come out right. Munros 282, Wainwrights 214, Welsh 3000s 15; Cairn
  Gorm 173 mph on 20 March 1986; Snowdon railway 1896; Leconfield 1919; Towneley and Power 1661 and Boyle 1662; George
  Fox 1652; Carrauntoohil's cross 1976; Trimontium; the first trig pillar at Cold Ashby on 18 April 1936; Kendal Mint
  Cake on Everest 1953.

## Style
No em-dashes or en-dashes in any player string in these files (both validators also check). UK English throughout;
"meter" is correct for the instrument. Warm and wry in the right places ("Mum uses it for jam, which is very late
Roman of her"). Nothing needs a 16+ rating, and nothing breaks it.

Not checked: anything that needs the game running (the feel of the dig and the chisel, the card layout, how the
museum cases draw).

## Fixes (branch `w59-critfix`)

1. **Scots law all the way.** `Finds.record(data, found, site_id)` tags a lone Treasure find with its site's law
   (`fnd_trss_<find>` for Scotland, absent = the old English path, so saves are safe). At Galloway the detectorist
   says it goes to the Treasure Trove Unit, not a coroner, and reports it on the spot: the Crown claims it, the
   Scottish Archaeological Finds Allocation Panel gives it to National Museums Scotland, the reward is all the
   finder's and the landowner has no share. A Scottish copy never lights the Potteries' case. The posy ring and
   brooch cards no longer say "goes to the coroner" (law-neutral "report it"). The (hypothetical) Scottish hoard line
   is branched too. Test: `test_a_lone_treasure_find_in_scotland_follows_scots_law`.
2. **"Club Detectorist"** in `the_roaches.json`, `data/finds.json` `sites.roaches.who`, `data/dialogue/finds.json` and
   the generator `tools/zones/w59_finds.py`.
3. **Discovery.** The wireless (Today's Walk, `data/daily.json` `radio.notices`, `TodaysWalk.notice_line`) reads one
   notice a day: the detectorists' club below the Roaches and Poole's Charmouth bus, or Morag keeping the book in Fort
   William with Shining Tor as a first hill. Each stops once you have had a sweep or fossil trip / bagged a hill.
   The legend Rumours and Keeper gossip are creature-specific, so the wireless was the fitting channel. New Intros
   card `summit` ("A trig pillar or cairn marks the top of a real hill...") the first time a marker is within four
   tiles (`Intros.summit_card`, called from `SenseCue._meeting` like the plaque card; Hints off or a veteran save: none).
4. **How-to plays once.** The first sweep (`fnd_howto`) and first fossil trip (`fnd_howto_fossil`) play the two
   explanation lines before the minigame; the menu items stay.
5. **Second copy of lone Treasure**: "declares it Treasure, but the Potteries Museum has one already and lets it go.
   It comes back to you, and a dealer gives £x", then "You split it with the landowner". No "it'll go in the cases".
   Test: `test_a_second_lone_treasure_find_is_disclaimed_for_a_quarter`.
6. **Hoards to a museum near the find** (`hoards.<id>.museum`): Roaches torcs the Potteries Museum, Fen Edge silver
   Ely Museum, Wolds silver the Yorkshire Museum in York, Downs bronze Barbican House Museum in Lewes. The
   acquisition text names it; for the three away from Stoke the officer says they are lending a few pieces to the
   galleries here (the Stoke galleries are unchanged).
7. **Summit facts.** Cut or softened: Pen y Fan's cist sign (cut); Slieve Donard's passage-tomb claim (now "two
   prehistoric burial cairns, the Great Cairn and a smaller one") and Dublin Bay (now the Mourne Wall); Errigal's
   2009 vote (cut); Scafell Pike's three-metre cairn ("a great stone cairn") and the Cheviot (cut); Yr Wyddfa's
   toposcope and Slieve Donard (view now the Wicklow Mountains and the Isle of Man); Ben Nevis "hundreds of millions
   of years ago" and "five days to get up" (no claim about coming down); Ben Lomond's 1997 opening (cut, 1995 kept);
   Amy Johnson "a member in the 1930s"; the Roaches view (Tittesworth Reservoir, Leek, the Cheshire Plain; no
   Snowdon) and wallabies "around the start of the Second World War"; Ditchling's ramparts and area ("its banks
   still show in the turf").
9. Kilve and Hunstanton intros open "A day trip to the coast, this" (Kilve: "out past Bridgwater").
10. Chalk urchin "about 95 million years old": the white chalk at Hunstanton is Cenomanian (about 100.5 to 93.9).
11. Hoard `story` is now a two-line array (each line 200 characters or fewer, `Finds.hoard_story`; the gallery card
    joins them), and Anning's last line is split in two. Tested.

Not done: 8 (Marilyns) and the "Smaller" notes, outside this pass. No Godot shots taken.
