extends Control
## Title screen: Continue, New Game, Settings, Quit. Also checks the game data made it into the build.

var _menu: VBoxContainer

func _ready() -> void:
	theme = load("res://ui/theme.tres")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop())
	add_child(_post)
	var shade := TextureRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.texture = _shade_gradient()
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 24)
	centre.add_child(col)
	var mark := VBoxContainer.new()
	mark.add_theme_constant_override("separation", 2)
	col.add_child(mark)
	mark.add_child(_wordmark("WILDLORE", 116, 14, UIKit.CREAM, 14))
	mark.add_child(_rule(_wordmark("These Isles", 44, 5, UIKit.GOLD, 6)))
	var sub := Label.new()
	sub.text = _subtitle()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(1, 1, 1, 0.8)
	col.add_child(sub)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(panel)
	_menu = VBoxContainer.new()
	panel.add_child(_menu)
	if Game.newest_slot() != "":
		_add("Continue", _on_continue)
	_add("New Game", _on_new)
	if SaveSystem.slot_infos(Game.save_dir).any(func(i): return i.ok):
		_add("Load", _on_load)
	_add("Settings", _on_settings)
	_add("Quit", func(): get_tree().quit())
	_menu.get_child(0).grab_focus()
	Audio.play_music("title")

func _add(text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 0)
	b.pressed.connect(cb)
	b.focus_entered.connect(func(): Audio.sfx("cursor"))
	_menu.add_child(b)

## A line of the wordmark: Libre Baskerville (the face on the world's signs), spaced out, with a soft dark halo.
func _wordmark(text: String, size: int, spacing: int, colour: Color, halo: int) -> Label:
	var l := Label.new()
	l.text = text
	var fv := FontVariation.new()
	fv.base_font = load(HEADING_FONT) if ResourceLoader.exists(HEADING_FONT) else ThemeDB.fallback_font
	fv.spacing_glyph = spacing
	l.add_theme_font_override("font", fv)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_shadow_color", Color(0.04, 0.05, 0.09, 0.55))
	l.add_theme_constant_override("shadow_outline_size", halo)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", maxi(2, size / 24))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.09, 0.12, 0.85))
	l.add_theme_constant_override("outline_size", maxi(2, size / 30))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

## "These Isles" between two fine gold rules, each ending in a small diamond.
func _rule(words: Label) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	for side in 2:
		var line := Control.new()
		line.custom_minimum_size = Vector2(150, 44)
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.draw.connect(func():
			var y := line.size.y * 0.55
			var gold := Color(UIKit.GOLD, 0.85)
			var out := 1.0 if side == 0 else -1.0  # from the outer end inwards
			var outer := 0.0 if side == 0 else line.size.x
			var inner := line.size.x if side == 0 else 0.0
			line.draw_line(Vector2(outer + 10.0 * out, y), Vector2(inner, y), gold, 2.0, true)
			var d := Vector2(outer + 5.0 * out, y)
			line.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -5), d + Vector2(5, 0), d + Vector2(0, 5), d + Vector2(-5, 0)]), gold))
		row.add_child(line)
		if side == 0:
			row.add_child(words)
	return row

func _subtitle() -> String:
	if Game.chart.types.is_empty() or Game.dex.ids().is_empty() or Game.moves.ids().is_empty():
		return "Game data missing from this build"
	return "v%s  ·  %d creatures" % [ProjectSettings.get_setting("application/config/version"), Game.dex.ids().size()]

var _chosen := false
var _code := 0  # w56: how far into an old key sequence the player is (see Eggs.feed)

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		_code = Eggs.feed(_code, e.keycode)
		if _code >= Eggs.CODE.size():
			_code = 0
			TitleCat.walk(self)

## Only the first press counts: a quick double-press must not start two games at once.
func _claim() -> bool:
	if _chosen:
		return false
	_chosen = true
	for b in _menu.get_children():
		b.disabled = true
	return true

func _on_continue() -> void:
	if not _claim():
		return
	Audio.sfx("confirm")
	if Game.load_slot(Game.newest_slot()):
		Game.skip_next_autosave = true
		Router.goto_zone(Game.data.zone_id, Game.data.pos, Game.data.facing)

func _on_load() -> void:
	if _chosen:
		return
	Audio.sfx("confirm")
	var slot = await Router.open_menu("save:load")
	if slot != null and _claim():
		Game.skip_next_autosave = true
		Router.goto_zone(Game.data.zone_id, Game.data.pos, Game.data.facing)
	elif _menu.get_child_count() > 0:
		_menu.get_child(0).grab_focus()

var _new_confirmed := false

func _on_new() -> void:
	# a fresh journey will replace the autosave once you leave the house: ask once if there's a journey to lose
	if not _new_confirmed and Game.newest_slot() != "" and not _chosen:
		_new_confirmed = true
		for b in _menu.get_children():
			if b.text == "New Game":
				b.text = "Start afresh? Press again"
		Audio.sfx("bump")
		return
	if not _claim():
		return
	Audio.sfx("confirm")
	Game.new_game()
	Game.skip_next_autosave = true
	var who = await Router.open_menu("name")
	if who is Dictionary:
		Game.data.player_name = str(who.name)
		Game.data.set_flag("player_sprite", str(who.sprite))
		if who.get("look") is Dictionary:
			Game.data.look = who.look
	if Game.data.zone_id == "macc_home":
		ColdOpen.then_morning(Router, Game.data)  # the moor at night, then good morning from Mum (ui/cold_open.gd)
	else:
		Router.goto_zone(Game.data.zone_id, Vector2i(-1, -1), "down")

func _on_settings() -> void:
	Audio.sfx("confirm")
	await Router.open_menu("settings")
	_menu.get_child(0).grab_focus()

const BACKDROPS := [["macclesfield", 14.0, 16.0], ["liverpool", 30.0, 14.0], ["llanberis", 32.0, 20.0]]

const HEADING_FONT := "res://ui/heading_font.tres"
var _cam: Camera3D
var _post: ColorRect  # the overworld's full-screen pass over the backdrop: soft focus, the grade, haze
var _focus := Vector2(14.0, 16.0)
var _t := 0.0

## A slowly drifting view over Macclesfield at golden hour, rendered live behind the menu.
func _backdrop() -> Control:
	var box := SubViewportContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	box.add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	# a different backdrop most launches: Macclesfield, Liverpool's waterfront or Llanberis under the mountain
	var spots := BACKDROPS.filter(func(b): return Game.zone_exists(b[0]))
	var pick: Array = spots[int(Time.get_unix_time_from_system()) % spots.size()] if not spots.is_empty() else ["testbed", 14.0, 16.0]
	for a in DevArgs.user_args():  # dev: --backdrop=<zone> picks one (screenshots)
		for b in spots:
			if a == "--backdrop=" + str(b[0]):
				pick = b
	var zid: String = pick[0]
	_focus = Vector2(float(pick[1]), float(pick[2]))
	var zone := ZoneData.load_id(zid)
	world.add_child(ZoneBuilder.build(zone))
	var sky := SkyAndLight.new()
	world.add_child(sky)
	_post = ColorRect.new()
	_post.set_anchors_preset(Control.PRESET_FULL_RECT)
	_post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = load("res://art/shaders/tilt_shift.gdshader")
	pm.set_shader_parameter("centre", 0.62)
	_post.material = pm
	_post.visible = Settings.quality != "low"
	sky.post = pm
	Game.data.clock_minutes = 18 * 60 + 30
	sky.call_deferred("set_weather", "clear", false)
	_cam = Camera3D.new()
	_cam.fov = 34.0
	world.add_child(_cam)
	_cam.current = true
	_place_cam()
	return box

func _process(delta: float) -> void:
	_t += delta
	if _cam:
		_place_cam()

func _place_cam() -> void:
	var x := _focus.x + sin(_t * 0.05) * 10.0
	_cam.position = Vector3(x, 15.0, _focus.y + 24.0)
	_cam.rotation_degrees = Vector3(-32.0, 0.0, 0.0)

func _shade_gradient() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0.08, 0.09, 0.14, 0.15))
	g.set_color(1, Color(0.08, 0.09, 0.14, 0.75))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	return tex
