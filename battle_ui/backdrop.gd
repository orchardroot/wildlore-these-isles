class_name BattleBackdrop
extends Node3D
## The land beyond the battle's plateau (wave 59): a ground that runs away to the horizon, then two or three far
## layers that belong to the stage (the moor's long edges and tors, the mountains' snow-topped crags, a forest's
## ranks of pines, a town's roofs and chimneys and a spire, a coast's headland), all drawn with haze.gdshader so they
## fade into the sky's colour with distance and sit in a low mist. Diorama keeps the haze on the time of day and the
## weather: fog swallows the far hills, a clear evening lets them glow. A few hundred triangles in one material.

## stage -> far layers: [distance, height, style, colour, from_deg, to_deg]. Styles: roll, tors, crags, snow (crags
## with snow on top), pines, roofs, towers (a city's taller roofline), cliffs.
const LAYERS := {
	"grass": [[52.0, 4.0, "roll", "6f9a58"], [82.0, 10.0, "roll", "7d9aa2"]],
	"valley": [[48.0, 7.0, "roll", "5f8f4a"], [80.0, 16.0, "roll", "7690a0"]],
	"castle": [[52.0, 5.0, "roll", "6f9a58"], [84.0, 12.0, "roll", "7d9aa2"]],
	"forest": [[38.0, 3.5, "pines", "2f5236"], [58.0, 6.0, "pines", "3f6248"], [88.0, 14.0, "roll", "6f8a96"]],
	"moor": [[50.0, 3.5, "roll", "7a6a6c"], [78.0, 8.0, "tors", "877e92"]],
	"bog": [[54.0, 1.6, "roll", "6b6a45"], [86.0, 6.0, "roll", "7f8a8a"]],
	"mountain": [[50.0, 11.0, "crags", "686d66"], [84.0, 26.0, "snow", "8590a4"]],
	"quarry": [[54.0, 13.0, "crags", "5c636e"], [86.0, 24.0, "snow", "8790a2"]],
	"town": [[44.0, 6.0, "roofs", "8a6a5a"], [74.0, 11.0, "roll", "7f9a8a"]],
	"city": [[46.0, 10.0, "towers", "7e7470"], [76.0, 12.0, "roll", "8a96a0"]],
	"coast": [[74.0, 14.0, "cliffs", "a69a76", -200.0, -120.0], [96.0, 8.0, "roll", "93a3ac", -60.0, 10.0]],
	"docks": [[70.0, 9.0, "towers", "7e7470", -200.0, -110.0], [96.0, 10.0, "roll", "93a3ac", -80.0, 10.0]],
	"water": [[48.0, 3.0, "pines", "3f6248"], [80.0, 10.0, "roll", "7d98a0"]],
}
## The far ground under the layers, by stage (none where the sea or a floor is already there).
const GROUND := {"grass": "5f8a48", "valley": "557f42", "castle": "5f8a48", "forest": "3f6234", "moor": "6e6058",
	"bog": "5d5a3a", "mountain": "62695a", "quarry": "565c62", "town": "6f7a5e", "city": "6e7068"}
## How each weather hazes the distance: [near, far, strength, mist].
const WEATHER_HAZE := {
	"clear": [20.0, 120.0, 0.78, 0.3], "sunshine": [24.0, 140.0, 0.7, 0.2], "drizzle": [14.0, 80.0, 0.88, 0.5],
	"downpour": [10.0, 55.0, 0.95, 0.65], "fog": [6.0, 34.0, 1.0, 0.9], "gale": [20.0, 110.0, 0.8, 0.25],
	"frost": [16.0, 95.0, 0.85, 0.55],
}

## Brick, slate, sandstone and soot: the roofline's houses vary between them.
const ROOF_TONES: Array[Color] = [Color("9a5a48"), Color("6f6a70"), Color("8a7a66"), Color("5f5a60")]

static var _shader: Shader
var mat: ShaderMaterial
var stage := ""
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	name = "Backdrop"
	if _shader == null:
		_shader = load("res://battle_ui/haze.gdshader")
	mat = ShaderMaterial.new()
	mat.shader = _shader
	set_weather("clear")

## Whether a stage has far scenery at all (indoors and underground do not, and Low graphics keeps the plain hills).
static func has_scenery(stage_id: String, quality := "medium") -> bool:
	return LAYERS.has(stage_id) and quality != "low"

## Builds the scenery for a stage (replacing any there was).
func build(stage_id: String) -> void:
	stage = stage_id
	for c in get_children():
		c.queue_free()
	if not has_scenery(stage_id, Settings.quality):
		return
	_rng.seed = hash(stage_id) + 59
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if GROUND.has(stage_id):
		_ground(st, Color(GROUND[stage_id]))
	for l in LAYERS[stage_id]:
		var from: float = l[4] if l.size() > 4 else -210.0
		var to: float = l[5] if l.size() > 5 else 30.0
		_layer(st, l[0], l[1], str(l[2]), Color(str(l[3])), from, to)
	st.index()
	var mi := MeshInstance3D.new()
	mi.name = "Far"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## The haze colour: the sky's, so the far land melts into it.
func set_haze(c: Color) -> void:
	mat.set_shader_parameter("haze", c)

func set_weather(w: String) -> void:
	var h: Array = WEATHER_HAZE.get(w, WEATHER_HAZE.clear)
	mat.set_shader_parameter("near_d", h[0])
	mat.set_shader_parameter("far_d", h[1])
	mat.set_shader_parameter("strength", h[2])
	mat.set_shader_parameter("mist", h[3])

## Where a point at `deg` round the back of the stage sits, `d` out (an ellipse a little behind the plateau).
static func _at(deg: float, d: float, y: float) -> Vector3:
	var t := deg_to_rad(deg)
	return Vector3(cos(t) * d, y, sin(t) * d * 0.8 - 4.0)

## A wide ring of ground from just under the plateau's lip out to the horizon, darker as it goes.
func _ground(st: SurfaceTool, col: Color) -> void:
	var y := -2.9
	var radii := [9.0, 30.0, 70.0, 160.0]
	var n := 36
	for r in radii.size() - 1:
		for i in n:
			var a0 := -180.0 + 360.0 * i / n
			var a1 := -180.0 + 360.0 * (i + 1) / n
			var c0 := col.darkened(0.06 * r + _rng.randf_range(0.0, 0.05))
			var c1 := col.darkened(0.06 * (r + 1))
			Meshes.quad4(st, _flat(a0, radii[r], y), _flat(a1, radii[r], y), _flat(a1, radii[r + 1], y), _flat(a0, radii[r + 1], y), c0, c0, c1, c1)

static func _flat(deg: float, r: float, y: float) -> Vector3:
	var t := deg_to_rad(deg)
	return Vector3(cos(t) * r, y, sin(t) * r * 0.86)

## One far layer: a curtain from below the ground up to a skyline drawn in the style, coloured darker at its foot.
func _layer(st: SurfaceTool, d: float, h: float, style: String, col: Color, from: float, to: float) -> void:
	var base := -8.0
	var n := int((to - from) / 1.5)
	var ph := [_rng.randf() * TAU, _rng.randf() * TAU, _rng.randf() * TAU]
	var tops := PackedFloat32Array()
	var degs := PackedFloat32Array()
	match style:
		"pines", "roofs", "towers":
			_steps(style, d, h, col, from, to, base, st, ph)
			return
	for i in n + 1:
		var k := float(i) / n
		var deg := lerpf(from, to, k)
		var x := k * 9.0
		var y := 0.0
		match style:
			"roll":
				y = h * (0.55 + 0.25 * sin(x * 0.9 + ph[0]) + 0.15 * sin(x * 2.3 + ph[1]) + 0.05 * sin(x * 5.1 + ph[2]))
			"tors":
				y = h * (0.5 + 0.2 * sin(x * 0.8 + ph[0]) + 0.1 * sin(x * 2.9 + ph[1]))
				if fposmod(x * 1.7 + ph[2], 3.0) < 0.22:  # a gritstone tor on the edge
					y += h * 0.32
			"crags", "snow":
				var r := 1.0 - absf(sin(x * 1.1 + ph[0]))
				var r2 := 1.0 - absf(sin(x * 2.7 + ph[1]))
				y = h * (0.35 + 0.5 * r * r + 0.2 * r2 * r2) + _rng.randf_range(-0.04, 0.04) * h
			"cliffs":  # a long headland: a flat top that drops away at its ends
				var e := minf(k, 1.0 - k) * 6.0
				y = h * clampf(e, 0.0, 1.0) * (0.92 + 0.08 * sin(x * 3.0 + ph[0]))
		tops.append(y - 2.9)
		degs.append(deg)
	for i in n:
		var a := _at(degs[i], d, tops[i])
		var b := _at(degs[i + 1], d, tops[i + 1])
		var ab := _at(degs[i], d, base)
		var bb := _at(degs[i + 1], d, base)
		var top_c := col
		var foot := col.darkened(0.3)
		if style == "snow":  # snow on the high tops
			var hi := maxf(tops[i], tops[i + 1]) + 2.9
			if hi > h * 0.62:
				top_c = col.lerp(Color("eef2f6"), clampf((hi - h * 0.62) / (h * 0.25), 0.0, 0.85))
		if style == "cliffs":
			top_c = Color("7f9a5a")  # turf on top, pale rock below
		Meshes.quad4(st, ab, bb, b, a, foot, foot, top_c, top_c)
		if style == "cliffs" and tops[i] > -2.0:
			var a2 := a + Vector3(0, -1.2, 0)
			var b2 := b + Vector3(0, -1.2, 0)
			Meshes.quad4(st, a2, b2, b + Vector3(0, -0.01, 0.02), a + Vector3(0, -0.01, 0.02), col.lightened(0.15), col.lightened(0.15), top_c, top_c)

## Skylines made of pieces: pine tops (sawtooth), roofs (gables, chimneys and now and then a spire), towers.
func _steps(style: String, d: float, h: float, col: Color, from: float, to: float, base: float, st: SurfaceTool, ph: Array) -> void:
	var deg := from
	var ground := -2.9
	while deg < to:
		var x := (deg - from) / (to - from) * 9.0
		var swell := 0.75 + 0.25 * sin(x * 0.9 + ph[0])
		match style:
			"pines":
				var w := _rng.randf_range(0.8, 1.5)
				var top := ground + h * swell * _rng.randf_range(0.75, 1.15)
				var shoulder := top - h * 0.45
				var c := col.lerp(col.lightened(0.12), _rng.randf())
				var a := _at(deg, d, shoulder)
				var b := _at(deg + w, d, shoulder)
				Meshes.quad4(st, _at(deg, d, base), _at(deg + w, d, base), b, a, col.darkened(0.3), col.darkened(0.3), c, c)
				Meshes._tri(st, a, _at(deg + w * 0.5, d, top), b, c)
				deg += w * 0.8
			"roofs", "towers":
				var w := _rng.randf_range(5.0, 8.5) if style == "roofs" else _rng.randf_range(4.0, 8.0)
				var wall := ground + h * (0.45 if style == "roofs" else _rng.randf_range(0.4, 1.0)) * swell
				var roof := wall + h * (0.3 if style == "roofs" else 0.08)
				var c := col.lerp(ROOF_TONES[_rng.randi() % ROOF_TONES.size()], 0.5)
				var a := _at(deg, d, wall)
				var b := _at(deg + w, d, wall)
				Meshes.quad4(st, _at(deg, d, base), _at(deg + w, d, base), b, a, c.darkened(0.3), c.darkened(0.3), c, c)
				Meshes._tri(st, a, _at(deg + w * 0.5, d, roof), b, c.darkened(0.15))
				if _rng.randf() < 0.45:  # a chimney stack
					var cx := deg + w * _rng.randf_range(0.2, 0.7)
					var ctop := wall + h * 0.38
					Meshes.quad4(st, _at(cx, d - 0.1, wall), _at(cx + 0.5, d - 0.1, wall), _at(cx + 0.5, d - 0.1, ctop), _at(cx, d - 0.1, ctop), c.darkened(0.2), c.darkened(0.2), c.darkened(0.1), c.darkened(0.1))
				if _rng.randf() < 0.07:  # a church spire over the roofs
					var sx := deg + w * 0.5
					var sb := wall + h * 0.2
					Meshes.quad4(st, _at(sx - 0.6, d - 0.2, base), _at(sx + 0.6, d - 0.2, base), _at(sx + 0.6, d - 0.2, sb + h * 0.4), _at(sx - 0.6, d - 0.2, sb + h * 0.4), col.darkened(0.2), col.darkened(0.2), col, col)
					Meshes._tri(st, _at(sx - 0.6, d - 0.2, sb + h * 0.4), _at(sx, d - 0.2, sb + h * 1.3), _at(sx + 0.6, d - 0.2, sb + h * 0.4), Color("6f6a70"))
				deg += w + _rng.randf_range(0.0, 0.3)
