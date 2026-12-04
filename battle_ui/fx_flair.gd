class_name FXFlair
extends RefCounted
## The big beats of a fight that are not moves (wave 59): a creature sent out of its snare, a wild one bounding
## out of the undergrowth, a faint that crumbles away into motes, and a crit that lands like one. Everything is
## BattleFX's spark pool and CreatureActor's own tweens, so none of it cares what the creature's sprite looks like.

var fx: BattleFX
var _rng := RandomNumberGenerator.new()

## Where a thrown snare comes from: over the player's shoulder (from behind the camera, low left), or from the
## trainer standing somewhere behind the foes.
static func throw_from(side: int, home: Vector3) -> Vector3:
	if side == Battle.PLAYER:
		return home + Vector3(-2.6, 2.2, 3.4)
	return home + Vector3(2.2, 2.6, -3.6)

## A creature arrives on its spot. `wild`: it bounds in from the undergrowth with a scatter of leaves. Otherwise a
## snare is thrown in an arc, bursts open in a ring of light, and the creature knits together out of it.
func send_out(side: int, pos: int, wild: bool) -> void:
	var a := fx._actor(side, pos)
	if wild:
		var leaf := fx.dio.ground_colour()
		var from := a.home + Vector3(1.6 if side == Battle.FOE else -1.6, 0.4, -0.9)
		for i in fx._n(14):
			fx._spawn(from + Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf_range(0.0, 0.8), 0), Vector3(_rng.randf_range(-1.5, 1.5), _rng.randf_range(1.5, 3.5), _rng.randf_range(-0.5, 0.5)), leaf.lightened(_rng.randf_range(0.0, 0.3)), 0.16, 0.8, -5.0, BattleFX.FLY, _rng.randf() * 0.1, Vector3.ZERO, 0.0, false, 1.0, 6)
		fx.get_tree().create_timer(0.46).timeout.connect(func(): fx._dust(a.home, leaf.lerp(Color("c8b898"), 0.6)))
		await a.pop_in("wild")
		return
	a.dissolve = 1.0  # not there yet: it arrives with the snare
	a.shadow.visible = false
	var snare := fx._snare_mesh()
	fx.dio.add_child(snare)
	var start := throw_from(side, a.home)
	var end := a.home + Vector3(0, 0.5, 0)
	snare.position = start
	Audio.sfx("throw")
	var arc := snare.create_tween()
	arc.tween_method(func(t: float):
		snare.position = start.lerp(end, t) + Vector3(0, sin(t * PI) * 1.6, 0)
		snare.rotation.z = t * TAU * 1.5, 0.0, 1.0, 0.42)
	await arc.finished
	snare.queue_free()
	# it bursts open: a flash on the ground, a ring of light, and a column of motes as the creature appears
	var glow := Color("ffe6a0")
	fx._spawn(end, Vector3.ZERO, Color(1.0, 0.95, 0.8, 0.9), 2.4, 0.3, 0.0, BattleFX.HANG, 0.0, Vector3.ZERO, 0.0, true)
	for i in fx._n(18):
		var ang := TAU * i / 18.0
		fx._spawn(a.home + Vector3(0, 0.15, 0), Vector3(cos(ang) * 3.0, 0.2, sin(ang) * 1.9), glow, 0.18, 0.45, 0.0, BattleFX.FLY, 0.0, Vector3.ZERO, 0.0, true)
	for i in fx._n(12):
		fx._spawn(a.home + Vector3(_rng.randf_range(-0.6, 0.6), 0.1, _rng.randf_range(-0.3, 0.3)), Vector3(0, _rng.randf_range(2.0, 3.6), 0), glow.lightened(0.3), 0.12, 0.7, -1.0, BattleFX.FLY, _rng.randf() * 0.2, Vector3.ZERO, 0.0, true)
	await a.pop_in("snare")

## A faint's motes: pale specks lifting off the creature as it crumbles (from the top down), and a puff of dust
## where it fell. Not awaited: the actor's own faint() sets the pace.
func faint_motes(side: int, pos: int, tint: Color) -> void:
	var a := fx._actor(side, pos)
	var pale := tint.lerp(Color("eeeae0"), 0.6)
	fx.get_tree().create_timer(0.3).timeout.connect(func(): fx._dust(a.home, Color("b8ab90")))
	for i in fx._n(22):
		var h := 1.0 - float(i) / 22.0  # the top first, like the dissolve
		var at := a.home + Vector3(_rng.randf_range(-0.7, 0.7), CreatureActor.HEIGHT * h * 0.9 + 0.1, 0.2)
		fx._spawn(at, Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(0.8, 1.6), 0), pale, _rng.randf_range(0.07, 0.13), 0.9, 0.4, BattleFX.FLY, 0.45 + 0.025 * i, Vector3.ZERO, 0.0, true)

## A critical hit's own landing, on top of the ordinary one: a white star on the target, a ring blown out from it,
## the camera darting in (none of the dart with "reduce flashing", and the star dimmer).
func crit(at: Vector3, tint: Color) -> void:
	var dim := Settings.flash_scale(0.4)
	fx._spawn(at, Vector3.ZERO, Color(1, 1, 1, 0.95 * dim), 2.6, 0.18, 0.0, BattleFX.HANG, 0.0, Vector3.ZERO, 0.0, true, 1.0, 2)
	fx._spawn(at, Vector3.ZERO, Color(1.0, 0.82, 0.34, 0.7 * dim), 3.6, 0.3, 0.0, BattleFX.HANG, 0.03, Vector3.ZERO, 0.0, true, 1.0, 1)
	var ring := Color("ffd257").lerp(tint, 0.3)
	for i in fx._n(20):
		var ang := TAU * i / 20.0
		fx._spawn(at, Vector3(cos(ang), sin(ang) * 0.85, 0.0) * 6.0, ring, 0.16, 0.32, 0.0, BattleFX.FLY, 0.02, Vector3.ZERO, 0.0, true)
	fx.dio.push_in(1.6)
