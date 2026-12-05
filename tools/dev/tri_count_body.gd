extends RefCounted
## Dev: triangles a zone hands the GPU, per prop kind (mesh triangles x instances), biggest first. Headless.
## godot --headless --path . -s tools/dev/tri_count.gd -- macclesfield
func run(tree: SceneTree) -> void:
	var args := OS.get_cmdline_user_args()
	var zid: String = args[0] if args.size() > 0 else "macclesfield"
	var z := ZoneData.load_id(zid)
	var root := ZoneBuilder.build(z)
	var rows := []
	var total := 0
	var shadow := 0
	for c in root.get_children():
		var tris := 0
		var n := 1
		var mesh: Mesh = null
		if c is MultiMeshInstance3D:
			mesh = c.multimesh.mesh
			n = c.multimesh.instance_count
		elif c is MeshInstance3D:
			mesh = c.mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			tris += (idx.size() if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		var cs: bool = (c as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rows.append([tris * n, str(c.name), tris, n, cs])
		total += tris * n
		if cs:
			shadow += tris * n
	rows.sort_custom(func(a, b): return a[0] > b[0])
	print("%s %dx%d: %d triangles, %d of them cast shadows" % [zid, z.width, z.height, total, shadow])
	for r in rows.slice(0, 30):
		print("%8d  %-40s %5d x %4d %s" % [r[0], r[1], r[2], r[3], "shadow" if r[4] else ""])
	root.free()
