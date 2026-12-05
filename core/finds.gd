class_name Finds
extends RefCounted
## Finds (wave 59): metal detecting on ploughed fields and beaches, fossil hunting on the coasts where it really
## happens, and the Potteries Museum's galleries that fill up with what you give them.
##  - A site (data/finds.json `sites`) is a local with a detector or a hammer, in a zone, who takes you out a few times
##    a real week. Detecting: sweep the coil, read the tone and the number, dig carefully or nick the find. Fossils:
##    split nodules at low tide before the sea comes back, and photograph what must stay where it is.
##  - Four hoards come up one piece a visit at their own fields. A whole hoard (and a lone gold or silver find over 300
##    years old) is Treasure: you report it to the Finds Liaison Officer, and the reward is split with the landowner
##    (in England, Wales and Northern Ireland; Scots law pays the finder).
##  - Anything else goes in your finds box until you give it to the museum: one case per kind of object, a room per
##    period, a card with one good fact. Rewards are keepsakes and a modest one-off thank-you.
## Pure rules, no autoloads: ui/finds_screen.gd plays the dig, ui/museum_screen.gd draws the rooms, story/finds_run.gd
## talks. Everything lives in flags with safe defaults, so an old save starts with an empty box and empty cases.

const PATH := "res://data/finds.json"
const FLAG_WEEK := "fnd_wk_"        # fnd_wk_<site> = "<week>:<visits that week>"
const FLAG_BOX := "fnd_box_"        # fnd_box_<find> = how many sound ones in the finds box
const FLAG_BOXD := "fnd_boxd_"      # fnd_boxd_<find> = how many damaged ones
const FLAG_SEEN := "fnd_seen_"      # fnd_seen_<find> = true once ever dug or split
const FLAG_GIFT := "fnd_gift_"      # fnd_gift_<find> = "sound" or "damaged": in the museum
const FLAG_HOARD := "fnd_hoard_"    # fnd_hoard_<hoard> = pieces found so far
const FLAG_HOARDD := "fnd_hoardd_"  # fnd_hoardd_<hoard> = how many of them got nicked by a spade
const FLAG_REPORTED := "fnd_rep_"   # fnd_rep_<hoard or find> = true once reported and acquired
const FLAG_TREASURE := "fnd_trs_"   # fnd_trs_<find> = a lone Treasure find waiting to be reported
const FLAG_TREASURE_SCOT := "fnd_trss_"  # fnd_trss_<find> = one found in Scotland, for the Treasure Trove Unit
const FLAG_INTRO := "fnd_met_"      # fnd_met_<site> = the local has explained the rules
const FLAG_HOWTO := "fnd_howto"     # true once "How does it work?" has played before a first sweep
const FLAG_HOWTO_FOSSIL := "fnd_howto_fossil"  # true once "How do I split one?" has played before a first trip
const FLAG_KEEP_SEEN := "fnd_keeps_seen"

# the field, in metres, and the coil
const FIELD := Vector2(20.0, 11.0)
const COIL := 1.1
const COIL_EASY := 1.5
const UNDER := 0.55                 # how close the coil must be to dig on a target
const SWEEP_TIME := 100.0
const SWEEP_TIME_EASY := 140.0
# the hole, in centimetres
const TROWEL := 3.0
const SPADE := 9.0
const EMPTY_AT := 18.0              # dig this far with nothing beneath and you give up
const STRIKE := 0.65                # a spade that goes through a find nicks it this often
const STRIKE_EASY := 0.35
const PIN_RANGE := 12.0             # the pinpointer starts to sing this far above a find
# the shore, in metres
const SHORE := Vector2(24.0, 11.0)
const CLIFF_FOOT := 2.2             # y below this is the cliff foot: richer, and stones come down
const TIDE_TIME := 95.0
const TIDE_TIME_EASY := 135.0
const SWEET := Vector2(0.55, 0.78)  # the power band for a good strike
const SHATTER := 0.9
const SHATTER_EASY := 0.96
const DONATE_DAMAGED := 0.5         # a damaged gift earns half the thank-you
const HOARD_DAMAGE_CUT := 0.1       # each nicked piece takes this off a hoard's valuation

static var _cfg: Dictionary = {}

static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var d = JsonUtil.read(PATH)
		_cfg = d if d is Dictionary else {"sites": {}, "finds": {}, "hoards": {}, "rooms": [], "metals": {}}
	return _cfg

static func site(id: String) -> Dictionary:
	return cfg().sites.get(id, {})

static func sites() -> Array:
	return cfg().sites.keys()

static func find(id: String) -> Dictionary:
	return cfg().finds.get(id, {})

static func hoard(id: String) -> Dictionary:
	return cfg().hoards.get(id, {})

static func hoards() -> Array:
	return cfg().hoards.keys()

## A hoard's real-life story as lines to say, one press each (data may give one string or a list).
static func hoard_story(id: String) -> Array:
	var s: Variant = hoard(id).get("story", "")
	return s.map(func(x): return str(x)) if s is Array else [str(s)]

static func rooms() -> Array:
	return cfg().rooms

static func law(kind: String) -> String:
	return str(cfg().get("law", {}).get(kind, ""))

static func is_junk(id: String) -> bool:
	return bool(find(id).get("junk", false))

static func is_hoard_piece(id: String) -> bool:
	return find(id).has("hoard")

static func is_treasure(id: String) -> bool:
	return bool(find(id).get("treasure", false))

## A find you can give to the museum: real, not junk, not a hoard piece or a lone Treasure (those are reported).
static func is_giftable(id: String) -> bool:
	var f := find(id)
	return not f.is_empty() and not is_junk(id) and not is_hoard_piece(id) and not is_treasure(id)

static func _int(data: GameStateData, key: String) -> int:
	var v: Variant = data.flag(key)
	return int(v) if v is int or v is float else 0

# ---- the weekly allowance

static func visits_per_week() -> int:
	return int(cfg().get("visits_per_week", 3))

## Visits used at `site_id` in week `week` (a WeeklyChallenge week number).
static func visits_used(data: GameStateData, site_id: String, week: int) -> int:
	var v: Variant = data.flag(FLAG_WEEK + site_id)
	if not (v is String):
		return 0
	var p := str(v).split(":")
	return int(p[1]) if p.size() == 2 and int(p[0]) == week else 0

static func visits_left(data: GameStateData, site_id: String, week: int) -> int:
	return maxi(0, visits_per_week() - visits_used(data, site_id, week))

static func use_visit(data: GameStateData, site_id: String, week: int) -> void:
	data.set_flag(FLAG_WEEK + site_id, "%d:%d" % [week, visits_used(data, site_id, week) + 1])

static func week_now() -> int:
	return WeeklyChallenge.this_week()

# ---- metal detecting: the field

static func metal(id: String) -> Dictionary:
	return cfg().metals.get(id, {"vdi": [0, 0], "name": id})

## The detect finds a ground (plough or beach) can turn up, with their weights: [[id, weight]].
static func detect_pool(ground: String, junk: bool) -> Array:
	var out := []
	for id in cfg().finds:
		var f: Dictionary = cfg().finds[id]
		if str(f.get("kind", "")) != "detect" or f.has("hoard") or bool(f.get("junk", false)) != junk:
			continue
		if ground in f.get("where", []):
			out.append([id, float(f.get("w", 1))])
	return out

static func _pick(pool: Array, rng: Rng) -> String:
	var total := 0.0
	for p in pool:
		total += float(p[1])
	var r := rng.roll() * total
	for p in pool:
		r -= float(p[1])
		if r < 0.0:
			return str(p[0])
	return str(pool[pool.size() - 1][0]) if not pool.is_empty() else ""

## The next piece of a hoard still in the ground, or "" when it is all up.
static func next_piece(data: GameStateData, hoard_id: String) -> String:
	var h := hoard(hoard_id)
	if h.is_empty():
		return ""
	var got := _int(data, FLAG_HOARD + hoard_id)
	var pieces: Array = h.pieces
	return str(pieces[got]) if got < pieces.size() else ""

static func _target(id: String, pos: Vector2, depth: float, rng: Rng) -> Dictionary:
	var m := metal(str(find(id).get("metal", "iron")))
	var r: Array = m.vdi
	return {"id": id, "pos": pos, "depth": depth, "metal": str(find(id).get("metal", "iron")),
		"vdi": rng.roll_int(int(r[0]), int(r[1])), "dug": false}

## A fresh field for a sweep at `site_id`: about eight things in the ground, mostly rubbish, a few good ones, and the
## next hoard piece (deeper than the rest) if this site has a hoard still coming up. Targets keep a metre apart.
static func field(site_id: String, data: GameStateData, rng: Rng) -> Dictionary:
	var s := site(site_id)
	var ground := str(s.get("ground", "plough"))
	var targets: Array = []
	var spots: Array = []
	var plan: Array = []
	for i in 4:
		plan.append([_pick(detect_pool(ground, true), rng), rng.roll_range(3.0, 14.0)])
	for i in 3 + rng.roll_int(0, 1):
		plan.append([_pick(detect_pool(ground, false), rng), rng.roll_range(6.0, 24.0)])
	var piece := next_piece(data, str(s.get("hoard", "")))
	if piece != "":
		plan.append([piece, rng.roll_range(18.0, 30.0)])
	for p in plan:
		if str(p[0]) == "":
			continue
		var pos := Vector2.ZERO
		for tries in 40:
			pos = Vector2(rng.roll_range(1.2, FIELD.x - 1.2), rng.roll_range(1.2, FIELD.y - 1.2))
			if spots.all(func(q): return q.distance_to(pos) >= 1.0):
				break
		spots.append(pos)
		targets.append(_target(str(p[0]), pos, float(p[1]), rng))
	return {"site": site_id, "ground": ground, "targets": targets, "w": FIELD.x, "h": FIELD.y}

## What the coil hears at `pos`: {"s": 0..1 strength, "i": the loudest target or -1, "vdi": its base number}.
## Strength falls off across the coil and with depth; a dug target is silent.
static func signal_at(f: Dictionary, pos: Vector2, coil := COIL) -> Dictionary:
	var best := {"s": 0.0, "i": -1, "vdi": 0}
	var ts: Array = f.targets
	for i in ts.size():
		var t: Dictionary = ts[i]
		if bool(t.dug):
			continue
		var d := pos.distance_to(t.pos)
		if d >= coil:
			continue
		var s := pow(1.0 - d / coil, 1.2) * clampf(1.15 - float(t.depth) / 40.0, 0.25, 1.0)
		if s > float(best.s):
			best = {"s": s, "i": i, "vdi": int(t.vdi)}
	return best

## The number on the screen bounces, more for a deep target: the base number give or take a few.
static func vdi_read(base: int, depth: float, rng: Rng) -> int:
	var j := 2 + int(depth / 8.0)
	return clampi(base + rng.roll_int(-j, j), 0, 99)

## "low" for iron, "mid" for foil, ring-pulls, gold and lead, "high" for copper and silver: the tone a real
## detector gives each band.
static func tone(vdi: int) -> String:
	if vdi < 16:
		return "low"
	return "mid" if vdi < 63 else "high"

## The target close enough under the coil to dig on, or -1.
static func target_under(f: Dictionary, pos: Vector2) -> int:
	var best := -1
	var bd := UNDER
	var ts: Array = f.targets
	for i in ts.size():
		if bool(ts[i].dug):
			continue
		var d := pos.distance_to(ts[i].pos)
		if d < bd:
			bd = d
			best = i
	return best

# ---- metal detecting: the hole

static func hole(f: Dictionary, i: int) -> Dictionary:
	return {"i": i, "depth": 0.0, "target": float(f.targets[i].depth) if i >= 0 else -1.0}

## How loud the pinpointer is in the hole, 0..1: silent over nothing, screaming at the find.
static func pinpoint(h: Dictionary) -> float:
	if float(h.target) < 0.0:
		return 0.0
	return clampf(1.0 - (float(h.target) - float(h.depth)) / PIN_RANGE, 0.0, 1.0)

## One stroke of the trowel ("trowel") or the spade ("spade"). "deeper", "clean" (out it comes), "struck" (the spade
## went through it) or "empty" (nothing down here after all).
static func dig(h: Dictionary, tool: String, rng: Rng, easy := false) -> String:
	h.depth = float(h.depth) + (SPADE if tool == "spade" else TROWEL)
	var t := float(h.target)
	if t < 0.0:
		return "empty" if float(h.depth) >= EMPTY_AT else "deeper"
	if float(h.depth) < t:
		return "deeper"
	if tool == "spade" and rng.roll() < (STRIKE_EASY if easy else STRIKE):
		return "struck"
	return "clean"

# ---- fossils: the shore

## Fossil finds for a site, of one sort: "nodule" (inside a nodule you split), "loose" (on the beach), "print"
## (photograph only): [[id, weight]].
static func fossil_pool(site_id: String, sort: String) -> Array:
	var out := []
	for id in cfg().finds:
		var f: Dictionary = cfg().finds[id]
		if str(f.get("kind", "")) != "fossil" or site_id not in f.get("sites", []):
			continue
		var s := "print" if bool(f.get("photo", false)) else ("nodule" if bool(f.get("nodule", false)) else "loose")
		if s == sort:
			out.append([id, float(f.get("w", 1))])
	return out

## A fresh shore at low tide: nodules (most of them empty, as in life; the ones at the cliff foot are richer and
## the ones with a fossil often show a tell-tale keel), loose finds, and footprints to photograph.
static func shore(site_id: String, rng: Rng) -> Dictionary:
	var ground := str(site(site_id).get("ground", "nodules"))
	var items: Array = []
	var spots: Array = []
	var n_nod: int = {"nodules": 9, "foreshore": 5, "prints": 0}.get(ground, 6)
	var n_loose: int = {"nodules": 2, "foreshore": 4, "prints": 2}.get(ground, 2)
	var n_print := 3 if ground == "prints" else (1 if not fossil_pool(site_id, "print").is_empty() else 0)
	var add := func(sort: String, id: String, cliff: bool) -> void:
		var pos := Vector2.ZERO
		for tries in 40:
			var y := rng.roll_range(0.8, CLIFF_FOOT - 0.2) if cliff else rng.roll_range(CLIFF_FOOT + 0.6, SHORE.y - 1.0)
			pos = Vector2(rng.roll_range(1.0, SHORE.x - 1.0), y)
			if spots.all(func(q): return q.distance_to(pos) >= 1.4):
				break
		spots.append(pos)
		var has := id != ""
		items.append({"sort": sort, "id": id, "pos": pos, "cliff": cliff, "seam": rng.roll_range(-1.2, 1.2), "crack": 0.0,
			"tell": (rng.roll() < 0.7) if has else (rng.roll() < 0.15), "done": false})
	var nod := fossil_pool(site_id, "nodule")
	for i in n_nod:
		var cliff := i < 2
		var full := rng.roll() < (0.75 if cliff else 0.4)
		var pool := nod if not nod.is_empty() else fossil_pool(site_id, "loose")
		add.call("nodule", _pick(pool, rng) if full else "", cliff)
	for i in n_loose:
		add.call("loose", _pick(fossil_pool(site_id, "loose"), rng), false)
	for i in n_print:
		add.call("print", _pick(fossil_pool(site_id, "print"), rng), false)
	return {"site": site_id, "ground": ground, "items": items, "w": SHORE.x, "h": SHORE.y}

## Where the sea has come up to (a y on the shore) `t` seconds into a tide of `total` seconds: it starts below the
## bottom edge, waits a while, then climbs and covers the beach to the cliff foot.
static func tide_line(t: float, total: float, top := CLIFF_FOOT, bottom := SHORE.y + 0.5) -> float:
	var u := clampf((t - total * 0.35) / (total * 0.65), 0.0, 1.0)
	return lerpf(bottom, top, u * u * (3.0 - 2.0 * u))

## One hammer blow on a nodule: `err` the angle between the chisel and the seam (radians), `power` 0..1. Returns
## "tap" (too soft, a hairline), "crack" (it's going), "split" (open like a book) or "shatter" (too hard: in bits).
static func strike(item: Dictionary, err: float, power: float, easy := false) -> String:
	if power >= (SHATTER_EASY if easy else SHATTER):
		item.done = true
		return "shatter"
	if power < 0.3:
		item.crack = float(item.crack) + 0.1
	else:
		var q := clampf(1.0 - absf(rad_to_deg(err)) / (70.0 if easy else 50.0), 0.0, 1.0)
		var sweet := power >= SWEET.x and power <= SWEET.y
		item.crack = float(item.crack) + q * (1.0 if sweet else 0.55)
	if float(item.crack) >= 1.0:
		item.done = true
		return "split"
	return "tap" if power < 0.3 else "crack"

# ---- what you bring home

## Puts a session's finds in the record: `found` is [{id, damaged}] from `site_id` (whose law a lone Treasure find
## comes under). Returns {"new": [first-ever ids], "box": [ids for the finds box], "junk": [ids], "hoard": {id, got,
## of, piece} or {}, "treasure": [ids]}.
static func record(data: GameStateData, found: Array, site_id := "") -> Dictionary:
	var out := {"new": [], "box": [], "junk": [], "hoard": {}, "treasure": []}
	for f in found:
		var id := str(f.get("id", ""))
		var dmg := bool(f.get("damaged", false))
		var fd := find(id)
		if fd.is_empty():
			continue
		if data.flag(FLAG_SEEN + id) != true:
			data.set_flag(FLAG_SEEN + id, true)
			out.new.append(id)
		if bool(fd.get("junk", false)):
			out.junk.append(id)
		elif fd.has("hoard"):
			var hid := str(fd.hoard)
			if next_piece(data, hid) != id:
				continue
			data.set_flag(FLAG_HOARD + hid, _int(data, FLAG_HOARD + hid) + 1)
			if dmg:
				data.set_flag(FLAG_HOARDD + hid, _int(data, FLAG_HOARDD + hid) + 1)
			out.hoard = {"id": hid, "got": _int(data, FLAG_HOARD + hid), "of": hoard(hid).pieces.size(), "piece": id}
		elif bool(fd.get("treasure", false)):
			var tk := (FLAG_TREASURE_SCOT if law_for_site(site_id) == "scot" else FLAG_TREASURE) + id
			data.set_flag(tk, _int(data, tk) + 1)
			out.treasure.append(id)
		else:
			var key := (FLAG_BOXD if dmg else FLAG_BOX) + id
			data.set_flag(key, _int(data, key) + 1)
			out.box.append(id)
	return out

static func hoard_got(data: GameStateData, hoard_id: String) -> int:
	return _int(data, FLAG_HOARD + hoard_id)

static func hoard_complete(data: GameStateData, hoard_id: String) -> bool:
	return next_piece(data, hoard_id) == "" and not hoard(hoard_id).is_empty()

static func reported(data: GameStateData, id: String) -> bool:
	return data.flag(FLAG_REPORTED + id) == true

## Treasure waiting to be reported: [{"kind": "hoard"|"single", "id"}], hoards first; a lone find from Scotland
## carries "law": "scot" (it goes to the Treasure Trove Unit, not a coroner).
static func to_report(data: GameStateData) -> Array:
	var out := []
	for h in hoards():
		if hoard_complete(data, h) and not reported(data, h):
			out.append({"kind": "hoard", "id": h})
	for id in cfg().finds:
		if is_treasure(id) and _int(data, FLAG_TREASURE + id) > 0:
			out.append({"kind": "single", "id": id})
		if is_treasure(id) and _int(data, FLAG_TREASURE_SCOT + id) > 0:
			out.append({"kind": "single", "id": id, "law": "scot"})
	return out

## The law a find comes under: "scot" if its site is in Scotland, else "ew".
static func law_for_site(site_id: String) -> String:
	return str(site(site_id).get("law", "ew"))

## The finder's share of a valuation: half in England, Wales and Northern Ireland (the other half to the landowner),
## all of it in Scotland.
static func finder_share(valuation: int, law_kind: String) -> int:
	return valuation if law_kind == "scot" else valuation / 2

## Reports a piece of Treasure. England, Wales and Northern Ireland: the inquest, the valuation, a museum buys it
## (a second copy of a lone find is disclaimed and sold on for a quarter, split with the landowner). Scotland: the
## Crown claims it, it is allocated to a Scottish museum (never the Potteries' case) and the reward is all the
## finder's. Returns {"valuation", "share", "law", "name", "damaged", "museum", "second"} (share is what you are
## paid), or {} if there was nothing to report.
static func report(data: GameStateData, item: Dictionary) -> Dictionary:
	var id := str(item.get("id", ""))
	if str(item.get("kind", "")) == "hoard":
		if not hoard_complete(data, id) or reported(data, id):
			return {}
		var h := hoard(id)
		var dmg := _int(data, FLAG_HOARDD + id)
		var val := int(roundf(float(h.reward) * maxf(0.5, 1.0 - HOARD_DAMAGE_CUT * float(dmg))))
		var lk := law_for_site(str(h.site))
		data.set_flag(FLAG_REPORTED + id, true)
		return {"valuation": val, "share": finder_share(val, lk), "law": lk, "name": str(h.name), "damaged": dmg,
			"museum": str(h.get("museum", cfg().get("museum_name", "the Potteries Museum"))), "second": false}
	if str(item.get("law", "ew")) == "scot":
		var ns := _int(data, FLAG_TREASURE_SCOT + id)
		if ns <= 0:
			return {}
		data.set_flag(FLAG_TREASURE_SCOT + id, ns - 1)
		var vs := int(find(id).get("reward", 0))
		return {"valuation": vs, "share": finder_share(vs, "scot"), "law": "scot", "name": str(find(id).name), "damaged": 0,
			"museum": str(cfg().get("scot_museum", "National Museums Scotland")), "second": false}
	var n := _int(data, FLAG_TREASURE + id)
	if n <= 0:
		return {}
	data.set_flag(FLAG_TREASURE + id, n - 1)
	var first := not reported(data, id)
	data.set_flag(FLAG_REPORTED + id, true)
	var v := int(find(id).get("reward", 0)) if first else int(find(id).get("reward", 0)) / 4  # a second one: the museum has one, it goes back to you to sell on
	return {"valuation": v, "share": finder_share(v, "ew"), "law": "ew", "name": str(find(id).name), "damaged": 0,
		"museum": str(cfg().get("museum_name", "the Potteries Museum")), "second": not first}

# ---- the finds box and the museum

static func box_count(data: GameStateData, id: String) -> int:
	return _int(data, FLAG_BOX + id) + _int(data, FLAG_BOXD + id)

## Finds in the box you could give, in data order.
static func box_ids(data: GameStateData) -> Array:
	return cfg().finds.keys().filter(func(id): return is_giftable(id) and box_count(data, id) > 0)

static func donated(data: GameStateData, id: String) -> bool:
	return data.flag(FLAG_GIFT + id) is String

## Finds in the box the museum hasn't got yet.
static func wanted(data: GameStateData) -> Array:
	return box_ids(data).filter(func(id): return not donated(data, id))

## Gives one `id` from the box to the museum (a sound one if you have it). Returns the thank-you, or -1 if it
## can't (not in the box, or already on show: the museum only wants one of each).
static func donate(data: GameStateData, id: String) -> int:
	if not is_giftable(id) or donated(data, id) or box_count(data, id) <= 0:
		return -1
	var sound := _int(data, FLAG_BOX + id) > 0
	var key := (FLAG_BOX if sound else FLAG_BOXD) + id
	data.set_flag(key, _int(data, key) - 1)
	data.set_flag(FLAG_GIFT + id, "sound" if sound else "damaged")
	var v := int(find(id).get("value", 0))
	return v if sound else int(float(v) * DONATE_DAMAGED)

static func gifts(data: GameStateData) -> int:
	return cfg().finds.keys().filter(func(id): return donated(data, id)).size()

static func fossil_gifts(data: GameStateData) -> int:
	return cfg().finds.keys().filter(func(id): return donated(data, id) and str(find(id).kind) == "fossil").size()

## What a room's cases show: [{"id", "kind": "find"|"hoard"|"treasure", "on": bool}] in data order, hoards last.
static func room_cases(data: GameStateData, room_id: String) -> Array:
	var out := []
	for id in cfg().finds:
		var f: Dictionary = cfg().finds[id]
		if str(f.get("period", "")) != room_id or bool(f.get("junk", false)) or f.has("hoard"):
			continue
		if is_treasure(id):
			out.append({"id": id, "kind": "treasure", "on": reported(data, id)})
		else:
			out.append({"id": id, "kind": "find", "on": donated(data, id)})
	for h in hoards():
		if str(hoard(h).period) == room_id:
			out.append({"id": h, "kind": "hoard", "on": reported(data, h)})
	return out

## [cases on show, cases in all] for a room.
static func room_progress(data: GameStateData, room_id: String) -> Vector2i:
	var cs := room_cases(data, room_id)
	return Vector2i(cs.filter(func(c): return bool(c.on)).size(), cs.size())

# ---- keepsakes and money

## The home shelf entries this brings (HomeExtras lists them): one per hoard, and the donation milestones.
static func keepsakes() -> Array:
	var out := []
	for h in hoards():
		var k: Dictionary = hoard(h).get("keepsake", {})
		out.append({"id": "fnd_" + h, "town": "", "finds": "fnd_" + h, "name": str(k.get("name", "")), "shape": str(k.get("shape", "badge")),
			"col": Color(str(k.get("col", "888888"))), "col2": Color(str(k.get("col2", "cccccc"))), "line": str(k.get("line", ""))})
	for k in cfg().get("donation_keepsakes", []):
		out.append({"id": str(k.id), "town": "", "finds": str(k.id), "name": str(k.name), "shape": str(k.shape),
			"col": Color(str(k.col)), "col2": Color(str(k.col2)), "line": str(k.line)})
	return out

static func keepsake_earned(data: GameStateData, id: String) -> bool:
	if id.begins_with("fnd_") and hoard(id.substr(4)).size() > 0:
		return reported(data, id.substr(4))
	for k in cfg().get("donation_keepsakes", []):
		if str(k.id) == id:
			return gifts(data) >= int(k.get("at", 0)) and fossil_gifts(data) >= int(k.get("fossils", 0))
	return false

## Keepsakes earned and not yet announced (and marks them announced).
static func new_keepsakes(data: GameStateData) -> Array:
	var seen: Array = data.flag(FLAG_KEEP_SEEN) if data.flag(FLAG_KEEP_SEEN) is Array else []
	var got := keepsakes().filter(func(k): return keepsake_earned(data, str(k.id)) and str(k.id) not in seen)
	if not got.is_empty():
		var all := seen.duplicate()
		for k in got:
			all.append(str(k.id))
		data.set_flag(FLAG_KEEP_SEEN, all)
	return got

## Every penny this can ever pay a diligent player, once: each gift's thank-you and the finder's share of every
## hoard and lone Treasure find (for EconomySim's once-only lumps).
static func money_total() -> float:
	var t := 0.0
	for id in cfg().finds:
		if is_giftable(id):
			t += float(find(id).get("value", 0))
		elif is_treasure(id):
			t += float(finder_share(int(find(id).get("reward", 0)), "ew"))
	for h in hoards():
		t += float(finder_share(int(hoard(h).reward), law_for_site(str(hoard(h).site))))
	return t

# ---- the validator

## Problems with data/finds.json against the zones: sites in real zones with a local who runs them, finds that the
## museum can show, hoards whose pieces exist, no em-dashes. `zones` maps id -> ZoneData.
static func problems(zones: Dictionary, dialogue: Dictionary = {}) -> Array:
	var errs := []
	var room_ids := rooms().map(func(r): return str(r.id))
	for id in cfg().finds:
		var f: Dictionary = cfg().finds[id]
		var tag := "finds: %s " % id
		if str(f.get("kind", "")) not in ["detect", "fossil"]:
			errs.append(tag + "needs kind detect or fossil")
		if str(f.get("name", "")) == "":
			errs.append(tag + "needs a name")
		if not bool(f.get("junk", false)):
			if str(f.get("period", "")) not in room_ids:
				errs.append(tag + "has no museum room for period '%s'" % f.get("period", ""))
			if str(f.get("fact", "")) == "":
				errs.append(tag + "needs a fact for its card")
		if str(f.get("kind", "")) == "detect" and not cfg().metals.has(str(f.get("metal", ""))):
			errs.append(tag + "has an unknown metal")
		if str(f.get("kind", "")) == "fossil":
			for s in f.get("sites", []):
				if site(str(s)).is_empty():
					errs.append(tag + "names unknown site " + str(s))
		for k in ["name", "fact", "line"]:
			if str(f.get(k, "")).contains("—"):
				errs.append(tag + k + " has an em-dash")
	for h in hoards():
		var hd := hoard(h)
		for p in hd.get("pieces", []):
			if str(find(str(p)).get("hoard", "")) != h:
				errs.append("finds: hoard %s piece %s is not marked as part of it" % [h, p])
		if str(site(str(hd.get("site", ""))).get("hoard", "")) != h:
			errs.append("finds: hoard %s's site doesn't name it" % h)
		if str(hd.get("period", "")) not in room_ids:
			errs.append("finds: hoard %s has no room" % h)
		if str(hd.get("story", "")).contains("—"):
			errs.append("finds: hoard %s story has an em-dash" % h)
	for sid in sites():
		var s := site(sid)
		var tag := "finds: site %s " % sid
		var z: Variant = zones.get(str(s.get("zone", "")))
		if z == null:
			errs.append(tag + "is in unknown zone " + str(s.get("zone", "")))
			continue
		if str(s.kind) == "detect" and detect_pool(str(s.get("ground", "")), false).is_empty():
			errs.append(tag + "has nothing to find")
		if str(s.kind) == "fossil" and fossil_pool(sid, "nodule").is_empty() and fossil_pool(sid, "loose").is_empty() and fossil_pool(sid, "print").is_empty():
			errs.append(tag + "has no fossils")
		if not _runs(z, str(s.zone), dialogue, "\"do\":\"%s\"" % str(s.kind), "\"%s\"" % sid):
			errs.append(tag + "has no local in %s whose script runs it" % str(s.zone))
	var mz: Variant = zones.get(str(cfg().get("museum_zone", "")))
	if mz == null:
		errs.append("finds: museum zone missing")
	elif not _runs(mz, str(cfg().museum_zone), dialogue, "\"do\":\"museum\"", ""):
		errs.append("finds: nobody in the museum runs {\"do\": \"museum\"}")
	return errs

## True when an NPC in zone `z` has a script (from its own file or the zone's) containing both bits of JSON text.
static func _runs(z: Variant, zone_id: String, dialogue: Dictionary, a: String, b: String) -> bool:
	for n in z.npcs:
		var file: Variant = dialogue.get(str(n.get("script_file", zone_id)), {})
		if not (file is Dictionary) or not file.has(str(n.get("script", ""))):
			continue
		var text := JSON.stringify(file[str(n.script)])
		if text.contains(a) and (b == "" or text.contains(b)):
			return true
	return false
