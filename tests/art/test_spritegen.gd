extends TestCase
## Sprite generator: sizes, outline, transparency, determinism, and that every recipe has its PNGs.

const Creature = preload("res://tools/spritegen/creature.gd")
const Character = preload("res://tools/spritegen/character.gd")
const K := Creature.SCALE   # sheet pixels per art unit: coordinates below are art units times K
const FP := 96 * K          # one frame, in pixels

const TINY := {
	"id": "tiny",
	"palette": {"c": "#c08040"},
	"layers": [{"shape": "ellipse", "at": [48, 60], "size": [40, 30], "colour": "c"}],
	"eyes": [{"at": [40, 56], "r": 3}],
}

const TINY_CHAR := {
	"id": "tiny_char", "build": "adult",
	"palette": {"skin": "#f0c8a0", "hair": "#4a3426", "top": "#5a7ab8", "bottom": "#4a4a5a", "shoes": "#3a2a24"},
	"hair": "short", "accessories": [],
}

func _luma(c: Color) -> float:
	return c.r * 0.3 + c.g * 0.59 + c.b * 0.11

func _recipe_ids(dir_path: String) -> Array:
	var out: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for f in dir.get_files():
		if f.ends_with(".json"):
			out.append(f.get_basename())
	out.sort()
	return out

func test_creature_sizes() -> void:
	var r := Creature.render(TINY)
	assert_eq(r.front.get_size(), Vector2i(FP * 2, FP), "front size")
	assert_eq(r.back.get_size(), Vector2i(FP * 2, FP), "back size")
	assert_eq(r.icon.get_size(), Vector2i(Creature.ICON, Creature.ICON), "icon size")

func test_transparent_background() -> void:
	var r := Creature.render(TINY)
	for img in [r.front, r.back]:
		assert_near(img.get_pixel(0, 0).a, 0.0, 0.001, "corner a")
		assert_near(img.get_pixel(FP - 1, FP - 1).a, 0.0, 0.001, "corner b")
		assert_near(img.get_pixel(FP, 0).a, 0.0, 0.001, "second frame corner")
	assert_near(r.icon.get_pixel(0, 0).a, 0.0, 0.001, "icon corner")
	assert_near(r.front.get_pixel(48 * K, 60 * K).a, 1.0, 0.001, "body is opaque")

func test_outline_at_silhouette_edge() -> void:
	var r := Creature.render(TINY)
	var img: Image = r.front
	# the ellipse spans art x 28..68 on row 60, so the outline sits in art unit 27
	var outline := img.get_pixel(27 * K + K / 2, 60 * K)
	var edge := img.get_pixel(29 * K, 60 * K)
	assert_true(outline.a > 0.9, "outline pixel present")
	assert_near(img.get_pixel(25 * K, 60 * K).a, 0.0, 0.001, "nothing beyond the outline")
	assert_true(_luma(outline) < _luma(edge), "outline is darker than the body edge")
	assert_true(img.get_pixel(48 * K, 44 * K + K / 2).a > 0.9, "top outline row")

func test_second_frame_differs_by_a_bob() -> void:
	var r := Creature.render(TINY)
	var a: Image = r.front.get_region(Rect2i(0, 0, FP, FP))
	var b: Image = r.front.get_region(Rect2i(FP, 0, FP, FP))
	assert_true(a.get_data() != b.get_data(), "frames differ")

func test_creature_deterministic() -> void:
	var a := Creature.render(TINY)
	var b := Creature.render(TINY)
	assert_true(a.front.get_data() == b.front.get_data(), "front bytes")
	assert_true(a.back.get_data() == b.back.get_data(), "back bytes")
	assert_true(a.icon.get_data() == b.icon.get_data(), "icon bytes")

func test_character_sheet() -> void:
	var a := Character.render(TINY_CHAR)
	var b := Character.render(TINY_CHAR)
	assert_eq(a.get_size(), Vector2i(32 * Character.COLS.size(), 192), "sheet size")
	assert_eq(Character.COLS.size(), 7, "seven columns: two contacts, stand, two passing poses, blink, breath")
	assert_true(a.get_data() == b.get_data(), "character deterministic")
	for row in 4:
		for col in Character.COLS.size():
			var frame := a.get_region(Rect2i(col * 32, row * 48, 32, 48))
			var opaque := 0
			for y in 48:
				for x in 32:
					if frame.get_pixel(x, y).a > 0.0:
						opaque += 1
			assert_true(opaque > 200, "frame %d,%d has a figure" % [col, row])
			assert_near(frame.get_pixel(0, 0).a, 0.0, 0.001, "frame corner transparent")

func test_every_recipe_has_sprites() -> void:
	var creatures := _recipe_ids("res://art/recipes/creatures")
	assert_true(creatures.size() >= 20, "at least 20 creature recipes")
	for id in creatures:
		for suffix in ["front", "back"]:
			var img := Image.load_from_file(ProjectSettings.globalize_path("res://art/sprites/creatures/%s_%s.png" % [id, suffix]))
			assert_true(img != null and img.get_size() == Vector2i(FP * 2, FP), "%s_%s.png is %dx%d" % [id, suffix, FP * 2, FP])
		var icon := Image.load_from_file(ProjectSettings.globalize_path("res://art/sprites/creatures/%s_icon.png" % id))
		assert_true(icon != null and icon.get_size() == Vector2i(Creature.ICON, Creature.ICON), "%s_icon.png is %dx%d" % [id, Creature.ICON, Creature.ICON])
	for id in _recipe_ids("res://art/recipes/chars"):
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://art/sprites/chars/%s.png" % id))
		assert_true(img != null and img.get_size() == Vector2i(224, 192), "%s.png is 224x192" % id)

func _frame_of(sheet: Image, col: int, row := 0) -> Image:
	return sheet.get_region(Rect2i(col * 32, row * 48, 32, 48))

func test_walk_frames_differ_and_old_columns_stay() -> void:
	var a := Character.render(TINY_CHAR)
	for row in 4:
		var seen := {}
		for col in Character.WALK:
			seen[_frame_of(a, col, row).get_data()] = true
		assert_eq(seen.size(), 4, "row %d: four distinct walk poses" % row)
		assert_true(_frame_of(a, 1, row).get_data() == Character.render_frame(TINY_CHAR, Character.DIRS[row], 1).get_data(), "stand is column 1")
	assert_true(_frame_of(a, 5).get_data() != _frame_of(a, 1).get_data(), "the blink frame closes the eyes")
	assert_true(_frame_of(a, 5, 3).get_data() == _frame_of(a, 1, 3).get_data(), "no face from behind: blink = stand")
	assert_true(_frame_of(a, 6).get_data() != _frame_of(a, 1).get_data(), "the breath frame moves")

func test_feet_stay_on_the_line() -> void:
	# whatever the pose, the lowest opaque pixel is within a pixel of the stand frame's, so nobody floats
	var a := Character.render(TINY_CHAR)
	for row in 4:
		var base := _lowest(_frame_of(a, 1, row))
		for col in Character.COLS.size():
			assert_true(absi(_lowest(_frame_of(a, col, row)) - base) <= 1, "row %d col %d feet" % [row, col])

func _lowest(img: Image) -> int:
	for y in range(img.get_height() - 1, -1, -1):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				return y
	return -1

func test_placeholders_exist() -> void:
	for p in ["res://art/sprites/creatures/_placeholder_front.png", "res://art/sprites/creatures/_placeholder_back.png", "res://art/sprites/creatures/_placeholder_icon.png", "res://art/sprites/chars/_placeholder.png"]:
		assert_true(FileAccess.file_exists(p), p)

# ---------- back views ----------

const TAILED := {
	"id": "tailed",
	"palette": {"c": "#c08040", "tail": "#3060c0"},
	"layers": [
		{"shape": "ellipse", "at": [76, 60], "size": [14, 30], "colour": "tail"},
		{"shape": "ellipse", "at": [48, 60], "size": [44, 40], "colour": "c"},
	],
}

func _region_has(img: Image, rect: Rect2i, pred: Callable) -> bool:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if pred.call(img.get_pixel(x, y)):
				return true
	return false

func _is_blue(c: Color) -> bool:
	return c.a > 0.0 and c.b > c.r + 0.15

func test_back_keeps_the_front_palette() -> void:
	var rec: Dictionary = TINY.duplicate(true)
	rec["back_auto"] = false
	var r := Creature.render(rec)
	var f: Color = r.front.get_pixel(48 * K, 64 * K)
	var b: Color = r.back.get_pixel(48 * K, 64 * K)
	assert_true(absf(_luma(f) - _luma(b)) < 0.06, "back body is not a dark silhouette (%.3f vs %.3f)" % [_luma(f), _luma(b)])

func test_back_gets_a_darker_saddle() -> void:
	var r := Creature.render(TINY)
	var f: Color = r.front.get_pixel(48 * K, 58 * K)
	var b: Color = r.back.get_pixel(48 * K, 58 * K)
	assert_true(_luma(b) < _luma(f) - 0.05, "countershaded back (%.3f vs %.3f)" % [_luma(f), _luma(b)])

func test_tail_behind_the_body_comes_forward_on_the_back() -> void:
	var r := Creature.render(TAILED)
	# front: the tail hides behind the body on the right, so none of it is inside the body
	assert_false(_region_has(r.front, Rect2i(56 * K, 50 * K, 10 * K, 20 * K), _is_blue), "front tail behind body")
	# back: seen from behind it swaps sides and sits over the body
	assert_true(_region_has(r.back, Rect2i(26 * K, 50 * K, 14 * K, 20 * K), _is_blue), "back tail over the body, on the other side")
	assert_false(_region_has(r.back, Rect2i(70 * K, 40 * K, 20 * K, 40 * K), _is_blue), "back tail not left on the front-view side")

func test_back_over_can_be_turned_off() -> void:
	var rec: Dictionary = TAILED.duplicate(true)
	rec["back_over"] = []
	var r := Creature.render(rec)
	assert_false(_region_has(r.back, Rect2i(34 * K, 50 * K, 28 * K, 20 * K), _is_blue), "explicit empty back_over keeps the tail behind")

func test_back_hide_drops_a_layer_even_with_json_float_indices() -> void:
	var rec: Dictionary = JSON.parse_string(JSON.stringify(TAILED))
	rec["back_hide"] = JSON.parse_string("[0]")
	var r := Creature.render(rec)
	assert_false(_region_has(r.back, Rect2i(0, 0, FP, FP), _is_blue), "hidden tail is gone from the back")
	assert_true(_region_has(r.front, Rect2i(0, 0, FP, FP), _is_blue), "front keeps it")

func test_back_marks_draw_over_the_body() -> void:
	var rec: Dictionary = TINY.duplicate(true)
	rec["palette"]["m"] = "#202020"
	rec["back_marks"] = [{"shape": "rect", "at": [48, 60], "size": [4, 20], "colour": "m", "shade": false}]
	var r := Creature.render(rec)
	assert_true(_luma(r.back.get_pixel(48 * K, 60 * K)) < 0.2, "mark on the back")
	assert_true(_luma(r.front.get_pixel(48 * K, 60 * K)) > 0.3, "mark not on the front")

func test_coats_recolour_back_sheets() -> void:
	var r := Creature.render(TINY)
	var img: Image = r.back.duplicate()
	CoatArt.recolour(img, "winter")
	assert_true(img.get_pixel(48 * K, 64 * K) != r.back.get_pixel(48 * K, 64 * K), "coat applies to the back sheet")
	assert_near(img.get_pixel(0, 0).a, 0.0, 0.001, "coat keeps transparency")

# ---------- smooth sheets, crisp icons ----------

func test_sheets_are_anti_aliased_and_icons_stay_crisp() -> void:
	var r := Creature.render(TINY)
	var soft := 0
	for y in FP:
		for x in FP:
			var a: float = r.front.get_pixel(x, y).a
			if a > 0.02 and a < 0.98:
				soft += 1
	assert_true(soft > 40, "the sheet's edges are soft (%d partly covered pixels)" % soft)
	for y in Creature.ICON:
		for x in Creature.ICON:
			var a: float = r.icon.get_pixel(x, y).a
			assert_true(a == 0.0 or a == 1.0, "icon pixels are fully on or off")

func test_scale_one_gives_the_old_sheet_size() -> void:
	var r := Creature.render(TINY, 1)
	assert_eq(r.front.get_size(), Vector2i(192, 96))

# ---------- the finish (wave 59) ----------

## Every species, and each sex of one whose sexes differ, has a front and back sheet at the fine size and an icon
## at the new size, and its recipe says what it is made of.
func test_every_species_has_front_back_and_icon_at_the_new_sizes() -> void:
	for id in _recipe_ids("res://art/recipes/creatures"):
		var rec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/recipes/creatures/%s.json" % id))
		var stems: Array = [id]
		for sex in ["m", "f"]:
			if not Creature.apply_dimorph(rec, sex).is_empty():
				stems.append("%s_%s" % [id, sex])
		for stem in stems:
			for part in ["", "_back"]:
				var path := "res://art/sprites/creatures/%s%s.png" % [stem, part if part != "" or stem != id else "_front"]
				var img := Image.load_from_file(ProjectSettings.globalize_path(path))
				assert_true(img != null and img.get_size() == Vector2i(FP * 2, FP), "%s is %dx%d" % [path, FP * 2, FP])
			var ip := "res://art/sprites/creatures/%s_icon.png" % stem
			var icon := Image.load_from_file(ProjectSettings.globalize_path(ip))
			assert_true(icon != null and icon.get_size() == Vector2i(Creature.ICON, Creature.ICON), "%s is %d px" % [ip, Creature.ICON])
		var fin: Dictionary = rec.get("finish", {})
		assert_true(Creature.COATS.has(str(fin.get("coat", ""))), "%s has a known coat" % id)
		assert_true(str(fin.get("mood", "")) in ["gentle", "bold", "fierce", "sly", "sleepy"], "%s has a mood" % id)

func _with(fin: Dictionary) -> Dictionary:
	var rec: Dictionary = TINY.duplicate(true)
	rec["layers"] = [{"shape": "ellipse", "at": [48, 56], "size": [60, 56], "colour": "c"}]
	rec["eyes"] = [{"at": [38, 50], "r": 4, "mirror": true}]
	rec["finish"] = fin
	return rec

func _diff(a: Image, b: Image, rect: Rect2i) -> int:
	var n := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			if absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) + absf(ca.a - cb.a) > 0.03:
				n += 1
	return n

func test_a_coat_gives_the_body_a_texture() -> void:
	var plain := Creature.render(_with({"coat": "plain"}))
	var body := Rect2i(30 * K, 62 * K, 36 * K, 14 * K)
	for coat in ["fur", "feather", "scale", "stone", "wood"]:
		var r := Creature.render(_with({"coat": coat}))
		assert_true(_diff(plain.front, r.front, body) > 80, "%s differs from a plain body" % coat)

func test_fur_tufts_the_edge() -> void:
	var plain := Creature.render(_with({"coat": "plain"}))
	var fur := Creature.render(_with({"coat": "fur"}))
	var edge := 0
	for y in range(30 * K, 82 * K):
		if absf(plain.front.get_pixel(18 * K, y).a - fur.front.get_pixel(18 * K, y).a) > 0.2:
			edge += 1
	assert_true(edge > 3, "the fur silhouette is not a clean ellipse (%d rows differ)" % edge)

func test_moods_draw_different_lids() -> void:
	var gentle := Creature.render(_with({"coat": "plain", "mood": "gentle"}))
	var eye := Rect2i(33 * K, 45 * K, 10 * K, 6 * K)
	for mood in ["bold", "fierce", "sly", "sleepy"]:
		var r := Creature.render(_with({"coat": "plain", "mood": mood}))
		assert_true(_diff(gentle.front, r.front, eye) > 6, "%s lids differ from wide eyes" % mood)
	var fierce := Creature.render(_with({"coat": "plain", "mood": "fierce"}))
	# a frown: the lid comes lower at the inner corner (toward the middle) than the outer
	var inner: Color = fierce.front.get_pixel(41 * K, 48 * K)
	var outer: Color = fierce.front.get_pixel(35 * K, 48 * K)
	assert_true(_luma(inner) > _luma(outer), "fierce lids slope down toward the nose")

func test_hearth_glows_and_plain_does_not() -> void:
	var plain := Creature.render(_with({"coat": "plain", "types": ["kin"]}))
	var hearth := Creature.render(_with({"coat": "plain", "types": ["hearth"]}))
	var px := Vector2i(16 * K, 56 * K)   # just outside the outline, left of the body
	assert_near(plain.front.get_pixel(px.x, px.y).a, 0.0, 0.001, "no halo on a kin creature")
	var a: float = hearth.front.get_pixel(px.x, px.y).a
	assert_true(a > 0.02 and a < 0.5, "a soft warm halo round a hearth creature (%.3f)" % a)
	assert_true(hearth.icon.get_pixel(0, 0).a == 0.0, "the halo stays off the icon")

func test_frame_two_moves_its_texture_with_the_body() -> void:
	var rec := _with({"coat": "stone"})
	rec["anim"] = "shift"
	rec["bob"] = 3
	var r := Creature.render(rec)
	# with "shift" the whole creature moves down 3 art units, so frame two is frame one moved, texture and all
	var same := 0
	var n := 0
	for y in range(40 * K, 60 * K, 3):
		for x in range(30 * K, 66 * K, 3):
			n += 1
			var a: Color = r.front.get_pixel(x, y)
			var b: Color = r.front.get_pixel(FP + x, y + 3 * K)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.04:
				same += 1
	assert_true(same > n * 0.8, "the texture rides along (%d of %d match)" % [same, n])
