extends SceneTree
## Character contact sheets straight from the recipes (nothing in art/ is written), for judging the people art.
## Usage: godot --headless --path . -s res://tools/spritegen/char_contact.gd -- <out_dir> [id ...]
##   <out_dir>/chars_a.png, chars_b.png: every recipe's standing front frame at 4x, fifty to a sheet.
##   <out_dir>/zoom.png: with ids, each one's standing front, side and back at 6x.
##   <out_dir>/walk.png: whole walk sheets of the ids given (default: the player, Kit and a few others) at 3x.

const Character = preload("res://tools/spritegen/character.gd")
const BG := Color("#8fa874")
const BG2 := Color("#86a06c")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := str(args[0]) if args.size() > 0 else "/tmp"
	var ids: Array = []
	for a in args.slice(1):
		ids.append(a)
	var all := _recipes()
	var sheets := [all.slice(0, 50), all.slice(50)]
	for k in sheets.size():
		var cells: Array = []
		for id in sheets[k]:
			cells.append(Character.render_frame(_load(id), "down", 1))
		_grid(cells, 32, 48, 10, 4).save_png(out.path_join("chars_%s.png" % ["a", "b"][k]))
	if ids.is_empty():
		ids = ["player_a", "player_b", "kit", "keeper_maud", "farmer", "fisher"]
	else:  # close-ups: each id's standing front, side and back at 6x
		var zc: Array = []
		for id in ids:
			for d in ["down", "left", "up"]:
				zc.append(Character.render_frame(_load(id), d, 1))
		_grid(zc, 32, 48, 6, 6).save_png(out.path_join("zoom.png"))
	var walks: Array = []
	for id in ids:
		walks.append(Character.render(_load(id)))
	var w: int = walks[0].get_width()
	_grid(walks, w, 192, 1 if w > 96 else 3, 4).save_png(out.path_join("walk.png"))
	print("char_contact: %d recipes" % all.size())
	quit(0)

func _recipes() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at("res://art/recipes/chars"):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	out.sort()
	return out

func _load(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://art/recipes/chars/%s.json" % id))

func _grid(cells: Array, cw: int, ch: int, cols: int, scale: int) -> Image:
	var rows := int(ceil(cells.size() / float(cols)))
	var out := Image.create(cols * cw * scale, rows * ch * scale, false, Image.FORMAT_RGBA8)
	for r in rows:
		for c in cols:
			out.fill_rect(Rect2i(c * cw * scale, r * ch * scale, cw * scale, ch * scale), BG if (r + c) % 2 == 0 else BG2)
	for i in cells.size():
		var sc := (cells[i] as Image).duplicate() as Image
		sc.convert(Image.FORMAT_RGBA8)
		sc.resize(sc.get_width() * scale, sc.get_height() * scale, Image.INTERPOLATE_NEAREST)
		out.blend_rect(sc, Rect2i(Vector2i.ZERO, sc.get_size()), Vector2i((i % cols) * cw * scale, (i / cols) * ch * scale))
	return out
