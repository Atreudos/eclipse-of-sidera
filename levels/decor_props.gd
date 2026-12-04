class_name DecorProps
extends RefCounted
## Oda eşyalarının ayrıntılı çizimleri (yer tutucu): vazo, küp, kafatası yığını, mantar, kazan, silah standı, sandık, altın yığını,
## sarkan zincir/kafes/fener. Her biri zemine gölge düşürür ve sol-üstten gelen ışığı taklit eden açık/koyu yüzler taşır.
## Çizim `RoomDecor` katmanının draw geri çağrısında yapılır; `lights` dizisine animasyonlu ışık noktaları eklenebilir.

const IRON := Color(0.14, 0.13, 0.16)
const WOOD := Color(0.26, 0.17, 0.11)


## Zemine yumuşak temas gölgesi (elips).
static func shadow(d: Node2D, x: float, fy: float, w: float, a: float = 0.4) -> void:
	for i in 3:
		var k := 1.0 - float(i) * 0.25
		var pts := PackedVector2Array()
		for j in 16:
			var t := TAU * float(j) / 16.0
			pts.append(Vector2(x + cos(t) * w * 0.5 * k, fy + 2.0 + sin(t) * 6.0 * k))
		d.draw_colored_polygon(pts, Color(0, 0, 0, a * 0.4))


## Profil (y oranı 0=taban .. 1=ağız, yarıçap oranı) -> simetrik gövde çokgeni.
static func _body(x: float, fy: float, h: float, w: float, prof: Array) -> Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for p in prof:
		var y := fy - h * float(p[0])
		var r := w * 0.5 * float(p[1]) * 2.0
		left.append(Vector2(x - r, y))
		right.append(Vector2(x + r, y))
	var poly := PackedVector2Array()
	poly.append_array(left)
	for i in range(right.size() - 1, -1, -1):
		poly.append(right[i])
	var shade := PackedVector2Array()
	for i in left.size():
		shade.append(Vector2(x + (left[i].x - x) * -0.15, left[i].y))
	for i in range(right.size() - 1, -1, -1):
		shade.append(right[i])
	return [poly, shade]


## Seramik kap: tür 0 amfora, 1 küp, 2 kısa urn. `c` gövde rengi, `band` süs şeridi rengi.
static func vase(d: Node2D, x: float, fy: float, kind: int, c: Color, band: Color, k: float = 1.0) -> void:
	var h := (92.0 if kind == 0 else (70.0 if kind == 1 else 52.0)) * k
	var w := (46.0 if kind == 0 else (58.0 if kind == 1 else 62.0)) * k
	var prof: Array
	match kind:
		0:
			prof = [[0.0, 0.14], [0.06, 0.2], [0.3, 0.46], [0.55, 0.5], [0.75, 0.3], [0.86, 0.14], [0.94, 0.14], [1.0, 0.24]]
		1:
			prof = [[0.0, 0.28], [0.12, 0.4], [0.45, 0.5], [0.78, 0.38], [0.9, 0.2], [1.0, 0.26]]
		_:
			prof = [[0.0, 0.3], [0.2, 0.42], [0.6, 0.5], [0.85, 0.44], [1.0, 0.5]]
	shadow(d, x, fy, w * 1.3)
	var parts := _body(x, fy, h, w, prof)
	d.draw_colored_polygon(parts[0], c)
	d.draw_colored_polygon(parts[1], c.darkened(0.28))
	d.draw_polyline(parts[0] + PackedVector2Array([parts[0][0]]), c.darkened(0.45), 1.6)
	# süs şeridi + üçgen desen
	var by := fy - h * 0.5
	var bw := w * 0.5 * (0.98 if kind != 0 else 0.92)
	d.draw_line(Vector2(x - bw, by), Vector2(x + bw, by), band, 3.0)
	d.draw_line(Vector2(x - bw * 0.95, by + 12.0 * k), Vector2(x + bw * 0.95, by + 12.0 * k), band.darkened(0.2), 2.0)
	for i in 5:
		var tx := x - bw * 0.8 + float(i) * bw * 0.4
		d.draw_colored_polygon(PackedVector2Array([Vector2(tx, by + 2.0), Vector2(tx + 6.0 * k, by + 11.0 * k), Vector2(tx - 6.0 * k, by + 11.0 * k)]), band.darkened(0.1))
	# kulplar (amfora)
	if kind == 0:
		for s in [-1.0, 1.0]:
			d.draw_arc(Vector2(x + s * w * 0.3, fy - h * 0.78), h * 0.14, -PI * 0.5 if s > 0 else PI * 0.5, PI * 0.5 if s > 0 else PI * 1.5, 10, c.darkened(0.25), 4.0 * k)
	# ağız halkası
	d.draw_rect(Rect2(x - w * 0.27, fy - h - 3.0 * k, w * 0.54, 5.0 * k), c.lightened(0.1))
	d.draw_rect(Rect2(x - w * 0.2, fy - h - 1.0 * k, w * 0.4, 3.0 * k), Color(0.02, 0.01, 0.02))
	# sol-üst parlama
	d.draw_line(Vector2(x - w * 0.3, fy - h * 0.7), Vector2(x - w * 0.36, fy - h * 0.35), Color(1, 1, 1, 0.22), 3.0 * k)
	d.draw_circle(Vector2(x - w * 0.28, fy - h * 0.8), 2.4 * k, Color(1, 1, 1, 0.3))


## Kafatası yığını + kemik.
static func skulls(d: Node2D, x: float, fy: float, rng: RandomNumberGenerator) -> void:
	shadow(d, x, fy, 96.0)
	var bone := Color(0.78, 0.74, 0.64)
	var spots := [Vector2(-22, -11), Vector2(2, -11), Vector2(26, -9), Vector2(-9, -30), Vector2(14, -29), Vector2(2, -48)]
	d.draw_line(Vector2(x - 54.0, fy - 3.0), Vector2(x + 58.0, fy - 5.0), bone.darkened(0.15), 6.0)
	for i in spots.size():
		var p := Vector2(x, fy) + (spots[i] as Vector2)
		var s := 1.0 - 0.06 * float(i)
		d.draw_circle(p, 12.0 * s, bone.darkened(0.04 * float(i % 3)))
		d.draw_rect(Rect2(p.x - 7.0 * s, p.y + 5.0 * s, 14.0 * s, 8.0 * s), bone.darkened(0.12))
		d.draw_circle(p + Vector2(-4.5, 0.0) * s, 3.4 * s, Color(0.03, 0.02, 0.03))
		d.draw_circle(p + Vector2(4.5, 0.0) * s, 3.4 * s, Color(0.03, 0.02, 0.03))
		d.draw_colored_polygon(PackedVector2Array([p + Vector2(0, 3) * s, p + Vector2(-2, 7) * s, p + Vector2(2, 7) * s]), Color(0.05, 0.04, 0.05))
		for t in 3:
			d.draw_line(p + Vector2(-4.0 + float(t) * 4.0, 8.0) * s, p + Vector2(-4.0 + float(t) * 4.0, 12.0) * s, Color(0.1, 0.09, 0.1), 1.0)
		d.draw_arc(p, 12.0 * s, PI * 1.05, PI * 1.55, 8, Color(1, 1, 1, 0.3), 2.0)


## Parlayan mantarlar (mahzen). Mavi-yeşil ışık noktası döndürür (RoomDecor ışık listesi için pozisyon).
static func mushrooms(d: Node2D, x: float, fy: float, rng: RandomNumberGenerator, lights: Array) -> void:
	shadow(d, x, fy, 80.0, 0.3)
	var n := 5
	for i in n:
		var mx := x - 34.0 + float(i) * 17.0 + rng.randf_range(-4.0, 4.0)
		var mh := rng.randf_range(14.0, 40.0)
		var cr := rng.randf_range(8.0, 16.0)
		d.draw_line(Vector2(mx, fy), Vector2(mx + rng.randf_range(-3.0, 3.0), fy - mh), Color(0.62, 0.7, 0.72), 4.0)
		var capc := Color(0.25, 0.75, 0.85).lerp(Color(0.5, 0.45, 0.95), rng.randf())
		d.draw_colored_polygon(PackedVector2Array([Vector2(mx - cr, fy - mh), Vector2(mx - cr * 0.7, fy - mh - cr * 0.7), Vector2(mx, fy - mh - cr), Vector2(mx + cr * 0.7, fy - mh - cr * 0.7), Vector2(mx + cr, fy - mh)]), capc.darkened(0.2))
		d.draw_circle(Vector2(mx - cr * 0.3, fy - mh - cr * 0.5), 2.0, Color(1, 1, 1, 0.7))
		d.draw_circle(Vector2(mx + cr * 0.35, fy - mh - cr * 0.3), 1.5, Color(1, 1, 1, 0.6))
	lights.append({"pos": Vector2(x, fy - 34.0), "kind": "glow", "col": Color(0.35, 0.85, 1.0), "phase": rng.randf() * 6.28, "size": 1.0})


## Demir kazan: üç ayak, kaynayan yeşil sıvı.
static func cauldron(d: Node2D, x: float, fy: float, rng: RandomNumberGenerator, lights: Array) -> void:
	shadow(d, x, fy, 100.0)
	for s in [-1.0, 0.0, 1.0]:
		d.draw_line(Vector2(x + s * 26.0, fy - 14.0), Vector2(x + s * 34.0, fy), IRON.lightened(0.05), 6.0)
	var bowl := PackedVector2Array()
	for j in 13:
		var a := PI * float(j) / 12.0
		bowl.append(Vector2(x + cos(a) * 44.0, fy - 52.0 + sin(a) * 38.0))
	d.draw_colored_polygon(bowl, IRON.lightened(0.04))
	d.draw_arc(Vector2(x, fy - 52.0), 44.0, 0.0, PI, 16, IRON.lightened(0.25), 2.0)
	d.draw_rect(Rect2(x - 48.0, fy - 58.0, 96.0, 9.0), IRON.lightened(0.12))
	d.draw_rect(Rect2(x - 40.0, fy - 56.0, 80.0, 5.0), Color(0.3, 0.9, 0.35))
	for i in 4:
		d.draw_circle(Vector2(x - 26.0 + float(i) * 17.0, fy - 62.0 - float((i * 5) % 3) * 3.0), 4.0 + float(i % 2) * 2.0, Color(0.5, 1.0, 0.5, 0.75))
	lights.append({"pos": Vector2(x, fy - 64.0), "kind": "glow", "col": Color(0.3, 1.0, 0.4), "phase": rng.randf() * 6.28, "size": 1.1})


## Silah standı: kalkan, mızrak, balta.
static func weapon_stand(d: Node2D, x: float, fy: float) -> void:
	shadow(d, x, fy, 110.0)
	d.draw_rect(Rect2(x - 52.0, fy - 12.0, 104.0, 12.0), WOOD)
	d.draw_rect(Rect2(x - 52.0, fy - 12.0, 104.0, 3.0), WOOD.lightened(0.15))
	d.draw_rect(Rect2(x - 50.0, fy - 140.0, 7.0, 130.0), WOOD)
	d.draw_rect(Rect2(x + 43.0, fy - 140.0, 7.0, 130.0), WOOD)
	d.draw_rect(Rect2(x - 50.0, fy - 100.0, 100.0, 7.0), WOOD.lightened(0.08))
	var steel := Color(0.58, 0.6, 0.66)
	# mızraklar
	for i in 2:
		var sx := x - 28.0 + float(i) * 20.0
		d.draw_line(Vector2(sx, fy - 12.0), Vector2(sx + 6.0, fy - 150.0), WOOD.lightened(0.1), 4.0)
		d.draw_colored_polygon(PackedVector2Array([Vector2(sx + 6.0, fy - 176.0), Vector2(sx + 11.0, fy - 148.0), Vector2(sx + 1.0, fy - 148.0)]), steel)
	# balta
	d.draw_line(Vector2(x + 22.0, fy - 12.0), Vector2(x + 24.0, fy - 120.0), WOOD.lightened(0.1), 4.0)
	d.draw_colored_polygon(PackedVector2Array([Vector2(x + 24.0, fy - 124.0), Vector2(x + 44.0, fy - 134.0), Vector2(x + 42.0, fy - 100.0), Vector2(x + 24.0, fy - 108.0)]), steel.darkened(0.1))
	# kalkan
	var sc := Vector2(x, fy - 64.0)
	d.draw_circle(sc, 24.0, Color(0.38, 0.12, 0.12))
	d.draw_arc(sc, 24.0, 0.0, TAU, 24, Color(0.62, 0.52, 0.3), 3.0)
	d.draw_circle(sc, 7.0, steel)
	d.draw_line(sc + Vector2(-24, 0), sc + Vector2(24, 0), Color(0.62, 0.52, 0.3, 0.7), 2.0)
	d.draw_arc(sc, 24.0, PI * 1.05, PI * 1.5, 8, Color(1, 1, 1, 0.25), 2.0)


## Süs sandık (dekor): demir kuşaklı, kilitli, kapak aralık, içeriden altın parıltısı.
static func chest(d: Node2D, x: float, fy: float, rng: RandomNumberGenerator, lights: Array, open: bool = false) -> void:
	shadow(d, x, fy, 110.0)
	var w := 84.0
	var h := 46.0
	var wood := Color(0.42, 0.26, 0.13)
	d.draw_rect(Rect2(x - w * 0.5, fy - h, w, h), wood.darkened(0.15))
	for i in 4:
		d.draw_line(Vector2(x - w * 0.5, fy - h + 11.0 * float(i) + 5.0), Vector2(x + w * 0.5, fy - h + 11.0 * float(i) + 5.0), wood.darkened(0.4), 1.0)
	# kapak (kavisli)
	var lid := PackedVector2Array()
	for j in 11:
		var a := PI + PI * float(j) / 10.0
		lid.append(Vector2(x + cos(a) * w * 0.5, fy - h + sin(a) * 22.0))
	var lift := -8.0 if open else 0.0
	var lidp := PackedVector2Array()
	for p in lid:
		lidp.append(p + Vector2(0.0, lift))
	d.draw_colored_polygon(lidp, wood)
	d.draw_polyline(lidp, wood.lightened(0.2), 2.0)
	if open:
		d.draw_rect(Rect2(x - w * 0.45, fy - h - 2.0, w * 0.9, 8.0), Color(1.0, 0.8, 0.3, 0.9))
	var iron := Color(0.2, 0.19, 0.22)
	for bx in [-0.34, 0.34]:
		d.draw_rect(Rect2(x + bx * w - 4.0, fy - h - 20.0 + lift * 0.5, 8.0, h + 20.0), iron)
	d.draw_rect(Rect2(x - w * 0.5, fy - h - 2.0, w, 5.0), iron)
	d.draw_rect(Rect2(x - 7.0, fy - h - 4.0, 14.0, 16.0), Color(0.7, 0.58, 0.28))
	d.draw_circle(Vector2(x, fy - h + 4.0), 2.2, Color(0.1, 0.08, 0.05))
	for cx in [-0.48, 0.48]:
		d.draw_circle(Vector2(x + cx * w, fy - h + 4.0), 2.2, Color(0.55, 0.52, 0.5))
	lights.append({"pos": Vector2(x, fy - h - 8.0), "kind": "glow", "col": Color(1.0, 0.8, 0.35), "phase": rng.randf() * 6.28, "size": 0.7})


## Altın yığını: yığın + paralar + parıltı.
static func coin_pile(d: Node2D, x: float, fy: float, rng: RandomNumberGenerator, lights: Array) -> void:
	shadow(d, x, fy, 100.0)
	var gold := Color(0.9, 0.7, 0.22)
	var mound := PackedVector2Array([Vector2(x - 46.0, fy), Vector2(x - 34.0, fy - 14.0), Vector2(x - 14.0, fy - 26.0), Vector2(x + 6.0, fy - 32.0), Vector2(x + 28.0, fy - 22.0), Vector2(x + 44.0, fy - 8.0), Vector2(x + 50.0, fy)])
	d.draw_colored_polygon(mound, gold.darkened(0.25))
	for i in 18:
		var cx := x + rng.randf_range(-38.0, 42.0)
		var cy := fy - rng.randf_range(2.0, 28.0) * (1.0 - absf(cx - x) / 60.0)
		d.draw_circle(Vector2(cx, cy), 4.6, gold.darkened(rng.randf_range(0.0, 0.3)))
		d.draw_arc(Vector2(cx, cy), 4.6, PI, PI * 1.8, 6, Color(1, 0.95, 0.6, 0.8), 1.2)
	d.draw_circle(Vector2(x + 4.0, fy - 32.0), 3.0, Color(1, 1, 0.8))
	lights.append({"pos": Vector2(x, fy - 22.0), "kind": "glow", "col": Color(1.0, 0.82, 0.35), "phase": rng.randf() * 6.28, "size": 0.8})


## Tavandan sarkan zincirler (bilezikli).
static func chains(d: Node2D, x: float, rng: RandomNumberGenerator, length: float) -> void:
	var n := int(length / 11.0)
	var sway := rng.randf_range(-6.0, 6.0)
	for i in n:
		var t := float(i) / float(maxi(n, 1))
		var px := x + sway * t * t
		var py := 4.0 + float(i) * 11.0
		d.draw_arc(Vector2(px, py), 5.0, 0.0, TAU, 8, IRON.lightened(0.12 + 0.1 * float(i % 2)), 2.2)
	var ex := x + sway
	var ey := 4.0 + float(n) * 11.0
	d.draw_arc(Vector2(ex, ey + 6.0), 9.0, 0.2, PI - 0.2, 10, IRON.lightened(0.2), 3.0)
	if rng.randf() < 0.6:
		d.draw_arc(Vector2(ex + 16.0, ey + 6.0), 9.0, 0.2, PI - 0.2, 10, IRON.lightened(0.2), 3.0)


## Sarkan fener (zincirli, içinde alev): mum ışığı noktası ekler.
static func hanging_lantern(d: Node2D, x: float, y: float, rng: RandomNumberGenerator, lights: Array) -> void:
	d.draw_line(Vector2(x, 0.0), Vector2(x, y - 26.0), IRON.lightened(0.15), 2.5)
	var cage := PackedVector2Array([Vector2(x - 11.0, y - 22.0), Vector2(x + 11.0, y - 22.0), Vector2(x + 15.0, y + 14.0), Vector2(x - 15.0, y + 14.0)])
	d.draw_colored_polygon(cage, Color(0.12, 0.08, 0.05))
	d.draw_polyline(cage + PackedVector2Array([cage[0]]), IRON.lightened(0.25), 2.2)
	d.draw_line(Vector2(x, y - 22.0), Vector2(x, y + 14.0), IRON.lightened(0.2), 1.5)
	d.draw_colored_polygon(PackedVector2Array([Vector2(x - 12.0, y - 22.0), Vector2(x, y - 34.0), Vector2(x + 12.0, y - 22.0)]), IRON.lightened(0.1))
	d.draw_circle(Vector2(x, y - 26.0), 3.0, IRON.lightened(0.3))
	lights.append({"pos": Vector2(x, y + 8.0), "kind": "candle", "phase": rng.randf() * 6.28, "size": 1.0})


## Sarkan kafes (içinde iskelet): tavandan zincirle.
static func hanging_cage(d: Node2D, x: float, y: float, rng: RandomNumberGenerator) -> void:
	d.draw_line(Vector2(x, 0.0), Vector2(x, y - 62.0), IRON.lightened(0.15), 3.0)
	var w := 46.0
	var cage := PackedVector2Array([Vector2(x - w * 0.5, y - 56.0), Vector2(x + w * 0.5, y - 56.0), Vector2(x + w * 0.62, y + 40.0), Vector2(x - w * 0.62, y + 40.0)])
	d.draw_colored_polygon(cage, Color(0.05, 0.04, 0.06, 0.8))
	d.draw_circle(Vector2(x, y - 14.0), 9.0, Color(0.72, 0.68, 0.6))
	d.draw_line(Vector2(x, y - 5.0), Vector2(x, y + 22.0), Color(0.7, 0.66, 0.58), 4.0)
	d.draw_line(Vector2(x - 14.0, y + 2.0), Vector2(x + 14.0, y + 2.0), Color(0.7, 0.66, 0.58), 3.0)
	for i in 5:
		var bx := x - w * 0.5 + float(i) * w * 0.25
		d.draw_line(Vector2(bx, y - 56.0), Vector2(bx + (float(i) - 2.0) * 3.0, y + 40.0), IRON.lightened(0.22), 2.5)
	d.draw_arc(Vector2(x, y - 6.0), w * 0.56, 0.0, TAU, 16, IRON.lightened(0.18), 2.2)
	d.draw_arc(Vector2(x, y + 40.0), w * 0.62, PI, TAU, 12, IRON.lightened(0.18), 2.5)
