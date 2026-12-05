class_name ColourGrade
extends RefCounted
## Medium and High: the colour of the picture through the day and the weather. Keyframes over the 24-hour clock
## (a blue hour either side of the night, a golden hour that glows, plain bright midday), eased between, then
## shifted by the weather (overcast is grey and flat, sunshine warmer, frost cooler). SkyAndLight feeds the result to
## the Environment (exposure, saturation, contrast, glow, fog) and to the full-screen pass (tilt_shift.gdshader:
## split toning, a lift in the blacks, warm haze). Low never uses it: it keeps the old fixed look.

## Each key: [minute, values]. Values, by index (see the enum): exposure, saturation, contrast, shadow tint,
## highlight tint, tint strength, black lift (added to the darkest tones), glow intensity, glow threshold,
## fog density, haze colour, haze amount, sun tint.
enum { EXPOSURE, SATURATION, CONTRAST, SHADOWS, HIGHLIGHTS, TONE, LIFT, GLOW, GLOW_THRESHOLD, FOG, HAZE_COLOUR, HAZE,
	SUN, COUNT }

const KEYS := [
	# deep night: blue shadows and warm lamplight, the blacks lifted to a navy so paths stay readable; lamps bloom
	[0, [0.9, 0.8, 1.06, Color("5d74b8"), Color("ffdcae"), 0.55, Color(0.014, 0.024, 0.055), 0.7, 0.72, 0.0024, Color("2a3558"), 0.14, Color("c9d6ff")]],
	[4 * 60 + 30, [0.9, 0.8, 1.06, Color("5d74b8"), Color("ffdcae"), 0.55, Color(0.014, 0.024, 0.055), 0.7, 0.72, 0.0024, Color("2a3558"), 0.14, Color("c9d6ff")]],
	# morning blue hour: the world comes back in blues and lavender
	[5 * 60 + 30, [0.96, 0.86, 1.05, Color("6274b0"), Color("f0c8d8"), 0.5, Color(0.025, 0.025, 0.055), 0.55, 0.78, 0.003, Color("b9a8c9"), 0.22, Color("ffd0c0")]],
	# sunrise: rose and gold, long violet shadows
	[6 * 60 + 40, [0.92, 1.06, 1.08, Color("7a66a0"), Color("ffd8b0"), 0.42, Color(0.015, 0.01, 0.025), 0.6, 0.74, 0.003, Color("f3c6a4"), 0.22, Color("ffeedd")]],
	# full day: rich and clean (the old midday grade), the shadows only a touch cool
	[8 * 60 + 40, [0.84, 1.2, 1.14, Color("7e93b8"), Color("fff1dc"), 0.22, Color(0, 0, 0), 0.32, 0.95, 0.0026, Color("d4e4f0"), 0.2, Color("ffffff")]],
	[16 * 60 + 30, [0.84, 1.2, 1.14, Color("7e93b8"), Color("fff1dc"), 0.22, Color(0, 0, 0), 0.32, 0.95, 0.0026, Color("d4e4f0"), 0.2, Color("ffffff")]],
	# golden hour: honey light that glows, plum shadows
	[18 * 60 + 20, [0.9, 1.1, 1.1, Color("6c5b92"), Color("ffd29a"), 0.4, Color(0.012, 0.006, 0.016), 0.8, 0.68, 0.003, Color("ffd9a8"), 0.22, Color("ffeedd")]],
	# sunset and afterglow: coral fading off the tops of things
	[19 * 60 + 50, [0.92, 1.04, 1.08, Color("56609e"), Color("ffb39a"), 0.45, Color(0.015, 0.012, 0.03), 0.75, 0.7, 0.003, Color("e7a08c"), 0.22, Color("ffe0d0")]],
	# evening blue hour: the hour after the sun, cobalt shadows with the lamps warm against them
	[21 * 60, [0.94, 0.88, 1.06, Color("3f5cb0"), Color("ffd9b4"), 0.6, Color(0.015, 0.03, 0.07), 0.7, 0.72, 0.0028, Color("4a5c96"), 0.22, Color("b4c2ff")]],
	[22 * 60 + 15, [0.9, 0.8, 1.06, Color("5d74b8"), Color("ffdcae"), 0.55, Color(0.014, 0.024, 0.055), 0.7, 0.72, 0.0024, Color("2a3558"), 0.14, Color("c9d6ff")]],
]

## What a weather does to the grade: [saturation x, contrast x, tone x, glow x, fog x, haze +, grey (0..1 pull of
## both tints toward an overcast slate), warm (+ warmer highlights / - cooler)].
const WEATHER := {
	"drizzle": [0.78, 0.95, 0.6, 0.7, 1.4, 0.06, 0.55, -0.1],
	"downpour": [0.66, 0.92, 0.5, 0.55, 1.8, 0.12, 0.75, -0.15],
	"fog": [0.72, 0.9, 0.4, 0.6, 1.0, 0.18, 0.7, -0.05],
	"gale": [0.88, 1.0, 0.8, 0.85, 1.1, 0.04, 0.35, -0.08],
	"frost": [0.9, 1.02, 1.0, 1.0, 1.0, 0.04, 0.15, -0.3],
	"sunshine": [1.06, 1.03, 1.1, 1.15, 0.85, -0.02, 0.0, 0.25],
}
const CLEAR := [1.0, 1.0, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0]
const OVERCAST := Color("9aa3ad")

## The grade at a time of day (minutes past midnight, any day), eased between keys.
static func at(minutes: int) -> Array:
	var m := GameClock.wrap(minutes)
	var n := KEYS.size()
	for i in n:
		var a: Array = KEYS[i]
		var b: Array = KEYS[(i + 1) % n]
		var am: int = a[0]
		var bm: int = b[0] if i + 1 < n else int(b[0]) + GameClock.DAY
		var mm := m if m >= am else m + GameClock.DAY
		if mm >= am and mm < bm:
			var k := float(mm - am) / float(bm - am)
			return mix(a[1], b[1], k * k * (3.0 - 2.0 * k))
	return (KEYS[0][1] as Array).duplicate()

## Blends two value lists (numbers and colours alike).
static func mix(a: Array, b: Array, k: float) -> Array:
	var out := []
	out.resize(COUNT)
	for i in COUNT:
		if a[i] is Color:
			out[i] = (a[i] as Color).lerp(b[i], k)
		else:
			out[i] = lerpf(a[i], b[i], k)
	return out

## The grade under a weather (the day's look pulled grey and flat when it's overcast, warmer in sunshine).
static func under(g: Array, w: String) -> Array:
	var f: Array = WEATHER.get(w, CLEAR)
	var out := g.duplicate()
	out[SATURATION] = g[SATURATION] * f[0]
	out[CONTRAST] = 1.0 + (g[CONTRAST] - 1.0) * f[1] - (1.0 - f[1]) * 0.1
	out[TONE] = g[TONE] * f[2]
	out[GLOW] = g[GLOW] * f[3]
	out[FOG] = g[FOG] * f[4]
	out[HAZE] = clampf(g[HAZE] + f[5], 0.0, 0.6)
	var grey: float = f[6]
	var warm: float = f[7]
	var hi: Color = (g[HIGHLIGHTS] as Color).lerp(OVERCAST.lightened(0.35), grey)
	hi = hi.lerp(Color("ffd9a0") if warm > 0.0 else Color("cfe0ff"), absf(warm))
	out[HIGHLIGHTS] = hi
	out[SHADOWS] = (g[SHADOWS] as Color).lerp(OVERCAST.darkened(0.2), grey)
	out[HAZE_COLOUR] = (g[HAZE_COLOUR] as Color).lerp(OVERCAST.lightened(0.2), grey)
	out[SUN] = (g[SUN] as Color).lerp(Color("e6ecf2"), grey * 0.7)
	return out

## Blends the grade between two weathers as the weather changes (k 0..1, already eased).
static func between(minutes: int, from_w: String, to_w: String, k: float) -> Array:
	var g := at(minutes)
	if from_w == to_w or k >= 1.0:
		return under(g, to_w)
	return mix(under(g, from_w), under(g, to_w), k)

## Indoors (Medium and High): lamplight warm in the highlights; by night the corners go a moonlit blue.
static func indoors(ph: String) -> Array:
	var g := (KEYS[4][1] as Array).duplicate()
	var night := ph == "night"
	g[TONE] = 0.4 if night else 0.28
	g[SHADOWS] = Color("5f6fa6") if night else Color("8a8aa6")
	g[HIGHLIGHTS] = Color("ffcf94") if night else Color("fff0d8")
	g[LIFT] = Color(0.012, 0.016, 0.03) if night else Color(0, 0, 0)
	g[HAZE] = 0.0
	return g

## Warmth of a colour: red minus blue (for tests and tuning).
static func warmth(c: Color) -> float:
	return c.r - c.b
