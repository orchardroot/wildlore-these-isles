extends TestCase
## Finds (wave 59, core/finds.gd): the detector's signal and the dig, splitting nodules, hoards coming up a piece at
## a time, reporting Treasure under the right law, gifts to the museum, the weekly allowance, keepsakes and old saves.

func _data() -> GameStateData:
	return GameStateData.new()

func _field_with(id: String, depth: float) -> Dictionary:
	return {"site": "roaches", "ground": "plough", "w": 20.0, "h": 11.0,
		"targets": [{"id": id, "pos": Vector2(5, 5), "depth": depth, "metal": "gold", "vdi": 45, "dug": false}]}

# ---- the detector

func test_signal_is_loudest_over_the_target_and_fades_with_depth() -> void:
	var f := _field_with("stater", 10.0)
	var over := float(Finds.signal_at(f, Vector2(5, 5)).s)
	var off := float(Finds.signal_at(f, Vector2(5.6, 5)).s)
	assert_true(over > off and off > 0.0, "louder right over it")
	assert_eq(float(Finds.signal_at(f, Vector2(7, 5)).s), 0.0, "silent beyond the coil")
	var deep := float(Finds.signal_at(_field_with("stater", 30.0), Vector2(5, 5)).s)
	assert_true(deep < over, "a deep find is quieter")
	f.targets[0].dug = true
	assert_eq(int(Finds.signal_at(f, Vector2(5, 5)).i), -1, "a dug target is silent")

func test_tones_follow_the_metals() -> void:
	assert_eq(Finds.tone(8), "low", "iron grunts")
	assert_eq(Finds.tone(45), "mid", "gold and ring-pulls share the middle")
	assert_eq(Finds.tone(88), "high", "silver sings")
	var gold: Array = Finds.metal("gold").vdi
	var tab: Array = Finds.metal("tab").vdi
	assert_true(int(gold[0]) <= int(tab[1]) and int(tab[0]) <= int(gold[1]), "gold and ring-pulls overlap, as in life")

func test_field_has_rubbish_finds_and_the_next_hoard_piece() -> void:
	var d := _data()
	var f := Finds.field("roaches", d, Rng.new(4))
	var ids: Array = f.targets.map(func(t): return str(t.id))
	assert_has(ids, "torc_plain", "the first piece of the Roaches hoard is in the field")
	assert_true(ids.any(func(id): return Finds.is_junk(id)), "and some rubbish")
	for t in f.targets:
		assert_true(t.pos.x > 0.0 and t.pos.x < Finds.FIELD.x and t.pos.y > 0.0 and t.pos.y < Finds.FIELD.y, "targets in the field")
	var g := Finds.field("kent", d, Rng.new(4))
	assert_false(g.targets.any(func(t): return Finds.is_hoard_piece(str(t.id))), "no hoard at a site without one")

func test_target_under_needs_the_coil_close() -> void:
	var f := _field_with("stater", 10.0)
	assert_eq(Finds.target_under(f, Vector2(5.2, 5)), 0)
	assert_eq(Finds.target_under(f, Vector2(6.0, 5)), -1, "too far off to dig on it")

# ---- the hole

func test_trowel_always_brings_it_up_clean() -> void:
	var f := _field_with("stater", 10.0)
	var h := Finds.hole(f, 0)
	var r := ""
	for i in 10:
		r = Finds.dig(h, "trowel", Rng.new(i))
		if r != "deeper":
			break
	assert_eq(r, "clean")
	assert_true(float(h.depth) >= 10.0)

func test_spade_through_a_find_can_nick_it_and_is_faster() -> void:
	var struck := 0
	var strokes := 0
	for s in 40:
		var h := Finds.hole(_field_with("stater", 20.0), 0)
		var rng := Rng.new(s + 1)
		var r := "deeper"
		while r == "deeper":
			r = Finds.dig(h, "spade", rng)
			strokes += 1
		if r == "struck":
			struck += 1
	assert_true(struck > 5 and struck < 40, "the spade nicks some, not all (%d of 40)" % struck)
	assert_true(strokes / 40 < int(ceil(20.0 / Finds.TROWEL)), "fewer strokes than the trowel")

func test_easy_spade_nicks_less() -> void:
	var hard := 0
	var easy := 0
	for s in 200:
		var a := Finds.hole(_field_with("stater", 5.0), 0)
		var b := Finds.hole(_field_with("stater", 5.0), 0)
		if Finds.dig(a, "spade", Rng.new(s)) == "struck":
			hard += 1
		if Finds.dig(b, "spade", Rng.new(s), true) == "struck":
			easy += 1
	assert_true(easy < hard)

func test_pinpointer_rises_as_you_near_the_find() -> void:
	var h := Finds.hole(_field_with("stater", 24.0), 0)
	assert_eq(Finds.pinpoint(h), 0.0, "silent at the surface for a deep find")
	h.depth = 20.0
	assert_true(Finds.pinpoint(h) > 0.5)
	assert_eq(Finds.pinpoint({"i": -1, "depth": 5.0, "target": -1.0}), 0.0)

func test_empty_hole_gives_up() -> void:
	var h := {"i": -1, "depth": 0.0, "target": -1.0}
	var r := "deeper"
	var n := 0
	while r == "deeper" and n < 20:
		r = Finds.dig(h, "trowel", Rng.new(1))
		n += 1
	assert_eq(r, "empty")

# ---- the shore

func test_strike_sweet_and_square_splits_hard_shatters_soft_taps() -> void:
	var a := {"crack": 0.0, "done": false}
	assert_eq(Finds.strike(a, 0.0, 0.65), "split", "a good square blow opens it at once")
	var b := {"crack": 0.0, "done": false}
	assert_eq(Finds.strike(b, 0.0, 0.95), "shatter", "too hard")
	assert_true(bool(b.done))
	var c := {"crack": 0.0, "done": false}
	assert_eq(Finds.strike(c, 0.0, 0.1), "tap", "too soft")
	var d := {"crack": 0.0, "done": false}
	assert_eq(Finds.strike(d, deg_to_rad(20.0), 0.65), "crack", "off the seam only cracks it")
	assert_eq(Finds.strike(d, deg_to_rad(20.0), 0.65), "split", "and the next blow finishes it")
	var e := {"crack": 0.0, "done": false}
	assert_eq(Finds.strike(e, 0.0, 0.93, true), "crack", "easier hunting forgives a harder blow")

func test_shore_has_nodules_and_the_tide_comes_in() -> void:
	var s := Finds.shore("charmouth", Rng.new(2))
	var sorts: Array = s.items.map(func(i): return str(i.sort))
	assert_has(sorts, "nodule")
	assert_true(s.items.any(func(i): return str(i.id) != ""), "something to find")
	var p := Finds.shore("staffin", Rng.new(2))
	assert_true(p.items.any(func(i): return str(i.sort) == "print"), "Skye is footprints to photograph")
	assert_true(Finds.tide_line(0.0, 90.0) > Finds.SHORE.y, "low tide at the start")
	assert_near(Finds.tide_line(90.0, 90.0), Finds.CLIFF_FOOT, 0.01, "up to the cliff foot at the end")
	assert_true(Finds.tide_line(60.0, 90.0) < Finds.tide_line(40.0, 90.0), "and only ever rising")

# ---- the record, hoards and Treasure

func test_record_sorts_junk_box_and_treasure() -> void:
	var d := _data()
	var r := Finds.record(d, [{"id": "rusty_nail"}, {"id": "bun_penny"}, {"id": "bun_penny", "damaged": true}, {"id": "posy_ring"}])
	assert_eq(r.junk, ["rusty_nail"])
	assert_eq(Finds.box_count(d, "bun_penny"), 2)
	assert_eq(r.treasure, ["posy_ring"])
	assert_has(r.new, "bun_penny")
	assert_eq(Finds.to_report(d).size(), 1, "the ring waits for the coroner")
	assert_false("posy_ring" in Finds.box_ids(d), "Treasure never goes in the finds box")

func test_hoard_comes_up_one_piece_at_a_time_in_order() -> void:
	var d := _data()
	var pieces: Array = Finds.hoard("roaches_torcs").pieces
	var r := Finds.record(d, [{"id": pieces[1]}])
	assert_true(r.hoard.is_empty(), "the second piece can't come up before the first")
	for i in pieces.size():
		assert_eq(Finds.next_piece(d, "roaches_torcs"), pieces[i])
		r = Finds.record(d, [{"id": pieces[i], "damaged": i == 0}])
		assert_eq(int(r.hoard.got), i + 1)
	assert_true(Finds.hoard_complete(d, "roaches_torcs"))
	assert_eq(Finds.next_piece(d, "roaches_torcs"), "")
	assert_eq(Finds.to_report(d)[0], {"kind": "hoard", "id": "roaches_torcs"})

func test_report_splits_the_reward_with_the_landowner() -> void:
	var d := _data()
	for p in Finds.hoard("roaches_torcs").pieces:
		Finds.record(d, [{"id": p}])
	var out := Finds.report(d, {"kind": "hoard", "id": "roaches_torcs"})
	var full := int(Finds.hoard("roaches_torcs").reward)
	assert_eq(int(out.valuation), full)
	assert_eq(int(out.share), full / 2, "half to the finder, half to the farm")
	assert_true(Finds.reported(d, "roaches_torcs"))
	assert_true(Finds.report(d, {"kind": "hoard", "id": "roaches_torcs"}).is_empty(), "only reported once")
	assert_true(Finds.to_report(d).is_empty())

func test_a_lone_treasure_find_in_scotland_follows_scots_law() -> void:
	var d := _data()
	var r := Finds.record(d, [{"id": "posy_ring"}], "galloway")
	assert_eq(r.treasure, ["posy_ring"])
	assert_eq(Finds.to_report(d), [{"kind": "single", "id": "posy_ring", "law": "scot"}], "tagged with the site's law")
	var out := Finds.report(d, Finds.to_report(d)[0])
	var full := int(Finds.find("posy_ring").reward)
	assert_eq(str(out.law), "scot")
	assert_eq(int(out.share), full, "no landowner's share in Scotland")
	assert_true(str(out.museum).contains("Scotland"), "allocated to a museum in Scotland")
	assert_false(Finds.reported(d, "posy_ring"), "a Scottish find doesn't fill the Potteries' case")
	assert_true(Finds.to_report(d).is_empty())
	Finds.record(d, [{"id": "posy_ring"}], "roaches")
	assert_eq(Finds.to_report(d), [{"kind": "single", "id": "posy_ring"}], "an English one goes to the coroner")
	assert_eq(str(Finds.report(d, Finds.to_report(d)[0]).law), "ew")

func test_a_second_lone_treasure_find_is_disclaimed_for_a_quarter() -> void:
	var d := _data()
	Finds.record(d, [{"id": "silver_brooch"}, {"id": "silver_brooch"}], "kent")
	var full := int(Finds.find("silver_brooch").reward)
	var a := Finds.report(d, {"kind": "single", "id": "silver_brooch"})
	var b := Finds.report(d, {"kind": "single", "id": "silver_brooch"})
	assert_false(bool(a.second))
	assert_eq(int(a.valuation), full)
	assert_true(bool(b.second), "the museum has one already")
	assert_eq(int(b.valuation), full / 4)
	assert_eq(int(b.share), full / 8, "the dealer's price, split with the landowner")

func test_hoards_go_to_a_museum_near_the_find_and_tell_their_story_in_two_presses() -> void:
	assert_eq(str(Finds.hoard("roaches_torcs").museum), "the Potteries Museum", "the Potteries keep the Staffordshire gold")
	for h in Finds.hoards():
		assert_true(str(Finds.hoard(h).get("museum", "")) != "", h + " names its museum")
		var lines := Finds.hoard_story(h)
		assert_eq(lines.size(), 2, h + " story is two presses")
		for l in lines:
			assert_true(str(l).length() <= 200, h + " story line fits one press")
	for l in Finds.cfg().anning:
		assert_true(str(l).length() <= 230, "every Anning line fits one press")
	var d := _data()
	for p in Finds.hoard("fen_silver").pieces:
		Finds.record(d, [{"id": p}])
	assert_eq(str(Finds.report(d, {"kind": "hoard", "id": "fen_silver"}).museum), str(Finds.hoard("fen_silver").museum))

func test_scots_law_pays_the_finder_and_damage_costs_valuation() -> void:
	assert_eq(Finds.finder_share(1000, "scot"), 1000)
	assert_eq(Finds.finder_share(1000, "ew"), 500)
	assert_eq(Finds.law_for_site("galloway"), "scot")
	var d := _data()
	var ps: Array = Finds.hoard("fen_silver").pieces
	for i in ps.size():
		Finds.record(d, [{"id": ps[i], "damaged": i < 2}])
	var out := Finds.report(d, {"kind": "hoard", "id": "fen_silver"})
	assert_eq(int(out.damaged), 2)
	assert_true(int(out.valuation) < int(Finds.hoard("fen_silver").reward), "spade marks cost money")

# ---- the museum

func test_donate_one_of_each_and_rooms_fill() -> void:
	var d := _data()
	Finds.record(d, [{"id": "bun_penny"}, {"id": "bun_penny"}, {"id": "ring_pull", "damaged": true}])
	assert_eq(Finds.wanted(d), ["ring_pull", "bun_penny"])
	var before := Finds.room_progress(d, "modern")
	assert_eq(Finds.donate(d, "bun_penny"), int(Finds.find("bun_penny").value))
	assert_eq(Finds.donate(d, "bun_penny"), -1, "the museum only wants one of each")
	assert_eq(Finds.box_count(d, "bun_penny"), 1, "the spare stays in your box")
	assert_eq(Finds.donate(d, "ring_pull"), int(float(Finds.find("ring_pull").value) * Finds.DONATE_DAMAGED))
	assert_eq(Finds.room_progress(d, "modern").x, before.x + 2)
	assert_eq(Finds.donate(d, "rusty_nail"), -1, "no rubbish")
	assert_eq(Finds.donate(d, "torc_plain"), -1, "hoard pieces are reported, not given")

func test_every_room_has_cases_and_every_hoard_a_room() -> void:
	var d := _data()
	var total := 0
	for r in Finds.rooms():
		var p := Finds.room_progress(d, str(r.id))
		assert_true(p.y >= 3, "%s has cases" % r.id)
		assert_eq(p.x, 0, "empty for a new save")
		total += p.y
	assert_true(total >= 40)
	for h in Finds.hoards():
		var cases := Finds.room_cases(d, str(Finds.hoard(h).period))
		assert_true(cases.any(func(c): return str(c.id) == h), "%s has a case" % h)

func test_keepsakes_for_gifts_and_hoards() -> void:
	var d := _data()
	assert_true(Finds.new_keepsakes(d).is_empty())
	Finds.record(d, [{"id": "bun_penny"}])
	Finds.donate(d, "bun_penny")
	var got := Finds.new_keepsakes(d).map(func(k): return str(k.id))
	assert_eq(got, ["fnd_first"])
	assert_true(Finds.new_keepsakes(d).is_empty(), "announced once")
	for p in Finds.hoard("downs_bronze").pieces:
		Finds.record(d, [{"id": p}])
	Finds.report(d, {"kind": "hoard", "id": "downs_bronze"})
	assert_eq(Finds.new_keepsakes(d).map(func(k): return str(k.id)), ["fnd_downs_bronze"])
	assert_true(HomeExtras.souvenir("fnd_downs_bronze").size() > 0, "the shelf knows it")
	assert_has(HomeExtras.unlocked(d), "fnd_downs_bronze")
	for k in Finds.keepsakes():
		assert_has(TownProjects.KEEPSAKE_SHAPES, str(k.shape), "%s is a shape the shelf can draw" % k.id)

# ---- the week, the money, old saves

func test_three_visits_a_week_per_site() -> void:
	var d := _data()
	assert_eq(Finds.visits_left(d, "fens", 100), 3)
	for i in 3:
		Finds.use_visit(d, "fens", 100)
	assert_eq(Finds.visits_left(d, "fens", 100), 0)
	assert_eq(Finds.visits_left(d, "kent", 100), 3, "per site")
	assert_eq(Finds.visits_left(d, "fens", 101), 3, "a new week")

func test_money_is_modest() -> void:
	var t := Finds.money_total()
	assert_true(t > 1000.0 and t < 12000.0, "one-off total %d" % int(t))

func test_old_save_starts_empty() -> void:
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/saves/save_v3.7.0.json"))
	var d := GameStateData.from_dict(raw, Fixtures.dex())
	assert_true(Finds.box_ids(d).is_empty())
	assert_true(Finds.to_report(d).is_empty())
	assert_eq(Finds.gifts(d), 0)
	assert_eq(Finds.visits_left(d, "roaches", Finds.week_now()), 3)
	assert_eq(Finds.next_piece(d, "roaches_torcs"), "torc_plain")
	var round_trip := GameStateData.from_dict(JSON.parse_string(JSON.stringify(_with_finds().to_dict())), Fixtures.dex())
	assert_eq(Finds.box_count(round_trip, "bun_penny"), 1, "a save keeps the box")
	assert_true(Finds.donated(round_trip, "ring_pull"))
	assert_eq(Finds.hoard_got(round_trip, "roaches_torcs"), 1)

func _with_finds() -> GameStateData:
	var d := _data()
	Finds.record(d, [{"id": "bun_penny"}, {"id": "ring_pull"}, {"id": "torc_plain"}])
	Finds.donate(d, "ring_pull")
	return d

func test_data_has_no_problems_against_its_own_rules() -> void:
	for id in Finds.cfg().finds:
		var f := Finds.find(id)
		if not Finds.is_junk(id):
			assert_true(str(f.get("fact", "")) != "", "%s has a fact" % id)
			assert_false(str(f.get("fact", "")).contains("—"), "%s: no em-dashes" % id)
		if str(f.kind) == "detect":
			assert_true(Finds.cfg().metals.has(str(f.metal)), "%s has a known metal" % id)
	for s in Finds.sites():
		var site := Finds.site(s)
		if str(site.kind) == "fossil":
			var pools := Finds.fossil_pool(s, "nodule").size() + Finds.fossil_pool(s, "loose").size() + Finds.fossil_pool(s, "print").size()
			assert_true(pools > 0, "%s has fossils" % s)
