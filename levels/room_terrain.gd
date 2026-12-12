class_name RoomTerrain
extends Node2D
## Kabartmalı zeminin görünümü (çarpışma `Room._build_solids`'te). Yüzey çizgisini (`RoomLayouts.ground_polyline`) izleyen taş levha
## katmanları, derin kaya dolgusu ve temaya göre yüzey süsleri çizer. Dekorun önünde (z -2), eşya ve karakterlerin arkasındadır.
## Çizimler (çizim dosyaları gelene kadar) koddan; yerine sprite gelirse bu düğüm gizlenebilir.

## Levha katmanlarının kalınlıkları (yüzeyden aşağı). Sonrası tek parça derin dolgu.
const BANDS := [34.0, 30.0, 32.0, 36.0]
const STEP := 12.0

var width := 1600.0
var layout_id := ""
var palette: Dictionary = {}
var theme_index := 0
var seed_value := 1

var _rng := RandomNumberGenerator.new()
var _surf := PackedVector2Array()


func build() -> void:
	z_index = -2
	if RoomLayouts.has_relief(layout_id):
		_surf = RoomLayouts.ground_polyline(layout_id, STEP)
	queue_redraw()


func _pal(key: String, fallback := Color(0.15, 0.13, 0.18)) -> Color:
	return palette.get(key, fallback)


## Yüzey çizgisini `d` px aşağı kaydırılmış hali.
func _offset(d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in _surf:
		out.append(Vector2(p.x, p.y + d))
	return out


func _band(d0: float, d1: float, color: Color) -> void:
	var poly := _offset(d0)
	var low := _offset(d1)
	low.reverse()
	poly.append_array(low)
	draw_colored_polygon(poly, color)


func _draw() -> void:
	_rng.seed = seed_value
	if not _surf.is_empty():
		_draw_ground()
	if RoomLayouts.has_ceiling(layout_id):
		_draw_ceiling()


func _draw_ground() -> void:
	var floor_c := _pal("floor").lightened(0.05)
	var edge := _pal("edge", Color(0.95, 0.78, 0.3, 0.8))
	var bottom := RoomLayouts.CAMERA_HEIGHT + 80.0

	# Derin dolgu: son levha katmanının altı tek parça koyu kaya.
	var total := 0.0
	for b in BANDS:
		total += float(b)
	var deep := _offset(total)
	deep.append(Vector2(_surf[_surf.size() - 1].x, bottom))
	deep.append(Vector2(_surf[0].x, bottom))
	draw_colored_polygon(deep, floor_c.darkened(0.62))

	# Levha katmanları (yukarıdan aşağı koyulaşır); her katmanda dikey derz çizgileri.
	var d := 0.0
	for row in BANDS.size():
		var h: float = BANDS[row]
		var dark := 0.1 + float(row) * 0.11
		_band(d, d + h, floor_c.darkened(dark))
		# Katman altı gölge çizgisi, üstü hafif ışık
		draw_polyline(_offset(d + h - 1.0), Color(0, 0, 0, 0.38), 2.0)
		if row == 0:
			draw_polyline(_offset(d + 2.0), floor_c.lightened(0.18), 1.5)
		var slab_w := 150.0 - float(row) * 14.0
		var x := -(slab_w * 0.5 if row % 2 == 1 else 0.0) + _rng.randf_range(0.0, 20.0)
		while x < width:
			if x > 0.0:
				var gy := RoomLayouts.ground_y(layout_id, x)
				draw_line(Vector2(x, gy + d + 1.0), Vector2(x, gy + d + h - 1.0), Color(0, 0, 0, 0.3), 1.5)
				# Taş yüzeyinde ufak çizik
				if _rng.randf() < 0.35:
					var sx := x + _rng.randf_range(10.0, slab_w - 10.0)
					var sy := RoomLayouts.ground_y(layout_id, sx) + d + _rng.randf_range(6.0, h - 6.0)
					draw_line(Vector2(sx, sy), Vector2(sx + _rng.randf_range(8.0, 20.0), sy), floor_c.darkened(dark + 0.2), 1.5)
			x += slab_w
		d += h

	# Yüzey kenarı: ince gölge + vurgu rengi çizgi
	draw_polyline(_offset(3.0), Color(0, 0, 0, 0.4), 4.0)
	draw_polyline(_surf, edge, 3.0)

	_surface_details()
	_deep_details(total)


## Yüzeyde yükselen süsler: taş kırıntıları (hepsi) ve temaya özel (yosun, kitap, kızıl çatlak, kristal, kıymık).
func _surface_details() -> void:
	var x := 40.0
	while x < width - 40.0:
		x += _rng.randf_range(70.0, 150.0)
		if x >= width - 40.0:
			break
		var gy := RoomLayouts.ground_y(layout_id, x)
		var steep := RoomLayouts.slope_at(layout_id, x) > 0.35
		var r := _rng.randf()
		match theme_index:
			0:  # mahzen: yosun öbeği + taş
				if r < 0.45:
					_moss(x, gy)
				elif r < 0.8:
					_pebbles(x, gy)
			1:  # arşiv: kitap yığını + kırıntı
				if r < 0.35 and not steep:
					_books(x, gy)
				elif r < 0.75:
					_pebbles(x, gy)
			2:  # dökümhane: cüruf + parlak çatlak
				if r < 0.4:
					_pebbles(x, gy)
				elif r < 0.65:
					_ember(x, gy)
			3:  # gözlemevi: kristal sivrileri
				if r < 0.5:
					_crystals(x, gy)
				elif r < 0.75:
					_pebbles(x, gy)
			_:  # tutulma: soluk kıymıklar
				if r < 0.5:
					_shards(x, gy)
				elif r < 0.75:
					_pebbles(x, gy)


func _pebbles(x: float, gy: float) -> void:
	var c := _pal("floor").lightened(0.12)
	for j in 3:
		var px := x + float(j) * 9.0 - 9.0 + _rng.randf_range(-3.0, 3.0)
		var py := RoomLayouts.ground_y(layout_id, px)
		var s := _rng.randf_range(3.0, 7.0)
		draw_colored_polygon(PackedVector2Array([Vector2(px, py + 1.0), Vector2(px + s, py + 1.0), Vector2(px + s * 0.7, py - s * 0.8), Vector2(px + s * 0.15, py - s * 0.7)]), c.darkened(_rng.randf_range(0.0, 0.35)))


func _moss(x: float, gy: float) -> void:
	var c := Color(0.2, 0.38, 0.22, 0.85)
	var w := _rng.randf_range(34.0, 70.0)
	for j in 6:
		var px := x - w * 0.5 + w * float(j) / 5.0
		var py := RoomLayouts.ground_y(layout_id, px)
		var hh := _rng.randf_range(3.0, 7.0)
		draw_circle(Vector2(px, py - hh * 0.4), hh, c.darkened(_rng.randf_range(0.0, 0.3)))


func _books(x: float, gy: float) -> void:
	var cols := [Color(0.5, 0.2, 0.18), Color(0.22, 0.3, 0.5), Color(0.5, 0.4, 0.2), Color(0.25, 0.4, 0.3)]
	var y := gy
	for j in 3:
		var bw := _rng.randf_range(24.0, 40.0)
		var c: Color = cols[_rng.randi() % cols.size()]
		draw_rect(Rect2(x - bw * 0.5 + _rng.randf_range(-3.0, 3.0), y - 7.0, bw, 7.0), c)
		draw_rect(Rect2(x - bw * 0.5, y - 7.0, bw, 1.5), c.lightened(0.25))
		y -= 7.0


func _ember(x: float, gy: float) -> void:
	var c := Color(1.0, 0.5, 0.18, 0.9)
	var pts := PackedVector2Array()
	var px := x
	for j in 4:
		pts.append(Vector2(px, RoomLayouts.ground_y(layout_id, px) + 3.0 + float(j) * 3.0))
		px += _rng.randf_range(6.0, 14.0)
	draw_polyline(pts, Color(1.0, 0.35, 0.1, 0.35), 5.0)
	draw_polyline(pts, c, 2.0)


func _crystals(x: float, gy: float) -> void:
	var c := Color(0.5, 0.85, 1.0, 0.9)
	for j in 3:
		var px := x + float(j) * 10.0 - 10.0
		var py := RoomLayouts.ground_y(layout_id, px)
		var hh := _rng.randf_range(12.0, 28.0)
		draw_colored_polygon(PackedVector2Array([Vector2(px - 4.0, py + 1.0), Vector2(px + 4.0, py + 1.0), Vector2(px + 1.0, py - hh)]), c.darkened(_rng.randf_range(0.0, 0.35)))
		draw_line(Vector2(px, py), Vector2(px + 1.0, py - hh * 0.8), Color(1, 1, 1, 0.5), 1.0)


func _shards(x: float, gy: float) -> void:
	var c := Color(1.0, 0.94, 0.72, 0.8)
	for j in 2:
		var px := x + float(j) * 12.0
		var py := RoomLayouts.ground_y(layout_id, px)
		var hh := _rng.randf_range(8.0, 20.0)
		var lean := _rng.randf_range(-6.0, 6.0)
		draw_colored_polygon(PackedVector2Array([Vector2(px - 3.0, py + 1.0), Vector2(px + 3.0, py + 1.0), Vector2(px + lean, py - hh)]), c.darkened(_rng.randf_range(0.2, 0.5)))


## Derin kayada çatlaklar (temaya göre kızıl ya da koyu).
func _deep_details(total: float) -> void:
	var n := int(width / 260.0)
	for i in n:
		var cx := _rng.randf_range(60.0, width - 60.0)
		var gy := RoomLayouts.ground_y(layout_id, cx)
		var p := Vector2(cx, gy + total + _rng.randf_range(6.0, 30.0))
		var pts := PackedVector2Array()
		for k in 5:
			pts.append(p)
			p += Vector2(_rng.randf_range(-22.0, 22.0), _rng.randf_range(10.0, 26.0))
		if theme_index == 2:
			draw_polyline(pts, Color(1.0, 0.4, 0.12, 0.25), 5.0)
			draw_polyline(pts, Color(1.0, 0.55, 0.2, 0.7), 1.8)
		else:
			draw_polyline(pts, Color(0, 0, 0, 0.55), 2.0)


## Tavan kütlesi (kemer, sarkıt): alt yüzey çizgisini izleyen taş katmanlar (yukarı doğru koyulaşır), kenarda ışık ve sarkıtlar.
func _draw_ceiling() -> void:
	var c_surf := RoomLayouts.ceiling_polyline(layout_id, STEP)
	var stone := _pal("pillar").lightened(0.16)
	var top := -100.0
	var body := PackedVector2Array(c_surf)
	body.append(Vector2(c_surf[c_surf.size() - 1].x, top))
	body.append(Vector2(c_surf[0].x, top))
	draw_colored_polygon(body, stone.darkened(0.55))
	var rows := [30.0, 32.0, 36.0]
	var d := 0.0
	for row in rows.size():
		var h: float = rows[row]
		var up0 := PackedVector2Array()
		var up1 := PackedVector2Array()
		for p in c_surf:
			up0.append(Vector2(p.x, p.y - d))
			up1.append(Vector2(p.x, p.y - d - h))
		up1.reverse()
		up0.append_array(up1)
		draw_colored_polygon(up0, stone.darkened(0.04 + float(row) * 0.14))
		# Dikey derzler (yalnız görünen kısımda)
		var slab_w := 130.0 - float(row) * 12.0
		var x := -(slab_w * 0.5 if row % 2 == 1 else 0.0) + _rng.randf_range(0.0, 20.0)
		while x < width:
			var cy := RoomLayouts.ceiling_y(layout_id, x)
			if x > 0.0 and cy > 4.0:
				draw_line(Vector2(x, cy - d), Vector2(x, cy - d - h), Color(0, 0, 0, 0.32), 1.5)
			x += slab_w
		d += h
	# Alt kenar: gölge + ışık (yalnız kütlenin göründüğü yerlerde)
	for i in c_surf.size() - 1:
		var a := c_surf[i]
		var b := c_surf[i + 1]
		if maxf(a.y, b.y) > 1.5:
			draw_line(a + Vector2(0.0, 3.0), b + Vector2(0.0, 3.0), Color(0, 0, 0, 0.35), 3.0)
			draw_line(a, b, stone.lightened(0.28), 3.0)
	# Sarkıtlar
	var sx := 60.0
	while sx < width - 60.0:
		sx += _rng.randf_range(55.0, 130.0)
		var cy2 := RoomLayouts.ceiling_y(layout_id, sx)
		if cy2 < 25.0 or sx >= width - 60.0:
			continue
		var len := _rng.randf_range(12.0, 18.0) + cy2 * _rng.randf_range(0.12, 0.28)
		var wd := _rng.randf_range(9.0, 17.0)
		var lean := _rng.randf_range(-3.0, 3.0)
		var tone := stone.darkened(_rng.randf_range(0.0, 0.3))
		draw_colored_polygon(PackedVector2Array([Vector2(sx - wd * 0.5, cy2 - 1.0), Vector2(sx + wd * 0.5, cy2 - 1.0), Vector2(sx + lean, cy2 + len)]), tone)
		draw_line(Vector2(sx - wd * 0.5, cy2), Vector2(sx + lean, cy2 + len), stone.lightened(0.2), 1.2)
