extends SceneTree
## Writes ui/theme.tres: dark slate panels with a soft drop shadow, cream border and text, heather accent; Source Sans 3
## for the interface (ui/ui_font.tres) and Libre Baskerville for headings (ui/heading_font.tres, the HeadingLabel
## variation); and the mouse pointer (art/ui/cursor.png). Rerun after changing colours.
## Usage: godot --headless --path . -s res://tools/make_theme.gd

const SLATE := Color("1d2230f0")
const SLATE_LIGHT := Color("2c3446")
const SLATE_DEEP := Color("141824")
const CREAM := Color("f2e8cf")
const HEATHER := Color("9b6fb0")
const HEATHER_LIGHT := Color("c39ad6")
const GOLD := Color("e8c872")
const MUTED := Color("a9a294")
const SHADOW := Color(0, 0, 0, 0.35)

const UI_FONT := "res://ui/ui_font.tres"
const HEADING_FONT := "res://ui/heading_font.tres"
const CURSOR := "res://art/ui/cursor.png"

func _initialize() -> void:
	var ok := _save_fonts() == OK and _save_cursor() == OK
	var t := Theme.new()
	t.default_font_size = 28
	t.default_font = load(UI_FONT)
	var panel := _box(SLATE, CREAM.darkened(0.08), 2, 8, 18)
	panel.shadow_color = SHADOW
	panel.shadow_size = 10
	panel.shadow_offset = Vector2(0, 4)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	# buttons: plain until you're on them, then a lit slate pill with a heather edge and a bar down its left side
	var normal := _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 6, 10)
	var hover := _box(SLATE_LIGHT, HEATHER, 2, 6, 10)
	hover.border_width_left = 6
	hover.content_margin_left = 10
	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = HEATHER_LIGHT
	focus.shadow_color = Color(HEATHER, 0.35)
	focus.shadow_size = 6
	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = SLATE_DEEP
	for state in ["normal", "disabled"]:
		t.set_stylebox(state, "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("focus", "Button", focus)
	for state in ["pressed", "hover_pressed"]:
		t.set_stylebox(state, "Button", pressed)
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", MUTED)
	t.set_constant("h_separation", "Button", 12)
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.5))
	t.set_constant("shadow_offset_x", "Label", 2)
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_color("default_color", "RichTextLabel", CREAM)
	# HeadingLabel: screen titles and the zone card, in the serif the world's signs use
	t.add_type("HeadingLabel")
	t.set_type_variation("HeadingLabel", "Label")
	t.set_font("font", "HeadingLabel", load(HEADING_FONT))
	t.set_color("font_color", "HeadingLabel", GOLD)
	t.set_color("font_shadow_color", "HeadingLabel", Color(0, 0, 0, 0.45))
	t.set_constant("shadow_outline_size", "HeadingLabel", 4)
	var bar_bg := _box(Color("0d0f15"), CREAM.darkened(0.08), 1, 4, 0)
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", _box(Color("5fbf6a"), Color(0, 0, 0, 0), 0, 4, 0))
	# the odd text box, slider, scroll bar and tooltip match the panels
	var field := _box(SLATE_DEEP, MUTED.darkened(0.3), 2, 6, 10)
	var field_focus := _box(SLATE_DEEP, HEATHER_LIGHT, 2, 6, 10)
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("focus", "LineEdit", field_focus)
	t.set_color("font_color", "LineEdit", CREAM)
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_color("selection_color", "LineEdit", Color(HEATHER, 0.5))
	var tip := _box(SLATE_DEEP, GOLD.darkened(0.2), 1, 6, 10)
	tip.shadow_color = SHADOW
	tip.shadow_size = 6
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", CREAM)
	for sb in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", sb, _box(Color(0, 0, 0, 0.25), Color(0, 0, 0, 0), 0, 4, 2))
		t.set_stylebox("grabber", sb, _box(Color(CREAM, 0.35), Color(0, 0, 0, 0), 0, 4, 2))
		t.set_stylebox("grabber_highlight", sb, _box(Color(HEATHER_LIGHT, 0.7), Color(0, 0, 0, 0), 0, 4, 2))
		t.set_stylebox("grabber_pressed", sb, _box(HEATHER_LIGHT, Color(0, 0, 0, 0), 0, 4, 2))
	t.set_stylebox("slider", "HSlider", _box(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 0, 3, 3))
	t.set_stylebox("grabber_area", "HSlider", _box(HEATHER, Color(0, 0, 0, 0), 0, 3, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(HEATHER_LIGHT, Color(0, 0, 0, 0), 0, 3, 3))
	t.set_constant("separation", "VBoxContainer", 6)
	t.set_constant("separation", "HBoxContainer", 10)
	var err := ResourceSaver.save(t, "res://ui/theme.tres")
	print("theme: ", error_string(err))
	quit(0 if err == OK and ok else 1)

func _box(bg: Color, border: Color, bw: int, radius: int, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	s.anti_aliasing = true  # the boxes scale with the window: smooth corners at any size
	s.anti_aliasing_size = 0.8
	return s

## The interface face (Source Sans 3 at a sturdy Medium weight, light text on dark panels) and the heading face
## (Libre Baskerville Bold), both variable fonts bundled in art/fonts.
func _save_fonts() -> Error:
	var wght := TextServerManager.get_primary_interface().name_to_tag("wght")
	var ui := FontVariation.new()
	ui.base_font = load("res://art/fonts/source_sans_3/SourceSans3.ttf")
	ui.variation_opentype = {wght: 500}
	ui.spacing_top = -1  # Source Sans sets its lines a little taller than the old default face: keep menus the height they were
	ui.spacing_bottom = -1
	var head := FontVariation.new()
	head.base_font = load("res://art/fonts/libre_baskerville/LibreBaskerville.ttf")
	head.variation_opentype = {wght: 700}
	head.spacing_glyph = 1
	var err := ResourceSaver.save(ui, UI_FONT)
	if err == OK:
		err = ResourceSaver.save(head, HEADING_FONT)
	print("fonts: ", error_string(err))
	return err

## The mouse pointer: a cream arrow with a dark slate edge and a heather tip, 32 px (hotspot at its point).
func _save_cursor() -> Error:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var arrow := PackedVector2Array([Vector2(1, 1), Vector2(1, 23), Vector2(7, 18), Vector2(11, 27), Vector2(15, 25),
		Vector2(11, 17), Vector2(19, 17)])
	var shadow := PackedVector2Array()
	for p in arrow:
		shadow.append(p + Vector2(1.5, 2))
	for y in n:
		for x in n:
			var c := Vector2(x + 0.5, y + 0.5)
			var inside := Geometry2D.is_point_in_polygon(c, arrow)
			var near := _near_edge(c, arrow, 1.6)
			if inside and not near:
				var k := clampf((c.y - 1.0) / 26.0, 0.0, 1.0)
				img.set_pixel(x, y, CREAM.lerp(HEATHER_LIGHT, k * k * 0.6))
			elif inside or near:
				img.set_pixel(x, y, Color("1a1e2a"))
			elif Geometry2D.is_point_in_polygon(c, shadow):
				img.set_pixel(x, y, Color(0, 0, 0, 0.3))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CURSOR.get_base_dir()))
	var err := img.save_png(CURSOR)
	print("cursor: ", error_string(err))
	return err

static func _near_edge(p: Vector2, poly: PackedVector2Array, d: float) -> bool:
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < d:
			return true
	return false
