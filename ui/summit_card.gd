class_name SummitCard
extends CanvasLayer
## The summit card (wave 59, see Summits): at the top of the screen while the summit's lines play below it. The hill's
## name and its other name, the height in metres and feet, where it is, the lists it counts for, and "BAGGED" the first
## time. The overworld frees it when the lines are done.

const FADE_IN := 0.35

var _panel: PanelContainer
var _v: VBoxContainer

func _ready() -> void:
	layer = 5
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = load("res://ui/theme.tres")
	add_child(root)
	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_constant_override("margin_top", 36)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	_panel = UIKit.panel(Color("1d2230e6"), 16)
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.custom_minimum_size = Vector2(460, 0)
	top.add_child(_panel)
	_v = VBoxContainer.new()
	_v.add_theme_constant_override("separation", 2)
	_panel.add_child(_v)
	_panel.modulate.a = 0.0

## [[text, size, colour]] for the card, top to bottom. Pure, for tests.
static func card_rows(h: Dictionary, first: bool, clear: bool) -> Array:
	var rows := []
	if first:
		rows.append(["BAGGED", 20, UIKit.GOLD])
	rows.append([str(h.name), 38, UIKit.CREAM])
	if str(h.get("also", "")) != "":
		rows.append([str(h.also), 22, UIKit.MUTED])
	rows.append([Summits.height_text(h), 26, UIKit.GOLD])
	rows.append([str(h.area), 20, UIKit.MUTED])
	var lists := Summits.lists_text(h)
	if lists != "":
		rows.append([lists, 19, UIKit.HEATHER.lightened(0.25)])
	if clear:
		rows.append(["A clear day: the view is yours", 19, UIKit.CREAM])
	return rows

func show_hill(h: Dictionary, first: bool, clear: bool) -> void:
	for r in card_rows(h, first, clear):
		var l := UIKit.fit_label(str(r[0]), 640, int(r[1]), 18, r[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_v.add_child(l)
	var tw := create_tween()
	tw.tween_property(_panel, "modulate:a", 1.0, FADE_IN)
