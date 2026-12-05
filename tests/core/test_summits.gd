extends TestCase
## Wave 59, hill bagging (core/summits.gd): real hills with a marker on top, bagged by touching it; the clear-day
## view, the clag compass, the tops that want Fell-scramble, titles and keepsakes, the Summit regular, and old saves.

func _zones() -> Dictionary:
	var zones := {}
	for h in Summits.all():
		zones[str(h.zone)] = ZoneData.load_id(str(h.zone))
	return zones

func test_the_data_is_sound_and_every_marker_stands_where_you_can_reach_it() -> void:
	var errs := Summits.problems(_zones())
	assert_eq(errs, [], "\n".join(errs))
	assert_true(Summits.total() >= 15, "a proper tick list")

func test_a_marker_that_cuts_the_path_or_floats_out_of_reach_is_caught() -> void:
	var z := ZoneData.load_id("fort_william")
	var h: Dictionary = Summits.get_hill("ben_nevis").duplicate(true)
	h.at = [16, 10]   # in the middle of the pony track: the top would be cut off
	assert_true(Summits.placement_problems(z, h).any(func(e): return "cut off" in e))
	h.at = [10, 4]    # up in the cliffs, nowhere to stand beside it
	assert_true(Summits.placement_problems(z, h).any(func(e): return "no tile beside it" in e))

func test_bagging_counts_once_and_keeps_the_date() -> void:
	var d := GameStateData.new()
	assert_false(Summits.bagged(d, "pendle_hill"))
	assert_true(Summits.bag(d, "pendle_hill", "2026-12-04"))
	assert_false(Summits.bag(d, "pendle_hill", "2026-12-05"), "a second touch is not a second hill")
	assert_eq(Summits.bagged_date(d, "pendle_hill"), "2026-12-04")
	assert_eq(Summits.bagged_count(d), 1)
	assert_false(Summits.bag(d, "not_a_hill", "2026-12-04"))
	assert_eq(Summits.bag_line(d, Summits.get_hill("pendle_hill")), "Bagged. That's 1 of %d." % Summits.total())

func test_lists_tally_only_what_is_bagged() -> void:
	var d := GameStateData.new()
	Summits.bag(d, "ben_nevis", "2026-12-04")
	Summits.bag(d, "scafell_pike", "2026-12-04")
	assert_eq(Summits.list_tally(d, "munros").x, 1)
	assert_eq(Summits.list_tally(d, "wainwrights"), Vector2i(1, 1))
	assert_eq(Summits.list_tally(d, "county_tops").x, 2)
	assert_true(Summits.bag_line(d, Summits.get_hill("ben_nevis")).contains("Munros"))

func test_heights_in_metres_and_feet() -> void:
	assert_eq(Summits.height_text(Summits.get_hill("ben_nevis")), "1,345 m (4,413 ft)")
	assert_eq(Summits.height_text(Summits.get_hill("yr_wyddfa")), "1,085 m (3,560 ft)")
	assert_eq(Summits.height_text(Summits.get_hill("arthurs_seat")), "251 m (823 ft)")

func test_the_view_only_on_a_clear_day() -> void:
	var d := GameStateData.new()
	var h := Summits.get_hill("slieve_donard")
	assert_true(Summits.card_lines(h, "clear")[0].contains("Mourne Wall"))
	assert_false(Summits.card_lines(h, "fog").any(func(l): return "Mourne Wall" in l), "no view in the clag")
	assert_true(Summits.card_lines(h, "gale")[0].contains("cairn"), "the weather line names the marker")
	assert_eq(Summits.card_lines(h, "fog").back(), str(h.fact), "the true thing is always told")
	assert_false(Summits.note_view(d, "slieve_donard", "drizzle"))
	assert_true(Summits.note_view(d, "slieve_donard", "sunshine"))
	assert_false(Summits.note_view(d, "slieve_donard", "clear"), "once")
	assert_eq(Summits.views_count(d), 1)

func test_the_clag_compass() -> void:
	var d := GameStateData.new()
	assert_true(Summits.clag("fog"))
	assert_false(Summits.clag("clear"))
	Summits.compass(d, false)
	assert_false(Summits.compass_done(d), "following your nose does not count")
	assert_true(Summits.compass(d, true).contains("red end of the needle"))
	assert_true(Summits.compass_done(d))

func test_some_tops_want_fell_scramble() -> void:
	var wanting := Summits.all().filter(func(h): return str(h.get("needs", "")) == "fell_scramble")
	assert_true(wanting.size() >= 2, "a few tops want a Stone's field move")
	var tryfan := Summits.get_hill("tryfan")
	assert_false(Summits.can_reach(tryfan, []))
	assert_true(Summits.can_reach(tryfan, ["fell_scramble"]))
	assert_true(Summits.can_reach(Summits.get_hill("pendle_hill"), []))
	assert_true(Summits.needs_line(tryfan).contains("Keeper Eluned"))

func test_titles_come_in_order_and_are_announced_once() -> void:
	var d := GameStateData.new()
	var ids: Array = Summits.all().map(func(h): return str(h.id))
	for i in 2:
		Summits.bag(d, ids[i], "2026-12-04")
	assert_eq(Summits.take_new_titles(d), [])
	Summits.bag(d, ids[2], "2026-12-04")
	var got := Summits.take_new_titles(d)
	assert_eq(got.size(), 1)
	assert_eq(str(got[0].name), "Hill Bagger")
	assert_eq(Summits.take_new_titles(d), [], "announced once")
	assert_true(Summits.title_lines(got)[0].contains("Enamel Summit Badge"))
	for id in ids:
		Summits.bag(d, id, "2026-12-04")
	assert_eq(str(Summits.current_title(d).name), "Compleatist")
	assert_eq(Summits.next_title(d), {})
	assert_eq(Summits.take_new_titles(d).size(), Summits.titles().size() - 1)

func test_keepsakes_reach_the_shelf_at_the_right_count() -> void:
	var d := GameStateData.new()
	var ks := Summits.keepsakes()
	assert_eq(ks.size(), Summits.titles().size())
	for k in ks:
		assert_true(HomeExtras.souvenir(str(k.id)).size() > 0, "%s is on the shelf list" % k.id)
	var ids: Array = Summits.all().map(func(h): return str(h.id))
	assert_false("sm_3" in HomeExtras.unlocked(d))
	for i in 3:
		Summits.bag(d, ids[i], "2026-12-04")
	assert_true("sm_3" in HomeExtras.unlocked(d))
	assert_false("sm_8" in HomeExtras.unlocked(d))

func test_the_almanac_page_sprouts_with_the_first_hill() -> void:
	var d := GameStateData.new()
	assert_false(Almanac.pages(d).any(func(p): return p.id == "summits"))
	Summits.bag(d, "arthurs_seat", "2026-12-04")
	var page: Array = Almanac.pages(d).filter(func(p): return p.id == "summits")
	assert_eq(page.size(), 1)
	assert_eq(str(page[0].blurb), "1 of %d hills bagged" % Summits.total())
	assert_true(Summits.list_lines(d)[0].begins_with("Munros: 0 of"))

func test_the_summit_regular_keeps_score() -> void:
	var d := GameStateData.new()
	var base := [{"do": "say", "who": "Morag", "text": "Evening."}]
	assert_eq(Summits.hook("fw_nevisinn", "nevisinn_host", base, d), base, "only the regular")
	var out := Summits.hook("fw_nevisinn", "summit_regular", base, d)
	assert_true(out.size() > 1)
	assert_true(str(out[1].text).contains("Nothing in the book"))
	Summits.bag(d, "ben_nevis", "2026-12-04")
	var lines := Summits.regular_lines(d)
	assert_true(lines[0].contains("1 of %d" % Summits.total()))
	assert_false(lines.any(func(l): return "Ben Nevis" in l), "she points you at one you have not done")
	var z := ZoneData.load_id("fw_nevisinn")
	assert_true(z.npcs.any(func(n): return str(n.id) == "summit_regular"), "she drinks in the Nevis Inn")

func test_an_old_save_has_bagged_nothing_and_loads() -> void:
	var d := GameStateData.new()
	d.flags = {"trainer_x": true}
	var back := GameStateData.from_dict(d.to_dict(), Dex.load_default())
	assert_eq(Summits.bagged_count(back), 0)
	assert_eq(Summits.titles_announced(back), 0)
	assert_eq(Summits.take_new_titles(back), [])
	Summits.bag(back, "errigal", "2026-12-04")
	var again := GameStateData.from_dict(back.to_dict(), Dex.load_default())
	assert_true(Summits.bagged(again, "errigal"), "a bagged hill survives a save")

func test_the_almanac_card_keeps_the_view_until_you_have_had_it() -> void:
	var d := GameStateData.new()
	var row: Dictionary = Summits.rows(d).filter(func(r): return r.id == "tryfan")[0]
	var lines: Array = SummitsTab.detail_lines(d, row).map(func(l): return str(l[0]))
	assert_false(lines.any(func(l): return "Adam and Eve" in l), "the fact waits for the bag")
	assert_true(lines.any(func(l): return "Fell-scramble" in l))
	Summits.bag(d, "tryfan", "2026-12-04")
	row = Summits.rows(d).filter(func(r): return r.id == "tryfan")[0]
	lines = SummitsTab.detail_lines(d, row).map(func(l): return str(l[0]))
	assert_true(lines.any(func(l): return "Adam and Eve" in l))
	assert_true(lines.any(func(l): return "4 Dec 2026" in l))
	assert_true(lines.any(func(l): return "clear day" in l))
	assert_eq(SummitCard.card_rows(Summits.get_hill("tryfan"), true, false)[0][0], "BAGGED")
