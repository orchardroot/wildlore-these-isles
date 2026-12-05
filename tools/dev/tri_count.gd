extends SceneTree
## Dev: triangles a zone hands the GPU, per prop kind (mesh triangles x instances), biggest first. Headless.
## godot --headless --path . -s res://tools/dev/tri_count.gd -- macclesfield

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	var body = load("res://tools/dev/tri_count_body.gd")
	if body == null or not body.can_instantiate():
		quit(2)
		return
	body.new().run(self)
	quit()
