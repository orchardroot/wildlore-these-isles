extends TestCase
## Wave 59 "Fresh Paint", the fights: type accents, the switchable shake, the far scenery and the actor's beats.
## The runner does not wait on coroutines (and starts before the tree runs), so nothing here awaits or steps a
## tween: these check where each beat starts and that the looks reach the shader and clear again.

func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func test_every_type_has_an_accent() -> void:
	var types := FXTypes.new()
	for t in BattleFX.PALETTE:
		assert_true(types.has_type(t), t + " has its own touch on a hit")
		assert_true(types.has_method(FXTypes.ACCENT[t]), t + " accent is drawn by a real method")
	assert_false(types.has_type(""), "a status move (no type in flight) has no accent")

func test_shake_is_off_with_reduce_flashing() -> void:
	var was := Settings.reduce_flashing
	var dio := Diorama.new()
	Settings.reduce_flashing = false
	dio.kick(0.5)
	assert_true(dio.shake > 0.0, "a hit knocks the camera")
	dio.push_in(1.0)
	assert_true(dio.punch > 0.0, "a crit darts the camera in")
	dio.shake = 0.0
	dio.punch = 0.0
	Settings.reduce_flashing = true
	dio.kick(1.0)
	dio.push_in(1.0)
	assert_eq(dio.shake, 0.0, "no shake at all with reduce flashing")
	assert_eq(dio.punch, 0.0, "no push in either")
	Settings.reduce_flashing = was
	dio.free()

func test_outdoor_stages_have_far_scenery() -> void:
	var was := Settings.quality
	Settings.quality = "medium"
	for st in BattleBackdrop.LAYERS:
		assert_has(Diorama.STAGES, st, st + " is a real stage")
		assert_false(BattleBackdrop.has_scenery(st, "low"), "Low graphics keeps the plain hills")
	for st in Diorama.STAGES:
		var dio := Diorama.new()
		_tree().root.add_child(dio)
		dio.build(st)
		var far := dio.land.get_node_or_null("Far") as MeshInstance3D
		if dio.is_interior():
			assert_true(far == null, st + " is indoors: no far hills")
		else:
			assert_true(far != null and far.mesh.get_surface_count() == 1, st + " has far scenery")
		dio.free()
	Settings.quality = was

func test_weather_hazes_the_distance() -> void:
	var b := BattleBackdrop.new()
	b.set_weather("clear")
	var clear_far: float = b.mat.get_shader_parameter("far_d")
	b.set_weather("fog")
	assert_true(float(b.mat.get_shader_parameter("far_d")) < clear_far, "fog brings the haze in close")
	b.set_weather("no_such_weather")
	assert_eq(float(b.mat.get_shader_parameter("far_d")), clear_far, "an unknown weather hazes like a clear day")
	for w in BattleFX.WEATHER_LOOK:
		assert_true(BattleBackdrop.WEATHER_HAZE.has(w), w + " has a haze")
	b.free()

func test_snares_come_from_behind_the_thrower() -> void:
	var me := Diorama.PLAYER_POS
	var foe := Diorama.FOE_POS
	assert_true(FXFlair.throw_from(Battle.PLAYER, me).z > me.z, "ours comes over the shoulder, from the camera side")
	assert_true(FXFlair.throw_from(Battle.FOE, foe).z < foe.z, "theirs comes from behind the foe")

func _actor() -> CreatureActor:
	var a := CreatureActor.new()
	a.home = Diorama.FOE_POS
	a.position = a.home
	_tree().root.add_child(a)
	if a.sprite == null:
		a._ready()  # nodes added while the runner starts up are not readied
	a.sprite.texture = ImageTexture.create_from_image(CreatureArt.placeholder_image("hearth", false))
	a.fit_sheet()
	return a

func test_actor_beats_reach_the_shader() -> void:
	var a := _actor()
	assert_true(a.mat.get_shader_parameter("tex_near") == a.sprite.texture, "the shader draws the loaded sheet")
	a.lean = 0.3
	a.grey = 0.5
	a.flash = Color(1, 0.9, 0.8, 0.7)
	assert_eq(float(a.mat.get_shader_parameter("lean")), 0.3, "the lean reaches the shader")
	assert_eq(float(a.mat.get_shader_parameter("grey")), 0.5, "the grey too")
	assert_near(float(a.mat.get_shader_parameter("flash").w), 0.7, 0.001, "and the flash")
	a.clear_looks()
	assert_eq(float(a.mat.get_shader_parameter("lean")), 0.0, "the next creature starts clean")
	assert_eq(float(a.mat.get_shader_parameter("flash").w), 0.0)
	a.free()

func test_entrances_start_out_of_sight() -> void:
	var a := _actor()
	a.pop_in("snare")
	assert_eq(a.dissolve, 1.0, "a send-out starts as nothing and knits together")
	a.pop_in("wild")
	assert_eq(a.dissolve, 0.0, "a wild one is whole")
	assert_eq(a.sprite.modulate.a, 0.0, "but starts out of sight, behind")
	assert_true(a.position.distance_to(a.home) > 1.0, "back in the undergrowth")
	a.free()

func test_forward_is_towards_the_foe() -> void:
	var a := CreatureActor.new()
	a.home = Diorama.PLAYER_POS
	assert_eq(a._facing(), 1.0, "ours faces right, towards the foe")
	a.home = Diorama.FOE_POS
	assert_eq(a._facing(), -1.0)
	a.free()
