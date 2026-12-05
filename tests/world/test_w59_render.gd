extends TestCase
## Wave 59 "Fresh Paint", the picture as a whole: the colour grade through the day and the weather, MSAA per
## quality, Low's plain character sprites, and the theme's fonts and corners.

func test_grade_eases_without_jumps_round_the_clock() -> void:
	var prev := ColourGrade.at(0)
	for m in range(5, GameClock.DAY + 5, 5):
		var g := ColourGrade.at(m)
		assert_true(absf(g[ColourGrade.EXPOSURE] - prev[ColourGrade.EXPOSURE]) < 0.03, "exposure eases at %d" % m)
		assert_true(absf(g[ColourGrade.SATURATION] - prev[ColourGrade.SATURATION]) < 0.05, "saturation eases at %d" % m)
		var dh: float = absf(ColourGrade.warmth(g[ColourGrade.HIGHLIGHTS]) - ColourGrade.warmth(prev[ColourGrade.HIGHLIGHTS]))
		assert_true(dh < 0.1, "highlights ease at %d (%.3f)" % [m, dh])
		prev = g
	assert_eq(ColourGrade.at(GameClock.DAY + 60), ColourGrade.at(60), "the clock wraps")

func test_midday_keeps_the_old_rich_grade() -> void:
	var g := ColourGrade.at(12 * 60)
	assert_near(g[ColourGrade.EXPOSURE], SkyAndLight.PHASE_GRADE.day[0], 0.001)
	assert_near(g[ColourGrade.SATURATION], SkyAndLight.PHASE_GRADE.day[1], 0.001)
	assert_near(g[ColourGrade.CONTRAST], SkyAndLight.PHASE_GRADE.day[2], 0.001)

func test_golden_hour_glows_and_blue_hour_is_blue() -> void:
	var noon := ColourGrade.at(12 * 60)
	var golden := ColourGrade.at(18 * 60 + 20)
	var blue := ColourGrade.at(21 * 60)
	var night := ColourGrade.at(1 * 60)
	assert_true(ColourGrade.warmth(golden[ColourGrade.HIGHLIGHTS]) > ColourGrade.warmth(noon[ColourGrade.HIGHLIGHTS]) + 0.2, "golden hour is warmer")
	assert_true(golden[ColourGrade.GLOW] > noon[ColourGrade.GLOW] and golden[ColourGrade.GLOW_THRESHOLD] < noon[ColourGrade.GLOW_THRESHOLD], "and glows")
	assert_true(ColourGrade.warmth(blue[ColourGrade.SHADOWS]) < -0.3, "the blue hour is blue")
	assert_true((night[ColourGrade.LIFT] as Color).b > 0.0, "night lifts its blacks to stay readable")
	assert_true(night[ColourGrade.SATURATION] < noon[ColourGrade.SATURATION])

func test_overcast_looks_overcast() -> void:
	var g := ColourGrade.at(12 * 60)
	var rain := ColourGrade.under(g, "downpour")
	var sun := ColourGrade.under(g, "sunshine")
	assert_true(rain[ColourGrade.SATURATION] < g[ColourGrade.SATURATION], "rain is greyer")
	assert_true(rain[ColourGrade.CONTRAST] < g[ColourGrade.CONTRAST], "and flatter")
	assert_true(rain[ColourGrade.FOG] > g[ColourGrade.FOG], "and mistier")
	assert_true(ColourGrade.warmth(sun[ColourGrade.HIGHLIGHTS]) > ColourGrade.warmth(g[ColourGrade.HIGHLIGHTS]), "sunshine is warmer")
	assert_eq(ColourGrade.under(g, "clear"), g, "clear changes nothing")
	var half := ColourGrade.between(12 * 60, "clear", "downpour", 0.5)
	assert_true(half[ColourGrade.SATURATION] < g[ColourGrade.SATURATION] and half[ColourGrade.SATURATION] > rain[ColourGrade.SATURATION], "a change of weather blends")

func test_low_has_no_grade_and_medium_does() -> void:
	var s := SkyAndLight.new()
	s.sun = DirectionalLight3D.new()
	s.env = Environment.new()
	s._build_particles()
	s.apply_quality("medium")
	s.apply_time(12 * 60)
	assert_false(s.grade_now.is_empty(), "Medium grades the picture")
	s.apply_quality("low")
	s.apply_time(12 * 60)
	assert_true(s.grade_now.is_empty(), "Low keeps the old look")
	assert_near(s.env.tonemap_exposure, SkyAndLight.PHASE_GRADE.day[0], 0.001)
	s.sun.free()
	s.free()

func test_msaa_per_quality() -> void:
	assert_eq(SkyAndLight.msaa_for("low"), Viewport.MSAA_DISABLED, "Low stays as cheap as it was")
	assert_eq(SkyAndLight.msaa_for("medium"), Viewport.MSAA_2X)
	assert_eq(SkyAndLight.msaa_for("high"), Viewport.MSAA_4X)

func test_low_sprites_are_plain_and_tinted() -> void:
	var was := CharSprite.crisp
	CharSprite.crisp = false
	var c := CharSprite.new()
	c.setup("angler")
	c.set_crisp(false)
	assert_false(c.shaded, "Low: unshaded, so it never goes dim facing away from the sun")
	c.set_crisp(true)
	assert_true(c.shaded)
	assert_eq(c.modulate, Color.WHITE, "Medium: the shader lights it")
	c.free()
	assert_true(SkyAndLight.sprite_tint("night", false).v < SkyAndLight.sprite_tint("day", false).v, "darker at night")
	assert_eq(SkyAndLight.sprite_tint("day", false), Color.WHITE)
	CharSprite.crisp = was

func test_theme_has_a_font_and_smooth_corners() -> void:
	var t: Theme = load("res://ui/theme.tres")
	var panel := t.get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	assert_true(panel.anti_aliasing, "rounded corners are anti-aliased")
	assert_true(t.is_type_variation("HeadingLabel", "Label"), "a heading style exists")
	assert_eq(t.default_font.resource_path, Access.UI_FONT_PATH, "the interface has its own face")
