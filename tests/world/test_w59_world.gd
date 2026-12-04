extends TestCase
## Wave 59 "Fresh Paint", the world: ground that shares its colour across tile edges (#163), worn path edges, damp
## shores, more shapes per tree, flowers in drifts, turf on Medium and High, and buildings that differ.

func _zone(rows: Array, extra := {}, props := [], kind := "route") -> ZoneData:
	return ZoneData.from_dict({"id": "w59", "name": "W59", "kind": kind, "rows": rows, "props": props, "warps": [],
		"edges": {}, "npcs": [], "encounters": {}, "signs": [], "spawn": [0, 0], "weather": {}, "legend_extra": extra})

func _base(z: ZoneData) -> PackedColorArray:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return ZoneBuilder.base_colours(z, rng)

func test_grass_shares_its_colour_across_tile_edges() -> void:
	# two legend greens side by side: the corner they share is one colour from either tile, so no grid shows
	var z := _zone(["ab", "ab"], {"a": {"tile": "grass", "colour": "#7f7b49"}, "b": {"tile": "grass", "colour": "#6e7745"}})
	var base := _base(z)
	var left := ZoneBuilder.corner_colour(z, base, Vector2i(0, 0), Vector2i(1, 1))
	var right := ZoneBuilder.corner_colour(z, base, Vector2i(1, 0), Vector2i(0, 1))
	assert_true(left.is_equal_approx(right), "the shared corner matches (%s vs %s)" % [left, right])
	var far := ZoneBuilder.corner_colour(z, base, Vector2i(0, 0), Vector2i(0, 0))
	assert_false(far.is_equal_approx(left), "the far corner keeps the tile's own colour")

func test_paving_keeps_its_tile_pattern() -> void:
	var z := _zone([":.", ":."])
	var base := _base(z)
	assert_eq(ZoneBuilder.corner_colour(z, base, Vector2i(0, 0), Vector2i(1, 1)), base[0], "cobbles are laid stone by stone")
	assert_eq(ZoneBuilder.blend_group("tall_grass"), "sward", "long grass is the same sward")
	assert_eq(ZoneBuilder.blend_group("floor_tile"), "")

func test_ground_at_different_heights_does_not_blend() -> void:
	var z := ZoneData.from_dict({"id": "w59h", "name": "H", "kind": "route", "rows": ["ab"], "heights": ["01"], "props": [], "warps": [],
		"edges": {}, "npcs": [], "encounters": {}, "signs": [], "spawn": [0, 0], "weather": {},
		"legend_extra": {"a": {"tile": "grass", "colour": "#7f7b49"}, "b": {"tile": "grass", "colour": "#6e7745"}}})
	var base := _base(z)
	assert_eq(ZoneBuilder.corner_colour(z, base, Vector2i(0, 0), Vector2i(1, 0)), base[0], "a bank keeps its own edge")

func test_worn_edge_field_is_shared_by_both_sides() -> void:
	var z := _zone(["..#", "..#", "..#"])
	var on_grass := ZoneBuilder.wear_at(z, Vector2i(1, 1), Vector2i(1, 0))
	var on_path := ZoneBuilder.wear_at(z, Vector2i(2, 1), Vector2i(0, 0))
	assert_near(on_grass, 0.5, 0.001, "half grass, half path at the edge")
	assert_near(on_path, on_grass, 0.001, "the path sees the same value")
	assert_near(ZoneBuilder.wear_at(z, Vector2i(0, 1), Vector2i(0, 0)), 0.0, 0.001, "open grass")
	assert_near(ZoneBuilder.wear_at(z, Vector2i(2, 1), Vector2i(1, 0)), 1.0, 0.001, "the middle of the path")
	assert_near(ZoneBuilder.wear_at(z, Vector2i(1, 1), Vector2i(0, 0)), 0.0, 0.001, "a tile back from the path")

func test_wear_partner_packs_the_colour_across_the_edge() -> void:
	var z := _zone(["..#", "..#"])
	var base := _base(z)
	var packed := ZoneBuilder.wear_partner(z, base, Vector2i(1, 0))
	assert_true(packed > 0.5, "grass next to a path knows the path's colour")
	var p := int(round(packed)) - 1
	var back := Color(float(p / 4096) / 63.0, float((p / 64) % 64) / 63.0, float(p % 64) / 63.0)
	var path := base[2]
	assert_near(back.r, path.r, 0.02, "red survives the packing")
	assert_near(back.g, path.g, 0.02)
	assert_near(back.b, path.b, 0.02)
	assert_eq(ZoneBuilder.wear_partner(z, base, Vector2i(0, 0)), 0.0, "no path beside it, nothing to blend")
	assert_true(ZoneBuilder.pack_colour(Color.BLACK) > 0.5, "black is still a colour")
	assert_true(ZoneBuilder.pack_colour(Color.WHITE) < 16777216.0, "fits exactly in a float")

func test_damp_ground_at_the_water() -> void:
	var z := _zone(["..~", "..~"])
	assert_true(ZoneBuilder.shore_at_land(z, Vector2i(1, 0), Vector2i(1, 0)), "the bank")
	assert_false(ZoneBuilder.shore_at_land(z, Vector2i(0, 0), Vector2i(0, 0)), "dry inland")
	assert_false(ZoneBuilder.shore_at_land(z, Vector2i(2, 0), Vector2i(0, 0)), "water is not damp ground")

func test_ground_mesh_carries_wear_and_damp() -> void:
	Meshes.materials()
	var root := ZoneBuilder.build(_zone(["..#~", "..#~", "..#~"]))
	var arrays := ((root.get_node("Ground") as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	assert_true(uv2.size() > 0, "the ground has a second UV")
	var edges := 0
	for v in uv2:
		if v.y > 0.5 and v.x > 0.4 and v.x < 0.6:
			edges += 1
	assert_true(edges > 0, "the path's edge is marked")
	var damp := 0
	for c in cols:
		if c.a > 0.25 and c.a < 0.75:
			damp += 1
	assert_true(damp > 0, "the ground by the water is marked damp")
	root.free()

func test_ground_build_draws_on_the_rng_as_before() -> void:
	# base_colours must use the rng exactly as the old single pass did, or every zone's trees would reshuffle
	var z := _zone([":.:", "...", ":#:"])
	var a := RandomNumberGenerator.new()
	a.seed = 9
	ZoneBuilder.base_colours(z, a)
	var b := RandomNumberGenerator.new()
	b.seed = 9
	for y in z.height:
		for x in z.width:
			ZoneBuilder._vary(z.tile_at(Vector2i(x, y)), Color.WHITE, x, y, b)
	assert_eq(a.randi(), b.randi(), "same draws")
