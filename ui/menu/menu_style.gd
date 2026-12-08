class_name MenuStyle
extends RefCounted
## Menülerin ortak görünümü (çizgi roman / ritim oyunu): Almendra başlık fontu, büyük baş harf, sert gölge,
## elmas desenli koyu zemin ve tırtıklı beyaz kenarlı sağ panel. Zemin 70 BPM ile atar (`MenuUi.beat_pulse`).

const PATH := "res://assets/fonts/Almendra-Regular.ttf"
const INK := Color(0.02, 0.012, 0.04)
const CREAM := Color(0.93, 0.84, 0.6)
const GOLD := Color(1.0, 0.84, 0.2)
const DROP := 1.32

const TILE := 112.0
## Sağ panelin tırtıklı sol kenarı (yukarıdan aşağı); x değerleri panel açıkken.
const EDGE := [Vector2(742.0, -10.0), Vector2(690.0, 196.0), Vector2(764.0, 252.0), Vector2(668.0, 500.0), Vector2(738.0, 596.0), Vector2(654.0, 730.0)]

static var _font: Font = null


static func font() -> Font:
	if _font == null:
		if ResourceLoader.exists(PATH):
			_font = load(PATH) as Font
		if _font == null:
			_font = GameFont.get_font()
	return _font


## "BAŞLA" -> "Başla" (Türkçe küçük/büyük harf kurallarıyla).
static func cap(text: String) -> String:
	var low := text.replace("I", "ı").replace("İ", "i").to_lower()
	if low == "":
		return low
	return GameFont.upper(low.substr(0, 1)) + low.substr(1)


static func width(text: String, size: int) -> float:
	var t := cap(text)
	var f := font()
	return f.get_string_size(t.substr(0, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * DROP)).x \
		+ f.get_string_size(t.substr(1), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Baş harfi büyük, sert gölgeli yazı. `left_center`: sol-orta nokta.
static func draw_left(ci: CanvasItem, text: String, left_center: Vector2, size: int, color: Color, shadow: bool = true) -> void:
	var t := cap(text)
	var f := font()
	var y := left_center.y + (f.get_ascent(size) - f.get_descent(size)) * 0.5 + size * 0.1
	var big := int(size * DROP)
	var w0 := f.get_string_size(t.substr(0, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var parts := [[t.substr(0, 1), big, left_center.x], [t.substr(1), size, left_center.x + w0]]
	for pass_i in 3:
		for p in parts:
			var pos := Vector2(p[2], y)
			if pass_i == 0 and shadow:
				ci.draw_string(f, pos + Vector2(4.0, 4.0), p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, p[1], Color(0, 0, 0, 0.8 * color.a))
			elif pass_i == 1:
				ci.draw_string_outline(f, pos, p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, p[1], maxi(p[1] / 7, 3), Color(INK, color.a))
			elif pass_i == 2:
				ci.draw_string(f, pos, p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, p[1], color)


static func draw_centered(ci: CanvasItem, text: String, center: Vector2, size: int, color: Color, shadow: bool = true) -> void:
	draw_left(ci, text, Vector2(center.x - width(text, size) * 0.5, center.y), size, color, shadow)


## Sığana kadar küçülen ortalı başlık.
static func fit_centered(ci: CanvasItem, text: String, center: Vector2, size: int, max_width: float, color: Color) -> void:
	var s := size
	while s > 14 and width(text, s) > max_width:
		s -= 2
	draw_centered(ci, text, center, s, color)


# ---------------------------------------------------------------- zemin

## Elmas desenli koyu zemin: her vuruşta çaprazdan bir dalga geçer.
static func draw_bg(ci: CanvasItem, t: float, w: float, h: float) -> void:
	ci.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.025, 0.018, 0.05))
	var ph := MenuUi.beat_phase(t)
	var pulse := MenuUi.beat_pulse(t)
	var cols := int(w / TILE) + 2
	var rows := int(h / TILE) + 2
	var drift := fposmod(t * 10.0, TILE)
	var hs := TILE * 0.5
	for j in rows:
		var gy := clampf(float(j) * TILE / h, 0.0, 1.0)
		for i in cols:
			var c := Vector2(float(i) * TILE - drift + hs, float(j) * TILE - drift * 0.5 + hs)
			var wave := clampf(1.0 - absf(fposmod(float(i + j) * 0.5 - ph * 6.0, 6.0) - 0.4) * 1.1, 0.0, 1.0)
			var base := Color(0.075, 0.05, 0.14).lerp(Color(0.16, 0.06, 0.2), gy * gy)
			var col := base.lerp(Color(0.5, 0.2, 0.45), (0.12 + 0.2 * pulse) * wave)
			var r := hs * (0.9 + 0.05 * pulse)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)
			# aradaki mercek şekli (koyu)
			var o := c + Vector2(hs, 0.0)
			var rr := hs * 0.62
			ci.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -rr), o + Vector2(rr * 0.5, 0), o + Vector2(0, rr), o + Vector2(-rr * 0.5, 0)]), Color(0.02, 0.015, 0.045, 0.85))
	# alttan kızıllık, kenarlardan karartma
	for k in 8:
		ci.draw_rect(Rect2(0.0, h - float(k) * 12.0 - 12.0, w, 12.0), Color(0.55, 0.15, 0.3, 0.012 * float(8 - k) * (1.0 + pulse)))


## Sağ panelin x kayması (k: 0 kapalı, 1 açık) ve atışla küçük sarsıntı.
static func edge_at(y: float, shift: float) -> float:
	for i in EDGE.size() - 1:
		var a: Vector2 = EDGE[i]
		var b: Vector2 = EDGE[i + 1]
		if y >= a.y and y <= b.y:
			return lerpf(a.x, b.x, (y - a.y) / (b.y - a.y)) + shift
	return (EDGE[0] as Vector2).x + shift


## Tırtıklı beyaz kenarlı sağ panel: sarı zemin + dönen çiçek deseni. Çizim (`ui_title_art`) gelince onun yeri.
static func draw_panel(ci: CanvasItem, t: float, w: float, h: float, k: float) -> void:
	if k <= 0.01:
		return
	var pulse := MenuUi.beat_pulse(t)
	var shift := (1.0 - k) * 760.0 + 5.0 * pulse
	var pts := PackedVector2Array()
	for p: Vector2 in EDGE:
		pts.append(Vector2(minf(p.x + shift, w + 20.0), p.y))
	pts.append(Vector2(w + 20.0, h + 20.0))
	pts.append(Vector2(w + 20.0, -20.0))
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(Vector2(minf(p.x - 16.0, w + 20.0), p.y))
	ci.draw_colored_polygon(sh, Color(0, 0, 0, 0.6))
	ci.draw_colored_polygon(pts, Color(0.97, 0.87, 0.44))
	if not Art.draw(ci, "ui_title_art", Rect2(shift + 560.0, 0.0, w - 560.0, h), t):
		var step := 104.0
		var petal := Color(0.94, 0.73, 0.22)
		var rot := t * 0.35
		for j in int(h / step) + 2:
			for i in int(w / step) + 2:
				var c := Vector2(float(i) * step + (step * 0.5 if j % 2 == 1 else 0.0) + shift * 0.0, float(j) * step + 20.0)
				if c.x - 44.0 < maxf(edge_at(c.y - 44.0, shift), maxf(edge_at(c.y, shift), edge_at(c.y + 44.0, shift))) + 8.0:
					continue
				var spin := rot * (1.0 if (i + j) % 2 == 0 else -1.0) + 2.5 * pulse * 0.2
				for n in 7:
					var a0 := spin + float(n) / 7.0 * TAU
					var pl := PackedVector2Array()
					for q in 8:
						var rad := 3.0 + float(q) * 3.4
						var ang := a0 + float(q) * 0.11
						pl.append(c + Vector2(cos(ang), sin(ang)) * rad)
					ci.draw_polyline(pl, petal, 6.5, true)
	var line := pts.slice(0, EDGE.size())
	ci.draw_polyline(line, Color.WHITE, 5.0, true)


# ---------------------------------------------------------------- pencere

## Çizgi roman penceresi: sert gölge, koyu elmas ağlı zemin, mürekkep + krem çift kenar, köşe elmasları.
## `big`: büyük pencere (kalın gölge, ağ deseni, köşe süsü); değilse kart (ince gölge, sade).
static func draw_window(ci: CanvasItem, rect: Rect2, big: bool = true, accent: Color = GOLD) -> void:
	var off := 9.0 if big else 5.0
	ci.draw_rect(Rect2(rect.position + Vector2(off, off), rect.size), Color(0.0, 0.0, 0.0, 0.62))
	ci.draw_rect(rect, Color(0.05, 0.033, 0.095, 0.97))
	var strips := 10
	for i in strips:
		var sh := rect.size.y * 0.5 / float(strips)
		ci.draw_rect(Rect2(rect.position.x, rect.position.y + sh * float(i), rect.size.x, sh), Color(0.2, 0.08, 0.26, 0.2 * (1.0 - float(i) / float(strips))))
	ci.draw_rect(rect.grow(3.0), INK, false, 4.0)
	ci.draw_rect(rect, Color(0.96, 0.9, 0.72) if big else Color(0.72, 0.66, 0.9), false, 3.0 if big else 2.0)
	ci.draw_rect(rect.grow(-(9.0 if big else 6.0)), Color(accent, 0.3 if big else 0.16), false, 1.5)
	if big:
		for c in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
			var r := 11.0
			var d := PackedVector2Array([c + Vector2(0.0, -r), c + Vector2(r, 0.0), c + Vector2(0.0, r), c + Vector2(-r, 0.0)])
			ci.draw_colored_polygon(d, accent)
			var loop := d.duplicate()
			loop.append(d[0])
			ci.draw_polyline(loop, INK, 3.0)


## Dikdörtgenin içine iki çapraz çizgi demeti (elmas ağı); tek çağrıda çizilir.
static func _draw_lattice(ci: CanvasItem, rect: Rect2, step: float, color: Color) -> void:
	var lines := PackedVector2Array()
	var c0 := rect.position.x + rect.position.y
	var n := int((rect.size.x + rect.size.y) / step) + 1
	for i in n:
		var c := c0 + step * float(i)
		var xa := maxf(rect.position.x, c - rect.end.y)
		var xb := minf(rect.end.x, c - rect.position.y)
		if xb > xa:
			lines.append(Vector2(xa, c - xa))
			lines.append(Vector2(xb, c - xb))
	var d0 := rect.position.x - rect.end.y
	for i in n:
		var c := d0 + step * float(i)
		var xa := maxf(rect.position.x, c + rect.position.y)
		var xb := minf(rect.end.x, c + rect.end.y)
		if xb > xa:
			lines.append(Vector2(xa, xa - c))
			lines.append(Vector2(xb, xb - c))
	if not lines.is_empty():
		ci.draw_multiline(lines, color, 1.5)


## Eğik sarı başlık şeridi (mürekkep yazı, sert gölge). `center`: şeridin ortası.
static func draw_ribbon(ci: CanvasItem, text: String, center: Vector2, size: int, fill: Color = GOLD) -> void:
	var w := width(text, size) + 64.0
	var h := float(size) * 1.3
	var sl := h * 0.32
	var pts := PackedVector2Array([
		center + Vector2(-w * 0.5 + sl, -h * 0.5), center + Vector2(w * 0.5 + sl, -h * 0.5),
		center + Vector2(w * 0.5 - sl, h * 0.5), center + Vector2(-w * 0.5 - sl, h * 0.5)])
	var sh := PackedVector2Array()
	for q in pts:
		sh.append(q + Vector2(5.0, 5.0))
	ci.draw_colored_polygon(sh, Color(0, 0, 0, 0.6))
	ci.draw_colored_polygon(pts, fill)
	ci.draw_colored_polygon(PackedVector2Array([pts[0], pts[1], pts[1].lerp(pts[2], 0.45), pts[0].lerp(pts[3], 0.45)]), Color(1, 1, 1, 0.22))
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, INK, 4.0)
	draw_centered(ci, text, center + Vector2(0.0, 1.0), size, INK, false)


## Soldan sabit, sağ kenarı eğik koyu levha (duraklat menüsü gibi yan menüler). Kenarda sarı şerit ve beyaz çizgi.
static func draw_side_slab(ci: CanvasItem, t: float, h: float, top_x: float, bot_x: float) -> void:
	var pulse := MenuUi.beat_pulse(t)
	var pts := PackedVector2Array([Vector2(-20.0, -20.0), Vector2(top_x, -20.0), Vector2(bot_x, h + 20.0), Vector2(-20.0, h + 20.0)])
	var sh := PackedVector2Array()
	for q in pts:
		sh.append(q + Vector2(16.0, 0.0))
	ci.draw_colored_polygon(sh, Color(0, 0, 0, 0.5))
	ci.draw_colored_polygon(pts, Color(0.035, 0.022, 0.075, 0.96))
	var gw := 14.0 + 4.0 * pulse
	ci.draw_colored_polygon(PackedVector2Array([Vector2(top_x - 30.0 - gw, -20.0), Vector2(top_x - 30.0, -20.0), Vector2(bot_x - 30.0, h + 20.0), Vector2(bot_x - 30.0 - gw, h + 20.0)]), Color(GOLD, 0.92))
	ci.draw_polyline(PackedVector2Array([pts[1], pts[2]]), Color.WHITE, 5.0)


## Büyük sol başlık + altında eğik sarı çizgi (yan menü ekranlarının başlığı).
static func draw_heading(ci: CanvasItem, text: String, left_center: Vector2, size: int) -> void:
	draw_left(ci, text, left_center, size, GOLD)
	var y := left_center.y + float(size) * 0.62
	var w := width(text, size) * 0.7 + 40.0
	var x := left_center.x
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 14.0, y), Vector2(x + w + 14.0, y), Vector2(x + w, y + 9.0), Vector2(x, y + 9.0)]), CREAM)


## Eğik (paralelogram) kart: sert gölge, mürekkep + krem kenar; odaktaysa mor dolgu ve sarı sol şerit.
static func draw_slab(ci: CanvasItem, rect: Rect2, focused: bool, accent: Color = GOLD, stripe: bool = false) -> void:
	var sl := 16.0
	var pts := PackedVector2Array([
		Vector2(rect.position.x + sl, rect.position.y), Vector2(rect.end.x + sl, rect.position.y),
		Vector2(rect.end.x - sl, rect.end.y), Vector2(rect.position.x - sl, rect.end.y)])
	var sh := PackedVector2Array()
	for q in pts:
		sh.append(q + Vector2(8.0, 8.0))
	ci.draw_colored_polygon(sh, Color(0, 0, 0, 0.6))
	ci.draw_colored_polygon(pts, Color(0.27, 0.1, 0.38, 0.97) if focused else Color(0.07, 0.05, 0.14, 0.95))
	if focused or stripe:
		ci.draw_colored_polygon(PackedVector2Array([pts[0], pts[0].lerp(pts[1], 0.012 + 12.0 / rect.size.x), pts[3].lerp(pts[2], 0.012 + 12.0 / rect.size.x), pts[3]]), accent)
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, INK, 7.0)
	ci.draw_polyline(loop, Color.WHITE if focused else Color(0.55, 0.5, 0.78), 3.0 if focused else 2.0)
