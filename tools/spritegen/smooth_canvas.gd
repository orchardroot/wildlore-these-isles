extends RefCounted
## The smooth canvas for creature battle sheets: the same shapes, paint and outline as canvas.gd, in the same
## art units (a 96 grid), but drawn at `k` pixels per art unit with anti-aliased edges, soft tone blends in place
## of the ordered dither, round speckles and a soft outline. Image API only, fully deterministic, so it also runs
## in the game (hybrids, see ui/gene_art.gd). Icons and characters keep the crisp canvas.gd.
##
## A mask here is a signed distance field (art units, negative inside) over the shape's pixel box, so coverage,
## the rim and the edge direction all come from the one number.

const Canvas = preload("res://tools/spritegen/canvas.gd")

const HI_TH := Canvas.HI_TH
const LO_TH := Canvas.LO_TH
const TONE_SOFT := 0.075     # half-width of the blend between tones (the old dither spread about this far)
const SPECK_R := 0.6         # a speckle: a round dot on its art cell
const SPECK_K := 0.85        # and how strongly it shows
const FAR := 1000.0
const SIZE_ART := 96         # texture fields cover a 96 art-unit frame
const ROOM := 3.0            # art units round a shape's box when it needs room for a soft edge or a cast shadow
const AO_R := 2.2            # how far a part's contact shadow reaches over what is under it, in art units

var w: int                   # art units
var h: int
var k: int                   # pixels per art unit
var pw: int                  # pixels
var ph: int
var inv: float
var buf := PackedFloat32Array()   # straight-alpha RGBA, pw * ph * 4
var margin := 1.0                 # art units round each new mask's box (ROOM for a part that casts a shadow)
var tex_b := 0.0                  # the breathing transform texture lookups undo (see set_breath)
var tex_s := 1.0
var tex_shift := 0.0
var img: Image:
	get:
		return image()

func _init(width: int, height: int, scale := 2) -> void:
	w = width
	h = height
	k = maxi(1, scale)
	pw = w * k
	ph = h * k
	inv = 1.0 / float(k)
	buf.resize(pw * ph * 4)
	buf.fill(0.0)

func image() -> Image:
	var out := Image.create_from_data(pw, ph, false, Image.FORMAT_RGBAF, buf.to_byte_array())
	out.convert(Image.FORMAT_RGBA8)
	return out

# ---------- masks ----------

func _mask(bb: Rect2) -> Dictionary:
	var x0 := clampi(int(floor((bb.position.x - margin) * k)), 0, pw)
	var y0 := clampi(int(floor((bb.position.y - margin) * k)), 0, ph)
	var x1 := clampi(int(ceil((bb.end.x + margin) * k)), 0, pw)
	var y1 := clampi(int(ceil((bb.end.y + margin) * k)), 0, ph)
	var mw := maxi(0, x1 - x0)
	var mh := maxi(0, y1 - y0)
	var d := PackedFloat32Array()
	d.resize(mw * mh)
	d.fill(FAR)
	return {"x0": x0, "y0": y0, "w": mw, "h": mh, "d": d, "bb": bb}

func ellipse_mask(cx: float, cy: float, wid: float, hei: float, angle_deg := 0.0) -> Dictionary:
	var rx := maxf(wid * 0.5, 0.05)
	var ry := maxf(hei * 0.5, 0.05)
	var a := deg_to_rad(angle_deg)
	var ca := cos(a)
	var sa := sin(a)
	var ex := sqrt(rx * rx * ca * ca + ry * ry * sa * sa)
	var ey := sqrt(rx * rx * sa * sa + ry * ry * ca * ca)
	var m := _mask(Rect2(cx - ex, cy - ey, ex * 2.0, ey * 2.0))
	var d: PackedFloat32Array = m.d
	var irx2 := 1.0 / (rx * rx)
	var iry2 := 1.0 / (ry * ry)
	var mw: int = m.w
	for j in m.h:
		var dy: float = (m.y0 + j + 0.5) * inv - cy
		for i in mw:
			var dx: float = (m.x0 + i + 0.5) * inv - cx
			var lx := dx * ca + dy * sa
			var ly := -dx * sa + dy * ca
			var f := lx * lx * irx2 + ly * ly * iry2
			var gx := lx * irx2
			var gy := ly * iry2
			var g := 2.0 * sqrt(gx * gx + gy * gy)
			# first-order distance to the rim, (f - 1) / |grad f|: exact enough within a pixel or two of the edge
			d[j * mw + i] = clampf((f - 1.0) / maxf(g, 0.0001), -FAR, FAR)
	m.d = d
	return m

func rect_mask(cx: float, cy: float, wid: float, hei: float, angle_deg := 0.0, round_r := 0.0) -> Dictionary:
	var hw := wid * 0.5
	var hh := hei * 0.5
	var rr := clampf(round_r, 0.0, minf(hw, hh))
	var a := deg_to_rad(angle_deg)
	var ca := cos(a)
	var sa := sin(a)
	var ex := absf(ca) * hw + absf(sa) * hh
	var ey := absf(sa) * hw + absf(ca) * hh
	var m := _mask(Rect2(cx - ex, cy - ey, ex * 2.0, ey * 2.0))
	var d: PackedFloat32Array = m.d
	var mw: int = m.w
	for j in m.h:
		var dy: float = (m.y0 + j + 0.5) * inv - cy
		for i in mw:
			var dx: float = (m.x0 + i + 0.5) * inv - cx
			var qx := absf(dx * ca + dy * sa) - (hw - rr)
			var qy := absf(-dx * sa + dy * ca) - (hh - rr)
			var ox := maxf(qx, 0.0)
			var oy := maxf(qy, 0.0)
			d[j * mw + i] = sqrt(ox * ox + oy * oy) + minf(maxf(qx, qy), 0.0) - rr
	m.d = d
	return m

## Even-odd polygon: inside from the scanline crossings, distance from the nearest edge. Distances are only
## worked out near each edge (EDGE_BAND art units): further in or out, only the sign matters.
const EDGE_BAND := 1.6

func poly_mask(pts: Array) -> Dictionary:
	var minx := 1e9
	var miny := 1e9
	var maxx := -1e9
	var maxy := -1e9
	for p in pts:
		minx = minf(minx, p.x)
		miny = minf(miny, p.y)
		maxx = maxf(maxx, p.x)
		maxy = maxf(maxy, p.y)
	var m := _mask(Rect2(minx, miny, maxx - minx, maxy - miny))
	var d: PackedFloat32Array = m.d
	var n := pts.size()
	var mw: int = m.w
	var mh: int = m.h
	var segs: Array = []
	for e in n:
		segs.append([pts[e], pts[(e + 1) % n]])
	_seg_dist(d, m, segs, maxf(EDGE_BAND, margin))
	# the sign, row by row
	for j in mh:
		var sy: float = (m.y0 + j + 0.5) * inv
		var xs: Array = []
		for e in n:
			var pa: Vector2 = pts[e]
			var pb: Vector2 = pts[(e + 1) % n]
			if (pa.y <= sy and pb.y > sy) or (pb.y <= sy and pa.y > sy):
				xs.append(pa.x + (sy - pa.y) * (pb.x - pa.x) / (pb.y - pa.y))
		xs.sort()
		var q := 0
		while q + 1 < xs.size():
			var ia := maxi(0, int(ceil(float(xs[q]) * k - 0.5)) - m.x0)
			var ib := mini(mw - 1, int(floor(float(xs[q + 1]) * k - 0.5)) - m.x0)
			for i in range(ia, ib + 1):
				d[j * mw + i] = -d[j * mw + i]
			q += 2
	m.d = d
	return m

## Unsigned distance to a set of segments [[a, b], ...], written into `d` within EDGE_BAND of each one.
func _seg_dist(d: PackedFloat32Array, m: Dictionary, segs: Array, band := EDGE_BAND) -> void:
	var mw: int = m.w
	var mh: int = m.h
	var x0: int = m.x0
	var y0: int = m.y0
	for sg in segs:
		var a: Vector2 = sg[0]
		var b: Vector2 = sg[1]
		var ab := b - a
		var len2 := maxf(ab.length_squared(), 0.000001)
		var i0 := maxi(0, int(floor((minf(a.x, b.x) - band) * k)) - x0)
		var i1 := mini(mw - 1, int(ceil((maxf(a.x, b.x) + band) * k)) - x0)
		var j0 := maxi(0, int(floor((minf(a.y, b.y) - band) * k)) - y0)
		var j1 := mini(mh - 1, int(ceil((maxf(a.y, b.y) + band) * k)) - y0)
		for j in range(j0, j1 + 1):
			var py: float = (y0 + j + 0.5) * inv - a.y
			for i in range(i0, i1 + 1):
				var px_: float = (x0 + i + 0.5) * inv - a.x
				var t := clampf((px_ * ab.x + py * ab.y) / len2, 0.0, 1.0)
				var qx := px_ - ab.x * t
				var qy := py - ab.y * t
				var dist := sqrt(qx * qx + qy * qy)
				var o := j * mw + i
				if dist < d[o]:
					d[o] = dist

## Polyline with round caps; pts is an Array of Vector2.
func line_mask(pts: Array, width: float) -> Dictionary:
	var r := maxf(width * 0.5, 0.6)
	var minx := 1e9
	var miny := 1e9
	var maxx := -1e9
	var maxy := -1e9
	for p in pts:
		minx = minf(minx, p.x)
		miny = minf(miny, p.y)
		maxx = maxf(maxx, p.x)
		maxy = maxf(maxy, p.y)
	var m := _mask(Rect2(minx - r, miny - r, maxx - minx + r * 2.0, maxy - miny + r * 2.0))
	var d: PackedFloat32Array = m.d
	var segs: Array = []
	for s in maxi(1, pts.size() - 1):
		segs.append([pts[s], pts[mini(s + 1, pts.size() - 1)]])
	_seg_dist(d, m, segs, r + EDGE_BAND)
	for o in d.size():
		d[o] = d[o] - r
	m.d = d
	return m

# ---------- painting ----------

## Body coverings (opt "coat"): each has its own surface texture, worked out per pixel in _coat_tex.
const COAT_IDS := {"none": 0, "plain": 0, "fur": 1, "feather": 2, "scale": 3, "skin": 4, "shell": 5, "stone": 6,
	"metal": 7, "wood": 8, "plant": 9, "cloth": 10, "ceramic": 11, "ghost": 12, "water": 13, "jelly": 14}
# the key light comes from the top left and a little in front: the half vector between it and the eye, for gloss
const HX := -0.28
const HY := -0.37
const HZ := 0.885
const GLINT := Color(1.0, 0.98, 0.92)

static func _smooth(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

## The three tones blended by light: shadow below LO_TH, highlight above HI_TH, soft in between.
static func _tone(tn: Array, ws: float, wh: float) -> Color:
	var c: Color = tn[0]
	if ws > 0.0:
		c = c.lerp(tn[1], ws)
	if wh > 0.0:
		c = c.lerp(tn[2], wh)
	return c

## A repeatable hash of a lattice point, 0..1.
static func _h(x: int, y: int, s: int) -> float:
	var n: int = x * 374761393 + y * 668265263 + s * 982451653
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 1023) / 1023.0

## Smooth value noise, 0..1, one lattice cell per unit.
static func _vn(x: float, y: float, s: int) -> float:
	var ix := int(floor(x))
	var iy := int(floor(y))
	var tx := x - ix
	var ty := y - iy
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var a := lerpf(_h(ix, iy, s), _h(ix + 1, iy, s), tx)
	var b := lerpf(_h(ix, iy + 1, s), _h(ix + 1, iy + 1, s), tx)
	return lerpf(a, b, ty)

## The surface texture of a covering at an art-unit point, about -1 (a dark mark) to 1 (a light one). Shell and
## metal also get a part that follows each layer's dome, added in paint().
static func _coat_tex(coat: int, fx: float, fy: float, sd: int) -> float:
	match coat:
		1:  # fur: short strokes, tapering at both ends, lying in slowly turning clumps
			var dx := (_vn(fx * 0.07, fy * 0.07, sd + 21) - 0.5) * 1.6
			var il := 1.0 / sqrt(dx * dx + 1.0)
			var a := (fx - fy * dx) * il * 1.05
			var b := (fx * dx + fy) * il * 0.27
			var ia := int(floor(a))
			var jb := b + _h(ia, 7, sd) * 3.0
			var fa := a - ia
			var fb := jb - floorf(jb)
			var prof := 1.0 - absf(fa * 2.0 - 1.0)
			var v := _h(ia, int(floor(jb)), sd) * 2.0 - 1.0
			return v * prof * sin(fb * PI) * 1.05 + (_vn(fx * 0.18, fy * 0.18, sd + 3) - 0.5) * 0.7
		2, 3:  # feathers and scales: overlapping rounded tips in offset rows, each upper row lying over the one below
			var p := 5.2 if coat == 2 else 2.8
			var rowh := p * 0.5
			var rad := p * 0.6
			var r0 := int(roundf(fy / rowh))
			for r in range(r0 - 2, r0 + 2):
				var off := p * 0.5 if r & 1 else 0.0
				var ccx := roundf((fx - off) / p) * p + off
				var ccy := r * rowh
				var dx := fx - ccx
				var dy := fy - ccy
				var dist := sqrt(dx * dx + dy * dy)
				if dist > rad:
					continue
				var v := -dy / rad * (0.45 if coat == 2 else 0.7) + (_h(int(roundf((fx - off) / p)), r, sd) - 0.5) * 0.5
				if dy > -rad * 0.2:  # the dark line under each tip
					v -= _smooth(rad - 0.9, rad - 0.15, dist) * 1.2
				return v
			return -0.4
		4:  # skin: soft mottling
			return (_vn(fx * 0.32, fy * 0.32, sd) - 0.5) * 1.6 + (_vn(fx * 0.9, fy * 0.9, sd + 5) - 0.5) * 0.5
		5:  # shell and chitin: a little mottling (the growth bands are added per layer)
			return (_vn(fx * 0.4, fy * 0.4, sd) - 0.5) * 0.5
		6:  # stone: big faceted cells, each a little lighter or darker, with fine cracks between, and grit
			var gx := fx / 8.5
			var gy := fy / 8.5
			var cx := int(floor(gx))
			var cy := int(floor(gy))
			var f1 := 9.0
			var f2 := 9.0
			var near := 0.0
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var px_ := float(cx + ox) + _h(cx + ox, cy + oy, sd)
					var py := float(cy + oy) + _h(cx + ox, cy + oy, sd + 1)
					var dd := sqrt((gx - px_) * (gx - px_) + (gy - py) * (gy - py))
					if dd < f1:
						f2 = f1
						f1 = dd
						near = _h(cx + ox, cy + oy, sd + 2)
					elif dd < f2:
						f2 = dd
			var crack := _smooth(0.07, 0.0, f2 - f1)
			return (near - 0.5) * 0.9 + (_vn(fx * 0.3, fy * 0.3, sd + 2) - 0.5) * 0.7 - crack * 1.2 + (_h(int(fx * 1.5), int(fy * 1.5), sd) - 0.5) * 0.4
		7:  # metal: brushed streaks (the horizon reflected in it is added per layer)
			return (_h(3, int(floor(fy * 1.4)), sd) - 0.5) * 0.45
		8:  # wood: wavy grain lines
			var g := sin((fx + (_vn(fx * 0.1, fy * 0.05, sd) - 0.5) * 9.0) * 1.5)
			return -_smooth(0.55, 1.0, g) * 1.1 + (_vn(fx * 0.5, fy * 0.07, sd + 1) - 0.5) * 0.7
		9:  # plant: leafy mottling and paler flecks
			var v := (_vn(fx * 0.3, fy * 0.3, sd) - 0.5) * 1.4
			if _h(int(floor(fx * 0.7)), int(floor(fy * 0.7)), sd + 9) < 0.07:
				v += 0.6
			return v
		10:  # cloth: a coarse weave
			return sin(fx * 3.4) * sin(fy * 3.4) * 0.45 + (_vn(fx * 0.25, fy * 0.4, sd) - 0.5) * 0.8
		12:  # ghost: drifting wisps
			return (_vn(fx * 0.16, fy * 0.3, sd) - 0.5) * 1.4
		13:  # water: bright ripple lines
			var w2 := sin(fy * 1.25 + sin(fx * 0.42 + fy * 0.2) * 2.4)
			return _smooth(0.7, 1.0, w2) * 1.2 - 0.2
	return 0.0

## A covering's texture over the whole canvas at `kk` pixels per art unit (FUZZ_FIELD: the noise that tufts fur),
## worked out once and shared by every layer and every creature drawn after.
const FUZZ_FIELD := 99
static var _fields := {}

static func field(coat: int, kk: int) -> PackedFloat32Array:
	var key := coat * 16 + kk
	if _fields.has(key):
		return _fields[key]
	var n := SIZE_ART * kk
	var f := PackedFloat32Array()
	f.resize(n * n)
	var iv := 1.0 / float(kk)
	for y in n:
		var fy := (y + 0.5) * iv
		for x in n:
			var fx := (x + 0.5) * iv
			if coat == FUZZ_FIELD:
				var v := _vn(fx * 0.85, fy * 0.85, 12)
				f[y * n + x] = v * v
			else:
				f[y * n + x] = _coat_tex(coat, fx, fy, 1)
	_fields[key] = f
	return f

## Where texture lookups come from in frame two: the breathing transform (see creature.gd _xf_layer) undone, so the
## fur and scales move with the body instead of swimming over it.
func set_breath(bottom: float, s: float, shift: float) -> void:
	tex_b = bottom
	tex_s = s
	tex_shift = shift

## Writes `col` with coverage `cov` over the pixel at buffer index `o` (straight alpha, source over).
func _over(o: int, col: Color, cov: float) -> void:
	var da: float = buf[o + 3]
	var oa := cov + da * (1.0 - cov)
	if oa <= 0.0:
		return
	var kd := da * (1.0 - cov)
	buf[o] = (col.r * cov + buf[o] * kd) / oa
	buf[o + 1] = (col.g * cov + buf[o + 1] * kd) / oa
	buf[o + 2] = (col.b * cov + buf[o + 2] * kd) / oa
	buf[o + 3] = oa

## opt: shade(bool), rim(bool), pattern, pcol(tones or null), seed, period, angle, density, n (as canvas.gd), and
## the finish: coat (a COAT_IDS name), tex (how strongly its texture shows), gloss, bounce (a Color, the cool light
## reflected up into the shadow side) and bounce_k, ao (the contact shadow this part casts on what is under it),
## fuzz (art units of tufted edge, for fur) and soft (art units of feathered edge, for markings that fade out).
func paint(m: Dictionary, tn: Array, opt: Dictionary) -> void:
	var bb: Rect2 = m.bb
	var cx := bb.position.x + bb.size.x * 0.5
	var cy := bb.position.y + bb.size.y * 0.5
	var rx := maxf(bb.size.x * 0.5, 1.0)
	var ry := maxf(bb.size.y * 0.5, 1.0)
	var shade: bool = opt.get("shade", true)
	var rim: bool = opt.get("rim", false)
	var pattern: String = opt.get("pattern", "none")
	var pcol = opt.get("pcol", null)
	var sd: int = int(opt.get("seed", 1))
	var period: float = maxf(float(opt.get("period", 6.0)), 0.5)
	var ang: float = deg_to_rad(float(opt.get("angle", 60.0)))
	var density: int = int(opt.get("density", 9))
	var nspine: float = float(opt.get("n", 26))
	var lo_th: float = float(opt.get("lo", LO_TH))
	var hi_th: float = float(opt.get("hi", HI_TH))
	var coat: int = int(COAT_IDS.get(str(opt.get("coat", "none")), 0))
	var tex_k: float = float(opt.get("tex", 0.0))
	var gloss: float = float(opt.get("gloss", 0.0))
	var bounce: Color = opt.get("bounce", Color(0.72, 0.8, 0.95))
	var bounce_k: float = float(opt.get("bounce_k", 0.0))
	var ao: float = float(opt.get("ao", 0.0))
	var fuzz: float = float(opt.get("fuzz", 0.0))
	var soft: float = float(opt.get("soft", 0.0))
	if coat == 0:
		tex_k = 0.0
	var ca := cos(ang)
	var sa := sin(ang)
	var d: PackedFloat32Array = m.d
	var mw: int = m.w
	var mh: int = m.h
	var fk := float(k)
	var t0: Color = tn[0]
	var t1: Color = tn[1]
	var t2: Color = tn[2]
	var rim_tl: Color = t0.darkened(0.3)
	var rim_br: Color = t1.darkened(0.25)
	var bounce_c: Color = t0.lerp(bounce, 0.55).lerp(t2, 0.15)
	var lo_a := lo_th - TONE_SOFT
	var hi_a := hi_th - TONE_SOFT
	var tone_w := 1.0 / (2.0 * TONE_SOFT)
	var soft_px := soft * fk
	var fld := PackedFloat32Array()
	var fz := PackedFloat32Array()
	var fn := SIZE_ART * k
	if tex_k > 0.0:
		fld = field(coat, k)
	if fuzz > 0.0:
		fz = field(FUZZ_FIELD, k)
	for j in mh:
		var y: int = m.y0 + j
		var fy := (y + 0.5) * inv
		var ny := (fy - cy) / ry
		# the texture row: this pixel's place on the body before it breathed
		var tex_row := clampi(int((tex_b - (tex_b - (fy - tex_shift)) / tex_s) * k), 0, fn - 1) * fn
		for i in mw:
			var dd: float = d[j * mw + i]
			if dd > AO_R:
				continue
			var x: int = m.x0 + i
			var fx := (x + 0.5) * inv
			var o := (y * pw + x) * 4
			# the edge's outward direction (toward the bottom right is 1, the top left 0), for the rim and the shadow
			var br := 1.0
			var gx := 0.0
			var gy := 0.0
			var gl := 0.0
			if (rim or ao > 0.0 or fuzz > 0.0) and dd > -1.7:
				gx = d[j * mw + mini(i + 1, mw - 1)] - d[j * mw + maxi(i - 1, 0)]
				gy = d[mini(j + 1, mh - 1) * mw + i] - d[maxi(j - 1, 0) * mw + i]
				gl = sqrt(gx * gx + gy * gy)
				if gl > 0.00001:
					br = _smooth(-0.35, 0.15, maxf(gx, gy) / gl)
			if fuzz > 0.0 and dd > -1.6 and dd < 0.6:
				# tufts: the edge pulled in where the noise is high, more on the shadow side
				dd += fuzz * fz[tex_row + mini(x, fn - 1)] * (1.4 - 0.5 * (1.0 - br))
			# the contact shadow this part casts on whatever is drawn under it, strongest below and to the right
			if ao > 0.0 and dd > -0.5 and buf[o + 3] > 0.0:
				var fall := clampf(1.0 - maxf(dd, 0.0) / AO_R, 0.0, 1.0)
				var dirf := 0.45
				if gl > 0.00001:
					dirf += 0.55 * clampf((gx + gy) / (gl * 1.414), 0.0, 1.0)
				var aw := ao * fall * fall * dirf
				buf[o] *= 1.0 - aw
				buf[o + 1] *= 1.0 - aw
				buf[o + 2] *= 1.0 - aw * 0.75
			var cov: float
			if soft_px > 0.0:
				cov = clampf(0.5 - dd * fk / soft_px, 0.0, 1.0)
			else:
				cov = clampf(0.5 - dd * fk, 0.0, 1.0)
			if cov <= 0.0:
				continue
			var nx := (fx - cx) / rx
			var ws := 0.0
			var wh := 0.0
			var col := t0
			var z := 0.0
			if shade:
				z = sqrt(maxf(0.0, 1.0 - nx * nx - ny * ny))
				var l := 0.55 * (-(nx * 0.6 + ny * 0.8)) + 0.5 * z
				# smoothsteps either side of the two thresholds, written out (this loop is the renderer's hot path)
				var ts := clampf((l - lo_a) * tone_w, 0.0, 1.0)
				ws = 1.0 - ts * ts * (3.0 - 2.0 * ts)
				var th := clampf((l - hi_a) * tone_w, 0.0, 1.0)
				wh = th * th * (3.0 - 2.0 * th)
				if ws > 0.0:
					col = t0.lerp(t1, ws)
				elif wh > 0.0:
					col = t0.lerp(t2, wh)
			if pattern != "none":
				var pc := 0.0
				match pattern:
					"speckle":
						var cxi := int(floor(fx))
						var cyi := int(floor(fy))
						if Canvas.hash2(cxi, cyi, sd) < density:
							var ddx := fx - (cxi + 0.5)
							var ddy := fy - (cyi + 0.5)
							var sr := SPECK_R * (0.65 + 0.6 * _h(cxi, cyi, sd + 4))
							pc = clampf((sr - sqrt(ddx * ddx + ddy * ddy)) * fk + 0.5, 0.0, 1.0) * SPECK_K
					"stripes":
						var u := fx * ca + fy * sa
						var s := fposmod(u, period)
						var band := 0.38 * period
						var inside := minf(s, band - s) if s < band else -minf(s - band, period - s)
						pc = clampf(inside * fk + 0.5, 0.0, 1.0)
					"spines":
						var a2 := atan2(fy - cy, fx - cx)
						var fr := fposmod(a2 * nspine / TAU, 1.0)
						var rr := sqrt(nx * nx + ny * ny)
						var arc := maxf(sqrt((fx - cx) * (fx - cx) + (fy - cy) * (fy - cy)) * fk * TAU / nspine, 1.0)
						var on := _smooth(0.24, 0.32, rr)
						if fr < 0.30 or fr > 0.95:
							var e := minf(fr, 0.30 - fr) if fr < 0.30 else 0.0
							pc = clampf(e * arc + 0.5, 0.0, 1.0) * on
						elif fr > 0.62 and fr < 0.8:
							var e2 := minf(fr - 0.62, 0.8 - fr)
							var hk := clampf(e2 * arc + 0.5, 0.0, 1.0) * _smooth(0.46, 0.54, rr)
							col = col.lerp(tn[2], hk)
						if pc > 0.0:
							col = col.lerp(pcol[0].lerp(pcol[1], ws) if pcol != null else tn[1], pc)
						pc = 0.0
				if pc > 0.0:
					var p2: Color
					if pcol != null:
						p2 = _tone(pcol, ws, wh)
					else:
						p2 = tn[1] if wh < 0.5 else tn[0]
					col = col.lerp(p2, pc)
			if tex_k > 0.0:
				var tv: float = fld[tex_row + mini(x, fn - 1)]
				if coat == 5:
					tv += sin(sqrt(nx * nx + (ny + 1.0) * (ny + 1.0)) * 11.0) * 0.4
				elif coat == 7:
					tv += (clampf((0.12 - ny) * 5.0, 0.0, 1.0) - 0.5) * 1.3
				tv *= tex_k
				if tv > 0.0:
					col = col.lerp(t2, minf(tv, 0.8))
				elif tv < 0.0:
					col = col.lerp(t1, minf(-tv, 0.8))
			if shade:
				if bounce_k > 0.0:
					# light bounced up off the ground into the shadow side, along the lower right edge
					var e3 := clampf(nx * 0.55 + ny * 0.83, 0.0, 1.0) * (1.0 - z)
					var tb := clampf((e3 - 0.12) * 2.0, 0.0, 1.0)
					var bk := bounce_k * tb * tb * (3.0 - 2.0 * tb)
					if bk > 0.0:
						col = col.lerp(bounce_c, bk)
				if gloss > 0.0 and z > 0.0:
					var sdot := nx * HX + ny * HY + z * HZ
					if sdot > 0.8:
						var sp := pow(sdot, 26.0) * gloss * 1.6
						col = col.lerp(GLINT, clampf(sp, 0.0, 0.85))
			if rim:
				# a line where parts meet: full and dark on the shadow side, thin and soft on the lit side
				var rw := lerpf(0.45, 1.0, br)
				var wr := clampf((dd + rw) * fk + 0.5, 0.0, 1.0) * lerpf(0.55, 1.0, br)
				if wr > 0.0:
					col = col.lerp(rim_tl.lerp(rim_br, br), wr)
			var da: float = buf[o + 3]
			if cov >= 1.0 or da <= 0.0:
				buf[o] = col.r
				buf[o + 1] = col.g
				buf[o + 2] = col.b
				buf[o + 3] = 1.0 if cov >= 1.0 else cov
			else:
				var oa := cov + da * (1.0 - cov)
				var kd := da * (1.0 - cov)
				buf[o] = (col.r * cov + buf[o] * kd) / oa
				buf[o + 1] = (col.g * cov + buf[o + 1] * kd) / oa
				buf[o + 2] = (col.b * cov + buf[o + 2] * kd) / oa
				buf[o + 3] = oa

## A soft disc in one colour.
func disc(cx: float, cy: float, r: float, col: Color) -> void:
	_fill(ellipse_mask(cx, cy, r * 2.0, r * 2.0), col)

## Fills a mask in one colour; `alpha` scales its coverage (a translucent wash).
func _fill(m: Dictionary, col: Color, alpha := 1.0) -> void:
	var d: PackedFloat32Array = m.d
	var mw: int = m.w
	var fk := float(k)
	for j in m.h:
		for i in mw:
			var cov := clampf(0.5 - d[j * mw + i] * fk, 0.0, 1.0) * alpha
			if cov > 0.0:
				_over(((m.y0 + j) * pw + m.x0 + i) * 4, col, cov)

## The colour already drawn at an art-unit point (transparent off the canvas).
func sample(ax: float, ay: float) -> Color:
	var x := clampi(int(ax * k), 0, pw - 1)
	var y := clampi(int(ay * k), 0, ph - 1)
	if ax < 0.0 or ay < 0.0 or ax >= w or ay >= h:
		return Color(0, 0, 0, 0)
	var o := (y * pw + x) * 4
	return Color(buf[o], buf[o + 1], buf[o + 2], buf[o + 3])

## The outline round the silhouette: the shape's own colours darkened (or `col`), spread out under the drawing with
## soft edges. It tapers: thin on the top left where the light falls, about three times as thick on the bottom right.
func outline(col = null) -> void:
	var src := Image.create_from_data(pw, ph, false, Image.FORMAT_RGBAF, buf.to_byte_array())
	var dark := PackedFloat32Array()
	dark.resize(buf.size())
	dark.fill(0.0)
	var ink := Color(0.08, 0.05, 0.12)
	var n := pw * ph
	for p in n:
		var o := p * 4
		var a: float = buf[o + 3]
		if a <= 0.0:
			continue
		var c: Color
		if col == null:
			var b := Color(buf[o], buf[o + 1], buf[o + 2])
			# a selective outline: the part's own hue, deep and a little richer, not a flat black
			c = b.darkened(0.64).lerp(ink, 0.3)
			c.s = minf(1.0, c.s * 1.15)
		else:
			c = col
		dark[o] = c.r
		dark[o + 1] = c.g
		dark[o + 2] = c.b
		dark[o + 3] = clampf(a * 1.6, 0.0, 1.0)
	var dimg := Image.create_from_data(pw, ph, false, Image.FORMAT_RGBAF, dark.to_byte_array())
	var out := Image.create(pw, ph, false, Image.FORMAT_RGBAF)
	var full := Rect2i(0, 0, pw, ph)
	for off in _ring(k):
		out.blend_rect(dimg, full, off)
	out.blend_rect(src, full, Vector2i.ZERO)
	buf = out.get_data().to_float32_array()

## Offsets for the outline of a canvas at `r` pixels per art unit: a disc pushed toward the bottom right, so the
## line is about half an art unit on the lit side and one and a half on the shadow side. Farthest first (so the
## nearest part's colour ends up on top).
static func _ring(r: int) -> Array:
	var offs: Array = []
	var c := Vector2(0.3, 0.38) * float(r)
	var rad := 0.95 * float(r) + 0.1
	var lim := int(ceil(rad + c.length()))
	for dy in range(-lim, lim + 1):
		for dx in range(-lim, lim + 1):
			if (dx != 0 or dy != 0) and (Vector2(dx, dy) - c).length() <= rad:
				offs.append(Vector2i(dx, dy))
	offs.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.length_squared() > b.length_squared())
	return offs

## A soft glow round the whole silhouette, under the drawing (a Hearth creature's warmth, a spirit's halo): the
## alpha blurred by shrinking and growing the image, tinted `col`, at most `strength` opaque.
func glow(col: Color, strength: float) -> void:
	var a_img := Image.create_from_data(pw, ph, false, Image.FORMAT_RGBAF, buf.to_byte_array())
	var sw := pw
	var sh := ph
	for i in 3:
		sw = maxi(1, sw / 2)
		sh = maxi(1, sh / 2)
		a_img.resize(sw, sh, Image.INTERPOLATE_BILINEAR)
	a_img.resize(pw, ph, Image.INTERPOLATE_CUBIC)
	var blur := a_img.get_data().to_float32_array()
	var n := pw * ph
	for p in n:
		var o := p * 4
		var ga := clampf(blur[o + 3] * 1.5, 0.0, 1.0) * strength
		if ga <= 0.002:
			continue
		var da: float = buf[o + 3]
		if da >= 1.0:
			continue
		# the drawing over the glow
		var oa := da + ga * (1.0 - da)
		var kg := ga * (1.0 - da)
		buf[o] = (buf[o] * da + col.r * kg) / oa
		buf[o + 1] = (buf[o + 1] * da + col.g * kg) / oa
		buf[o + 2] = (buf[o + 2] * da + col.b * kg) / oa
		buf[o + 3] = oa

## Moods for the eyelids: [top of the lid as a share of the radius above the centre (1 is no lid), and its slope
## toward the nose (positive: the inner corner is lower, a frown)].
const LIDS := {"bold": [0.6, 0.14], "fierce": [0.36, 0.42], "sly": [0.12, -0.08], "sleepy": [-0.05, 0.0]}

## An eye: the socket's soft shadow, a glossy eyeball or iris (a coloured one gets a dark ring and a pale lower
## half), the pupil, the lid for the creature's mood (`mood`: gentle, bold, fierce, sly, sleepy; `nose_x` is where
## the face's middle is, so the lids slope the right way), and the catchlights.
func eye(cx: float, cy: float, r: float, col: Color, hi := true, pupil = null, mood := "", nose_x := 48.0) -> void:
	var face := sample(cx, cy - r - 1.4)
	if face.a < 0.5:
		face = sample(cx, cy + r + 1.4)
	if face.a >= 0.5 and r >= 2.0:
		_fill(ellipse_mask(cx + 0.25, cy + 0.35, (r + 0.9) * 2.0, (r + 0.8) * 2.0), face.darkened(0.45), 0.45)
	var lum := col.r * 0.3 + col.g * 0.59 + col.b * 0.11
	if lum < 0.22:
		disc(cx, cy, r, col)
		if r >= 2.0:  # a dark eye still has depth: a warm glow low in it
			_fill(ellipse_mask(cx, cy + r * 0.42, r * 1.3, r * 0.8), col.lerp(Color(0.62, 0.44, 0.4), 0.38), 0.75)
	else:
		disc(cx, cy, r, col.darkened(0.5))
		disc(cx, cy, r * 0.82, col)
		if r >= 2.0:
			_fill(ellipse_mask(cx, cy + r * 0.34, r * 1.2, r * 0.75), col.lightened(0.3), 0.6)
	if pupil != null:
		_fill(ellipse_mask(cx, cy, float(pupil[0]), float(pupil[1])), Color("#1d1822"))
	if hi:
		# soft round glints, the big one top left where the key light is
		var hx: float = roundf(cx - r * 0.35 - 0.5) + 0.5
		var hy: float = roundf(cy - r * 0.40 - 0.5) + 0.5
		if r >= 3.5:
			_fill(ellipse_mask(hx + 0.5, hy, 2.0, 1.3), Color.WHITE)
			disc(roundf(cx + r * 0.4 - 0.5) + 0.5, roundf(cy + r * 0.45 - 0.5) + 0.5, 0.5, Color(0.75, 0.8, 0.9))
		else:
			disc(hx, hy, 0.6, Color.WHITE)
	if LIDS.has(mood) and r >= 2.4 and face.a >= 0.5:
		var lp: Array = LIDS[mood]
		var side := signf(nose_x - cx) if absf(nose_x - cx) > 1.0 else 0.0
		_lid(cx, cy, r, cy - r * float(lp[0]), float(lp[1]) * side, face, face.darkened(0.72).lerp(Color(0.08, 0.05, 0.12), 0.4))

## The upper lid: the eye above a line through (cx, top) with slope `s` painted over in the face's colour, and a
## dark lash line along its edge.
func _lid(cx: float, cy: float, r: float, top: float, s: float, skin: Color, lash: Color) -> void:
	var rr := r + 0.45
	var x0 := clampi(int(floor((cx - rr - 1.0) * k)), 0, pw)
	var x1 := clampi(int(ceil((cx + rr + 1.0) * k)), 0, pw)
	var y0 := clampi(int(floor((cy - rr - 1.0) * k)), 0, ph)
	var y1 := clampi(int(ceil((cy + rr + 1.0) * k)), 0, ph)
	var fk := float(k)
	var il := 1.0 / sqrt(1.0 + s * s)
	for y in range(y0, y1):
		var fy := (y + 0.5) * inv
		for x in range(x0, x1):
			var fx := (x + 0.5) * inv
			var de := sqrt((fx - cx) * (fx - cx) + (fy - cy) * (fy - cy)) - rr
			if de > 0.6:
				continue
			var dl := (fy - (top + s * (fx - cx))) * il   # negative above the lid line
			var o := (y * pw + x) * 4
			var cov := clampf(0.5 - maxf(de, dl) * fk, 0.0, 1.0)
			if cov > 0.0:
				_over(o, skin, cov)
			var lc := clampf((0.55 - absf(dl + 0.1)) * fk, 0.0, 1.0) * clampf(0.5 - (de - 0.35) * fk, 0.0, 1.0)
			if lc > 0.0:
				_over(o, lash, lc)

## The drawn area in art units (pixels at least half covered).
func content_bounds() -> Rect2i:
	var x0 := pw
	var y0 := ph
	var x1 := -1
	var y1 := -1
	for y in ph:
		for x in pw:
			if buf[(y * pw + x) * 4 + 3] >= 0.5:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
				y0 = mini(y0, y)
				y1 = maxi(y1, y)
	if x1 < 0:
		return Rect2i(0, 0, 0, 0)
	var ax0 := x0 / k
	var ay0 := y0 / k
	var ax1 := x1 / k
	var ay1 := y1 / k
	return Rect2i(ax0, ay0, ax1 - ax0 + 1, ay1 - ay0 + 1)
