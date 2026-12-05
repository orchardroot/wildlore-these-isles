extends TestCase
## Wave 59 perf: the new look paid for on the 2013 iMac. Heavy props in squares so the camera and each shadow split
## cull what they can't see, blobs without zero-area triangles, a smaller shadow map on Medium.

func test_heavy_props_are_split_into_squares_and_keep_every_tree() -> void:
	Meshes.materials()
	var z := ZoneData.load_id("macclesfield")
	var root := ZoneBuilder.build(z)
	var oaks := 0
	var oak_nodes := 0
	var turf := 0
	for c in root.get_children():
		var mmi := c as MultiMeshInstance3D
		if mmi == null:
			continue
		var name := str(mmi.name)
		if name.begins_with("Props_oak_"):
			oak_nodes += 1
			oaks += mmi.multimesh.instance_count
			assert_eq(mmi.get_meta("xforms", []).size(), mmi.multimesh.instance_count, "SignSight sees each square's own trees")
			assert_eq(name.trim_prefix("Props_").rsplit("_", true, 1)[0], "oak", "the kind still reads from the name")
			var box := mmi.multimesh.get_aabb()
			assert_true(box.size.x <= ZoneBuilder.CHUNK + 2.0 and box.size.z <= ZoneBuilder.CHUNK + 2.0, "one square (%s)" % box.size)
		elif mmi is Turf:
			turf += mmi.multimesh.instance_count
	assert_true(oaks > 100, "Macclesfield's trees are all there (%d)" % oaks)
	assert_true(oak_nodes > Meshes.OAK_SHAPES, "in more than one square per shape (%d)" % oak_nodes)
	assert_true(root.has_node("Turf"), "the first square of turf keeps its name")
	assert_true(turf > 0)
	root.free()

func test_light_props_stay_one_multimesh() -> void:
	var mesh := Meshes.bench()
	var list := []
	for i in 3:
		list.append(Transform3D(Basis(), Vector3(i * 20.0, 0, 0)))
	assert_eq(ZoneBuilder.chunked(list, mesh).size(), 1, "three benches are one draw call")

func test_blob_has_no_zero_area_triangles() -> void:
	var st := Meshes._st()
	Meshes.blob(st, Vector3.ZERO, Vector3.ONE, Color.GREEN, Meshes._rng(1))
	var faces := st.commit().get_faces()
	assert_eq(faces.size() / 3, 36)
	for i in range(0, faces.size(), 3):
		var area := (faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i]).length()
		assert_true(area > 0.0001, "triangle %d has area" % (i / 3))

func test_shadow_map_size_by_quality() -> void:
	assert_eq(SkyAndLight.shadow_size_for("high"), 4096)
	assert_eq(SkyAndLight.shadow_size_for("medium"), 2048)

func test_ground_noise_table() -> void:
	Meshes.materials()
	var tex := Meshes.noise_texture()
	assert_eq(tex.get_width(), 256)
	assert_true(Meshes.ground.get_shader_parameter("noise_tex") == tex, "the ground shader has its table")

func test_char_lift_follows_the_sun() -> void:
	assert_near(SkyAndLight.char_lift_for(-52.0, 0.62, false), 0.22, 0.001, "midday as before")
	assert_true(SkyAndLight.char_lift_for(-18.0, 0.7, false) > 0.4, "golden hour: people lifted out of the long shadows")
	assert_true(SkyAndLight.char_lift_for(-40.0, 0.25, false) > SkyAndLight.char_lift_for(-40.0, 0.62, false), "a touch more at night")
	assert_near(SkyAndLight.char_lift_for(-18.0, 0.5, true), 0.22, 0.001, "indoors unchanged")
