extends MenuBase
## The Potteries Museum's finds galleries (see Finds): a room per period, each with a case for every kind of object
## it could show. A case lights up when you give the museum one (or report it, for Treasure and hoards); an empty
## case waits with its label turned down. Left and Right move between cases (Up and Down a row), Confirm on the
## first or last case of a row steps into the next room; the card beside shows the object and one good fact.
## setup arg: "" (dev: "dev" fills a few cases to show it off).

const STAGE := Vector2(760, 452)
const CASE := Vector2(96, 112)
const COLS := 6

var _room := 0
var _sel := 0
var _data: GameStateData
var _stage: Control
var _card: Label
var _cases: Array = []
var _anim := 0.0
var _cols := COLS

func _build() -> void:
	set_title("The finds galleries")
	_data = Game.data
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 18)
	content.add_child(root)
	_stage = Control.new()
	_stage.custom_minimum_size = STAGE
	_stage.clip_contents = true
	_stage.draw.connect(_draw_stage)
	root.add_child(_stage)
	_card = UIKit.label("", 18, UIKit.CREAM)
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.custom_minimum_size = Vector2(380, 0)
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(_card)
	set_hints([["move_left", "Case"], ["move_up", "Row"], ["confirm", "Next room"], ["cancel", "Leave"]])
	_load_room()

func setup(arg: String) -> void:
	if arg == "dev":
		_data = GameStateData.new()
		for id in ["bun_penny", "ring_pull", "cartwheel_penny", "toy_car", "musket_ball", "jetton", "promicroceras", "belemnite", "hildoceras"]:
			_data.set_flag(Finds.FLAG_GIFT + id, "sound")
		_data.set_flag(Finds.FLAG_GIFT + "shotgun_cap", "damaged")
		_room = 6
		_load_room()

func _load_room() -> void:
	var rooms := Finds.rooms()
	_room = posmod(_room, rooms.size())
	_cases = Finds.room_cases(_data, str(rooms[_room].id))
	_sel = clampi(_sel, 0, maxi(0, _cases.size() - 1))
	var p := Finds.room_progress(_data, str(rooms[_room].id))
	header_right.text = "%s: %d of %d cases" % [str(rooms[_room].name), p.x, p.y]
	_refresh()

func _process(delta: float) -> void:
	_anim += delta
	_stage.queue_redraw()
	var n := _cases.size()
	if n == 0:
		return
	var moved := true
	if Input.is_action_just_pressed("move_right"):
		_sel = (_sel + 1) % n
	elif Input.is_action_just_pressed("move_left"):
		_sel = posmod(_sel - 1, n)
	elif Input.is_action_just_pressed("move_down"):
		_sel = mini(n - 1, _sel + _cols)
	elif Input.is_action_just_pressed("move_up"):
		_sel = maxi(0, _sel - _cols)
	elif Input.is_action_just_pressed("confirm"):
		_room += 1
		_sel = 0
		Audio.sfx("confirm")
		_load_room()
		return
	else:
		moved = false
	if moved:
		Audio.sfx("cursor")
		_refresh()

func _refresh() -> void:
	if _card == null or _cases.is_empty():
		return
	var room: Dictionary = Finds.rooms()[_room]
	var c: Dictionary = _cases[_sel]
	var id := str(c.id)
	var t := ""
	if str(c.kind) == "hoard":
		var h := Finds.hoard(id)
		if bool(c.on):
			t = "%s\n\nFound by you, piece by piece, and reported as Treasure.\n\n%s" % [str(h.name), " ".join(PackedStringArray(Finds.hoard_story(id)))]
		else:
			t = "An empty case, the biggest in the room, with a card: RESERVED.\n\nSomewhere in a field there is something they are hoping for."
	else:
		var f := Finds.find(id)
		if bool(c.on):
			var state := " (a bit battered)" if str(_data.flag(Finds.FLAG_GIFT + id)) == "damaged" else ""
			var how := "Reported as Treasure and bought by the museum." if str(c.kind) == "treasure" else "Given by you%s." % state
			t = "%s\n%s\n\n%s\n\n%s" % [str(f.name), str(f.date), str(f.fact), how]
		else:
			t = "An empty case. The label is face down.\n\n%s" % ("A dig might fill it." if str(f.kind) == "detect" else "A low tide might fill it.")
	_card.text = "%s\n%s\n\n%s" % [str(room.name).to_upper(), str(room.blurb), t]

func _draw_stage() -> void:
	var s := STAGE
	# the room: a painted wall, a picture rail, a parquet floor
	var wall: Color = [Color("2e4a5a"), Color("5a3a3a"), Color("4a3a2a"), Color("3a4a3a"), Color("4a2e4a"), Color("2a3a4a"), Color("4a4a3a")][_room % 7]
	_stage.draw_rect(Rect2(Vector2.ZERO, Vector2(s.x, s.y * 0.72)), wall)
	_stage.draw_rect(Rect2(0, 36, s.x, 4), wall.lightened(0.25))
	_stage.draw_rect(Rect2(0, s.y * 0.72, s.x, s.y * 0.28), Color("6a4a2a"))
	for i in 20:
		_stage.draw_line(Vector2(i * 40.0, s.y * 0.72), Vector2(i * 40.0 - 30.0, s.y), Color("5a3a22"), 2.0)
	var font := ThemeDB.fallback_font
	_stage.draw_string(font, Vector2(0, 28), str(Finds.rooms()[_room].name), HORIZONTAL_ALIGNMENT_CENTER, s.x, 24, UIKit.GOLD)
	var rects := _layout()
	for i in _cases.size():
		_draw_case(rects[i], _cases[i], i == _sel)

## Where each case stands: a grid that tightens for a big room, a hoard's case two slots wide.
func _layout() -> Array:
	var slots := 0
	for c in _cases:
		slots += 2 if str(c.kind) == "hoard" else 1
	var cols := COLS if slots <= 12 else 8
	_cols = cols
	var gap := 26.0 if cols == COLS else 16.0
	var w := (STAGE.x - 48.0 - gap * float(cols - 1)) / float(cols)
	var h := CASE.y if slots <= 12 else 96.0
	var out := []
	var slot := 0
	for c in _cases:
		var span := 2 if str(c.kind) == "hoard" else 1
		if slot % cols + span > cols:
			slot += cols - slot % cols
		var at := Vector2(24.0 + float(slot % cols) * (w + gap), 56.0 + float(slot / cols) * (h + 14.0))
		out.append(Rect2(at, Vector2(w * span + gap * (span - 1), h)))
		slot += span
	return out

func _draw_case(r: Rect2, c: Dictionary, sel: bool) -> void:
	var on := bool(c.on)
	# the plinth and the glass box; a lit case glows a little from inside
	_stage.draw_rect(Rect2(r.position + Vector2(6, r.size.y - 30), Vector2(r.size.x - 12, 30)), Color("2a2420"))
	var inside := Rect2(r.position, Vector2(r.size.x, r.size.y - 30))
	_stage.draw_rect(inside, Color("f4e8c8", 0.22) if on else Color(0, 0, 0, 0.35))
	if on:
		_stage.draw_rect(Rect2(inside.position + Vector2(4, inside.size.y - 10), Vector2(inside.size.x - 8, 6)), Color("8a2a2a"))  # the velvet
		if str(c.kind) == "hoard":
			var h := Finds.hoard(str(c.id))
			var ps: Array = h.pieces
			for j in ps.size():
				var f := Finds.find(str(ps[j]))
				FindsArt.draw(_stage, str(f.shape), Color(str(f.col)), inside.position + Vector2(24 + j * (inside.size.x - 48) / maxf(1.0, float(ps.size() - 1)), inside.size.y * 0.5), 0.9)
		else:
			var f := Finds.find(str(c.id))
			FindsArt.draw(_stage, str(f.get("shape", "")), Color(str(f.get("col", "888888"))), inside.get_center(), clampf(inside.size.x / 60.0, 0.9, 1.6), str(_data.flag(Finds.FLAG_GIFT + str(c.id))) == "damaged")
	else:
		_stage.draw_string(ThemeDB.fallback_font, inside.position + Vector2(0, inside.size.y * 0.6), "?", HORIZONTAL_ALIGNMENT_CENTER, inside.size.x, 28, Color(1, 1, 1, 0.18))
	_stage.draw_rect(inside, Color(0.85, 0.9, 1.0, 0.55), false, 2.0)
	_stage.draw_line(inside.position + Vector2(6, 6), inside.position + Vector2(20, 20), Color(1, 1, 1, 0.35), 2.0)  # a glint on the glass
	if sel:
		_stage.draw_rect(r.grow(5), Color(UIKit.GOLD, 0.6 + 0.4 * absf(sin(_anim * 4.0))), false, 3.0)
