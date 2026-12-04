class_name SummitsTab
extends RefCounted
## The Almanac's Summits page (wave 59, core/summits.gd): the tick list. The title held, the next one and the tallies
## for the classic lists sit above a list of the hills, a tick for each one bagged; beside it the focused hill's card:
## height, where it is, the lists it counts for, the date you bagged it, and once you have had it, the clear-day view
## and the one true thing. A hill not yet bagged keeps its view to itself.

const PANEL := Color("1d2230f0")
const ROW_H := 40

var _menu: MenuBase
var _detail: VBoxContainer
var _buttons: Array = []
var _rows: Array = []

func _init(menu: MenuBase) -> void:
	_menu = menu

## The lines over the list: the tally and title, the next title, then one line per classic list.
static func standing_lines(d: GameStateData) -> Array:
	var t := Summits.current_title(d)
	var nx := Summits.next_title(d)
	var lines := ["%d of %d hills bagged. %s" % [Summits.bagged_count(d), Summits.total(), ("Title: %s." % str(t.name)) if not t.is_empty() else "No title yet."]]
	if not nx.is_empty():
		lines.append("Next: %s at %d, with a %s for the shelf at home." % [str(nx.name), int(nx.at), str(nx.keepsake.name)])
	else:
		lines.append("Every hill in the book. Morag at the Nevis Inn has drawn a line under you.")
	return lines

## What the card beside the list says: [[text, colour], ...].
static func detail_lines(d: GameStateData, r: Dictionary) -> Array:
	var h: Dictionary = r.hill
	var lines := [[Summits.height_text(h), UIKit.GOLD], [str(h.area), UIKit.MUTED]]
	if Summits.lists_text(h) != "":
		lines.append(["Counts for: " + Summits.lists_text(h), UIKit.CREAM])
	if not r.bagged:
		lines.append(["Not bagged yet. Touch the %s on top to count it." % Summits.marker_name(h), UIKit.MUTED])
		if str(h.get("needs", "")) != "":
			lines.append(["The last bit wants %s." % FieldMoves.NAMES.get(str(h.needs), str(h.needs)), UIKit.MUTED])
		return lines
	var when := LeagueTab.date_text(str(r.date))
	lines.append(["Bagged %s" % (when if when != "" else "some time ago"), UIKit.GOLD])
	lines.append([str(h.fact), UIKit.CREAM])
	if r.view:
		lines.append(["On a clear day: " + str(h.view), UIKit.CREAM])
	else:
		lines.append(["You have not had the view from here yet. Go back on a clear day.", UIKit.MUTED])
	return lines

func build(parent: Control) -> void:
	_rows = Summits.rows(Game.data)
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 22)
	parent.add_child(row)
	var lp := UIKit.panel(Color("14182299"), 10)
	lp.custom_minimum_size = Vector2(520, 0)
	lp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(lp)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	lp.add_child(left)
	for l in standing_lines(Game.data):
		var t := UIKit.label(str(l), 19, UIKit.GOLD)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		left.add_child(t)
	var sl := UIKit.scroll_list(4)
	left.add_child(sl[0])
	var dp := UIKit.panel(PANEL, 18)
	dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(dp)
	var dsc := ScrollContainer.new()
	dsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dp.add_child(dsc)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 10)
	dsc.add_child(_detail)
	for r in _rows:
		var b: Button = _menu.make_button(_row_text(r), func(): pass)
		b.custom_minimum_size = Vector2(0, ROW_H)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_theme_font_size_override("font_size", 20)
		if not r.bagged:
			b.add_theme_color_override("font_color", UIKit.MUTED)
		b.focus_entered.connect(_show.bind(r))
		sl[1].add_child(b)
		_buttons.append(b)
	var tally := UIKit.label("\n".join(Summits.list_lines(Game.data)), 18, UIKit.MUTED)
	tally.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(tally)
	UIKit.wrap_focus(_buttons)
	UIKit.focus_later(_buttons[0])
	UIKit.key_scroll(dsc)
	_show(_rows[0])

func _row_text(r: Dictionary) -> String:
	return ("* " if r.bagged else "   ") + str(r.hill.name)  # a tick (star) for a hill bagged

func _show(r: Dictionary) -> void:
	UIKit.clear(_detail)
	_detail.add_child(UIKit.label(Summits.full_name(r.hill), 28, UIKit.GOLD if r.bagged else UIKit.CREAM))
	for l in detail_lines(Game.data, r):
		var t := UIKit.label(str(l[0]), 21, l[1])
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.add_child(t)
