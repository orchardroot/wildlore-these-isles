extends RefCounted
## Contact sheets built from the generated PNGs on disk.

const BG := Color("#d9d2c4")
const BG2 := Color("#cfc7b8")

static func _load(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null:
		img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	return img

static func _grid(cells: Array, cw: int, ch: int, cols: int, scale: int) -> Image:
	if cells.is_empty():
		return Image.create(8, 8, false, Image.FORMAT_RGBA8)
	var rows := int(ceil(cells.size() / float(cols)))
	var out := Image.create(cols * cw * scale, rows * ch * scale, false, Image.FORMAT_RGBA8)
	for r in rows:
		for c in cols:
			out.fill_rect(Rect2i(c * cw * scale, r * ch * scale, cw * scale, ch * scale), BG if (r + c) % 2 == 0 else BG2)
	for i in cells.size():
		var img: Image = cells[i]
		var sc := img.duplicate() as Image
		sc.resize(img.get_width() * scale, img.get_height() * scale, Image.INTERPOLATE_NEAREST)
		var cx := (i % cols) * cw * scale + (cw * scale - sc.get_width()) / 2
		var cy := (i / cols) * ch * scale + (ch * scale - sc.get_height())
		out.blend_rect(sc, Rect2i(0, 0, sc.get_width(), sc.get_height()), Vector2i(cx, cy))
	return out

## The first frame of a creature sheet (frames are square: as wide as the sheet is tall).
static func _frame(path: String) -> Image:
	var sheet := _load(path)
	var fp := sheet.get_height()
	return sheet.get_region(Rect2i(0, 0, mini(fp, sheet.get_width()), fp))

static func creatures(ids: Array, which: String) -> Image:
	var cells: Array = []
	for id in ids:
		match which:
			"icon":
				cells.append(_load("res://art/sprites/creatures/%s_icon.png" % id))
			_:
				cells.append(_frame("res://art/sprites/creatures/%s_%s.png" % [id, which]))
	if which == "icon":  # 64 px icons (Creature.ICON) at 2x, old 32 px ones at 3x: about the same on the sheet
		var ip: int = cells[0].get_height() if not cells.is_empty() else 32
		return _grid(cells, ip, ip, 10, 2 if ip > 32 else 3)
	var fp: int = cells[0].get_height() if not cells.is_empty() else 96
	return _grid(cells, fp, fp, 6, maxi(1, 192 / fp))

static func chars(ids: Array, scale := 2, cols := 6) -> Image:
	var cells: Array = []
	for id in ids:
		cells.append(_load("res://art/sprites/chars/%s.png" % id))
	return _grid(cells, 96, 192, cols, scale)

## Developer preview: front and back (first frame) of each id, scaled up.
static func preview(ids: Array, scale: int) -> Image:
	var cells: Array = []
	for id in ids:
		for which in ["front", "back"]:
			cells.append(_frame("res://art/sprites/creatures/%s_%s.png" % [id, which]))
	var fp: int = cells[0].get_height() if not cells.is_empty() else 96
	return _grid(cells, fp, fp, 4, maxi(1, scale * 96 / fp))

## Fronts and backs side by side (first frame each), `cols` pairs per row. Used to check back views.
static func pairs(ids: Array, scale := 2, cols := 4) -> Image:
	var cells: Array = []
	for id in ids:
		for which in ["front", "back"]:
			cells.append(_frame("res://art/sprites/creatures/%s_%s.png" % [id, which]))
	var fp: int = cells[0].get_height() if not cells.is_empty() else 96
	return _grid(cells, fp, fp, cols * 2, maxi(1, scale * 96 / fp))
