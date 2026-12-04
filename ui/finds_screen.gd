extends MenuBase
## The dig (see Finds), two ways:
##  - detect: sweep the coil over a ploughed field or a beach with the direction keys. The detector beeps faster and
##    louder over metal, in a low grunt for iron, a middle note for foil, ring-pulls, lead and gold, a high one for
##    copper and silver, and the number bounces about to say the same. Confirm digs where you stand. In the hole,
##    Down swings the spade (quick) and Confirm scrapes with the trowel (careful); the pinpointer sings louder as you
##    get close, and a spade that goes through a find nicks it. The light goes (or the tide comes in) as you work.
##  - fossil: walk the foreshore at low tide. Confirm by a nodule to split it: Left and Right turn the chisel to the
##    seam, Confirm strikes as the power swings; too soft only cracks it, too hard shatters it. Loose finds you pick
##    up, footprints you photograph. The cliff foot is richer, and stones come down there. The sea comes back.
## Closes with {"found": [{id, damaged}]} (whatever you had when the time ran out or you packed up).
## setup arg: "detect:<site>" or "fossil:<site>" (dev: "dev" shows a sweep over a find, "dev_split" a nodule).

const STAGE := Vector2(1184, 440)
const DPX := 39.0                       # pixels per metre, detecting
const DO := Vector2(14, 6)             # where the field's top left sits
const SPX := 33.0                       # pixels per metre, on the shore
const SO := Vector2(14, 70)             # the shore's top left (the cliff face is drawn above it)
const PANEL_X := 846.0
const WALK := 3.2                       # metres a second
const TROWEL_COOL := 0.55
const SPADE_COOL := 0.38
const EMPTY_HOLE_COST := 3.0            # seconds lost digging where there's nothing
const STRIKE_COOL := 0.45
const POWER_HZ := 0.85
const POWER_HZ_EASY := 0.55
const ROCKFALL_WARN := 1.6
const SR := 22050
const TONE_LABEL := {"low": "IRON?", "mid": "MID", "high": "HIGH"}
const METAL_COL := {"iron": Color("8a4a3a"), "foil": Color("a8a8a8"), "tab": Color("a8b8c8"), "gold": Color("e0b030"), "lead": Color("6a6a7a"), "copper": Color("c8783a"), "silver": Color("e8ecf0")}
const STRATA := {"whitby": ["3a3a40", "4a4a52", "2e2e34"], "hunstanton": ["e8e4d8", "b04a3a", "8a6a3a"], "wight": ["b06a4a", "8a5a4a", "c8a070"],
	"staffin": ["3a3a3a", "5a5048", "2a2a2e"], "kilve": ["6a7a88", "4a5868", "8a96a0"], "glamorgan": ["8a8a80", "6a6a64", "a8a49a"]}
const STRATA_DEFAULT := ["6a7080", "50586a", "8a8f9a"]
const NEAR_LINE := {"loose": "Something loose on the shingle. Confirm to pick it up.", "print": "A footprint in the ledge. Confirm to photograph it."}
const REFRESH_EVERY := 0.2

var _mode := "detect"
var _site_id := ""
var _site: Dictionary = {}
var _rng := Rng.new(int(Time.get_ticks_usec()))
var _easy := false
var _f: Dictionary = {}
var _t := 0.0
var _total := Finds.SWEEP_TIME
var _pos := Vector2(10.0, 5.0)
var _phase := "sweep"                   # sweep, dig, split, over
var _hole: Dictionary = {}
var _item: Dictionary = {}
var _cool := 0.0
var _chisel := 0.0
var _pow_t := 0.0
var _found: Array = []
var _msg := ""
var _sig: Dictionary = {"s": 0.0, "i": -1, "vdi": 0}
var _vdi := -1
var _beep_t := 0.0
var _pin_t := 0.0
var _rumble := -1.0
var _rock_check := 0.0
var _shake := 0.0
var _flash := 0.0
var _pop: Dictionary = {}               # the find just out of the ground: {id, damaged, t, empty}
var _holes: Array = []                  # [pos (m), filled-in: bool]
var _anim := 0.0
var _closing := false
var _refresh_t := 0.0
var _stage: Control
var _info: Label
# decoration, made once
var _furrows: Array = []
var _stones: Array = []
var _strata: Array = []

static var _beeps: Dictionary = {}

func _build() -> void:
	set_title("Finds")
	_easy = Settings.easy_darts
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 6)
	content.add_child(root)
	_stage = Control.new()
	_stage.custom_minimum_size = STAGE
	_stage.clip_contents = true
	_stage.draw.connect(_draw_stage)
	root.add_child(_stage)
	_info = UIKit.label("", 22, UIKit.CREAM)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_info)
	_make_beeps()

func setup(arg: String) -> void:
	var p := arg.split(":")
	if p[0].begins_with("dev"):
		_dev(p[0])
		return
	_mode = "fossil" if p[0] == "fossil" else "detect"
	_site_id = p[1] if p.size() > 1 else ""
	_start()

func _start() -> void:
	_site = Finds.site(_site_id)
	_t = 0.0
	_found = []
	_holes = []
	_phase = "sweep"
	if _mode == "detect":
		_f = Finds.field(_site_id, Game.data, _rng)
		_total = Finds.SWEEP_TIME_EASY if _easy else Finds.SWEEP_TIME
		_pos = Vector2(Finds.FIELD.x * 0.5, Finds.FIELD.y * 0.35)
		_msg = "Sweep low and slow. Listen for the tone. Confirm digs where the coil is."
		set_title("Detecting: " + str(_site.get("place", "a field")))
	else:
		_f = Finds.shore(_site_id, _rng)
		_total = Finds.TIDE_TIME_EASY if _easy else Finds.TIDE_TIME
		_pos = Vector2(Finds.SHORE.x * 0.5, Finds.CLIFF_FOOT + 2.5)
		_msg = "Low tide. Walk the foreshore, look for nodules with a keel showing, and keep an eye on the sea."
		set_title("Fossil hunting: " + str(_site.get("place", "the shore")))
	_decorate()
	_hints()
	_refresh()

func _dev(which: String) -> void:
	_site_id = "roaches" if which == "dev" else "charmouth"
	_mode = "detect" if which == "dev" else "fossil"
	_rng = Rng.new(7)
	_start()
	_t = 41.0
	if _mode == "detect":
		var tg: Dictionary = _f.targets[0]
		_pos = tg.pos + Vector2(0.25, 0.1)
		_found = [{"id": "bun_penny", "damaged": false}, {"id": "musket_ball", "damaged": false}]
		_holes = [[Vector2(4, 3), false], [Vector2(13, 8), true]]
	else:
		_item = _f.items[2]
		_item.id = "asteroceras"
		_item.crack = 0.55
		_phase = "split"
		_chisel = float(_item.seam) + 0.2
		_pow_t = 0.4
	_hints()
	_refresh()

# ---- sound: the detector's beeps, made once

func _make_beeps() -> void:
	if not _beeps.is_empty():
		return
	_beeps["low"] = _tone(150.0, 0.11, true)
	_beeps["mid"] = _tone(620.0, 0.07, false)
	_beeps["high"] = _tone(1180.0, 0.06, false)
	_beeps["pin"] = _tone(2000.0, 0.035, false)

static func _tone(freq: float, dur: float, square: bool) -> AudioStreamWAV:
	var n := int(SR * dur)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var t := float(i) / SR
		var env := minf(1.0, float(i) / 80.0) * minf(1.0, float(n - i) / 200.0)
		var v := sin(TAU * freq * t)
		if square:
			v = signf(v) * 0.6 + sin(TAU * freq * 2.0 * t) * 0.2
		bytes.encode_s16(i * 2, int(clampf(v * env * 0.5, -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SR
	s.data = bytes
	return s

func _beep(kind: String, strength: float) -> void:
	if _beeps.has(kind):
		Audio.play_stream(_beeps[kind], lerpf(-16.0, -3.0, strength), 1.0 + strength * 0.12)

# ---- the loop

func _process(delta: float) -> void:
	_anim += delta
	_shake = maxf(0.0, _shake - delta)
	_flash = maxf(0.0, _flash - delta)
	_stage.queue_redraw()
	if _f.is_empty() or _closing:
		return
	if not _pop.is_empty():
		_pop.t = float(_pop.t) + delta
		_t += delta
		if float(_pop.t) > 1.7:
			_pop = {}
			_phase = "sweep"
			_hints()
		_refresh()
		return
	if _phase != "over":
		_t += delta
		if _t >= _total:
			_end("The light's going. Time to pack up." if _mode == "detect" and str(_f.ground) == "plough" else "The tide's in. Back up the beach with what you've got.")
			return
	_cool = maxf(0.0, _cool - delta)
	match _phase:
		"sweep":
			if _mode == "detect":
				_sweep(delta)
			else:
				_walk_shore(delta)
		"dig":
			_dig(delta)
		"split":
			_split(delta)
	_refresh_t -= delta
	if _refresh_t <= 0.0:
		_refresh_t = REFRESH_EVERY
		_refresh()

func _move(delta: float, lo: Vector2, hi: Vector2) -> void:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_pos = (_pos + v * WALK * delta).clamp(lo, hi)

func _water() -> float:
	if _mode == "fossil":
		return Finds.tide_line(_t, _total)
	if str(_f.ground) == "beach":
		return Finds.tide_line(_t, _total, Finds.FIELD.y * 0.45, Finds.FIELD.y + 0.5)
	return 999.0

# ---- detecting

func _sweep(delta: float) -> void:
	var water := _water()
	_move(delta, Vector2(0.3, 0.3), Vector2(Finds.FIELD.x - 0.3, minf(Finds.FIELD.y - 0.3, water - 0.4)))
	for t in _f.targets:  # the sea takes what it covers
		if not bool(t.dug) and float(t.pos.y) > water:
			t.dug = true
			t.lost = true
	_sig = Finds.signal_at(_f, _pos, Finds.COIL_EASY if _easy else Finds.COIL)
	var s := float(_sig.s)
	if s > 0.04:
		_beep_t -= delta
		if _beep_t <= 0.0:
			var tg: Dictionary = _f.targets[int(_sig.i)]
			_vdi = Finds.vdi_read(int(_sig.vdi), float(tg.depth), _rng)
			_beep(Finds.tone(_vdi), s)
			_beep_t = lerpf(0.45, 0.07, s)
	else:
		_beep_t = 0.0
		_vdi = -1
	if _cool <= 0.0 and Input.is_action_just_pressed("confirm"):
		var i := Finds.target_under(_f, _pos)
		if i < 0:
			_t += EMPTY_HOLE_COST
			_holes.append([_pos, true])
			_cool = 0.6
			Audio.sfx_at("cut", -8.0, 0.8)
			_msg = "Nothing under there but worms. You fill it in neatly. Pinpoint first: dig on the loudest spot."
		else:
			_hole = Finds.hole(_f, i)
			_phase = "dig"
			_cool = 0.3
			_holes.append([_pos, false])
			_msg = "Down swings the spade, Confirm scrapes with the trowel. Watch the pinpointer."
			_hints()

func _dig(delta: float) -> void:
	var p := Finds.pinpoint(_hole)
	if p > 0.02:
		_pin_t -= delta
		if _pin_t <= 0.0:
			_beep("pin", p)
			_pin_t = lerpf(0.5, 0.06, p)
	if _cool > 0.0:
		return
	var kit := ""
	if Input.is_action_just_pressed("move_down"):
		kit = "spade"
	elif Input.is_action_just_pressed("confirm"):
		kit = "trowel"
	if kit == "":
		return
	_cool = SPADE_COOL if kit == "spade" else TROWEL_COOL
	_t += 0.25 if kit == "spade" else 0.45   # the trowel is slow work
	Audio.sfx_at("cut", -6.0 if kit == "spade" else -12.0, 0.75 if kit == "spade" else 1.35)
	var r := Finds.dig(_hole, kit, _rng, _easy)
	var tg: Dictionary = _f.targets[int(_hole.i)]
	match r:
		"clean", "struck":
			tg.dug = true
			var dmg := r == "struck"
			_found.append({"id": str(tg.id), "damaged": dmg})
			_pop = {"id": str(tg.id), "damaged": dmg, "t": 0.0}
			_holes[_holes.size() - 1][1] = true
			if dmg:
				Audio.sfx("hit")
				_shake = 0.3
				_msg = "CLANG. Straight through it with the spade. It's out, but it's nicked."
			else:
				Audio.sfx("item")
				_msg = "Out it comes, clean as you like." if not Finds.is_junk(str(tg.id)) else "Out it comes. Ah."
		_:
			_msg = "%d cm down." % int(_hole.depth)

func _on_cancel() -> void:
	if _closing:
		return
	if _phase == "dig":
		_holes[_holes.size() - 1][1] = true
		_phase = "sweep"
		_msg = "You fill the hole back in and move on. Whatever it was can stay a mystery."
		_hints()
		return
	if _phase == "split":
		_phase = "sweep"
		_msg = "You leave that one for the next person."
		_hints()
		return
	_end("You pack up early.")

# ---- the shore

func _walk_shore(delta: float) -> void:
	var water := _water()
	_move(delta, Vector2(0.5, 0.4), Vector2(Finds.SHORE.x - 0.5, minf(Finds.SHORE.y - 0.3, water - 0.3)))
	for it in _f.items:
		if not bool(it.done) and float(it.pos.y) > water:
			it.done = true
			it.lost = true
	_rockfall(delta)
	var near := _nearest()
	if near.is_empty():
		if _rumble < 0.0:
			_msg = "Walk the foreshore. The sea's at %d metres and coming." % int(maxf(0.0, water - Finds.CLIFF_FOOT))
	else:
		if str(near.sort) == "nodule":
			_msg = "A nodule, and there's a keel showing. Confirm to split it." if bool(near.tell) else "A nodule. Confirm to split it."
		else:
			_msg = NEAR_LINE[str(near.sort)]
	if _cool > 0.0 or near.is_empty() or not Input.is_action_just_pressed("confirm"):
		return
	_cool = 0.3
	match str(near.sort):
		"nodule":
			_item = near
			_phase = "split"
			_chisel = 0.0
			_pow_t = _rng.roll() * 2.0
			_msg = "Turn the chisel to the seam with Left and Right. Confirm strikes."
			_hints()
		"loose":
			near.done = true
			_found.append({"id": str(near.id), "damaged": false})
			_pop = {"id": str(near.id), "damaged": false, "t": 0.0}
			Audio.sfx("item")
		"print":
			near.done = true
			_flash = 0.35
			_found.append({"id": str(near.id), "damaged": false})
			_pop = {"id": str(near.id), "damaged": false, "t": 0.0}
			Audio.sfx("confirm")

func _nearest() -> Dictionary:
	var best: Dictionary = {}
	var bd := 1.0
	for it in _f.items:
		if bool(it.done):
			continue
		var d := _pos.distance_to(it.pos)
		if d < bd:
			bd = d
			best = it
	return best

## Under the cliff, now and then the cliff lets go: a warning rumble, and a second and a half to step back out.
func _rockfall(delta: float) -> void:
	var under := _pos.y < Finds.CLIFF_FOOT
	if _rumble >= 0.0:
		_rumble -= delta
		_shake = 0.2
		if not under:
			_rumble = -1.0
			_msg = "Stones clatter down where you were standing. Lesson learned."
			return
		if _rumble < 0.0:
			_end("A stone the size of a fist lands beside you. You're fine. You're also done for the day: the code says keep away from the cliff foot, and now you know why.")
		return
	if not under:
		return
	_rock_check += delta
	if _rock_check >= 1.0:
		_rock_check = 0.0
		if _t > 8.0 and _rng.roll() < (0.03 if _easy else 0.06):
			_rumble = ROCKFALL_WARN
			Audio.sfx_at("scramble", 0.0, 0.6)
			_msg = "A rumble and a trickle of grit from above. Move!"

func _power() -> float:
	return 0.5 - 0.5 * cos(_pow_t * TAU * (POWER_HZ_EASY if _easy else POWER_HZ))

func _split(delta: float) -> void:
	if bool(_item.cliff):
		_rockfall(delta)
	if _phase != "split":
		return
	var turn := Input.get_axis("move_left", "move_right")
	_chisel = clampf(_chisel + turn * 1.3 * delta, -1.6, 1.6)
	_pow_t += delta
	if _cool > 0.0 or not Input.is_action_just_pressed("confirm"):
		return
	_cool = STRIKE_COOL
	var err := wrapf(_chisel - float(_item.seam), -PI * 0.5, PI * 0.5)
	var pw := _power()
	var r := Finds.strike(_item, err, pw, _easy)
	_pow_t = _rng.roll() * 2.0
	Audio.sfx_at("hit", -4.0 if r != "tap" else -12.0, 1.4 if r == "tap" else 1.0)
	_shake = 0.12 if r == "tap" else 0.22
	match r:
		"tap":
			_msg = "Tink. Too soft: barely a hairline."
		"crack":
			_msg = "A crack runs along it. %s" % ("Nearly there." if float(_item.crack) > 0.6 else "Line the chisel up better.")
		"split", "shatter":
			var dmg := r == "shatter"
			var id := str(_item.id)
			if id != "":
				_found.append({"id": id, "damaged": dmg})
				Audio.sfx("item" if not dmg else "hit")
			_pop = {"id": id, "damaged": dmg, "t": 0.0, "empty": id == ""}
			if id == "":
				_msg = "It opens like a book... on nothing. Most of them do." if not dmg else "It flies into bits. Nothing in it, at least."
			else:
				_msg = "It opens like a book." if not dmg else "Too hard: it's in bits. You gather up the pieces."

# ---- the end

func _end(line: String) -> void:
	if _closing:
		return
	_phase = "over"
	_closing = true
	_msg = line
	_refresh()
	get_tree().create_timer(1.8).timeout.connect(func(): close({"found": _found}))

func _hints() -> void:
	match _phase:
		"dig":
			set_hints([["move_down", "Spade"], ["confirm", "Trowel"], ["cancel", "Fill it in"]])
		"split":
			set_hints([["move_left", "Turn"], ["move_right", "Turn"], ["confirm", "Strike"], ["cancel", "Leave it"]])
		_:
			set_hints([["move_up", "Move"], ["confirm", "Dig" if _mode == "detect" else "Split / pick up"], ["cancel", "Pack up"]])

func _refresh() -> void:
	if _info == null:
		return
	var real := _found.filter(func(f): return not Finds.is_junk(str(f.id))).size()
	var junk := _found.size() - real
	_info.text = "%s\nFinds: %d%s     %s left: %d s" % [_msg, real, "  (and %d bits of rubbish)" % junk if junk > 0 else "",
		"Light" if _mode == "detect" and str(_f.get("ground", "")) == "plough" else "Tide", int(maxf(0.0, _total - _t))]

# ---- drawing

func _decorate() -> void:
	var r := Rng.new(17 + _site_id.hash())
	_furrows.clear()
	_stones.clear()
	_strata.clear()
	for i in 26:
		_furrows.append(r.roll_range(-0.15, 0.15))
	for i in 90:
		_stones.append([Vector2(r.roll(), r.roll()), r.roll_range(1.5, 4.0), r.roll()])
	for i in 9:
		_strata.append([r.roll_range(4.0, 12.0), r.roll()])

func _m2d(p: Vector2) -> Vector2:
	return DO + p * DPX

func _m2s(p: Vector2) -> Vector2:
	return SO + p * SPX

func _draw_stage() -> void:
	if _f.is_empty():
		return
	var jolt := Vector2(sin(_anim * 70.0), cos(_anim * 53.0)) * 4.0 * _shake
	_stage.draw_set_transform(jolt)
	if _mode == "detect":
		_draw_field()
	else:
		_draw_shore()
	_stage.draw_set_transform(Vector2.ZERO)
	_draw_panel()
	if _phase == "dig":
		_draw_hole()
	elif _phase == "split":
		_draw_split()
	if not _pop.is_empty():
		_draw_pop()
	if _flash > 0.0:
		_stage.draw_rect(Rect2(Vector2.ZERO, STAGE), Color(1, 1, 1, _flash * 2.0))

func _draw_field() -> void:
	var beach := str(_f.ground) == "beach"
	var fsz := Finds.FIELD * DPX
	var base := Color("e2cf9a") if beach else Color("6b4a32")
	_stage.draw_rect(Rect2(DO, fsz), base)
	if beach:
		for s in _stones:  # shells and pebbles
			_stage.draw_circle(DO + Vector2(s[0].x * fsz.x, s[0].y * fsz.y), float(s[1]) * 0.6, Color("c8b890").lerp(Color("f4ecd8"), float(s[2])))
	else:
		var rows := _furrows.size()
		for i in rows:  # furrows across the field, each with a light ridge and a dark trough
			var y := DO.y + (float(i) + 0.5) * fsz.y / float(rows)
			var w := float(_furrows[i]) * 10.0
			_stage.draw_line(Vector2(DO.x, y + w), Vector2(DO.x + fsz.x, y - w), Color("4e3424"), 5.0)
			_stage.draw_line(Vector2(DO.x, y + w - 5.0), Vector2(DO.x + fsz.x, y - w - 5.0), Color("8a6446"), 2.0)
		for s in _stones:  # flints and chalk
			var at := DO + Vector2(s[0].x * fsz.x, s[0].y * fsz.y)
			_stage.draw_circle(at, float(s[1]), Color("d8d0c0") if float(s[2]) > 0.7 else Color("3a3a40"))
	var water := _water()
	if water < Finds.FIELD.y + 0.4:  # the sea, foam at its edge
		var wy := DO.y + water * DPX
		_stage.draw_rect(Rect2(DO.x, wy, fsz.x, DO.y + fsz.y - wy), Color("4f86a0"))
		_stage.draw_rect(Rect2(DO.x, wy - 12.0, fsz.x, 12.0), Color("b8a87a"))  # wet sand
		for i in 24:
			var x := DO.x + float(i) * fsz.x / 24.0
			_stage.draw_circle(Vector2(x + sin(_anim * 2.0 + i) * 6.0, wy), 6.0, Color(1, 1, 1, 0.8))
	for h in _holes:  # filled holes show as a turned patch; open ones as a pit
		var hp := _m2d(h[0])
		_stage.draw_circle(hp, 11.0, Color("3b2618") if not bool(h[1]) else Color("5a3d28"))
		if bool(h[1]):
			_stage.draw_arc(hp, 11.0, 0.0, TAU, 12, Color("2e1e14"), 1.5)
	# the detectorist's arm, the shaft and the coil
	var cp := _m2d(_pos)
	var sg := float(_sig.s)
	_stage.draw_line(cp + Vector2(0, 0), Vector2(cp.x + 60.0, DO.y + fsz.y + 30.0), Color("2a2a2a"), 4.0)
	var coil_r := (Finds.COIL_EASY if _easy else Finds.COIL) * DPX * 0.55
	if sg > 0.04:
		_stage.draw_circle(cp, coil_r + 6.0 + 8.0 * sg * absf(sin(_anim * 9.0)), Color(1.0, 0.9, 0.4, 0.15 + 0.35 * sg))
	_stage.draw_arc(cp, coil_r, 0.0, TAU, 28, Color("1a1a1a"), 7.0)
	_stage.draw_arc(cp, coil_r, 0.0, TAU, 28, Color("e0a020"), 3.0)
	_stage.draw_line(cp + Vector2(-coil_r * 0.6, 0), cp + Vector2(coil_r * 0.6, 0), Color("1a1a1a"), 3.0)

func _draw_shore() -> void:
	var fsz := Finds.SHORE * SPX
	var strata: Array = STRATA.get(_site_id, STRATA_DEFAULT)
	# the cliff face, in bands
	var ytop := 0.0
	for i in _strata.size():
		var h := float(_strata[i][0])
		_stage.draw_rect(Rect2(SO.x, ytop, fsz.x, h), Color(str(strata[i % 3])).lerp(Color.BLACK, float(_strata[i][1]) * 0.15))
		ytop += h
	_stage.draw_rect(Rect2(SO.x, ytop, fsz.x, SO.y - ytop), Color(str(strata[0])).darkened(0.2))
	# the foreshore: the cliff foot rubble, then shingle and sand
	_stage.draw_rect(Rect2(SO, fsz), Color("a89a82"))
	_stage.draw_rect(Rect2(SO, Vector2(fsz.x, Finds.CLIFF_FOOT * SPX)), Color("7c7266"))
	for s in _stones:
		var at := SO + Vector2(s[0].x * fsz.x, s[0].y * fsz.y)
		_stage.draw_circle(at, float(s[1]) * 0.9, Color("8a8070").lerp(Color("d0c8b8"), float(s[2])))
	var water := _water()
	var wy := SO.y + water * SPX
	if water < Finds.SHORE.y + 0.4:
		_stage.draw_rect(Rect2(SO.x, wy, fsz.x, SO.y + fsz.y - wy), Color("3f7690"))
		for i in 26:
			var x := SO.x + float(i) * fsz.x / 26.0
			_stage.draw_circle(Vector2(x + sin(_anim * 2.0 + i) * 6.0, wy), 5.0, Color(1, 1, 1, 0.8))
	for it in _f.items:
		if bool(it.done):
			continue
		var p := _m2s(it.pos)
		match str(it.sort):
			"nodule":
				_stage.draw_circle(p + Vector2(2, 3), 12.0, Color(0, 0, 0, 0.25))
				_stage.draw_circle(p, 12.0, Color("5a5e66"))
				_stage.draw_circle(p + Vector2(-2, -2), 10.0, Color("7a7e86"))
				if bool(it.tell):  # a keel showing at the edge
					_stage.draw_arc(p, 10.0, float(it.seam) - 0.6, float(it.seam) + 0.6, 6, Color("c8b48a"), 2.0)
			"loose":
				_stage.draw_circle(p, 5.0 + 1.5 * absf(sin(_anim * 3.0 + p.x)), Color(1, 1, 0.8, 0.35))
				_stage.draw_circle(p, 4.0, Color("d8c8a0"))
			"print":
				_stage.draw_rect(Rect2(p - Vector2(22, 16), Vector2(44, 32)), Color("6a6a70"))
				FindsArt.draw(_stage, "print", Color("3a3a40"), p, 0.7)
	var me := _m2s(_pos)
	_stage.draw_circle(me + Vector2(0, 10), 8.0, Color(0, 0, 0, 0.3))
	_stage.draw_rect(Rect2(me - Vector2(6, 10), Vector2(12, 18)), Color("c04a3a"))  # a red waterproof, obviously
	_stage.draw_circle(me - Vector2(0, 15), 6.0, Color("e0b890"))
	if _rumble >= 0.0:
		for i in 6:
			var fx := SO.x + fmod(_pos.x * SPX + float(i) * 37.0, fsz.x)
			_stage.draw_circle(Vector2(fx, SO.y + (ROCKFALL_WARN - _rumble) * 40.0 + i * 7.0), 3.0, Color("5a5048"))

func _draw_panel() -> void:
	var x := PANEL_X
	var w := STAGE.x - x - 8.0
	_stage.draw_rect(Rect2(x, 8, w, STAGE.y - 16), Color(0.06, 0.07, 0.1, 0.92))
	var font := ThemeDB.fallback_font
	# the time bar: the sun going down, or the sea coming in
	var left := clampf(1.0 - _t / _total, 0.0, 1.0)
	_stage.draw_rect(Rect2(x + 16, 24, w - 32, 12), Color("2a2e3a"))
	_stage.draw_rect(Rect2(x + 16, 24, (w - 32) * left, 12), Color("e8c872").lerp(Color("c0503a"), 1.0 - left))
	if _mode == "detect":
		# the detector's screen: the number, the tone and a strength bar
		var lcd := Rect2(x + 16, 54, w - 32, 150)
		_stage.draw_rect(lcd, Color("9fb08a"))
		_stage.draw_rect(lcd, Color("2a3424"), false, 3.0)
		var num := "--" if _vdi < 0 else "%02d" % _vdi
		_stage.draw_string(font, Vector2(lcd.position.x + 20, lcd.position.y + 86), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 72, Color("1c2418"))
		var tn: String = "" if _vdi < 0 else TONE_LABEL[Finds.tone(_vdi)]
		_stage.draw_string(font, Vector2(lcd.position.x + 150, lcd.position.y + 50), tn, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("1c2418"))
		var bars := int(float(_sig.s) * 10.0)
		for i in 10:
			_stage.draw_rect(Rect2(lcd.position.x + 20 + i * 24, lcd.position.y + 112, 18, 22), Color("1c2418") if i < bars else Color("8a9a78"))
		_stage.draw_string(font, Vector2(x + 16, 238), "Iron  Foil  Gold?  Lead  Copper  Silver", HORIZONTAL_ALIGNMENT_LEFT, w - 32, 15, UIKit.MUTED)
		var vscale := Rect2(x + 16, 246, w - 32, 10)
		_stage.draw_rect(vscale, Color("2a2e3a"))
		for m in ["iron", "foil", "tab", "gold", "lead", "copper", "silver"]:
			var r: Array = Finds.metal(m).vdi
			var c: Color = METAL_COL[m]
			_stage.draw_rect(Rect2(vscale.position.x + vscale.size.x * float(r[0]) / 99.0, vscale.position.y, vscale.size.x * float(int(r[1]) - int(r[0])) / 99.0, 10), Color(c, 0.75))
		if _vdi >= 0:
			_stage.draw_line(Vector2(vscale.position.x + vscale.size.x * float(_vdi) / 99.0, vscale.position.y - 4), Vector2(vscale.position.x + vscale.size.x * float(_vdi) / 99.0, vscale.position.y + 14), Color.WHITE, 2.0)
	else:
		_stage.draw_string(font, Vector2(x + 16, 70), "Tide", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UIKit.CREAM)
		_stage.draw_string(font, Vector2(x + 16, 100), str(_site.get("place", "")), HORIZONTAL_ALIGNMENT_LEFT, w - 32, 17, UIKit.MUTED)
	# the bag so far
	_stage.draw_string(font, Vector2(x + 16, 290), "In the bag", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UIKit.CREAM)
	var n := 0
	for f in _found:
		if Finds.is_junk(str(f.id)) or n >= 10:
			continue
		var fd := Finds.find(str(f.id))
		FindsArt.draw(_stage, str(fd.get("shape", "")), Color(str(fd.get("col", "888888"))), Vector2(x + 40 + (n % 5) * 60, 330 + (n / 5) * 58), 0.75, bool(f.damaged))
		n += 1

func _draw_hole() -> void:
	# a cut through the ground beside the hole: topsoil, subsoil, the hole going down and the pinpointer
	var r := Rect2(220, 60, 420, 330)
	_stage.draw_rect(r.grow(6), Color(0.05, 0.05, 0.07, 0.95))
	var beach := str(_f.ground) == "beach"
	_stage.draw_rect(Rect2(r.position, Vector2(r.size.x, 40)), Color("6a8a4a") if not beach else Color("e2cf9a"))
	_stage.draw_rect(Rect2(r.position + Vector2(0, 40), Vector2(r.size.x, 150)), Color("5a3d28") if not beach else Color("c8b07a"))
	_stage.draw_rect(Rect2(r.position + Vector2(0, 190), Vector2(r.size.x, 140)), Color("8a6a3a") if not beach else Color("a8946a"))
	var cm := 8.0   # pixels per centimetre
	var top := r.position.y + 40.0
	var d := float(_hole.depth)
	_stage.draw_rect(Rect2(r.position.x + 150, top, 120, d * cm), Color("2a1a10"))
	var p := Finds.pinpoint(_hole)
	# the pinpointer, a yellow probe in the hole, glowing as it nears the find
	var tip := Vector2(r.position.x + 210, top + d * cm)
	_stage.draw_line(tip + Vector2(0, -90), tip, Color("e8b020"), 10.0)
	if p > 0.0:
		_stage.draw_circle(tip, 10.0 + 14.0 * p * absf(sin(_anim * (6.0 + 20.0 * p))), Color(1.0, 0.5, 0.2, 0.3 + 0.5 * p))
	var font := ThemeDB.fallback_font
	_stage.draw_string(font, r.position + Vector2(12, 28), "%d cm" % int(d), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	_stage.draw_string(font, r.position + Vector2(r.size.x - 150, 28), "Pinpointer", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	_stage.draw_rect(Rect2(r.position.x + r.size.x - 40, r.position.y + 50, 20, 260), Color("2a2e3a"))
	_stage.draw_rect(Rect2(r.position.x + r.size.x - 40, r.position.y + 50 + 260 * (1.0 - p), 20, 260 * p), Color("e85a30"))

func _draw_split() -> void:
	var c := Vector2(420, 220)
	_stage.draw_rect(Rect2(c - Vector2(230, 190), Vector2(460, 380)), Color(0.05, 0.05, 0.07, 0.92))
	_stage.draw_circle(c + Vector2(6, 10), 110.0, Color(0, 0, 0, 0.35))
	_stage.draw_circle(c, 110.0, Color("4a4e56"))
	_stage.draw_circle(c + Vector2(-10, -10), 96.0, Color("6a6e78"))
	var sd := Vector2(cos(float(_item.seam)), sin(float(_item.seam)))
	_stage.draw_line(c - sd * 100.0, c + sd * 100.0, Color("8a8070"), 2.0)  # the seam, faint
	var crack := clampf(float(_item.crack), 0.0, 1.0)
	if crack > 0.0:  # the crack, growing along the seam with a little zigzag
		var prev := c - sd * 100.0 * crack
		for i in 9:
			var u := -1.0 + 2.0 * float(i + 1) / 9.0
			var q := c + sd * 100.0 * crack * u + Vector2(-sd.y, sd.x) * (5.0 if i % 2 == 0 else -5.0)
			_stage.draw_line(prev, q, Color("15151a"), 3.0)
			prev = q
	var cd := Vector2(cos(_chisel), sin(_chisel))
	_stage.draw_line(c - cd * 140.0, c - cd * 20.0, Color("c8ccd4"), 9.0)  # the chisel
	_stage.draw_line(c - cd * 175.0, c - cd * 140.0, Color("7a4a2a"), 14.0)
	# the power: a bar that swings, with the sweet band marked and the shatter line
	var bar := Rect2(c.x + 140, c.y - 160, 34, 320)
	_stage.draw_rect(bar, Color("2a2e3a"))
	var sw := Finds.SWEET
	_stage.draw_rect(Rect2(bar.position.x, bar.end.y - bar.size.y * sw.y, bar.size.x, bar.size.y * (sw.y - sw.x)), Color("4a8a4a"))
	var sh := Finds.SHATTER_EASY if _easy else Finds.SHATTER
	_stage.draw_rect(Rect2(bar.position.x, bar.position.y, bar.size.x, bar.size.y * (1.0 - sh)), Color("a83a2a"))
	var pw := _power()
	_stage.draw_rect(Rect2(bar.position.x - 6, bar.end.y - bar.size.y * pw - 3, bar.size.x + 12, 6), Color.WHITE)

func _draw_pop() -> void:
	var t := float(_pop.t)
	var c := Vector2(420, 210 - minf(t, 0.4) * 60.0)
	var a := clampf(t * 4.0, 0.0, 1.0)
	_stage.draw_rect(Rect2(c - Vector2(200, 120), Vector2(400, 230)), Color(0.05, 0.06, 0.1, 0.9 * a))
	var font := ThemeDB.fallback_font
	if bool(_pop.get("empty", false)):
		_stage.draw_string(font, c + Vector2(-180, 0), "Nothing inside.", HORIZONTAL_ALIGNMENT_CENTER, 360, 30, Color(UIKit.CREAM, a))
		return
	var fd := Finds.find(str(_pop.id))
	for i in 8:  # a little burst of glints
		var ang := TAU * float(i) / 8.0 + t
		_stage.draw_line(c + Vector2(cos(ang), sin(ang)) * (40.0 + t * 30.0), c + Vector2(cos(ang), sin(ang)) * (52.0 + t * 30.0), Color(1, 0.9, 0.5, a * (1.0 - t / 1.7)), 2.0)
	FindsArt.draw(_stage, str(fd.get("shape", "")), Color(str(fd.get("col", "888888"))), c + Vector2(0, -30), 2.0, bool(_pop.damaged))
	_stage.draw_string(font, c + Vector2(-190, 60), str(fd.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, 380, 26, Color(UIKit.CREAM, a))
	var tag := "Rubbish" if Finds.is_junk(str(_pop.id)) else ("Damaged" if bool(_pop.damaged) else str(fd.get("date", "")))
	_stage.draw_string(font, c + Vector2(-190, 92), tag, HORIZONTAL_ALIGNMENT_CENTER, 380, 20, Color(UIKit.GOLD, a))
