class_name CreatureActor
extends Node3D
## One creature on the diorama: a billboard Sprite3D with a gentle idle, a soft blob shadow and a few reaction tweens.
## The sprite is drawn with battle_sprite.gdshader, so the beats of a fight (a white flash, a lean, a grey-out, a
## dissolve) work on whatever sheet is loaded: tweens move the `flash`, `lean`, `grey` and `dissolve` properties.

const HEIGHT := 2.2
const PX := HEIGHT / 96.0   # per pixel of a 96 px frame; sheets drawn finer scale it down (see _fit_sheet)

var sprite: Sprite3D
var shadow: MeshInstance3D
var home := Vector3.ZERO
var _t := randf() * 4.0
var _phase := randf() * 3.0
var _squash := Vector3.ONE   # extra scale applied by tweens
var _tween: Tween
var _tween2: Tween          # a second track run beside _tween (a lean, a springy recovery)
var _shadow_k := 1.0        # the shadow's own fade (a faint takes it away)
var marker: MeshInstance3D  # the bobbing arrow over a creature being picked as a target (doubles)
var motion := "bob"         # how this creature moves (see Motion): idle, lunge and shadow follow it
signal thump(strength: float)  # a heavy creature landed a charge: the diorama nudges the camera
var coat := ""              # an uncommon coat: it glints as it pops in (see CoatArt)

const REST := Color(1, 1, 1)  # the sprite's modulate at rest (the shader's `bright` lifts it over the props)
## How much of the top half sways in the idle, by Motion style (sprite heights).
const SWAY := {"sway": 0.022, "drift": 0.016, "hover": 0.012, "flutter": 0.01, "pulse": 0.01, "slither": 0.014}

static var _blob: GradientTexture2D
static var _shader: Shader
var mat: ShaderMaterial
## rgb: the colour the sprite flashes towards; a: how far (0 none, 1 a solid silhouette of that colour).
var flash := Color(1, 1, 1, 0): set = _set_flash
var lean := 0.0: set = _set_lean          # the top tipped sideways, in sprite heights (+ is screen right)
var grey := 0.0: set = _set_grey          # 0..1 drained of colour
var dissolve := 0.0: set = _set_dissolve  # 0..1 crumbled away, the top first

func _set_flash(v: Color) -> void:
	flash = v
	if mat:
		mat.set_shader_parameter("flash", Vector4(v.r, v.g, v.b, v.a))

func _set_lean(v: float) -> void:
	lean = v
	if mat:
		mat.set_shader_parameter("lean", v)

func _set_grey(v: float) -> void:
	grey = v
	if mat:
		mat.set_shader_parameter("grey", v)

func _set_dissolve(v: float) -> void:
	dissolve = v
	if mat:
		mat.set_shader_parameter("dissolve", v)

## The colour of a dissolve's glowing edge (gold for a send-out, pale for a faint).
func set_edge(c: Color) -> void:
	if mat:
		mat.set_shader_parameter("edge_colour", c)

## Back to the plain picture: no flash, lean, grey or dissolve.
func clear_looks() -> void:
	flash = Color(1, 1, 1, 0)
	lean = 0.0
	grey = 0.0
	dissolve = 0.0

func _ready() -> void:
	sprite = Sprite3D.new()
	sprite.hframes = 2
	sprite.pixel_size = PX
	sprite.offset = Vector2(0, 48)
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = true
	sprite.double_sided = true
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sprite.modulate = REST
	if _shader == null:
		_shader = load("res://battle_ui/battle_sprite.gdshader")
	mat = ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("phase", _phase)
	if Settings.quality == "low":
		mat.set_shader_parameter("rim", 0.0)
	sprite.material_override = mat
	add_child(sprite)
	shadow = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.2, 1.3)
	q.orientation = PlaneMesh.FACE_Y
	shadow.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _blob_texture()
	m.render_priority = -1
	shadow.material_override = m
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position.y = 0.03
	add_child(shadow)

static func _blob_texture() -> GradientTexture2D:
	if _blob == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.3), Color(0, 0, 0, 0)])
		_blob = GradientTexture2D.new()
		_blob.gradient = g
		_blob.fill = GradientTexture2D.FILL_RADIAL
		_blob.fill_from = Vector2(0.5, 0.5)
		_blob.fill_to = Vector2(1.0, 0.5)
		_blob.width = 64
		_blob.height = 64
	return _blob

func show_creature(c: Creature, is_back: bool) -> void:
	var stem := Sexes.art_id(str(c.species.get("sprite", c.species.id)), "back" if is_back else "front", c.sex)  # the sheet for its sex, if any
	var base_tex := FormArt.texture(CreatureArt.texture(c.species, is_back, c.sex), "%s/%s" % [stem, is_back], str(c.species.id), c.form)
	sprite.texture = CoatArt.texture(base_tex, "%s/%s#%s" % [stem, is_back, c.form], c.variant)
	fit_sheet()
	coat = c.variant
	motion = Motion.style_for(c.species)
	sprite.visible = true
	sprite.modulate = REST
	clear_looks()
	if mat:
		mat.set_shader_parameter("sway", SWAY.get(motion, 0.006))
		mat.set_shader_parameter("sway_speed", float(Motion.params(motion).speed) * (0.25 if motion == "flutter" else 0.6))
	_squash = Vector3.ONE
	sprite.position = Vector3.ZERO
	shadow.visible = true
	_shadow_k = 1.0

## Sizes the billboard to its sheet: the same height in the world whatever the sheet's resolution. A fine
## (anti-aliased) sheet is filtered smoothly with mipmaps (it is drawn smaller than it is, and thin spines would
## sparkle) and soft alpha edges; an old 96 px one stays crisp.
func fit_sheet() -> void:
	if sprite == null or sprite.texture == null:
		return
	var fp := float(maxi(1, sprite.texture.get_height()))
	sprite.pixel_size = HEIGHT / fp
	sprite.offset = Vector2(0, fp * 0.5)
	var fine := fp > 96.0
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if fine else BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS if fine else SpriteBase3D.ALPHA_CUT_DISCARD
	if mat:  # the shader draws its own copy of the sheet
		mat.set_shader_parameter("tex_near", sprite.texture)
		mat.set_shader_parameter("tex_fine", sprite.texture)
		mat.set_shader_parameter("fine", fine)

func _process(delta: float) -> void:
	_t += delta
	if sprite == null or sprite.texture == null:
		return
	sprite.frame = int(_t / 0.6) % 2
	if marker and marker.visible:
		marker.position.y = HEIGHT + 0.55 + sin(_t * 6.0) * 0.12
		marker.rotation.y += delta * 2.0
	var breathe := 1.0 + sin(_t * 2.6) * 0.012
	var idle := Motion.idle(motion, _t, _phase)
	var off: Vector2 = idle.pos
	var sq: Vector2 = idle.squash
	sprite.position = Vector3(off.x, off.y, 0.0)
	sprite.scale = Vector3(_squash.x * sq.x / breathe, _squash.y * sq.y * breathe, 1.0)
	var sh: float = idle.shadow  # the shadow shrinks and fades as it rises, and breathes
	var up := position.y - home.y  # a leap or a cast lifts the creature: the shadow stays on the ground
	sh *= clampf(1.0 - up * 0.3, 0.45, 1.0)
	shadow.position.y = 0.03 - up
	sh *= _shadow_k
	shadow.scale = Vector3(_squash.x * sh, 1.0, _squash.x * sh)

func _kill() -> void:
	for t in [_tween, _tween2]:
		if t and t.is_valid():
			t.kill()
	position = home

## A bright white flash colour, toned down when "reduce flashing" is on.
func _flash_white(v: float) -> Color:
	return Color(1, 1, 1, minf(1.0, v / 3.0) * (0.35 if Settings.reduce_flashing else 1.0))

## Which way is "forward" on screen for this creature: +1 when its foe stands to the right (the player's side).
func _facing() -> float:
	return 1.0 if home.x < 0.0 else -1.0

## Appears on its spot. "" pops in with a flash (a switch with no throw); "snare" materialises out of a burst of
## light, crumbs of gold knitting together from the feet up; "wild" bounds in from the undergrowth behind it.
func pop_in(style := "") -> void:
	_kill()
	clear_looks()
	sprite.modulate = REST
	shadow.visible = true
	_shadow_k = 1.0
	match style:
		"snare":
			set_edge(Color("ffe6a0"))
			dissolve = 1.0
			flash = _flash_white(3.0)
			_squash = Vector3(0.55, 0.55, 1.0)
			_tween = create_tween().set_parallel(true)
			_tween.tween_property(self, "dissolve", 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_tween.tween_property(self, "_squash", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tween.tween_property(self, "flash:a", 0.0, 0.45).set_delay(0.25).set_trans(Tween.TRANS_SINE)
		"wild":
			_squash = Vector3.ONE
			var back := Vector3(_facing() * -1.6, 0.0, -0.9)
			position = home + back
			sprite.modulate.a = 0.0
			_tween = create_tween()
			_tween.tween_property(sprite, "modulate:a", 1.0, 0.12)
			_tween.parallel().tween_property(self, "_squash", Vector3(0.92, 1.1, 1.0), 0.12)
			_tween.tween_method(func(k: float): position = home + back * (1.0 - k) + Vector3(0, sin(k * PI) * 0.9, 0), 0.0, 1.0, 0.36)
			_tween.tween_property(self, "_squash", Vector3(1.16, 0.84, 1.0), 0.07)
			_tween.tween_property(self, "_squash", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_:
			_squash = Vector3(0.1, 0.1, 1.0)
			flash = _flash_white(3.0)
			_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tween.tween_property(self, "_squash", Vector3.ONE, 0.45)
			_tween.tween_property(self, "flash:a", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	CoatArt.glint(self, coat, HEIGHT)
	await _tween.finished
	position = home

## Called back into its snare: a white silhouette that shrinks to a point.
func pop_out() -> void:
	_kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, "flash", _flash_white(3.0), 0.1)
	_tween.tween_property(self, "_squash", Vector3(0.05, 0.05, 1.0), 0.28).set_delay(0.06)
	await _tween.finished
	sprite.visible = false
	shadow.visible = false
	clear_looks()

## Attack towards `to` and back, in this creature's own manner: fliers swoop in an arc, slitherers strike low and
## fast, heavy ones wind up and charge (and shake the camera), hoppers leap. Everything else dashes.
func lunge(to: Vector3) -> void:
	_kill()
	var dir := (to - home)
	dir.y = 0
	dir = dir.normalized()
	_tween2 = create_tween().set_trans(Tween.TRANS_SINE)  # it throws its weight forward into the blow
	_tween2.tween_property(self, "lean", -0.05 * _facing(), 0.12)
	_tween2.tween_property(self, "lean", 0.09 * _facing(), 0.1)
	_tween2.tween_property(self, "lean", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween = create_tween().set_trans(Tween.TRANS_QUAD)
	match Motion.lunge_kind(motion):
		"swoop":
			_tween.tween_property(self, "position", home - dir * 0.2 + Vector3(0, 0.9, 0), 0.14).set_ease(Tween.EASE_OUT)
			_tween.tween_property(self, "position", home + dir * 1.4 + Vector3(0, 0.1, 0), 0.12).set_ease(Tween.EASE_IN)
			_tween.tween_property(self, "position", home, 0.24).set_ease(Tween.EASE_OUT)
		"strike":
			_tween.tween_property(self, "position", home - dir * 0.45, 0.14).set_ease(Tween.EASE_OUT)
			_tween.parallel().tween_property(self, "_squash", Vector3(0.9, 1.12, 1.0), 0.14)
			_tween.tween_property(self, "position", home + dir * 1.5, 0.07).set_ease(Tween.EASE_IN)
			_tween.parallel().tween_property(self, "_squash", Vector3(1.15, 0.9, 1.0), 0.07)
			_tween.tween_property(self, "position", home, 0.26).set_ease(Tween.EASE_OUT)
			_tween.parallel().tween_property(self, "_squash", Vector3.ONE, 0.26)
		"charge":
			_tween.tween_property(self, "position", home - dir * 0.35, 0.2).set_ease(Tween.EASE_OUT)
			_tween.parallel().tween_property(self, "_squash", Vector3(1.08, 0.88, 1.0), 0.2)
			_tween.tween_property(self, "position", home + dir * 1.5, 0.15).set_ease(Tween.EASE_IN)
			_tween.parallel().tween_property(self, "_squash", Vector3.ONE, 0.15)
			_tween.tween_callback(func(): thump.emit(1.0))
			_tween.tween_property(self, "position", home, 0.3).set_ease(Tween.EASE_OUT)
		"leap":
			_tween.tween_property(self, "_squash", Vector3(1.12, 0.85, 1.0), 0.1)
			_tween.tween_property(self, "position", home + dir * 0.7 + Vector3(0, 1.0, 0), 0.12).set_ease(Tween.EASE_OUT)
			_tween.parallel().tween_property(self, "_squash", Vector3(0.92, 1.1, 1.0), 0.12)
			_tween.tween_property(self, "position", home + dir * 1.4, 0.1).set_ease(Tween.EASE_IN)
			_tween.parallel().tween_property(self, "_squash", Vector3.ONE, 0.1)
			_tween.tween_property(self, "position", home, 0.22).set_ease(Tween.EASE_OUT)
		_:
			_tween.tween_property(self, "position", home - dir * 0.25, 0.12).set_ease(Tween.EASE_OUT)
			_tween.tween_property(self, "position", home + dir * 1.4, 0.11).set_ease(Tween.EASE_IN)
			_tween.tween_property(self, "position", home, 0.22).set_ease(Tween.EASE_OUT)
	await _tween.finished

## Rear up and settle: the wind-up for a special, status or weather move (no dash). Not awaited by BattleFX.
func cast() -> void:
	_kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, "_squash", Vector3(0.9, 1.14, 1.0), 0.14).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "position", home + Vector3(0, 0.22, 0), 0.14).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "lean", -0.04 * _facing(), 0.14)
	_tween.tween_property(self, "_squash", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "position", home, 0.22).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, "lean", 0.0, 0.22)
	await _tween.finished

## Takes a blow: knocked back away from its foe, squashed by the impact, a flash or two towards white (or the move's
## type colour) and a springy recovery. A crit holds the impact for a beat first. With "reduce flashing", one soft
## tint and a smaller knock.
func hit(strength := "normal", tint := Color.WHITE, crit := false) -> void:
	_kill()
	var k := 0.5 if strength == "strong" else (0.16 if strength == "weak" else 0.32)
	if crit:
		k = 0.7
	var gentle := Settings.reduce_flashing
	if gentle:
		k *= 0.5
	var away := Vector3(-_facing(), 0.0, 0.35 * _facing()).normalized()
	var white := Color(1, 1, 1).lerp(tint, 0.35) if tint != Color.WHITE else Color(1, 0.97, 0.94)
	_tween = create_tween()
	_tween.tween_property(self, "position", home + away * k, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "_squash", Vector3(1.14, 0.86, 1.0), 0.05)
	_tween.parallel().tween_property(self, "lean", -_facing() * (0.1 if crit else 0.06), 0.05)
	_tween.parallel().tween_property(self, "flash", Color(white.r, white.g, white.b, 0.4 if gentle else 0.95), 0.04)
	if crit:
		_tween.tween_interval(0.1)  # the hit-stop: everything holds on the blow for a beat
	if gentle:
		_tween.tween_property(self, "flash:a", 0.0, 0.3)
	else:
		for i in (3 if crit else 2):
			_tween.tween_property(self, "flash:a", 0.0, 0.05)
			_tween.tween_property(self, "flash:a", 0.75 - 0.2 * i, 0.04)
		_tween.tween_property(self, "flash:a", 0.0, 0.08)
	_tween2 = create_tween().set_parallel(true)
	_tween2.tween_property(self, "position", home, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.05 + (0.1 if crit else 0.0))
	_tween2.tween_property(self, "_squash", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.05 + (0.1 if crit else 0.0))
	_tween2.tween_property(self, "lean", 0.0, 0.34).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT).set_delay(0.05 + (0.1 if crit else 0.0))
	await _tween.finished
	if _tween2.is_running():
		await _tween2.finished
	flash = Color(1, 1, 1, 0)

func dodge() -> void:
	_kill()
	var side := Vector3(0.9 * -_facing(), 0.3, 0)
	_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position", home + side, 0.14)
	_tween.parallel().tween_property(self, "lean", 0.08 * _facing(), 0.14)
	_tween.tween_property(self, "position", home, 0.2).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, "lean", 0.0, 0.2)
	await _tween.finished

func nod() -> void:
	_kill()
	_tween = create_tween()
	_tween.tween_property(self, "_squash", Vector3(1.05, 0.9, 1.0), 0.12)
	_tween.tween_property(self, "_squash", Vector3.ONE, 0.16)
	await _tween.finished

## Out of the fight: it sags and tips over away from its foe, the colour drains from it, and it crumbles away from
## the top into pale motes (BattleFX adds the motes and the dust) while its shadow fades.
func faint() -> void:
	_kill()
	set_edge(Color("e8e4dc"))
	var tip := -_facing() * 0.16
	_tween = create_tween()
	_tween.tween_property(self, "_squash", Vector3(1.08, 0.9, 1.0), 0.16).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(self, "grey", 1.0, 0.4)
	_tween.parallel().tween_property(self, "lean", tip * 0.4, 0.16)
	_tween.tween_property(self, "lean", tip, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, "position", home + Vector3(0, -0.12, 0), 0.28)
	_tween.tween_property(self, "dissolve", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, "_shadow_k", 0.1, 0.55)
	await _tween.finished
	sprite.visible = false
	shadow.visible = false
	position = home
	clear_looks()

func slip_away() -> void:
	_kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "position", home + Vector3(-5.0, 0, 2.0), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(sprite, "modulate:a", 0.0, 0.6)
	await _tween.finished
	sprite.visible = false
	shadow.visible = false

## Shrinks into / out of the snare.
func absorb(into: bool) -> void:
	_kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	if into:
		flash = _flash_white(2.4)
		_tween.tween_property(self, "_squash", Vector3(0.06, 0.06, 1.0), 0.35)
	else:
		_tween.tween_property(self, "_squash", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK)
		_tween.tween_property(self, "flash:a", 0.0, 0.3)
	await _tween.finished

## Show or hide the target arrow over this creature.
func set_marked(on: bool) -> void:
	if marker == null:
		if not on:
			return
		marker = MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.42
		cone.bottom_radius = 0.0
		cone.height = 0.7
		cone.radial_segments = 4
		cone.rings = 1
		marker.mesh = cone
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("ffc52e")
		marker.material_override = m
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(marker)
	marker.visible = on
	if sprite:
		flash = Color(1.0, 0.86, 0.36, 0.3 if on else 0.0)

func world_centre() -> Vector3:
	return global_position + Vector3(0, HEIGHT * 0.5, 0)
