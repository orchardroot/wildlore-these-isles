extends SceneTree
## Finds a spot for each wave 59 finds local (a detectorist or a fossil hunter, data/finds.json): reachable on foot
## from the zone's spawn, on the right ground, with all eight tiles round it free and walkable so a standing NPC can't
## block a way through. Prints JSON {zone: [x, y]} for tools/zones/w59_finds.py to write into the zone files.
## Usage: godot --headless --path . -s res://tools/zones/w59_finds_spots.gd -- zone:ground[:x,y] [...]
## (x,y: a spot already used, kept two tiles clear of, for a second local in the same zone)
## ground: grass (a field), sand (a beach) or shore (sand or grass near the water).

func _initialize() -> void:
	var out := {}
	for arg in OS.get_cmdline_user_args():
		var p: PackedStringArray = arg.split(":")
		var skip := Vector2i(-9, -9)
		if p.size() > 2:
			skip = Vector2i(int(p[2].split(",")[0]), int(p[2].split(",")[1]))
		out[p[0] + ("+" if p.size() > 2 else "")] = _spot(ZoneData.load_id(p[0]), p[1], skip)
	print("SPOTS ", JSON.stringify(out))
	quit()

func _spot(z: ZoneData, ground: String, skip := Vector2i(-9, -9)) -> Array:
	var taken := {}
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			taken[skip + Vector2i(dx, dy)] = true
	for n in z.npcs:
		for t in z.roam_tiles(n):
			taken[t] = true
	for w in z.warps:
		taken[Vector2i(int(w.x), int(w.y))] = true
	for s in z.signs:
		taken[Vector2i(int(s.x), int(s.y))] = true
	for pr in z.props:
		taken[Vector2i(int(pr.get("x", -1)), int(pr.get("y", -1)))] = true
	var reach := z.reachable(z.spawn, [ZoneData.NO_RIDE])
	var want: Array = {"grass": ["grass", "flowers"], "sand": ["sand"], "shore": ["sand", "grass"], "floor": ["floor_tile", "floor_wood"]}.get(ground, ["grass"])
	var water := []
	for y in z.height:
		for x in z.width:
			if z.tile_at(Vector2i(x, y)) in ["water", "sea", "shallow"]:
				water.append(Vector2i(x, y))
	var best := []
	var best_score := INF
	for p in reach:
		if z.tile_at(p) not in want or taken.has(p) or p.x < 3 or p.y < 3 or p.x > z.width - 4 or p.y > z.height - 4:
			continue
		var open := true
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var q: Vector2i = p + Vector2i(dx, dy)
				if not reach.has(q) or taken.has(q) or z.tile_at(q) in ["path", "road", "cobbles"]:
					open = false
		if not open:
			continue
		var score := float(absi(p.x - z.spawn.x) + absi(p.y - z.spawn.y)) * 0.25
		if ground in ["sand", "shore"] and not water.is_empty():
			var dw := INF
			for w in water:
				dw = minf(dw, float(absi(w.x - p.x) + absi(w.y - p.y)))
			score += dw * 2.0
		if score < best_score:
			best_score = score
			best = [p.x, p.y]
	return best
