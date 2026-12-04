extends SceneTree
## How long one character sheet takes to paint (LookArt paints the player's at runtime, so this matters).
## Usage: godot --headless --path . -s res://tools/spritegen/char_timing.gd -- [id]

const Character = preload("res://tools/spritegen/character.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var id := str(args[0]) if args.size() > 0 else "player_a"
	var r = JSON.parse_string(FileAccess.get_file_as_string("res://art/recipes/chars/%s.json" % id))
	Character.render(r)  # warm up
	var t0 := Time.get_ticks_usec()
	for i in 3:
		Character.render(r)
	print("char_timing: %s %.0f ms a sheet" % [id, (Time.get_ticks_usec() - t0) / 3000.0])
	quit(0)
