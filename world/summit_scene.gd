class_name SummitScene
extends RefCounted
## Hill bagging in the world (see Summits): dresses each top's marker into the zone, a trig pillar, a cairn, Tryfan's
## two stones or Carrauntoohil's cross, and plays facing it and pressing confirm: the summit card, the view on a clear
## day or the compass in the clag, the one true thing, and the tally. Meshes are built once per marker kind.

static var _mesh_cache := {}

static func dress(z: ZoneData, zone_node: Node3D, data: GameStateData) -> void:
	var list := Summits.for_zone(str(z.id))
	if list.is_empty() or z.kind == "interior":
		return
	Meshes.materials()
	var root := Node3D.new()
	root.name = "Summits"
	zone_node.add_child(root)
	var spots := {}
	for h in list:
		var t := Summits.tile(h)
		spots[t] = h
		z.blocked[t] = true
		var n := MeshInstance3D.new()
		n.mesh = _mesh(str(h.marker))
		n.material_override = Meshes.solid
		n.name = "M_%d_%d" % [t.x, t.y]
		n.position = Vector3(t.x + 0.5, ZoneBuilder.ground_y(z, t), t.y + 0.5)
		n.rotation.y = 0.0 if str(h.marker) in ["trig", "cross"] else float(absi(hash(t)) % 628) / 100.0
		root.add_child(n)
	z.set_meta("summit_tiles", spots)

## A four-sided taper from a square of half-width `a` at y0 to half-width `b` at y1, with a flat top.
static func _frustum(st: SurfaceTool, c: Vector3, a: float, b: float, h: float, col: Color) -> void:
	var y0 := c.y
	var y1 := c.y + h
	var lo := [Vector3(c.x - a, y0, c.z - a), Vector3(c.x + a, y0, c.z - a), Vector3(c.x + a, y0, c.z + a), Vector3(c.x - a, y0, c.z + a)]
	var hi := [Vector3(c.x - b, y1, c.z - b), Vector3(c.x + b, y1, c.z - b), Vector3(c.x + b, y1, c.z + b), Vector3(c.x - b, y1, c.z + b)]
	var shades := [col.darkened(0.12), col.darkened(0.03), col, col.darkened(0.06)]
	for i in 4:
		var j := (i + 1) % 4
		Meshes._quad(st, hi[i], hi[j], lo[j], lo[i], shades[i])
	Meshes._quad(st, hi[0], hi[1], hi[2], hi[3], col.lightened(0.1))

static func _mesh(kind: String) -> ArrayMesh:
	if _mesh_cache.has(kind):
		return _mesh_cache[kind]
	var rng := Meshes._rng(5900 + kind.length())
	var st := Meshes._st()
	match kind:
		"trig":  # an Ordnance Survey pillar: whitewashed concrete on a little plinth, the flush plate on its face
			Meshes.box(st, Vector3(-0.3, 0, -0.3), Vector3(0.6, 0.08, 0.6), Color("8d8a82"))
			_frustum(st, Vector3(0, 0.08, 0), 0.2, 0.15, 0.92, Color("e6e2d6"))
			Meshes.box(st, Vector3(-0.05, 0.42, 0.172), Vector3(0.1, 0.1, 0.02), Color("4a4f52"))
			Meshes.cylinder(st, Vector3(0, 1.0, 0), 0.06, 0.03, 6, Color("8c7a3c"))
		"stones":  # Adam and Eve on a slab of the summit rock
			Meshes.blob(st, Vector3(0, 0.12, 0), Vector3(0.5, 0.18, 0.42), Color("6b6860"), rng, 0.15)
			Meshes.box(st, Vector3(-0.36, 0.1, -0.12), Vector3(0.22, 1.05, 0.24), Color("77736a"))
			Meshes.box(st, Vector3(0.12, 0.1, -0.1), Vector3(0.22, 0.98, 0.22), Color("6f6b62"))
		"cross":  # Carrauntoohil's steel cross on a heap of stones
			Meshes.blob(st, Vector3(0, 0.15, 0), Vector3(0.45, 0.22, 0.42), Color("7a776e"), rng, 0.25)
			Meshes.box(st, Vector3(-0.04, 0.2, -0.04), Vector3(0.08, 1.35, 0.08), Color("6c7378"))
			Meshes.box(st, Vector3(-0.3, 1.1, -0.035), Vector3(0.6, 0.07, 0.07), Color("6c7378"))
		_:  # a cairn: a heap of grey stones, a few lighter ones added by walkers on top
			Meshes.blob(st, Vector3(0, 0.22, 0), Vector3(0.5, 0.3, 0.46), Color("77746c"), rng, 0.22)
			Meshes.blob(st, Vector3(0.05, 0.5, -0.02), Vector3(0.32, 0.22, 0.3), Color("837f75"), rng, 0.25)
			Meshes.blob(st, Vector3(-0.02, 0.72, 0.03), Vector3(0.17, 0.13, 0.16), Color("9a958a"), rng, 0.3)
			Meshes.blob(st, Vector3(0.3, 0.12, 0.28), Vector3(0.14, 0.1, 0.13), Color("6a675f"), rng, 0.3)
	var m := Meshes._finish(st)
	_mesh_cache[kind] = m
	return m

## Facing a marker and pressing confirm. True when it was one of ours.
static func interact(ow: Node, p: Vector2i) -> bool:
	if not ow.zone.has_meta("summit_tiles"):
		return false
	var h: Dictionary = ow.zone.get_meta("summit_tiles").get(p, {})
	if h.is_empty():
		return false
	if not Summits.can_reach(h, FieldMoves.abilities(Game.data)):
		await ow.say([Summits.needs_line(h)])
		return true
	var weather := str(ow.weather)
	var first := Summits.bag(Game.data, str(h.id), Calendar.today_key())
	var card := SummitCard.new()
	ow.add_child(card)
	card.show_hill(h, first, Summits.clear_day(weather))
	if first:
		Audio.sfx("item")
	if Summits.clag(weather):
		await ScriptRunner.start(ow, [{"do": "choice", "text": Summits.COMPASS_ASK, "options": Summits.COMPASS_OPTIONS, "set": "summit_ask"}])
		await ow.say([Summits.compass(Game.data, int(Game.data.flag("summit_ask")) == 0)])
	Summits.note_view(Game.data, str(h.id), weather)
	var lines := Summits.card_lines(h, weather)
	if first:
		lines.append(Summits.bag_line(Game.data, h))
		lines.append_array(Summits.title_lines(Summits.take_new_titles(Game.data)))
	await ow.say(lines, Summits.full_name(h))
	if is_instance_valid(card):
		card.queue_free()
	return true
