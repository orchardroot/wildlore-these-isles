class_name Summits
extends RefCounted
## Hill bagging (wave 59): real hills in zones the game already has (data/summits.json). Each has a marker on its top,
## a trig pillar, a cairn, Tryfan's two stones or Carrauntoohil's cross, that you touch (face it, press confirm) to bag
## the hill. A summit card shows the height, the real view if the day is clear, and one true thing about the hill. In
## fog you get the compass out instead. A few tops want a Stone's field move for the last bit (`needs`). Titles fall
## due at milestones, each with a keepsake for the home shelf (HomeExtras), and the Summit regular in the Nevis Inn in
## Fort William keeps score (`hook`). The Almanac's Summits page is ui/summits_tab.gd; the props are world/summit_scene.gd.
## State is all flags with safe defaults, so an old save has simply bagged nothing yet:
##   summit_<id>       the real date the hill was first bagged ("2026-12-04")
##   summit_view_<id>  true once you have had the clear-day view from it
##   summit_compass    true once you have taken a bearing off a summit in the clag, properly
##   summit_titles     how many titles have been announced
## Pure: no autoload names (the validator loads it).

const DATA_PATH := "res://data/summits.json"
const PREFIX := "summit_"
const VIEW_PREFIX := "summit_view_"
const COMPASS_FLAG := "summit_compass"
const TITLES_FLAG := "summit_titles"
const MARKERS := ["trig", "cairn", "stones", "cross"]
const NEEDS := ["", "fell_scramble"]
const CLEAR := ["clear", "sunshine"]   # weather that gives you the view
const CLAG := ["fog"]                  # weather that gives you the compass
const FEET_PER_METRE := 3.28084

static var _config: Dictionary = {}
static var _by_id: Dictionary = {}

static func config() -> Dictionary:
	if _config.is_empty():
		var raw: Variant = JsonUtil.read(DATA_PATH)
		_config = raw if raw is Dictionary else {}
		for k in ["hills", "titles", "lists"]:
			if not (_config.get(k) is Array):
				_config[k] = []
		_by_id = {}
		for h in _config.hills:
			_by_id[str(h.id)] = h
	return _config

static func all() -> Array:
	return config().hills

static func total() -> int:
	return all().size()

static func get_hill(id: String) -> Dictionary:
	config()
	return _by_id.get(id, {})

static func for_zone(zone_id: String) -> Array:
	return all().filter(func(h): return str(h.zone) == zone_id)

static func tile(h: Dictionary) -> Vector2i:
	return Vector2i(int(h.at[0]), int(h.at[1]))

static func lists() -> Array:
	return config().lists

static func titles() -> Array:
	return config().titles

# ---------------------------------------------------------------- heights and names

static func feet(metres: int) -> int:
	return int(round(metres * FEET_PER_METRE))

## "1,085 m (3,560 ft)".
static func height_text(h: Dictionary) -> String:
	var m := int(h.get("height", 0))
	return "%s m (%s ft)" % [_thousands(m), _thousands(feet(m))]

static func _thousands(n: int) -> String:
	var s := str(n)
	return s.left(s.length() - 3) + "," + s.right(3) if n >= 1000 else s

## "Yr Wyddfa (Snowdon)", or just the name.
static func full_name(h: Dictionary) -> String:
	return "%s (%s)" % [h.name, h.also] if str(h.get("also", "")) != "" else str(h.name)

static func list_name(id: String) -> String:
	for l in lists():
		if str(l.id) == id:
			return str(l.name)
	return id

## "Welsh 3000s, Hewitts, County tops", or "".
static func lists_text(h: Dictionary) -> String:
	return ", ".join(h.get("lists", []).map(func(l): return list_name(str(l))))

# ---------------------------------------------------------------- bagging

static func bagged(d: GameStateData, id: String) -> bool:
	var v: Variant = d.flag(PREFIX + id)
	return (v is String and v != "") or v == true

static func bagged_date(d: GameStateData, id: String) -> String:
	var v: Variant = d.flag(PREFIX + id)
	return v if v is String else ""

static func bagged_count(d: GameStateData) -> int:
	var n := 0
	for h in all():
		if bagged(d, str(h.id)):
			n += 1
	return n

## Bags hill `id` on `date` (a Calendar.today_key()). True the first time only.
static func bag(d: GameStateData, id: String, date: String) -> bool:
	if get_hill(id).is_empty() or bagged(d, id):
		return false
	d.set_flag(PREFIX + id, date)
	return true

## Can you put a hand on the marker with these field abilities?
static func can_reach(h: Dictionary, abilities: Array) -> bool:
	var need := str(h.get("needs", ""))
	return need == "" or need in abilities

static func clear_day(weather: String) -> bool:
	return weather in CLEAR

static func clag(weather: String) -> bool:
	return weather in CLAG

static func saw_view(d: GameStateData, id: String) -> bool:
	return d.flag(VIEW_PREFIX + id) == true

static func views_count(d: GameStateData) -> int:
	return all().filter(func(h): return saw_view(d, str(h.id))).size()

## Notes the view from `id` if the weather allows; true the first time you get it.
static func note_view(d: GameStateData, id: String, weather: String) -> bool:
	if not clear_day(weather) or saw_view(d, id):
		return false
	d.set_flag(VIEW_PREFIX + id, true)
	return true

## [bagged, total] for one list, counting only the hills the game has.
static func list_tally(d: GameStateData, list_id: String) -> Vector2i:
	var n := 0
	var of := 0
	for h in all():
		if list_id in h.get("lists", []):
			of += 1
			if bagged(d, str(h.id)):
				n += 1
	return Vector2i(n, of)

# ---------------------------------------------------------------- what is said at the top

## A line for the weather at the top, when it is neither clear nor clag.
static func weather_line(weather: String) -> String:
	match weather:
		"gale":
			return "The wind is trying to take your hat to the next county. You crouch in the lee of the %s and hang on."
		"downpour":
			return "It is raining in the way only a summit can manage: sideways, and up your sleeves. The %s is streaming."
		"drizzle":
			return "A fine drizzle, the sort that gets you wet without seeming to try. The %s is dark with it."
		"frost":
			return "Rime on the %s, every edge furred white. Your breath hangs in front of you, admiring it."
		"snow":
			return "Snow on the top, and the %s wearing a cap of it."
	return "The %s stands where it has always stood. You put a hand on it."

static func marker_name(h: Dictionary) -> String:
	return {"trig": "trig pillar", "cairn": "cairn", "stones": "summit stones", "cross": "summit cross"}.get(str(h.get("marker", "")), "cairn")

## What the card's lines say on reaching the top in `weather` (the clag compass is the scene's: it asks a question).
static func card_lines(h: Dictionary, weather: String) -> Array:
	var lines := []
	if clear_day(weather):
		lines.append("A clear day. " + str(h.view))
	elif not clag(weather):
		lines.append(weather_line(weather) % marker_name(h))
	lines.append(str(h.fact))
	return lines

## The line for a first bag: "Bagged. That's 4 of 21." plus the lists it counts for.
static func bag_line(d: GameStateData, h: Dictionary) -> String:
	var s := "Bagged. That's %d of %d." % [bagged_count(d), total()]
	if not h.get("lists", []).is_empty():
		s += " It counts for the %s." % lists_text(h)
	return s

const COMPASS_ASK := "The clag is down and the world ends a few metres away. Time for the compass. How do you take your bearing off the top?"
const COMPASS_OPTIONS := ["Map, then red in the shed", "Follow your nose"]
const COMPASS_RIGHT := "You set the bearing off the map, turn till the red end of the needle sits in the shed, the outline on the base, and walk where the arrow points. Text-book. The path finds you a minute later."
const COMPASS_WRONG := "You follow your nose. Your nose walks you round the summit twice. Then you get the compass out after all, put red in the shed, and the path turns up as if it had been there all along."

## The compass moment's outcome: true answers it properly (and the first time is remembered for the Almanac).
static func compass(d: GameStateData, right: bool) -> String:
	if right:
		d.set_flag(COMPASS_FLAG, true)
		return COMPASS_RIGHT
	return COMPASS_WRONG

static func compass_done(d: GameStateData) -> bool:
	return d.flag(COMPASS_FLAG) == true

## "The last bit is a scramble..." for a top you can't yet put a hand on.
static func needs_line(h: Dictionary) -> String:
	match str(h.get("needs", "")):
		"fell_scramble":
			return "The last few metres to the %s are a proper scramble, hands on rock. You'd need Fell-scramble, which comes with the Stone Stone from Keeper Eluned in Llanberis." % marker_name(h)
	return ""

# ---------------------------------------------------------------- titles and keepsakes

static func titles_earned(count: int) -> Array:
	return titles().filter(func(t): return count >= int(t.at))

static func current_title(d: GameStateData) -> Dictionary:
	var got := titles_earned(bagged_count(d))
	return got[-1] if not got.is_empty() else {}

static func next_title(d: GameStateData) -> Dictionary:
	var n := bagged_count(d)
	for t in titles():
		if n < int(t.at):
			return t
	return {}

static func titles_announced(d: GameStateData) -> int:
	var v: Variant = d.flag(TITLES_FLAG)
	return int(v) if v is int or v is float else 0

## Titles earned but not yet announced, and marks them announced.
static func take_new_titles(d: GameStateData) -> Array:
	var got := titles_earned(bagged_count(d))
	var seen := titles_announced(d)
	if got.size() <= seen:
		return []
	d.set_flag(TITLES_FLAG, got.size())
	return got.slice(seen)

static func title_lines(titles_got: Array) -> Array:
	var out := []
	for t in titles_got:
		out.append("You are a %s now. There is a %s waiting on the shelf at home." % [t.name, t.keepsake.name])
	return out

## The shelf entries the titles bring, for HomeExtras: {id, summits (hills needed), name, shape, col, col2, line}.
static func keepsakes() -> Array:
	var out := []
	for t in titles():
		var k: Dictionary = t.get("keepsake", {})
		out.append({"id": "sm_%d" % int(t.at), "town": "", "summits": int(t.at), "name": str(k.get("name", "")), "shape": str(k.get("shape", "badge")),
			"col": Color(str(k.get("col", "888888"))), "col2": Color(str(k.get("col2", "cccccc"))), "line": str(k.get("line", ""))})
	return out

# ---------------------------------------------------------------- the Almanac

static func visible(d: GameStateData) -> bool:
	return bagged_count(d) > 0

## "4 of 21 hills bagged, Hill Bagger".
static func blurb(d: GameStateData) -> String:
	var t := current_title(d)
	return "%d of %d hills bagged%s" % [bagged_count(d), total(), (", " + str(t.name)) if not t.is_empty() else ""]

## [{id, hill, bagged, date, view}] in the data's order.
static func rows(d: GameStateData) -> Array:
	return all().map(func(h): return {"id": str(h.id), "hill": h, "bagged": bagged(d, str(h.id)), "date": bagged_date(d, str(h.id)), "view": saw_view(d, str(h.id))})

## "Munros 1 of 3 here (282 in all)" per list.
static func list_lines(d: GameStateData) -> Array:
	var out := []
	for l in lists():
		var t := list_tally(d, str(l.id))
		var of := int(l.get("of", 0))
		out.append("%s: %d of %d here%s" % [l.name, t.x, t.y, (" (%d in all)" % of) if of > 0 else ""])
	return out

# ---------------------------------------------------------------- the Summit regular

const REGULAR_ZONE := "fw_nevisinn"
const REGULAR_NPC := "summit_regular"

## ScriptHooks line: the regular in the Nevis Inn keeps score, names your next title and points you at a hill.
static func hook(zone_id: String, npc_id: String, commands: Array, data: GameStateData) -> Array:
	if zone_id != REGULAR_ZONE or npc_id != REGULAR_NPC:
		return commands
	return commands + regular_lines(data).map(func(t): return {"do": "say", "who": "Morag", "text": t})

static func regular_lines(d: GameStateData) -> Array:
	var n := bagged_count(d)
	var out := []
	if n == 0:
		out.append("Nothing in the book for you yet. Touch the trig point, or the cairn, or whatever's on top, and it counts. Walking past it waving does not.")
	elif n >= total():
		out.append("All %d. Every one. I've put a line under you in the book, which is the highest honour I have, apart from buying you a drink, which I won't." % total())
		return out
	else:
		var t := current_title(d)
		out.append("I've got you down for %d of %d.%s" % [n, total(), (" %s, no less." % t.name) if not t.is_empty() else ""])
	var nx := next_title(d)
	if not nx.is_empty():
		out.append("%d more and you're a %s." % [int(nx.at) - n, nx.name])
	var tip := _next_hill(d)
	if not tip.is_empty():
		out.append("You've not done %s yet. %s. Go on a clear day if you can; it's wasted otherwise." % [full_name(tip), height_text(tip)])
	return out

## The first hill (in the data's order) not yet bagged, or {}.
static func _next_hill(d: GameStateData) -> Dictionary:
	for h in all():
		if not bagged(d, str(h.id)):
			return h
	return {}

# ---------------------------------------------------------------- the validator

## Problems with the data, for the validator: every marker on a real zone, standing where it cuts nothing off, with a
## tile beside it you can already reach on foot (with the field move the hill `needs`, if any). [String].
static func problems(zones: Dictionary) -> Array:
	var errs := []
	var seen := {}
	var list_ids := lists().map(func(l): return str(l.id))
	var taken := {}
	for p in Poi.all():
		var pz: ZoneData = zones.get(str(p.get("zone", "")))
		if pz:
			taken["%s|%s" % [pz.id, Poi.tile(pz, p)]] = "poi " + str(p.id)
	for s in FieldSpots.all():
		taken["%s|%s" % [s.get("zone", ""), FieldSpots.tile(s)]] = "field spot " + str(s.get("id", ""))
	for h in all():
		var id := str(h.get("id", ""))
		var tag := "summit '%s': " % id
		if id == "" or seen.has(id):
			errs.append(tag + "missing or duplicate id")
		seen[id] = true
		for k in ["name", "view", "fact", "area"]:
			if str(h.get(k, "")).strip_edges() == "":
				errs.append(tag + "no " + k)
		if int(h.get("height", 0)) <= 0:
			errs.append(tag + "no height")
		if str(h.get("marker", "")) not in MARKERS:
			errs.append(tag + "marker must be one of %s" % [MARKERS])
		if str(h.get("needs", "")) not in NEEDS:
			errs.append(tag + "needs must be one of %s" % [NEEDS])
		for l in h.get("lists", []):
			if str(l) not in list_ids:
				errs.append(tag + "list '%s' is not a list" % l)
		if "—" in JSON.stringify(h) or "–" in JSON.stringify(h):
			errs.append(tag + "has a dash")
		var z: ZoneData = zones.get(str(h.get("zone", "")))
		if z == null:
			errs.append(tag + "zone '%s' is not a zone" % h.get("zone", ""))
			continue
		if z.kind == "interior":
			errs.append(tag + "a summit indoors")
		var at: Array = h.get("at", [])
		if at.size() != 2:
			errs.append(tag + "at must be [x, y]")
			continue
		errs.append_array(placement_problems(z, h).map(func(e): return tag + e))
		var key := "%s|%s" % [z.id, tile(h)]
		if taken.has(key):
			errs.append(tag + "shares its tile with " + str(taken[key]))
		taken[key] = "summit " + id
	var last := 0
	for t in titles():
		var tag := "summit title at %s: " % t.get("at", "?")
		if int(t.get("at", 0)) <= last or int(t.get("at", 0)) > total():
			errs.append(tag + "titles must rise and stay within the hills there are")
		last = int(t.get("at", 0))
		var k: Variant = t.get("keepsake")
		if str(t.get("name", "")) == "" or not (k is Dictionary) or str(k.get("name", "")) == "" or str(k.get("line", "")) == "":
			errs.append(tag + "needs a name and a keepsake with a name and a line")
		elif str(k.get("shape", "")) not in RouteChampions.KEEPSAKE_SHAPES or not str(k.get("col", "")).is_valid_html_color() or not str(k.get("col2", "")).is_valid_html_color():
			errs.append(tag + "keepsake has a shape or colour the shelf cannot draw")
		if "—" in JSON.stringify(t):
			errs.append(tag + "has a dash")
	return errs

## Where the marker stands in zone `z`: in bounds, not on a warp, sign, resident or the arrival tile, cutting nothing
## off that you could reach before, and with a tile beside it you can reach from the zone's arrival on foot. A hill
## that `needs` a field move must be touchable with that move (it may be touchable without, and the scene asks for it).
static func placement_problems(z: ZoneData, h: Dictionary) -> Array:
	var errs := []
	var t := tile(h)
	if not z.in_bounds(t):
		return ["at %s is out of bounds in %s" % [t, z.id]]
	if t == z.spawn or not z.warp_at(t).is_empty() or not z.sign_at(t).is_empty():
		errs.append("at %s is on the arrival tile, a warp or a sign" % [t])
	for n in z.npcs:
		if Vector2i(int(n.x), int(n.y)) == t:
			errs.append("at %s is on a resident (%s)" % [t, n.get("id", "")])
	if z.blocked.has(t):
		errs.append("at %s is on a prop" % [t])
	var ab: Array = ["no_ride"]
	if str(h.get("needs", "")) != "":
		ab.append(str(h.needs))
	var before := z.reachable(z.spawn, ab)
	var after := z.reachable(z.spawn, ab, {t: true})
	if after.size() < before.size() - (1 if before.has(t) else 0):
		errs.append("at %s would cut off %d tile(s) of %s" % [t, before.size() - after.size() - (1 if before.has(t) else 0), z.id])
	var people := {}
	for n in z.npcs:
		people[Vector2i(int(n.x), int(n.y))] = true
	var touch := false
	for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		if after.has(t + d) and z.sign_at(t + d).is_empty() and not people.has(t + d):
			touch = true
	if not touch:
		errs.append("at %s has no tile beside it you can reach and stand on" % [t])
	return errs
