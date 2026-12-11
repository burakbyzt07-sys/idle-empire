extends RefCounted
## Vektor ikonlar (24x24 izgara). Harici asset yok; her cozunurlukte keskin.


static func draw(ci: CanvasItem, kind: String, r: Rect2, col: Color) -> void:
	var s := minf(r.size.x, r.size.y)
	var u := s / 24.0
	var c := r.get_center()
	var o := c - Vector2(12, 12) * u
	var dark := Color(0, 0, 0, 0.35)
	match kind:
		"market":
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(3, 9) * u, o + Vector2(5, 3.5) * u, o + Vector2(19, 3.5) * u, o + Vector2(21, 9) * u]), col)
			ci.draw_rect(Rect2(o + Vector2(4.5, 10.5) * u, Vector2(15, 10.5) * u), Color(col.r, col.g, col.b, col.a * 0.6))
			ci.draw_rect(Rect2(o + Vector2(10, 14) * u, Vector2(4, 7) * u), dark)
			ci.draw_rect(Rect2(o + Vector2(6.5, 13) * u, Vector2(2.5, 3) * u), dark)
			ci.draw_rect(Rect2(o + Vector2(15, 13) * u, Vector2(2.5, 3) * u), dark)
		"upgrade":
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(12, 2.5) * u, o + Vector2(20, 11) * u, o + Vector2(15, 11) * u, o + Vector2(15, 17) * u, o + Vector2(9, 17) * u, o + Vector2(9, 11) * u, o + Vector2(4, 11) * u]), col)
			ci.draw_rect(Rect2(o + Vector2(6, 19.5) * u, Vector2(12, 2.2) * u), col)
		"business":
			ci.draw_rect(Rect2(o + Vector2(5, 5) * u, Vector2(14, 16) * u), col)
			ci.draw_rect(Rect2(o + Vector2(3.5, 3) * u, Vector2(17, 3) * u), col)
			for ix in 2:
				for iy in 3:
					ci.draw_rect(Rect2(o + Vector2(7.5 + 5.5 * float(ix), 8 + 4 * float(iy)) * u, Vector2(3, 2.4) * u), dark)
		"quest":
			ci.draw_rect(Rect2(o + Vector2(5, 4) * u, Vector2(14, 17.5) * u), col)
			ci.draw_rect(Rect2(o + Vector2(8.5, 2) * u, Vector2(7, 4) * u), Color(col.r * 0.7, col.g * 0.7, col.b * 0.7, col.a))
			ci.draw_polyline(PackedVector2Array([o + Vector2(8, 13.5) * u, o + Vector2(11, 16.5) * u, o + Vector2(16.5, 10) * u]), Color(0.1, 0.13, 0.22), 2.2 * u, true)
		"coin":
			ci.draw_circle(c, 10.5 * u, col)
			ci.draw_arc(c, 7.6 * u, 0.0, TAU, 28, Color(0.55, 0.38, 0.05, 0.8), 1.6 * u, true)
			ci.draw_line(o + Vector2(12, 7) * u, o + Vector2(12, 17) * u, Color(0.55, 0.38, 0.05, 0.9), 2.0 * u, true)
			ci.draw_circle(c + Vector2(-3.5, -4) * u, 1.6 * u, Color(1, 1, 1, 0.5))
		"star":
			var pts := PackedVector2Array()
			for i in 10:
				var rad := (10.5 if i % 2 == 0 else 4.6) * u
				var a := -PI * 0.5 + PI * float(i) / 5.0
				pts.append(c + Vector2(cos(a), sin(a)) * rad)
			ci.draw_colored_polygon(pts, col)
		"gear":
			var gp := PackedVector2Array()
			for i in 16:
				var rad2 := (10.5 if (i / 2) % 2 == 0 else 8.0) * u
				var a2 := TAU * float(i) / 16.0
				gp.append(c + Vector2(cos(a2), sin(a2)) * rad2)
			ci.draw_colored_polygon(gp, col)
			ci.draw_circle(c, 3.6 * u, dark)
		"close":
			ci.draw_line(o + Vector2(6, 6) * u, o + Vector2(18, 18) * u, col, 2.6 * u, true)
			ci.draw_line(o + Vector2(18, 6) * u, o + Vector2(6, 18) * u, col, 2.6 * u, true)
		"arrow_up":
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(12, 4) * u, o + Vector2(20, 14) * u, o + Vector2(4, 14) * u]), col)
			ci.draw_rect(Rect2(o + Vector2(9.5, 14) * u, Vector2(5, 6) * u), col)
		"plus":
			ci.draw_line(o + Vector2(12, 5) * u, o + Vector2(12, 19) * u, col, 3.0 * u, true)
			ci.draw_line(o + Vector2(5, 12) * u, o + Vector2(19, 12) * u, col, 3.0 * u, true)
		"lock":
			ci.draw_rect(Rect2(o + Vector2(5, 11) * u, Vector2(14, 10) * u), col)
			ci.draw_arc(o + Vector2(12, 11) * u, 4.5 * u, PI, TAU, 16, col, 2.4 * u, true)
