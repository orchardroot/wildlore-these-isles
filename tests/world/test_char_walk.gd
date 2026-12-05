extends TestCase
## Wave 59: character sheets have 7 columns (two contacts, stand, two passing poses, a blink and a breath) and
## CharSprite plays them; a 3-column sheet still plays the old way.

func _sprite(id := "player_a") -> CharSprite:
	var c := CharSprite.new()
	c.setup(id)
	return c

func _cols_while_walking(c: CharSprite, rate: float) -> Array:
	var seen: Array = []
	c.walking = true
	c.walk_rate = rate
	for i in 8:
		c._process(1.0 / rate)
		seen.append(c.frame % c.hframes)
	return seen

func test_a_generated_sheet_has_seven_columns() -> void:
	var c := _sprite()
	assert_eq(c.hframes, 7)
	assert_eq(c.vframes, 4)
	c.free()

func test_the_walk_uses_the_passing_poses() -> void:
	var c := _sprite()
	var seen := _cols_while_walking(c, CharSprite.WALK_RATE)
	for col in [0, 2, 3, 4]:
		assert_true(col in seen, "column %d is in the walk (%s)" % [col, str(seen)])
	assert_false(1 in seen, "the stand frame is not a step")
	c.free()

func test_facing_picks_the_row() -> void:
	var c := _sprite()
	c.set_facing("up")
	assert_eq(c.frame, 3 * 7 + 1, "standing, facing up")
	c.set_facing("left")
	assert_eq(c.frame, 1 * 7 + 1)
	c.free()

func test_standing_breathes_with_the_breath_frame_not_a_hop() -> void:
	var c := _sprite()
	c.walking = false
	var breathed := false
	for i in 400:
		c._process(0.02)
		if c.frame % 7 == CharSprite.BREATHE_COL:
			breathed = true
		assert_eq(c.offset.y, 24.0, "the feet stay put")
	assert_true(breathed, "takes a breath after standing a while")
	c.free()

func test_blinks_now_and_then() -> void:
	assert_false(CharSprite.blinking(0.0), "not straight away")
	var n := 0
	for i in 1000:
		n += int(CharSprite.blinking(1.0 + i * 0.01))
	assert_true(n > 0 and n < 60, "brief blinks over ten seconds (%d/1000)" % n)

func test_an_old_three_column_sheet_still_walks() -> void:
	var c := _sprite()
	var img := Image.create(96, 192, false, Image.FORMAT_RGBA8)
	c.texture = ImageTexture.create_from_image(img)
	c._fit_frames()
	assert_eq(c.hframes, 3)
	var seen := _cols_while_walking(c, CharSprite.WALK_RATE)
	for col in seen:
		assert_true(col < 3, "only the three old columns")
	c.walking = false
	for i in 300:
		c._process(0.02)
		assert_true(c.frame % 3 == 1, "stands on column 1")
	c.free()
