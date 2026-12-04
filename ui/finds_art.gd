class_name FindsArt
extends RefCounted
## Little drawings of finds (wave 59), for the dig's reveal and the museum's cases: one function, a shape name from
## data/finds.json, drawn with canvas primitives around a centre at a size `k` (1 = about 40 px across). Lit from the
## top left like everything else in the game. `damaged` draws a crack or a chip out of it.

const SHADE := 0.35
const SHINE := 0.45

static func draw(ci: CanvasItem, shape: String, col: Color, c: Vector2, k: float, damaged := false) -> void:
	var dk := col.darkened(SHADE)
	var lt := col.lightened(SHINE)
	var ol := col.darkened(0.65)
	match shape:
		"coin", "disc":
			ci.draw_circle(c + Vector2(1, 2) * k, 15.0 * k, Color(0, 0, 0, 0.25))
			ci.draw_circle(c, 15.0 * k, ol)
			ci.draw_circle(c, 13.5 * k, dk)
			ci.draw_circle(c + Vector2(-1, -1) * k, 12.0 * k, col)
			if shape == "coin":
				ci.draw_arc(c, 9.0 * k, 0.0, TAU, 20, dk, 1.5 * k)
				ci.draw_circle(c + Vector2(-1.5, -1.0) * k, 4.5 * k, dk)  # a head, worn
			else:
				ci.draw_arc(c, 7.0 * k, 0.0, TAU, 16, dk, 2.0 * k)
			ci.draw_arc(c, 12.0 * k, PI * 1.05, PI * 1.55, 8, lt, 2.0 * k)
		"ring", "torc":
			var r := (16.0 if shape == "torc" else 11.0) * k
			var w := (5.0 if shape == "torc" else 3.5) * k
			ci.draw_arc(c, r, 0.0, TAU * (0.86 if shape == "torc" else 1.0), 28, ol, w + 2.0 * k)
			ci.draw_arc(c, r, 0.0, TAU * (0.86 if shape == "torc" else 1.0), 28, col, w)
			ci.draw_arc(c, r - w * 0.2, PI * 1.0, PI * 1.6, 10, lt, w * 0.4)
			if shape == "torc":  # the buffer terminals either side of the gap
				for a in [0.0, TAU * 0.86]:
					ci.draw_circle(c + Vector2(cos(a), sin(a)) * r, w * 0.95, dk)
					ci.draw_circle(c + Vector2(cos(a), sin(a)) * r + Vector2(-1, -1) * k, w * 0.7, col)
		"tab":
			ci.draw_arc(c + Vector2(-4, 0) * k, 7.0 * k, 0.0, TAU, 16, ol, 4.0 * k)
			ci.draw_arc(c + Vector2(-4, 0) * k, 7.0 * k, 0.0, TAU, 16, col, 2.5 * k)
			ci.draw_rect(Rect2(c + Vector2(2, -4) * k, Vector2(14, 8) * k), ol)
			ci.draw_rect(Rect2(c + Vector2(3, -3) * k, Vector2(12, 6) * k), col)
		"car":
			ci.draw_rect(Rect2(c + Vector2(-16, -4) * k, Vector2(32, 10) * k), ol)
			ci.draw_rect(Rect2(c + Vector2(-15, -3) * k, Vector2(30, 8) * k), col)
			ci.draw_rect(Rect2(c + Vector2(-8, -10) * k, Vector2(14, 7) * k), dk)
			ci.draw_rect(Rect2(c + Vector2(-6, -9) * k, Vector2(10, 4) * k), Color("a8c8e0"))
			ci.draw_circle(c + Vector2(-9, 7) * k, 3.5 * k, Color("2a2a2a"))
			ci.draw_circle(c + Vector2(9, 7) * k, 3.5 * k, Color("2a2a2a"))
		"figure":
			ci.draw_rect(Rect2(c + Vector2(-4, -6) * k, Vector2(8, 16) * k), col)
			ci.draw_circle(c + Vector2(0, -10) * k, 4.5 * k, Color("d8b890"))
			ci.draw_rect(Rect2(c + Vector2(-5, -17) * k, Vector2(10, 5) * k), Color("2a2a2a"))
			ci.draw_line(c + Vector2(6, -14) * k, c + Vector2(6, 12) * k, dk, 2.0 * k)
		"ball", "pebble", "urchin":
			var r2 := (8.0 if shape == "ball" else 13.0) * k
			ci.draw_circle(c + Vector2(1, 2) * k, r2, Color(0, 0, 0, 0.25))
			ci.draw_circle(c, r2, ol)
			ci.draw_circle(c, r2 - 1.5 * k, dk)
			ci.draw_circle(c + Vector2(-1.5, -1.5) * k, r2 - 3.0 * k, col)
			ci.draw_circle(c + Vector2(-r2 * 0.35, -r2 * 0.35), r2 * 0.25, lt)
			if shape == "urchin":  # five petals, the shepherd's crown
				for i in 5:
					var a := -PI * 0.5 + TAU * float(i) / 5.0
					ci.draw_line(c, c + Vector2(cos(a), sin(a)) * r2 * 0.8, dk, 1.5 * k)
		"bell":
			ci.draw_circle(c, 11.0 * k, ol)
			ci.draw_circle(c, 9.5 * k, col)
			ci.draw_line(c + Vector2(-9, 2) * k, c + Vector2(9, 2) * k, dk, 2.0 * k)
			ci.draw_rect(Rect2(c + Vector2(-3, -15) * k, Vector2(6, 5) * k), dk)
			ci.draw_circle(c + Vector2(-3, -3) * k, 2.5 * k, lt)
		"seal":
			var pts := PackedVector2Array([c + Vector2(0, -16) * k, c + Vector2(10, 0) * k, c + Vector2(0, 16) * k, c + Vector2(-10, 0) * k])
			ci.draw_colored_polygon(pts, col)
			ci.draw_polyline(pts + PackedVector2Array([pts[0]]), ol, 2.0 * k)
			ci.draw_line(c + Vector2(0, -10) * k, c + Vector2(0, 10) * k, dk, 1.5 * k)
		"flask":
			ci.draw_circle(c + Vector2(0, 4) * k, 11.0 * k, ol)
			ci.draw_circle(c + Vector2(0, 4) * k, 9.5 * k, col)
			ci.draw_rect(Rect2(c + Vector2(-3, -14) * k, Vector2(6, 9) * k), col)
			ci.draw_arc(c + Vector2(0, 4) * k, 5.0 * k, 0.0, TAU, 12, dk, 1.5 * k)  # the scallop of a shrine
		"buckle":
			ci.draw_rect(Rect2(c + Vector2(-12, -10) * k, Vector2(24, 20) * k), ol, false, 5.0 * k)
			ci.draw_rect(Rect2(c + Vector2(-12, -10) * k, Vector2(24, 20) * k), col, false, 3.0 * k)
			ci.draw_line(c + Vector2(-12, 0) * k, c + Vector2(10, 0) * k, dk, 2.5 * k)
		"whorl":
			ci.draw_circle(c, 12.0 * k, ol)
			ci.draw_circle(c, 10.5 * k, col)
			ci.draw_circle(c, 3.5 * k, Color(0, 0, 0, 0.5))
			ci.draw_arc(c, 8.0 * k, PI, PI * 1.5, 6, lt, 2.0 * k)
		"strap":
			var sp := PackedVector2Array([c + Vector2(-6, -16) * k, c + Vector2(6, -16) * k, c + Vector2(5, 10) * k, c + Vector2(0, 16) * k, c + Vector2(-5, 10) * k])
			ci.draw_colored_polygon(sp, col)
			ci.draw_polyline(sp + PackedVector2Array([sp[0]]), ol, 2.0 * k)
			ci.draw_circle(c + Vector2(0, 2) * k, 3.0 * k, dk)  # the little animal head, very stylised
		"weight":
			ci.draw_circle(c, 11.0 * k, ol)
			ci.draw_circle(c, 9.5 * k, col)
			ci.draw_rect(Rect2(c + Vector2(-4, -12) * k, Vector2(8, 6) * k), Color("b08a3a"))
		"brooch":
			ci.draw_arc(c, 11.0 * k, 0.0, TAU, 24, ol, 5.0 * k)
			ci.draw_arc(c, 11.0 * k, 0.0, TAU, 24, col, 3.0 * k)
			ci.draw_line(c + Vector2(-13, 4) * k, c + Vector2(13, -4) * k, ol, 3.0 * k)
			ci.draw_line(c + Vector2(-13, 4) * k, c + Vector2(13, -4) * k, dk, 1.5 * k)
		"axe":
			var ap := PackedVector2Array([c + Vector2(-7, -16) * k, c + Vector2(7, -16) * k, c + Vector2(10, 14) * k, c + Vector2(-10, 14) * k])
			ci.draw_colored_polygon(ap, col)
			ci.draw_polyline(ap + PackedVector2Array([ap[0]]), ol, 2.0 * k)
			ci.draw_rect(Rect2(c + Vector2(-5, -16) * k, Vector2(10, 4) * k), dk)  # the socket
			ci.draw_arc(c + Vector2(9, -10) * k, 3.5 * k, -PI * 0.5, PI * 0.5, 8, ol, 2.0 * k)  # the loop
			ci.draw_line(c + Vector2(-9, 12) * k, c + Vector2(9, 12) * k, lt, 1.5 * k)
		"spear":
			var lp := PackedVector2Array([c + Vector2(0, -18) * k, c + Vector2(6, 2) * k, c + Vector2(2, 18) * k, c + Vector2(-2, 18) * k, c + Vector2(-6, 2) * k])
			ci.draw_colored_polygon(lp, col)
			ci.draw_polyline(lp + PackedVector2Array([lp[0]]), ol, 2.0 * k)
			ci.draw_line(c + Vector2(0, -14) * k, c + Vector2(0, 16) * k, dk, 1.5 * k)
		"bar":
			ci.draw_rect(Rect2(c + Vector2(-16, -5) * k, Vector2(32, 10) * k), ol)
			ci.draw_rect(Rect2(c + Vector2(-15, -4) * k, Vector2(30, 8) * k), col)
			ci.draw_line(c + Vector2(-13, -2) * k, c + Vector2(13, -2) * k, lt, 1.5 * k)
		"spoon":
			ci.draw_circle(c + Vector2(-8, 0) * k, 7.0 * k, ol)
			ci.draw_circle(c + Vector2(-8, 0) * k, 5.5 * k, col)
			ci.draw_line(c + Vector2(-2, 0) * k, c + Vector2(17, -4) * k, ol, 4.0 * k)
			ci.draw_line(c + Vector2(-2, 0) * k, c + Vector2(17, -4) * k, col, 2.0 * k)
		"bowl":
			ci.draw_arc(c + Vector2(0, -6) * k, 16.0 * k, 0.1, PI - 0.1, 16, ol, 4.0 * k)
			var bp := PackedVector2Array()
			for i in 13:
				var a := 0.1 + (PI - 0.2) * float(i) / 12.0
				bp.append(c + Vector2(0, -6) * k + Vector2(cos(a), sin(a)) * 15.0 * k)
			ci.draw_colored_polygon(bp, col)
			ci.draw_line(c + Vector2(-14, -4) * k, c + Vector2(14, -4) * k, lt, 2.0 * k)
		"ammonite":
			ci.draw_circle(c + Vector2(1, 2) * k, 16.0 * k, Color(0, 0, 0, 0.25))
			ci.draw_circle(c, 16.0 * k, ol)
			ci.draw_circle(c, 14.5 * k, col)
			var prev := c
			for i in 40:  # the coil, winding in
				var a := float(i) * 0.42
				var r3 := 14.0 * k * (1.0 - float(i) / 44.0)
				var p := c + Vector2(cos(a), sin(a)) * r3
				if i > 0:
					ci.draw_line(prev, p, dk, 1.5 * k)
				prev = p
			for i in 14:  # ribs on the outer whorl
				var a := TAU * float(i) / 14.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * 10.5 * k, c + Vector2(cos(a), sin(a)) * 14.0 * k, dk, 1.2 * k)
			ci.draw_arc(c, 13.0 * k, PI * 1.05, PI * 1.5, 8, lt, 2.0 * k)
		"belemnite":
			var bl := PackedVector2Array([c + Vector2(-16, -3) * k, c + Vector2(10, -3) * k, c + Vector2(17, 0) * k, c + Vector2(10, 3) * k, c + Vector2(-16, 3) * k])
			ci.draw_colored_polygon(bl, col)
			ci.draw_polyline(bl + PackedVector2Array([bl[0]]), ol, 1.5 * k)
			ci.draw_line(c + Vector2(-14, -1.5) * k, c + Vector2(10, -1.5) * k, lt, 1.2 * k)
		"crinoid":
			for i in 7:
				var p2 := c + Vector2(-14 + i * 4.5, sin(float(i) * 0.7) * 3.0) * k
				ci.draw_circle(p2, 3.0 * k, ol)
				ci.draw_circle(p2, 2.2 * k, col)
			for i in 5:
				var a := -PI * 0.5 + (float(i) - 2.0) * 0.35
				ci.draw_line(c + Vector2(14, 0) * k, c + Vector2(14, 0) * k + Vector2(cos(a), sin(a)) * 12.0 * k, col, 1.8 * k)
		"shell":
			var shp := PackedVector2Array()
			for i in 15:
				var a := PI * 1.1 + PI * 0.9 * float(i) / 14.0
				shp.append(c + Vector2(cos(a) * 15.0, sin(a) * 13.0 + 4.0) * k)
			shp.append(c + Vector2(0, 14) * k)
			ci.draw_colored_polygon(shp, col)
			ci.draw_polyline(shp + PackedVector2Array([shp[0]]), ol, 1.8 * k)
			for i in 4:
				ci.draw_arc(c + Vector2(0, 14) * k, (6.0 + 3.5 * i) * k, PI * 1.15, PI * 1.85, 10, dk, 1.0 * k)
		"print":
			for i in 3:  # three toes from a heel
				var a := -PI * 0.5 + (float(i) - 1.0) * 0.55
				ci.draw_line(c + Vector2(0, 6) * k, c + Vector2(0, 6) * k + Vector2(cos(a), sin(a)) * 18.0 * k, dk, 6.0 * k)
			ci.draw_circle(c + Vector2(0, 8) * k, 7.0 * k, dk)
		_:
			ci.draw_circle(c, 10.0 * k, col)
	if damaged:
		ci.draw_line(c + Vector2(-10, -12) * k, c + Vector2(-2, 0) * k, Color(0.05, 0.03, 0.02, 0.9), 2.0 * k)
		ci.draw_line(c + Vector2(-2, 0) * k, c + Vector2(-6, 13) * k, Color(0.05, 0.03, 0.02, 0.9), 2.0 * k)
		ci.draw_line(c + Vector2(-2, 0) * k, c + Vector2(9, 4) * k, Color(0.05, 0.03, 0.02, 0.9), 1.5 * k)
