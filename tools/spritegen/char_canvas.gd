extends "res://tools/spritegen/canvas.gd"
## The people canvas (wave 59): canvas.gd's shapes, painted the way a pixel artist would paint a 32x48 figure.
## - Cel shading, no dither: one clean shadow band on the side away from a top-left key light (thicker on wide
##   shapes), a one-pixel highlight along the lit edge of big shapes, and a soft occlusion where a shape tucks
##   under the one above it.
## - Hair gets broken shine streaks across the crown and strand lines in the fringe (opt "hair").
## - Every paint is a layer. Where a shape sits in front of one of much the same colour (an arm over its own
##   sleeve, a coat over a coat), the pixels behind its edge darken into a contour, so limbs read.
## - A selective outline: dark on the shadow side, softer and tinted by the colour inside on the lit side.
## creature.gd keeps canvas.gd as it is; only characters use this.

const CONTOUR_DIFF := 0.16   # colours closer than this across a layer edge get a contour line
const MIN_CONTOUR_AREA := 10 # tiny details (buttons, eyes) never draw contours

var ids: PackedInt32Array
var areas: Dictionary = {}   # layer -> pixel count
var nocontour: Dictionary = {}
var layer := 0

func _init(width: int, height: int) -> void:
	super(width, height)
	ids = PackedInt32Array()
	ids.resize(width * height)

## Shadow-band widths for a shape `bw` x `bh` pixels across.
static func _bands(bw: float, bh: float) -> Vector2i:
	var sw := clampi(int(round(bw * 0.26)), 1, 3)
	var sh := clampi(int(round(bh * 0.14)), 1, 2)
	return Vector2i(sw, sh)

func _run(m: Dictionary, x: int, y: int, dx: int, dy: int, cap: int) -> int:
	var n := 0
	while n < cap and _in(m, x + dx * (n + 1), y + dy * (n + 1)):
		n += 1
	return n

## opt as canvas.gd (shade, rim, pattern, pcol, seed, period, angle, density) plus:
##   hair(bool): shine and strands; flat_join(bool): no contour against what is behind; hi(bool, default by size).
func paint(m: Dictionary, tn: Array, opt: Dictionary) -> void:
	layer += 1
	var bb: Rect2 = m.bb
	var bw := float(m.w)
	var bh := float(m.h)
	var bands := _bands(bw, bh)
	var shade: bool = opt.get("shade", true)
	var rim: bool = opt.get("rim", false)
	var hair: bool = opt.get("hair", false) or (tn.size() > 3 and str(tn[3]) == "hair")
	var pattern: String = opt.get("pattern", "none")
	var pcol = opt.get("pcol", null)
	var sd: int = int(opt.get("seed", 1))
	var period: float = float(opt.get("period", 6.0))
	var ang: float = deg_to_rad(float(opt.get("angle", 60.0)))
	var density: int = int(opt.get("density", 9))
	var big: bool = opt.get("hi", bw >= 5.0 and bh >= 5.0)
	var ca := cos(ang)
	var sa := sin(ang)
	var cx := bb.position.x + bb.size.x * 0.5
	var cy := bb.position.y + bb.size.y * 0.5
	var rx := maxf(bb.size.x * 0.5, 1.0)
	var ry := maxf(bb.size.y * 0.5, 1.0)
	if opt.get("flat_join", false):
		nocontour[layer] = true
	var count := 0
	for j in m.h:
		for i in m.w:
			if m.bits[j * m.w + i] == 0:
				continue
			var x: int = m.x0 + i
			var y: int = m.y0 + j
			if x < 0 or y < 0 or x >= w or y >= h:
				continue
			count += 1
			var tone := 0
			if shade:
				var dr := _run(m, x, y, 1, 0, 4)
				var db := _run(m, x, y, 0, 1, 4)
				var dl := _run(m, x, y, -1, 0, 2)
				var dt := _run(m, x, y, 0, -1, 2)
				var ny := (y + 0.5 - cy) / ry
				if dr < bands.x or (db < bands.y and dl > 0):
					tone = 1
				elif big and (dt == 0 or (dl == 0 and ny < 0.35)):
					tone = 2
				if hair:
					tone = _hair_tone(m, tone, x, y, (x + 0.5 - cx) / rx, ry)
			var col: Color = tn[tone]
			match pattern:
				"speckle":
					if hash2(x, y, sd) < density:
						col = pcol[tone] if pcol != null else tn[1 if tone < 2 else 0]
				"stripes":
					var u := (x + 0.5) * ca + (y + 0.5) * sa
					if fposmod(u / period, 1.0) < 0.38:
						col = pcol[tone] if pcol != null else tn[1 if tone < 2 else 0]
			if rim and shade:
				if not _in(m, x + 1, y) or not _in(m, x, y + 1):
					col = tn[1].darkened(0.12)
			img.set_pixel(x, y, col)
			ids[y * w + x] = layer
	areas[layer] = count

## Hair: a one-pixel shine line a little below the top edge (so it follows the crown) on the lit side, broken now
## and then, and on deep hair a few darker strands running down.
func _hair_tone(m: Dictionary, tone: int, x: int, y: int, nx: float, ry: float) -> int:
	if tone == 1:
		return 1
	var dtop := _run(m, x, y, 0, -1, 12)
	var k := clampi(int(ry * 0.35), 2, 3)
	if dtop == k and nx > -0.85 and nx < 0.4 and (x * 7 + y * 3) % 6 != 0:
		return 2
	if dtop == k - 1 and nx > -0.55 and nx < 0.1 and x % 2 == 0:
		return 2
	if ry >= 8.0 and dtop > k + 3 and x % 3 == 0 and y % 5 != 0:
		return 1
	return 0 if tone == 2 else tone

## Contour lines where a shape sits in front of one of much the same colour.
func contours() -> void:
	var src := img.duplicate() as Image
	for y in h:
		for x in w:
			var a: int = ids[y * w + x]
			if a == 0:
				continue
			var p := src.get_pixel(x, y)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var qx: int = x + d.x
				var qy: int = y + d.y
				if qx < 0 or qy < 0 or qx >= w or qy >= h:
					continue
				var b: int = ids[qy * w + qx]
				if b <= a or nocontour.has(b) or int(areas.get(b, 0)) < MIN_CONTOUR_AREA:
					continue
				var q := src.get_pixel(qx, qy)
				if _diff(p, q) < CONTOUR_DIFF:
					img.set_pixel(x, y, Color(p.darkened(0.28).lerp(Color(0.16, 0.08, 0.22), 0.12), 1.0))
					break

static func _diff(a: Color, b: Color) -> float:
	return absf(a.r - b.r) * 0.3 + absf(a.g - b.g) * 0.59 + absf(a.b - b.b) * 0.11 + (absf(a.h - b.h) * 0.25 if a.s > 0.2 and b.s > 0.2 else 0.0)

## Selective outline: the dark of the colour inside, darkest below and to the right (away from the light).
func outline(col = null) -> void:
	var src := img.duplicate() as Image
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			var nb := Color(0, 0, 0, 0)
			var lit := false
			for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				var qx: int = x + d.x
				var qy: int = y + d.y
				if qx < 0 or qy < 0 or qx >= w or qy >= h:
					continue
				var c := src.get_pixel(qx, qy)
				if c.a > 0.0:
					nb = c
					lit = d.x > 0 or d.y > 0  # the shape is right of or below this pixel: its lit side
					break
			if nb.a <= 0.0:
				continue
			if col != null:
				img.set_pixel(x, y, col)
				continue
			var o := nb.darkened(0.55 if lit else 0.7)
			o = o.lerp(Color(0.10, 0.05, 0.16), 0.3 if lit else 0.45)
			img.set_pixel(x, y, Color(o, 1.0))
