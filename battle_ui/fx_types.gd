class_name FXTypes
extends RefCounted
## The touch of its own type that lands with every hit (wave 59): whatever shape the move played, a Hearth hit leaves
## embers rising off the target, a Tide or Brook hit splashes and rings the ground with ripples, a Gale hit blows
## streaks of wind past, a Storm hit forks down from above, and so on for all sixteen. Drawn from BattleFX's spark
## pool like everything else (no new nodes), a dozen or so sparks each, fewer with "reduce flashing".

## type -> the method that draws its accent. Tests check every type in BattleFX.PALETTE has one.
const ACCENT := {
	"kin": &"_kin", "hedgerow": &"_hedgerow", "brook": &"_splash", "tide": &"_splash", "hearth": &"_hearth",
	"gale": &"_gale", "storm": &"_storm", "frost": &"_frost", "stone": &"_stone", "bog": &"_bog", "iron": &"_iron",
	"urban": &"_urban", "fae": &"_fae", "spirit": &"_spirit", "brawn": &"_brawn", "night": &"_night",
}

var fx: BattleFX
var _rng := RandomNumberGenerator.new()

func has_type(type_id: String) -> bool:
	return ACCENT.has(type_id)

## The accent for `type_id` on a creature hit at `at` (its chest) standing on `feet`. `pal` is the type's palette.
func play(type_id: String, at: Vector3, feet: Vector3, pal: Array) -> void:
	if not ACCENT.has(type_id) or fx == null:
		return
	call(ACCENT[type_id], at, feet, pal[0], pal[1])

func _r(a: float, b: float) -> float:
	return _rng.randf_range(a, b)

## Embers: little hot sparks that float up off the target, flickering out, and a warm glow that swells and fades.
func _hearth(at: Vector3, _feet: Vector3, col: Color, hi: Color) -> void:
	fx._spawn(at, Vector3.ZERO, Color(1.0, 0.55, 0.2, 0.55), 2.0, 0.35, 0.0, BattleFX.HANG, 0.0, Vector3.ZERO, 0.0, true)
	for i in fx._n(16):
		var c := hi.lerp(col, _rng.randf())
		fx._spawn(at + Vector3(_r(-0.6, 0.6), _r(-0.5, 0.4), _r(-0.3, 0.3)), Vector3(_r(-0.4, 0.4), _r(0.9, 2.0), 0.0), c, _r(0.06, 0.12), _r(0.8, 1.3), 0.6, BattleFX.FLY, _r(0.0, 0.3), Vector3.ZERO, 0.0, true)

## A splash: drops thrown up that fall back, and a ring of spray running out along the ground.
func _splash(at: Vector3, feet: Vector3, col: Color, hi: Color) -> void:
	for i in fx._n(14):
		fx._spawn(at + Vector3(0, -0.3, 0), Vector3(_r(-1.6, 1.6), _r(2.5, 4.5), _r(-0.8, 0.8)), hi.lerp(col, _rng.randf() * 0.5), _r(0.1, 0.17), 0.7, -11.0, BattleFX.FLY, _r(0.0, 0.08), Vector3.ZERO, 0.0, false, 1.0, 4)
	for i in fx._n(16):
		var ang := TAU * i / 16.0
		fx._spawn(feet + Vector3(0, 0.1, 0), Vector3(cos(ang) * 2.6, 0.0, sin(ang) * 1.6), Color(hi.r, hi.g, hi.b, 0.7), 0.16, 0.45, 0.0, BattleFX.FLY, 0.05, Vector3.ZERO, 0.0, true)

## Wind: long pale streaks blowing past the target, and a few leaves carried with them.
func _gale(at: Vector3, _feet: Vector3, col: Color, hi: Color) -> void:
	var dir := 1.0 if at.x < 0.0 else -1.0  # blow across the screen, the way the blow came
	for i in fx._n(10):
		var p := at + Vector3(-dir * 1.8, _r(-0.7, 0.9), _r(-0.2, 0.4))
		fx._spawn(p, Vector3(dir * _r(7.0, 10.0), _r(-0.2, 0.3), 0.0), Color(hi.r, hi.g, hi.b, 0.6), _r(0.5, 0.8), 0.4, 0.0, BattleFX.FLY, _r(0.0, 0.2), Vector3.ZERO, 0.0, true, 0.07)
	for i in fx._n(5):
		fx._spawn(at + Vector3(-dir * 1.2, _r(-0.4, 0.6), 0.2), Vector3(dir * _r(4.0, 6.0), _r(0.5, 1.6), 0.0), col.darkened(0.1), 0.14, 0.7, -2.0, BattleFX.FLY, _r(0.0, 0.25), Vector3.ZERO, 0.0, false, 1.0, 6)

## Lightning: a jagged fork from the sky to the target's head, white at its heart, and sparks crackling off it.
func _storm(at: Vector3, _feet: Vector3, _col: Color, hi: Color) -> void:
	var top := at + Vector3(_r(-0.4, 0.4), 4.0, 0.2)
	var p := top
	var steps := 9
	for i in steps:
		var k := float(i + 1) / steps
		var q := top.lerp(at + Vector3(0, 0.5, 0.2), k) + Vector3(_r(-0.3, 0.3) * (1.0 - k), 0, 0)
		for j in 3:
			var m := p.lerp(q, j / 3.0)
			fx._spawn(m, Vector3.ZERO, Color(hi.r, hi.g, hi.b, 0.9), 0.32, 0.18, 0.0, BattleFX.HANG, 0.012 * i, Vector3.ZERO, 0.0, true)
			fx._spawn(m, Vector3.ZERO, Color.WHITE, 0.12, 0.16, 0.0, BattleFX.HANG, 0.012 * i, Vector3.ZERO, 0.0, true)
		p = q
	for i in fx._n(10):
		fx._spawn(at + Vector3(0, 0.5, 0), Vector3(_r(-3, 3), _r(-1, 3), _r(-1, 1)), hi, 0.07, 0.3, -6.0, BattleFX.FLY, 0.1, Vector3.ZERO, 0.0, false, 2.0)

## Ice: shards burst off and drop, and a slow fall of frost motes after.
func _frost(at: Vector3, _feet: Vector3, col: Color, hi: Color) -> void:
	for i in fx._n(12):
		fx._spawn(at, Vector3(_r(-3, 3), _r(0.5, 3.5), _r(-1.5, 1.5)), hi.lerp(col, _rng.randf() * 0.4), _r(0.16, 0.26), 0.55, -8.0, BattleFX.FLY, 0.0, Vector3.ZERO, 0.0, false, 1.4, 3)
	for i in fx._n(12):
		fx._spawn(at + Vector3(_r(-0.9, 0.9), _r(0.3, 1.2), _r(-0.3, 0.3)), Vector3(_r(-0.2, 0.2), -0.5, 0), Color(0.95, 0.99, 1.0, 0.9), _r(0.05, 0.09), 1.2, 0.0, BattleFX.FLY, _r(0.1, 0.5), Vector3.ZERO, 0.0, true)

## Rock: heavy chips that tumble down fast, and a low skirt of dust.
func _stone(at: Vector3, feet: Vector3, col: Color, hi: Color) -> void:
	for i in fx._n(10):
		fx._spawn(at, Vector3(_r(-2.4, 2.4), _r(1.5, 4.0), _r(-1, 1)), col.lerp(hi, _rng.randf() * 0.4).darkened(0.1), _r(0.16, 0.26), 0.6, -14.0, BattleFX.FLY, 0.0, Vector3.ZERO, 0.0, false, 1.0, 3)
	_dust_ring(feet, col.lerp(Color("c8b898"), 0.6), 10)

## Mud: dark splats flung out heavy, and a sullen bubble or two left hanging.
func _bog(at: Vector3, feet: Vector3, col: Color, hi: Color) -> void:
	var mud := col.darkened(0.35)
	for i in fx._n(12):
		fx._spawn(at + Vector3(0, -0.2, 0), Vector3(_r(-2.2, 2.2), _r(1.5, 3.2), _r(-1, 1)), mud.lerp(hi, _rng.randf() * 0.25), _r(0.14, 0.24), 0.65, -10.0, BattleFX.FLY, 0.0, Vector3.ZERO, 0.0, false, 1.0, 4)
	for i in 3:
		fx._spawn(feet + Vector3(_r(-0.6, 0.6), 0.2, _r(-0.2, 0.3)), Vector3(0, 0.35, 0), Color(hi.r, hi.g, hi.b, 0.7), _r(0.12, 0.2), 0.9, 0.0, BattleFX.HANG, _r(0.1, 0.4), Vector3.ZERO, 0.0, false, 1.0, 1)

## Metal on metal: a shower of bright, fast sparks that streak and fall.
func _iron(at: Vector3, _feet: Vector3, _col: Color, hi: Color) -> void:
	for i in fx._n(18):
		var c := Color(1.0, 0.85, 0.5).lerp(hi, _rng.randf() * 0.5)
		fx._spawn(at, Vector3(_r(-4.5, 4.5), _r(1.0, 5.0), _r(-1.5, 1.5)), c, 0.06, _r(0.35, 0.6), -12.0, BattleFX.FLY, 0.0, Vector3.ZERO, 0.0, false, 2.6)

## Town grit: grey dust and bits of litter thrown up and fluttering down.
func _urban(at: Vector3, feet: Vector3, col: Color, hi: Color) -> void:
	for i in fx._n(8):
		var c := [Color("e8e4d8"), Color("c9c2b0"), hi, col][i % 4] as Color
		fx._spawn(at, Vector3(_r(-2.0, 2.0), _r(1.5, 3.0), _r(-1, 1)), c, 0.12, 0.9, -3.0, BattleFX.FLY, 0.0, Vector3.ZERO, 0.0, false, 0.6)
	_dust_ring(feet, Color("a8a49a"), 8)

## Fae: twinkling stars that hang around the target and wink out one by one.
func _fae(at: Vector3, _feet: Vector3, col: Color, hi: Color) -> void:
	for i in fx._n(10):
		var ang := TAU * i / 10.0
		var p := at + Vector3(cos(ang) * 1.0, sin(ang) * 0.8 + 0.2, 0.3)
		fx._spawn(p, Vector3(cos(ang + 1.6), sin(ang + 1.6), 0.0) * 0.5, hi if i % 2 else col.lightened(0.3), _r(0.2, 0.32), _r(0.5, 0.9), 0.0, BattleFX.HANG, 0.03 * i, Vector3.ZERO, 0.0, true, 1.0, 2)

## Spirit: pale wisps that drift up off the target, swaying as they go.
func _spirit(at: Vector3, _feet: Vector3, col: Color, hi: Color) -> void:
	for i in fx._n(8):
		fx._spawn(at + Vector3(_r(-0.6, 0.6), _r(-0.4, 0.2), 0.2), Vector3(_r(-0.5, 0.5), _r(0.8, 1.4), 0.0), Color(hi.r, hi.g, hi.b, 0.7).lerp(col, 0.3), _r(0.2, 0.34), _r(0.8, 1.2), 0.3, BattleFX.FLY, _r(0.0, 0.3), Vector3.ZERO, 0.0, true, 1.0, 1)

## Brawn: one big white star of an impact, and a ring of dust kicked out along the ground.
func _brawn(at: Vector3, feet: Vector3, col: Color, hi: Color) -> void:
	fx._spawn(at, Vector3.ZERO, Color(1, 1, 1, 0.85), 1.4, 0.16, 0.0, BattleFX.HANG, 0.0, Vector3.ZERO, 0.0, true, 1.0, 2)
	fx._spawn(at, Vector3.ZERO, Color(hi.r, hi.g, hi.b, 0.6), 2.2, 0.22, 0.0, BattleFX.HANG, 0.02, Vector3.ZERO, 0.0, true, 1.0, 1)
	_dust_ring(feet, col.lerp(Color("c8b898"), 0.7), 12)

## Night: puffs of dark smoke that swell and thin, and a few faint glints in them.
func _night(at: Vector3, _feet: Vector3, col: Color, hi: Color) -> void:
	for i in fx._n(8):
		var c := col.darkened(0.55)
		fx._spawn(at + Vector3(_r(-0.7, 0.7), _r(-0.5, 0.5), _r(-0.2, 0.3)), Vector3(_r(-0.4, 0.4), _r(0.1, 0.5), 0.0), Color(c.r, c.g, c.b, 0.6), _r(0.6, 1.0), _r(0.6, 0.9), 0.0, BattleFX.HANG, _r(0.0, 0.15), Vector3.ZERO, 0.0, true)
	for i in fx._n(5):
		fx._spawn(at + Vector3(_r(-0.7, 0.7), _r(-0.4, 0.6), 0.4), Vector3.ZERO, hi, 0.12, 0.5, 0.0, BattleFX.HANG, _r(0.1, 0.4), Vector3.ZERO, 0.0, true, 1.0, 2)

## Leaves: a swirl of them spinning out from the target and drifting down.
func _hedgerow(at: Vector3, _feet: Vector3, col: Color, hi: Color) -> void:
	for i in fx._n(12):
		var ang := TAU * i / 12.0
		fx._spawn(at, Vector3(cos(ang) * 2.2, sin(ang) * 1.4 + 1.2, _r(-0.6, 0.6)), col.lerp(hi, _rng.randf() * 0.5), _r(0.14, 0.2), 1.0, -3.0, BattleFX.FLY, 0.02 * i, Vector3.ZERO, 0.0, false, 1.0, 6)

## Kin: a homely pop of little stars.
func _kin(at: Vector3, _feet: Vector3, col: Color, hi: Color) -> void:
	for i in fx._n(8):
		var ang := TAU * i / 8.0
		fx._spawn(at + Vector3(0, 0.3, 0), Vector3(cos(ang) * 2.0, sin(ang) * 2.0, 0.0), hi if i % 2 else col, 0.2, 0.4, -2.0, BattleFX.FLY, 0.0, Vector3.ZERO, 0.0, false, 1.0, 2)

## A flat ring of dust running out from a creature's feet.
func _dust_ring(feet: Vector3, col: Color, n: int) -> void:
	for i in fx._n(n):
		var ang := TAU * i / n
		fx._spawn(feet + Vector3(0, 0.15, 0), Vector3(cos(ang) * 2.2, 0.5, sin(ang) * 1.3), Color(col.r, col.g, col.b, 0.6), _r(0.3, 0.45), 0.5, -1.0, BattleFX.FLY, 0.0, Vector3.ZERO, 0.0, true)
