class_name RoomDecor
extends Node2D
## Zindan odası görünümü: taş duvar, sütunlar ve kemerli girintiler (pencere, niş, pano, raf, ocak...), tavan kirişleri, döşeme taşları,
## kapı çerçeveleri, meşaleler, zemindeki eşyalar ve platformların "yapı" olarak çizimi (taş sütunlu galeri, kaide, basamak bloğu).
## Hepsi koddan çizilen yer tutucudur; sabit katman bir kez çizilir, yalnız ışıklar (meşale, ocak, mum) titrer.
##
## Katmanlar (z): arka duvar -10, duvar süsleri/ışık huzmeleri -9, platform yapıları -4, yer eşyaları -5, ışıklar -3.
## `build()` çağrılır, sonra odaya eklenir. Aynı tohum aynı görünüm verir (oda numarasından gelen rng).

const BRICK_W := 68.0
const BRICK_H := 34.0
const CEIL_H := 54.0
const COL_W := 50.0
const COL_SPACING := 540.0
const MODE_DUNGEON := "dungeon"
const MODE_HOUSE := "house"
const MODE_CORRIDOR := "corridor"

## Koridorlarda kemerli girinti türleri (tema sırasına göre havuz).
const BAYS := {
	0: ["niche", "grate", "banner", "plain", "niche"],
	1: ["shelves", "window", "shelves", "banner", "shelves"],
	2: ["furnace", "pipes", "banner", "furnace", "plain"],
	3: ["starwin", "ring", "banner", "starwin", "niche"],
	4: ["ring", "crack", "window", "crack", "plain"],
}
## Zemindeki eşyalar (tema başına havuz).
const FURNITURE := {
	0: ["crates", "barrels", "rack", "sacks", "vases", "skulls", "mushrooms", "chest", "barrels", "crates", "weapons", "vases", "bones", "coins"],
	1: ["bookcase", "desk", "books", "globe", "vases", "bookcase", "candles", "chest", "vases", "skulls"],
	2: ["anvil", "ingots", "barrels", "brazier", "rack", "cauldron", "weapons", "anvil", "coins", "vases", "chest"],
	3: ["telescope", "starchart", "orrery", "brazier", "vases", "desk", "telescope", "chest", "mushrooms", "books"],
	4: ["statue", "rubble", "candles", "vases", "statue", "skulls", "weapons", "rubble", "chest"],
}

var width := 1600.0
var palette: Dictionary = {}
var theme_index := 0
var floor_no := 1
var mode := MODE_DUNGEON
var layout_id := ""
## Platform dikdörtgenleri (oda yerel koordinatı, yüzey = position.y).
var platforms: Array = []
## Yer eşyası koymamak için kaçınılacak x aralıkları ([x0, x1] çiftleri): doğma noktaları, kapılar, dükkân.
var keep_clear: Array = []
var seed_value := 1
## Zemine eşya konsun mu (savaş odalarında evet; bulmaca odalarında kapalı: bulmaca parçaları öne çıksın).
var furnish := true

var _rng := RandomNumberGenerator.new()
var _lights: Array = []  # {pos: Vector2, kind: String, phase: float, size: float}
var _glow: Node2D
var _layers: Dictionary = {}


func build() -> void:
	_rng.seed = seed_value
	_lights.clear()
	for n in get_children():
		n.queue_free()
	_layers.clear()
	for spec in [["back", -10], ["wall", -9], ["furn", -5], ["plat", -4]]:
		var d := Node2D.new()
		d.name = "L_" + str(spec[0])
		d.z_index = int(spec[1])
		d.draw.connect(_draw_layer.bind(d, str(spec[0])))
		add_child(d)
		_layers[str(spec[0])] = d
		d.queue_redraw()
	_glow = DecorGlow.new()
	_glow.name = "Glow"
	_glow.z_index = -3
	(_glow as DecorGlow).decor = self
	add_child(_glow)


## Işık noktaları (animasyonlu): meşale, ocak, mum, mangal.
func lights() -> Array:
	return _lights


func _draw_layer(d: Node2D, which: String) -> void:
	# Her katman aynı rng akışını yeniden üretsin diye tohum sabit.
	_rng.seed = seed_value * 31 + hash(which)
	match which:
		"back":
			_lights.clear()
			if mode == MODE_HOUSE:
				_house_back(d)
			else:
				_wall_bricks(d)
				if not RoomLayouts.has_relief(layout_id):
					_floor_tiles(d)
		"wall":
			if mode == MODE_HOUSE:
				_house_wall(d)
			else:
				_wall_decor(d)
		"furn":
			if mode == MODE_HOUSE:
				_house_floor_items(d)
			else:
				if furnish:
					_floor_furniture(d)
				_floor_scatter(d)
		"plat":
			for r in platforms:
				_platform_structure(d, r as Rect2)


# ---------------------------------------------------------------- renk yardımcıları

func _pal(key: String, fallback := Color(0.1, 0.1, 0.12)) -> Color:
	return palette.get(key, fallback)


func _stone(l: float = 0.0) -> Color:
	var base := _pal("pillar").lightened(0.16)
	return base.lightened(l) if l >= 0.0 else base.darkened(-l)


func _accent(a: float = 1.0) -> Color:
	return Color(_pal("accent"), a)


func _vary(c: Color, amt: float) -> Color:
	var k := 1.0 + _rng.randf_range(-amt, amt)
	return Color(clampf(c.r * k, 0.0, 1.0), clampf(c.g * k, 0.0, 1.0), clampf(c.b * k, 0.0, 1.0), c.a)


# ---------------------------------------------------------------- duvar + zemin

func _wall_bricks(d: Node2D) -> void:
	var h := RoomLayouts.CAMERA_HEIGHT
	d.draw_rect(Rect2(0.0, 0.0, width, h), _pal("wall").darkened(0.4))
	var base := _pal("wall").lightened(0.13)
	var mortar := _pal("wall").darkened(0.5)
	var low_y := RoomLayouts.FLOOR_Y - minf(RoomLayouts.relief_range(layout_id).x, 0.0)
	var rows := int(low_y / BRICK_H) + 1
	for r in rows:
		var y := float(r) * BRICK_H
		var off := -BRICK_W * 0.5 if r % 2 == 1 else 0.0
		var x := off
		while x < width:
			var bw := BRICK_W + _rng.randf_range(-6.0, 6.0)
			var c := _vary(base, 0.16)
			var rect := Rect2(x + 1.5, y + 1.5, bw - 3.0, BRICK_H - 3.0)
			d.draw_rect(Rect2(x, y, bw, BRICK_H), mortar)
			d.draw_rect(rect, c)
			d.draw_line(rect.position, rect.position + Vector2(rect.size.x, 0.0), c.lightened(0.18), 1.0)
			d.draw_line(rect.position + Vector2(0.0, rect.size.y), rect.end, c.darkened(0.3), 1.0)
			if _rng.randf() < 0.06:
				d.draw_line(rect.position + Vector2(rect.size.x * 0.3, 2.0), rect.position + Vector2(rect.size.x * 0.5, rect.size.y - 2.0), mortar, 1.0)
			x += bw
	# Zeminin altı: zindan toprağı/kaya
	d.draw_rect(Rect2(0.0, low_y, width, h - low_y), _pal("floor").darkened(0.5))
	# Köşe ve üst karartma: duvarın derinliği
	for i in 8:
		var a := 0.5 * (1.0 - float(i) / 8.0)
		d.draw_rect(Rect2(0.0, float(i) * 22.0, width, 22.0), Color(0, 0, 0, a * 0.75))
	for i in 7:
		var a2 := 0.45 * (1.0 - float(i) / 7.0)
		d.draw_rect(Rect2(float(i) * 26.0, 0.0, 26.0, RoomLayouts.FLOOR_Y), Color(0, 0, 0, a2))
		d.draw_rect(Rect2(width - float(i + 1) * 26.0, 0.0, 26.0, RoomLayouts.FLOOR_Y), Color(0, 0, 0, a2))
	# Zemine yakın hafif aydınlık (yerden yansıyan ışık)
	for i in 5:
		d.draw_rect(Rect2(0.0, RoomLayouts.FLOOR_Y - 8.0 - float(i) * 12.0, width, 12.0), Color(_accent().r, _accent().g, _accent().b, 0.012 * float(5 - i)))


## Döşeme: yan yana dikdörtgen taş levhalar; aşağı doğru sıralar küçülüp kararır, derinlik hissi verir.
func _floor_tiles(d: Node2D) -> void:
	var fy := RoomLayouts.FLOOR_Y
	var depth := RoomLayouts.CAMERA_HEIGHT - fy
	var base: Color = _pal("floor").lightened(0.05)
	var edge: Color = _pal("edge")
	var y := fy
	var row := 0
	var step := 34.0
	while y < fy + depth:
		var dark := clampf(float(row) * 0.08, 0.0, 0.7)
		var rh := minf(step, fy + depth - y)
		var slab_w := 150.0 - float(row) * 6.0
		var off := 0.0 if row % 2 == 0 else slab_w * 0.5
		var x := -off
		d.draw_rect(Rect2(0.0, y, width, rh), base.darkened(dark + 0.1))
		while x < width:
			var c := _vary(base.darkened(dark), 0.09)
			var rr := Rect2(x + 1.5, y + 1.5, slab_w - 3.0, rh - 3.0)
			d.draw_rect(rr, c)
			if row == 0:
				d.draw_line(rr.position, rr.position + Vector2(rr.size.x, 0.0), c.lightened(0.15), 1.0)
			x += slab_w
		y += rh
		row += 1
		step = maxf(step - 2.0, 22.0)
	d.draw_rect(Rect2(0.0, fy, width, 4.0), edge)
	d.draw_rect(Rect2(0.0, fy + 4.0, width, 3.0), Color(0, 0, 0, 0.35))
	# Zemin çatlakları ve moloz
	var cracks := int(width / 420.0)
	for i in cracks:
		var cx := _rng.randf_range(80.0, width - 80.0)
		var pts := PackedVector2Array()
		var p := Vector2(cx, fy + 6.0)
		for k in 5:
			pts.append(p)
			p += Vector2(_rng.randf_range(-14.0, 14.0), _rng.randf_range(8.0, 20.0))
		d.draw_polyline(pts, Color(0, 0, 0, 0.55), 2.0)


# ---------------------------------------------------------------- duvar süsleri

func _col_xs() -> Array:
	var n := maxi(int(width / COL_SPACING), 1)
	var xs: Array = []
	var gap := width / float(n + 1)
	if mode == MODE_CORRIDOR:
		gap = width / float(n + 1)
	for i in n:
		xs.append(gap * float(i + 1) + _rng.randf_range(-14.0, 14.0))
	return xs


## Tavandan sarkan zincirler, fenerler, kafesler.
func _hangings(d: Node2D) -> void:
	var xs := _col_xs()
	var n := int(width / 520.0)
	for i in n:
		var hx := _rng.randf_range(160.0, width - 160.0)
		var bad := false
		for cx in xs:
			if absf(hx - float(cx)) < 60.0:
				bad = true
		for kc in keep_clear:
			if hx > float((kc as Array)[0]) - 40.0 and hx < float((kc as Array)[1]) + 40.0:
				bad = true
		if RoomLayouts.ceiling_y(layout_id, hx) > 12.0:
			bad = true
		if bad:
			continue
		var r := _rng.randf()
		if r < 0.4:
			DecorProps.chains(d, hx, _rng, _rng.randf_range(70.0, 170.0))
		elif r < 0.8 and theme_index != 4:
			DecorProps.hanging_lantern(d, hx, _rng.randf_range(110.0, 190.0), _rng, _lights)
		else:
			DecorProps.hanging_cage(d, hx, _rng.randf_range(150.0, 230.0), _rng)


func _wall_decor(d: Node2D) -> void:
	var fy := RoomLayouts.FLOOR_Y
	_ceiling(d)
	var xs := _col_xs()
	var edges: Array = [0.0]
	edges.append_array(xs)
	edges.append(width)
	# Kemerli girintiler (sütunlar arası)
	var pool: Array = BAYS[theme_index]
	for i in range(edges.size() - 1):
		var x0: float = float(edges[i]) + (COL_W * 0.5 if i > 0 else 0.0)
		var x1: float = float(edges[i + 1]) - (COL_W * 0.5 if i < edges.size() - 2 else 0.0)
		var bw := x1 - x0
		if bw < 220.0:
			continue
		var kind: String = pool[_rng.randi() % pool.size()]
		_bay(d, kind, (x0 + x1) * 0.5, minf(bw - 120.0, 300.0))
	for x in xs:
		_column(d, float(x))
	_door_frames(d)
	_hangings(d)
	_corner_webs(d)
	# Zincirler
	var chains := int(width / 500.0)
	for i in chains:
		var cx := _rng.randf_range(120.0, width - 120.0)
		var len := _rng.randf_range(60.0, 180.0)
		if RoomLayouts.ceiling_y(layout_id, cx) > 12.0:
			continue
		var y := CEIL_H
		var link := 0
		while y < CEIL_H + len:
			d.draw_rect(Rect2(cx - 3.0 + (3.0 if link % 2 == 0 else 0.0), y, 6.0, 8.0), Color(0.18, 0.17, 0.2))
			y += 8.0
			link += 1
		d.draw_arc(Vector2(cx, y + 5.0), 6.0, 0.0, PI, 8, Color(0.25, 0.24, 0.28), 2.0)


func _ceiling(d: Node2D) -> void:
	var beam: Color = _pal("wall").lightened(0.04)
	d.draw_rect(Rect2(0.0, 0.0, width, CEIL_H), beam.darkened(0.45))
	# Taş kemer kirişi + alt silme
	d.draw_rect(Rect2(0.0, CEIL_H - 14.0, width, 14.0), _stone(-0.15))
	d.draw_rect(Rect2(0.0, CEIL_H - 3.0, width, 3.0), _stone(0.12))
	# Çapraz kirişler: tema 1 (arşiv) ahşap, diğerleri taş
	var wood := theme_index == 1
	var bc: Color = Color(0.2, 0.13, 0.09) if wood else _stone(-0.25)
	var x := 40.0
	while x < width:
		d.draw_rect(Rect2(x, 0.0, 26.0, CEIL_H - 14.0), bc)
		d.draw_rect(Rect2(x, 0.0, 4.0, CEIL_H - 14.0), bc.lightened(0.15))
		x += 260.0
	if theme_index == 2:
		# Dökümhane: tavanda borular
		d.draw_rect(Rect2(0.0, 12.0, width, 9.0), Color(0.18, 0.15, 0.15))
		d.draw_rect(Rect2(0.0, 12.0, width, 2.0), Color(0.3, 0.26, 0.24))
		var px := 120.0
		while px < width:
			d.draw_rect(Rect2(px, 10.0, 10.0, 13.0), Color(0.12, 0.1, 0.11))
			px += 340.0


func _column(d: Node2D, x: float) -> void:
	var fy := RoomLayouts.ground_y(layout_id, x)
	var top := CEIL_H - 4.0
	var shaft := _stone(-0.05)
	# Gövde: üç şeritle yuvarlak görünüm
	var sx := x - COL_W * 0.5
	d.draw_rect(Rect2(sx, top, COL_W, fy - top), shaft.darkened(0.25))
	d.draw_rect(Rect2(sx + 6.0, top, COL_W - 12.0, fy - top), shaft)
	d.draw_rect(Rect2(sx + 14.0, top, COL_W - 30.0, fy - top), shaft.lightened(0.14))
	d.draw_rect(Rect2(sx + COL_W - 8.0, top, 8.0, fy - top), Color(0, 0, 0, 0.35))
	# Taş yivleri
	var y := top + 90.0
	while y < fy - 60.0:
		d.draw_line(Vector2(sx, y), Vector2(sx + COL_W, y), shaft.darkened(0.45), 1.0)
		y += 64.0
	# Başlık
	d.draw_rect(Rect2(sx - 12.0, top, COL_W + 24.0, 16.0), _stone(0.04))
	d.draw_rect(Rect2(sx - 6.0, top + 16.0, COL_W + 12.0, 12.0), _stone(-0.08))
	d.draw_rect(Rect2(sx - 12.0, top, COL_W + 24.0, 3.0), _stone(0.22))
	# Kaide
	d.draw_rect(Rect2(sx - 10.0, fy - 22.0, COL_W + 20.0, 22.0), _stone(-0.1))
	d.draw_rect(Rect2(sx - 16.0, fy - 10.0, COL_W + 32.0, 10.0), _stone(0.0))
	d.draw_rect(Rect2(sx - 10.0, fy - 22.0, COL_W + 20.0, 3.0), _stone(0.2))
	# Meşale (her sütunda, göz hizasından yukarıda)
	var ty := 300.0
	d.draw_rect(Rect2(x - 4.0, ty, 8.0, 28.0), Color(0.12, 0.1, 0.1))
	d.draw_rect(Rect2(x - 10.0, ty - 6.0, 20.0, 8.0), Color(0.16, 0.14, 0.14))
	d.draw_arc(Vector2(x, ty + 28.0), 9.0, 0.0, PI, 8, Color(0.16, 0.14, 0.14), 4.0)
	_lights.append({"pos": Vector2(x, ty - 8.0), "kind": "torch", "phase": _rng.randf() * 6.28, "size": 1.0})


func _door_frames(d: Node2D) -> void:
	var fy := RoomLayouts.FLOOR_Y
	for side in 2:
		var dir := 1.0 if side == 0 else -1.0
		var x0 := 0.0 if side == 0 else width
		var jam := _stone(-0.05)
		d.draw_rect(Rect2(x0 if side == 0 else x0 - 46.0, 150.0, 46.0, fy - 150.0), jam.darkened(0.2))
		d.draw_rect(Rect2(x0 + dir * 8.0 - (0.0 if side == 0 else 46.0), 150.0, 38.0, fy - 150.0), jam)
		# Lento
		d.draw_rect(Rect2(x0 if side == 0 else x0 - 110.0, 120.0, 110.0, 34.0), _stone(0.02))
		d.draw_rect(Rect2(x0 if side == 0 else x0 - 110.0, 120.0, 110.0, 4.0), _stone(0.2))
		# Eşik kabartması
		d.draw_rect(Rect2(x0 if side == 0 else x0 - 70.0, fy - 8.0, 70.0, 8.0), _stone(0.1))


func _corner_webs(d: Node2D) -> void:
	for side in 2:
		if _rng.randf() < 0.55:
			continue
		var x := 0.0 if side == 0 else width
		var dir := 1.0 if side == 0 else -1.0
		var c := Color(0.8, 0.82, 0.85, 0.22)
		var sz := _rng.randf_range(60.0, 110.0)
		d.draw_line(Vector2(x, CEIL_H), Vector2(x + dir * sz, CEIL_H), c, 1.0)
		d.draw_line(Vector2(x, CEIL_H), Vector2(x, CEIL_H + sz), c, 1.0)
		d.draw_line(Vector2(x, CEIL_H), Vector2(x + dir * sz * 0.75, CEIL_H + sz * 0.75), c, 1.0)
		d.draw_arc(Vector2(x, CEIL_H), sz * 0.55, 0.0 if side == 0 else PI * 0.5, PI * 0.5 if side == 0 else PI, 8, c, 1.0)


# ---- girintiler

func _arch_poly(cx: float, y_spring: float, half_w: float, y_bottom: float, rise: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(Vector2(cx - half_w, y_bottom))
	pts.append(Vector2(cx - half_w, y_spring))
	var n := 14
	for i in range(1, n):
		var a := PI - PI * float(i) / float(n)
		pts.append(Vector2(cx + cos(a) * half_w, y_spring - sin(a) * rise))
	pts.append(Vector2(cx + half_w, y_spring))
	pts.append(Vector2(cx + half_w, y_bottom))
	return pts


func _arch_frame(d: Node2D, cx: float, y_spring: float, half_w: float, y_bottom: float, rise: float, thick: float = 10.0) -> void:
	var outer := _arch_poly(cx, y_spring, half_w + thick, y_bottom, rise + thick)
	d.draw_colored_polygon(outer, _stone(0.0))
	d.draw_polyline(outer, _stone(0.2), 2.0)


func _bay(d: Node2D, kind: String, cx: float, bw: float) -> void:
	var fy := RoomLayouts.FLOOR_Y
	var hw := bw * 0.5
	match kind:
		"window":
			var yb := 400.0
			var ys := 230.0
			_arch_frame(d, cx, ys, hw * 0.55, yb, hw * 0.55)
			var sky := _arch_poly(cx, ys, hw * 0.55, yb, hw * 0.55)
			d.draw_colored_polygon(sky, Color(0.05, 0.06, 0.14))
			for i in 9:
				d.draw_circle(Vector2(cx + _rng.randf_range(-hw * 0.5, hw * 0.5), _rng.randf_range(ys - hw * 0.4, yb - 20.0)), _rng.randf_range(0.8, 1.8), Color(1, 1, 0.9, _rng.randf_range(0.4, 0.9)))
			d.draw_circle(Vector2(cx + hw * 0.18, ys - hw * 0.1), hw * 0.14, Color(0.95, 0.93, 0.8, 0.9))
			d.draw_line(Vector2(cx, ys - hw * 0.55), Vector2(cx, yb), _stone(-0.2), 5.0)
			d.draw_line(Vector2(cx - hw * 0.55, ys + 70.0), Vector2(cx + hw * 0.55, ys + 70.0), _stone(-0.2), 5.0)
			d.draw_rect(Rect2(cx - hw * 0.55 - 12.0, yb, hw * 1.1 + 24.0, 12.0), _stone(0.1))
			# Işık huzmesi (animasyonlu, DecorGlow çizer)
			_lights.append({"pos": Vector2(cx, yb), "kind": "ray", "phase": _rng.randf() * 6.28, "size": 1.0, "w": hw})
		"starwin":
			var cyw := 270.0
			var r := minf(hw * 0.55, 100.0)
			d.draw_circle(Vector2(cx, cyw), r + 12.0, _stone(0.0))
			d.draw_circle(Vector2(cx, cyw), r, Color(0.03, 0.04, 0.12))
			for i in 14:
				var a := _rng.randf() * TAU
				var rr := sqrt(_rng.randf()) * (r - 6.0)
				d.draw_circle(Vector2(cx, cyw) + Vector2(cos(a), sin(a)) * rr, _rng.randf_range(0.8, 1.8), Color(0.9, 0.95, 1.0, _rng.randf_range(0.5, 1.0)))
			d.draw_arc(Vector2(cx, cyw), r, 0.0, TAU, 40, Color(0.75, 0.6, 0.3), 4.0)
			d.draw_line(Vector2(cx - r, cyw), Vector2(cx + r, cyw), Color(0.75, 0.6, 0.3, 0.8), 2.0)
			d.draw_line(Vector2(cx, cyw - r), Vector2(cx, cyw + r), Color(0.75, 0.6, 0.3, 0.8), 2.0)
		"niche":
			var ys2 := 330.0
			_arch_frame(d, cx, ys2, hw * 0.42, fy - 30.0, hw * 0.42, 8.0)
			d.draw_colored_polygon(_arch_poly(cx, ys2, hw * 0.42, fy - 30.0, hw * 0.42), _pal("wall").darkened(0.55))
			# Heykel silüeti
			var sc := Color(0.1, 0.1, 0.13)
			d.draw_rect(Rect2(cx - 26.0, fy - 120.0, 52.0, 90.0), sc.lightened(0.04))
			d.draw_rect(Rect2(cx - 20.0, fy - 200.0, 40.0, 82.0), sc)
			d.draw_circle(Vector2(cx, fy - 220.0), 18.0, sc)
			d.draw_rect(Rect2(cx - 34.0, fy - 34.0, 68.0, 6.0), _stone(0.1))
			_lights.append({"pos": Vector2(cx - 40.0, fy - 38.0), "kind": "candle", "phase": _rng.randf() * 6.28, "size": 0.8})
			_lights.append({"pos": Vector2(cx + 40.0, fy - 38.0), "kind": "candle", "phase": _rng.randf() * 6.28, "size": 0.8})
		"banner":
			var top := 96.0
			var bwid := minf(hw * 0.5, 70.0)
			d.draw_rect(Rect2(cx - bwid - 10.0, top - 6.0, bwid * 2.0 + 20.0, 6.0), Color(0.2, 0.17, 0.15))
			var col := Color(_pal("accent").r * 0.45, _pal("accent").g * 0.3, _pal("accent").b * 0.35)
			var cloth := PackedVector2Array([Vector2(cx - bwid, top), Vector2(cx + bwid, top), Vector2(cx + bwid, 340.0), Vector2(cx, 372.0), Vector2(cx - bwid, 340.0)])
			d.draw_colored_polygon(cloth, col)
			d.draw_polyline(cloth, col.lightened(0.25), 2.0)
			var ey := 200.0
			d.draw_arc(Vector2(cx, ey), 26.0, 0.0, TAU, 28, _accent(0.8), 3.0)
			d.draw_circle(Vector2(cx, ey), 8.0, _accent(0.8))
			for i in 8:
				var a3 := TAU * float(i) / 8.0
				d.draw_line(Vector2(cx, ey) + Vector2(cos(a3), sin(a3)) * 32.0, Vector2(cx, ey) + Vector2(cos(a3), sin(a3)) * 42.0, _accent(0.6), 2.0)
		"shelves":
			var ys3 := 150.0
			var shw := hw * 0.8
			_arch_frame(d, cx, ys3 + 40.0, shw, fy - 20.0, 40.0, 10.0)
			d.draw_rect(Rect2(cx - shw, ys3 + 40.0, shw * 2.0, fy - 20.0 - (ys3 + 40.0)), Color(0.1, 0.07, 0.06))
			var sy := ys3 + 60.0
			var shelf_i := 0
			while sy < fy - 60.0:
				d.draw_rect(Rect2(cx - shw, sy + 52.0, shw * 2.0, 6.0), Color(0.28, 0.19, 0.12))
				var bx := cx - shw + 6.0
				while bx < cx + shw - 14.0:
					var bwid2 := _rng.randf_range(7.0, 15.0)
					var bh := _rng.randf_range(32.0, 50.0)
					var hue := _rng.randf()
					d.draw_rect(Rect2(bx, sy + 52.0 - bh, bwid2, bh), Color.from_hsv(hue, 0.4, 0.4 + _rng.randf() * 0.2))
					bx += bwid2 + 1.0
					if _rng.randf() < 0.07:
						bx += 24.0
				sy += 66.0
				shelf_i += 1
		"furnace":
			var ys4 := 400.0
			_arch_frame(d, cx, ys4, hw * 0.45, fy - 20.0, hw * 0.4, 12.0)
			d.draw_colored_polygon(_arch_poly(cx, ys4, hw * 0.45, fy - 20.0, hw * 0.4), Color(0.45, 0.14, 0.05))
			d.draw_colored_polygon(_arch_poly(cx, ys4 + 30.0, hw * 0.3, fy - 20.0, hw * 0.25), Color(0.95, 0.5, 0.12, 0.9))
			d.draw_colored_polygon(_arch_poly(cx, ys4 + 60.0, hw * 0.16, fy - 20.0, hw * 0.12), Color(1.0, 0.85, 0.4, 0.95))
			for bxx in [-0.3, -0.1, 0.1, 0.3]:
				d.draw_line(Vector2(cx + hw * bxx, ys4 - hw * 0.2), Vector2(cx + hw * bxx, fy - 20.0), Color(0.08, 0.07, 0.08), 5.0)
			_lights.append({"pos": Vector2(cx, fy - 80.0), "kind": "furnace", "phase": _rng.randf() * 6.28, "size": 1.6})
		"pipes":
			var px2 := cx - hw * 0.6
			for i in 3:
				var py := 150.0 + float(i) * 70.0
				d.draw_rect(Rect2(px2, py, hw * 1.2, 16.0), Color(0.16, 0.14, 0.14))
				d.draw_rect(Rect2(px2, py, hw * 1.2, 3.0), Color(0.3, 0.26, 0.24))
				for j in 3:
					d.draw_rect(Rect2(px2 + hw * 0.4 * float(j), py - 3.0, 8.0, 22.0), Color(0.1, 0.09, 0.1))
			d.draw_rect(Rect2(cx + hw * 0.5, 150.0, 16.0, fy - 150.0), Color(0.15, 0.13, 0.13))
			d.draw_rect(Rect2(cx + hw * 0.5, 150.0, 3.0, fy - 150.0), Color(0.3, 0.26, 0.24))
		"grate":
			var ys5 := 340.0
			_arch_frame(d, cx, ys5, hw * 0.4, fy - 20.0, hw * 0.3, 8.0)
			d.draw_colored_polygon(_arch_poly(cx, ys5, hw * 0.4, fy - 20.0, hw * 0.3), Color(0.01, 0.01, 0.02))
			var bxx2 := cx - hw * 0.4 + 10.0
			while bxx2 < cx + hw * 0.4:
				d.draw_line(Vector2(bxx2, ys5 - hw * 0.25), Vector2(bxx2, fy - 20.0), Color(0.2, 0.19, 0.22), 4.0)
				bxx2 += 22.0
			d.draw_line(Vector2(cx - hw * 0.4, 400.0), Vector2(cx + hw * 0.4, 400.0), Color(0.2, 0.19, 0.22), 5.0)
			d.draw_line(Vector2(cx - hw * 0.4, 520.0), Vector2(cx + hw * 0.4, 520.0), Color(0.2, 0.19, 0.22), 5.0)
		"ring":
			var rc := Vector2(cx, 280.0)
			var rr2 := minf(hw * 0.8, 110.0)
			d.draw_arc(rc, rr2, 0.0, TAU, 48, _accent(0.4), 4.0)
			d.draw_arc(rc, rr2 * 0.7, 0.0, TAU, 40, _accent(0.3), 2.0)
			d.draw_circle(rc, rr2 * 0.32, Color(0, 0, 0, 0.5))
			d.draw_arc(rc, rr2 * 0.32, 0.0, TAU, 24, _accent(0.55), 3.0)
			for i in 12:
				var a4 := TAU * float(i) / 12.0
				d.draw_line(rc + Vector2(cos(a4), sin(a4)) * rr2 * 0.74, rc + Vector2(cos(a4), sin(a4)) * rr2 * 1.08, _accent(0.4), 2.0)
		"crack":
			var pts := PackedVector2Array()
			var p := Vector2(cx + _rng.randf_range(-30.0, 30.0), 80.0)
			while p.y < fy - 40.0:
				pts.append(p)
				p += Vector2(_rng.randf_range(-26.0, 26.0), _rng.randf_range(24.0, 48.0))
			d.draw_polyline(pts, _accent(0.18), 9.0)
			d.draw_polyline(pts, _accent(0.75), 2.0)
		_:
			# Düz duvar: sıva dökülmüş lekeler ve bir iz
			for i in 3:
				var px3 := cx + _rng.randf_range(-hw, hw)
				var py3 := _rng.randf_range(160.0, 480.0)
				var blob := PackedVector2Array()
				for k in 7:
					var a5 := TAU * float(k) / 7.0
					blob.append(Vector2(px3, py3) + Vector2(cos(a5), sin(a5)) * _rng.randf_range(18.0, 44.0))
				d.draw_colored_polygon(blob, Color(0, 0, 0, 0.2))


# ---------------------------------------------------------------- eşyalar

## Zemine eşya kümeleri: boş x aralıklarına, tema havuzundan.
func _floor_furniture(d: Node2D) -> void:
	var pool: Array = FURNITURE[theme_index]
	var slots: Array = []
	var x := 260.0
	while x < width - 260.0:
		slots.append(x)
		x += _rng.randf_range(260.0, 420.0)
	for sx in slots:
		var cx: float = float(sx) + _rng.randf_range(-40.0, 40.0)
		var blocked := false
		for kc in keep_clear:
			if cx > float((kc as Array)[0]) - 90.0 and cx < float((kc as Array)[1]) + 90.0:
				blocked = true
		if blocked or _rng.randf() < 0.28:
			continue
		var kind: String = pool[_rng.randi() % pool.size()]
		_furniture(d, kind, cx)


func _furniture(d: Node2D, kind: String, x: float) -> void:
	var fy := RoomLayouts.FLOOR_Y
	var wood := Color(0.24, 0.16, 0.1)
	var iron := Color(0.14, 0.13, 0.15)
	if kind in ["crates", "barrels", "rack", "sacks", "bones", "bookcase", "desk", "books", "globe", "candles", "anvil", "ingots", "telescope", "starchart", "orrery", "statue", "rubble", "brazier"]:
		DecorProps.shadow(d, x, fy, 110.0)
	var band := _accent(1.0).darkened(0.1)
	match kind:
		"vases":
			var n := 2 + _rng.randi() % 2
			var ceramics := [Color(0.55, 0.3, 0.2), Color(0.2, 0.32, 0.5), Color(0.28, 0.24, 0.3), Color(0.5, 0.42, 0.22), Color(0.3, 0.42, 0.34)]
			for i in n:
				var vx := x - 38.0 + float(i) * 40.0 + _rng.randf_range(-6.0, 6.0)
				DecorProps.vase(d, vx, fy, _rng.randi() % 3, ceramics[_rng.randi() % ceramics.size()], band, _rng.randf_range(0.85, 1.15))
		"skulls":
			DecorProps.skulls(d, x, fy, _rng)
		"mushrooms":
			DecorProps.mushrooms(d, x, fy, _rng, _lights)
		"cauldron":
			DecorProps.cauldron(d, x, fy, _rng, _lights)
		"weapons":
			DecorProps.weapon_stand(d, x, fy)
		"chest":
			DecorProps.chest(d, x, fy, _rng, _lights, _rng.randf() < 0.3)
		"coins":
			DecorProps.coin_pile(d, x, fy, _rng, _lights)
		"crates":
			_crate(d, x - 34.0, fy - 54.0, 54.0, wood)
			_crate(d, x + 24.0, fy - 44.0, 44.0, wood.darkened(0.1))
			_crate(d, x - 12.0, fy - 100.0, 46.0, wood.lightened(0.05))
		"barrels":
			_barrel(d, x - 28.0, fy, 1.0, wood)
			_barrel(d, x + 22.0, fy, 0.88, wood.darkened(0.12))
		"rack":
			d.draw_rect(Rect2(x - 46.0, fy - 120.0, 6.0, 120.0), wood)
			d.draw_rect(Rect2(x + 40.0, fy - 120.0, 6.0, 120.0), wood)
			d.draw_rect(Rect2(x - 46.0, fy - 100.0, 92.0, 6.0), wood.lightened(0.05))
			d.draw_rect(Rect2(x - 46.0, fy - 60.0, 92.0, 6.0), wood.lightened(0.05))
			for i in 4:
				var lx := x - 32.0 + float(i) * 22.0
				d.draw_line(Vector2(lx, fy - 112.0), Vector2(lx + 4.0, fy - 38.0), Color(0.55, 0.55, 0.6), 3.0)
				d.draw_rect(Rect2(lx - 6.0, fy - 66.0, 14.0, 5.0), iron)
		"sacks":
			for i in 3:
				var sxx := x - 40.0 + float(i) * 34.0
				var sh := 52.0 - float(i % 2) * 8.0
				var sack := PackedVector2Array([Vector2(sxx, fy), Vector2(sxx + 30.0, fy), Vector2(sxx + 28.0, fy - sh * 0.6), Vector2(sxx + 22.0, fy - sh), Vector2(sxx + 8.0, fy - sh), Vector2(sxx + 2.0, fy - sh * 0.6)])
				d.draw_colored_polygon(sack, Color(0.36, 0.3, 0.2).darkened(0.1 * float(i)))
				d.draw_line(Vector2(sxx + 8.0, fy - sh + 4.0), Vector2(sxx + 22.0, fy - sh + 4.0), Color(0.2, 0.15, 0.1), 2.0)
		"bones":
			var bc := Color(0.7, 0.68, 0.6, 0.85)
			d.draw_circle(Vector2(x - 8.0, fy - 12.0), 11.0, bc)
			d.draw_rect(Rect2(x - 16.0, fy - 8.0, 16.0, 7.0), bc.darkened(0.1))
			d.draw_line(Vector2(x + 6.0, fy - 3.0), Vector2(x + 54.0, fy - 6.0), bc, 5.0)
			d.draw_line(Vector2(x + 18.0, fy - 5.0), Vector2(x + 34.0, fy - 14.0), bc, 4.0)
			d.draw_circle(Vector2(x - 11.0, fy - 14.0), 2.5, Color(0, 0, 0, 0.8))
			d.draw_circle(Vector2(x - 4.0, fy - 14.0), 2.5, Color(0, 0, 0, 0.8))
		"bookcase":
			var bw := 110.0
			var bh := 190.0
			d.draw_rect(Rect2(x - bw * 0.5, fy - bh, bw, bh), Color(0.2, 0.13, 0.09))
			d.draw_rect(Rect2(x - bw * 0.5 + 5.0, fy - bh + 5.0, bw - 10.0, bh - 10.0), Color(0.08, 0.05, 0.04))
			for r in 4:
				var ry := fy - bh + 8.0 + float(r) * 44.0
				d.draw_rect(Rect2(x - bw * 0.5 + 5.0, ry + 38.0, bw - 10.0, 5.0), Color(0.26, 0.17, 0.11))
				var bx := x - bw * 0.5 + 8.0
				while bx < x + bw * 0.5 - 14.0:
					var bw2 := _rng.randf_range(6.0, 13.0)
					var bh2 := _rng.randf_range(24.0, 36.0)
					d.draw_rect(Rect2(bx, ry + 38.0 - bh2, bw2, bh2), Color.from_hsv(_rng.randf(), 0.4, 0.35 + _rng.randf() * 0.2))
					bx += bw2 + 1.0
		"desk":
			d.draw_rect(Rect2(x - 56.0, fy - 62.0, 112.0, 10.0), wood.lightened(0.08))
			d.draw_rect(Rect2(x - 50.0, fy - 52.0, 8.0, 52.0), wood)
			d.draw_rect(Rect2(x + 42.0, fy - 52.0, 8.0, 52.0), wood)
			d.draw_rect(Rect2(x - 30.0, fy - 74.0, 22.0, 12.0), Color(0.6, 0.55, 0.45))  # kâğıt/kitap
			d.draw_rect(Rect2(x + 12.0, fy - 82.0, 8.0, 20.0), Color(0.75, 0.7, 0.55))  # mum
			_lights.append({"pos": Vector2(x + 16.0, fy - 86.0), "kind": "candle", "phase": _rng.randf() * 6.28, "size": 0.7})
		"books":
			var by := fy
			for i in 4:
				var w2 := 52.0 - float(i) * 6.0
				d.draw_rect(Rect2(x - w2 * 0.5 + _rng.randf_range(-4.0, 4.0), by - 10.0, w2, 10.0), Color.from_hsv(_rng.randf(), 0.45, 0.45))
				by -= 10.0
		"globe":
			d.draw_rect(Rect2(x - 3.0, fy - 70.0, 6.0, 70.0), iron)
			d.draw_rect(Rect2(x - 22.0, fy - 6.0, 44.0, 6.0), iron)
			d.draw_circle(Vector2(x, fy - 94.0), 28.0, Color(0.15, 0.3, 0.42))
			d.draw_arc(Vector2(x, fy - 94.0), 34.0, -0.6, 2.4, 20, Color(0.7, 0.55, 0.25), 3.0)
			d.draw_circle(Vector2(x - 8.0, fy - 100.0), 9.0, Color(0.25, 0.4, 0.22))
		"candles":
			for i in 3:
				var cxx := x - 22.0 + float(i) * 22.0
				var ch := 24.0 + float((i * 7) % 3) * 10.0
				d.draw_rect(Rect2(cxx - 4.0, fy - ch, 8.0, ch), Color(0.78, 0.74, 0.62))
				_lights.append({"pos": Vector2(cxx, fy - ch - 4.0), "kind": "candle", "phase": _rng.randf() * 6.28, "size": 0.7})
		"anvil":
			d.draw_rect(Rect2(x - 30.0, fy - 28.0, 60.0, 28.0), Color(0.2, 0.15, 0.1))  # kütük
			var av := PackedVector2Array([Vector2(x - 44.0, fy - 38.0), Vector2(x + 40.0, fy - 38.0), Vector2(x + 58.0, fy - 52.0), Vector2(x - 36.0, fy - 52.0)])
			d.draw_rect(Rect2(x - 20.0, fy - 38.0, 40.0, 14.0), iron)
			d.draw_colored_polygon(av, iron.lightened(0.08))
			d.draw_line(Vector2(x - 36.0, fy - 52.0), Vector2(x + 58.0, fy - 52.0), Color(0.4, 0.38, 0.42), 2.0)
		"ingots":
			for r in 3:
				for c in 3 - r:
					d.draw_rect(Rect2(x - 40.0 + float(c) * 32.0 + float(r) * 16.0, fy - 14.0 - float(r) * 14.0, 30.0, 12.0), Color(0.5, 0.36, 0.2).darkened(0.12 * float(r)))
		"brazier":
			d.draw_rect(Rect2(x - 4.0, fy - 70.0, 8.0, 70.0), iron)
			d.draw_rect(Rect2(x - 22.0, fy - 6.0, 44.0, 6.0), iron)
			var bowl := PackedVector2Array([Vector2(x - 30.0, fy - 84.0), Vector2(x + 30.0, fy - 84.0), Vector2(x + 18.0, fy - 62.0), Vector2(x - 18.0, fy - 62.0)])
			d.draw_colored_polygon(bowl, iron.lightened(0.05))
			_lights.append({"pos": Vector2(x, fy - 90.0), "kind": "furnace", "phase": _rng.randf() * 6.28, "size": 0.9})
		"telescope":
			d.draw_line(Vector2(x, fy), Vector2(x - 28.0, fy - 60.0), iron.lightened(0.1), 4.0)
			d.draw_line(Vector2(x, fy), Vector2(x + 28.0, fy - 60.0), iron.lightened(0.1), 4.0)
			d.draw_line(Vector2(x, fy), Vector2(x, fy - 64.0), iron.lightened(0.1), 4.0)
			d.draw_line(Vector2(x - 20.0, fy - 66.0), Vector2(x + 60.0, fy - 130.0), Color(0.55, 0.42, 0.2), 14.0)
			d.draw_line(Vector2(x + 52.0, fy - 124.0), Vector2(x + 68.0, fy - 137.0), Color(0.75, 0.6, 0.3), 18.0)
		"starchart":
			d.draw_rect(Rect2(x - 50.0, fy - 96.0, 100.0, 70.0), Color(0.08, 0.1, 0.2))
			d.draw_rect(Rect2(x - 50.0, fy - 96.0, 100.0, 70.0), Color(0.55, 0.45, 0.25), false, 3.0)
			var spts := [Vector2(-30, -78), Vector2(-8, -60), Vector2(14, -70), Vector2(34, -46), Vector2(8, -40)]
			for i in spts.size() - 1:
				d.draw_line(Vector2(x, fy) + spts[i], Vector2(x, fy) + spts[i + 1], Color(0.8, 0.85, 1.0, 0.6), 1.0)
			for pnt in spts:
				d.draw_circle(Vector2(x, fy) + pnt, 2.5, Color(1, 1, 0.8))
			d.draw_rect(Rect2(x - 3.0, fy - 26.0, 6.0, 26.0), iron)
		"orrery":
			d.draw_rect(Rect2(x - 3.0, fy - 60.0, 6.0, 60.0), iron)
			d.draw_rect(Rect2(x - 26.0, fy - 6.0, 52.0, 6.0), iron)
			d.draw_arc(Vector2(x, fy - 90.0), 38.0, 0.0, TAU, 32, Color(0.7, 0.55, 0.25), 3.0)
			d.draw_arc(Vector2(x, fy - 90.0), 24.0, 0.0, TAU, 24, Color(0.7, 0.55, 0.25), 3.0)
			d.draw_circle(Vector2(x, fy - 90.0), 8.0, Color(0.95, 0.8, 0.4))
			d.draw_circle(Vector2(x + 38.0, fy - 90.0), 5.0, Color(0.5, 0.6, 0.95))
			d.draw_circle(Vector2(x - 17.0, fy - 108.0), 4.0, Color(0.9, 0.5, 0.4))
		"statue":
			var sc := Color(0.15, 0.15, 0.18)
			d.draw_rect(Rect2(x - 34.0, fy - 36.0, 68.0, 36.0), sc.lightened(0.05))
			d.draw_rect(Rect2(x - 24.0, fy - 150.0, 48.0, 114.0), sc)
			d.draw_circle(Vector2(x, fy - 168.0), 20.0, sc)
			# Kopuk kol
			d.draw_line(Vector2(x + 24.0, fy - 130.0), Vector2(x + 44.0, fy - 96.0), sc.darkened(0.1), 10.0)
			d.draw_rect(Rect2(x - 24.0, fy - 150.0, 6.0, 114.0), Color(1, 1, 1, 0.05))
		"rubble":
			for i in 7:
				var rx := x - 50.0 + _rng.randf_range(0.0, 100.0)
				var rs := _rng.randf_range(8.0, 24.0)
				var poly := PackedVector2Array([Vector2(rx, fy), Vector2(rx + rs, fy), Vector2(rx + rs * 0.8, fy - rs * 0.7), Vector2(rx + rs * 0.2, fy - rs * 0.9)])
				d.draw_colored_polygon(poly, _stone(-0.1).darkened(_rng.randf_range(0.0, 0.3)))
		_:
			pass


## Zeminde alçak, engel olmayan ayrıntılar: çakıl, su birikintisi, kemik, kırık çömlek, tek tük para, çatlak. Her yerde olabilir.
func _floor_scatter(d: Node2D) -> void:
	var fy := RoomLayouts.FLOOR_Y
	var n := int(width / 140.0)
	for i in n:
		var x := _rng.randf_range(80.0, width - 80.0)
		fy = RoomLayouts.ground_y(layout_id, x)
		var r := _rng.randf()
		if r < 0.3:
			for j in 4:
				var px := x + _rng.randf_range(-22.0, 22.0)
				var ps := _rng.randf_range(3.0, 8.0)
				d.draw_colored_polygon(PackedVector2Array([Vector2(px, fy), Vector2(px + ps, fy), Vector2(px + ps * 0.7, fy - ps * 0.7), Vector2(px + ps * 0.2, fy - ps * 0.8)]), _stone(-0.15).darkened(_rng.randf_range(0.0, 0.3)))
		elif r < 0.5:
			var pw := _rng.randf_range(40.0, 90.0)
			var pts := PackedVector2Array()
			for j in 14:
				var t := TAU * float(j) / 14.0
				pts.append(Vector2(x + cos(t) * pw * 0.5, fy + 5.0 + sin(t) * 3.5))
			d.draw_colored_polygon(pts, Color(0.05, 0.07, 0.12, 0.7))
			d.draw_arc(Vector2(x - pw * 0.15, fy + 4.0), pw * 0.18, PI, TAU, 8, Color(0.6, 0.75, 1.0, 0.35), 1.2)
		elif r < 0.64:
			var bc := Color(0.74, 0.7, 0.62, 0.9)
			d.draw_line(Vector2(x - 12.0, fy - 2.0), Vector2(x + 14.0, fy - 4.0), bc, 3.5)
			d.draw_circle(Vector2(x - 13.0, fy - 3.0), 3.0, bc)
			d.draw_circle(Vector2(x + 15.0, fy - 5.0), 3.0, bc)
		elif r < 0.78:
			# kırık çömlek parçaları
			var cc := Color(0.5, 0.3, 0.2).darkened(_rng.randf_range(0.0, 0.3))
			for j in 3:
				var sx := x + float(j) * 12.0 - 12.0
				d.draw_colored_polygon(PackedVector2Array([Vector2(sx, fy), Vector2(sx + 11.0, fy), Vector2(sx + 8.0, fy - 8.0 - float(j) * 2.0), Vector2(sx + 2.0, fy - 5.0)]), cc)
		elif r < 0.9:
			d.draw_circle(Vector2(x, fy - 3.0), 3.4, Color(0.85, 0.66, 0.2))
			d.draw_arc(Vector2(x, fy - 3.0), 3.4, PI, TAU * 0.9, 6, Color(1, 0.95, 0.6, 0.8), 1.0)
		else:
			d.draw_line(Vector2(x, fy + 1.0), Vector2(x + _rng.randf_range(-14.0, 14.0), fy + 12.0), Color(0, 0, 0, 0.5), 1.5)


func _crate(d: Node2D, x: float, y: float, s: float, c: Color) -> void:
	d.draw_rect(Rect2(x, y, s, s), c.darkened(0.3))
	d.draw_rect(Rect2(x + 2.0, y + 2.0, s - 4.0, s - 4.0), c)
	d.draw_line(Vector2(x + 2.0, y + 2.0), Vector2(x + s - 2.0, y + s - 2.0), c.darkened(0.35), 3.0)
	d.draw_line(Vector2(x + s - 2.0, y + 2.0), Vector2(x + 2.0, y + s - 2.0), c.darkened(0.35), 3.0)
	d.draw_rect(Rect2(x, y, s, 4.0), c.lightened(0.15))


func _barrel(d: Node2D, x: float, base_y: float, k: float, c: Color) -> void:
	var w := 44.0 * k
	var h := 62.0 * k
	var pts := PackedVector2Array([Vector2(x - w * 0.42, base_y), Vector2(x + w * 0.42, base_y), Vector2(x + w * 0.5, base_y - h * 0.5), Vector2(x + w * 0.4, base_y - h), Vector2(x - w * 0.4, base_y - h), Vector2(x - w * 0.5, base_y - h * 0.5)])
	d.draw_colored_polygon(pts, c)
	d.draw_rect(Rect2(x - w * 0.46, base_y - h * 0.75, w * 0.92, 4.0), Color(0.15, 0.14, 0.16))
	d.draw_rect(Rect2(x - w * 0.46, base_y - h * 0.25, w * 0.92, 4.0), Color(0.15, 0.14, 0.16))
	d.draw_rect(Rect2(x - w * 0.12, base_y - h, w * 0.24, h), c.lightened(0.08))
	d.draw_line(Vector2(x - w * 0.4, base_y - h), Vector2(x + w * 0.4, base_y - h), c.lightened(0.2), 2.0)


# ---------------------------------------------------------------- platform yapıları

## Platform bir "yapı" olarak çizilir:
##   - zemine <= 140 px: taş blok / sahne (içi dolu, tuğla yüzlü)
##   - dar (<= 260): sütunun üstündeki kaide
##   - geniş: kemerli galeri (sütunlar + kemerler zemine iner)
func _platform_structure(d: Node2D, r: Rect2) -> void:
	# Kabartmalı zeminde yapı, platformun altındaki EN ALÇAK zemine iner (fazlası zemin katmanının arkasında kalır).
	var fy := RoomLayouts.ground_y(layout_id, r.position.x)
	if RoomLayouts.has_relief(layout_id):
		var xx := r.position.x
		while xx <= r.end.x:
			fy = maxf(fy, RoomLayouts.ground_y(layout_id, xx))
			xx += 20.0
	var gap := fy - (r.position.y + r.size.y)
	var slab := _stone(0.0)
	var top_y := r.position.y
	if gap <= 140.0:
		d.draw_rect(Rect2(r.position.x, top_y, r.size.x, fy - top_y), _stone(-0.12))
		_brick_fill(d, Rect2(r.position.x, top_y + 14.0, r.size.x, fy - top_y - 14.0), _stone(-0.12))
		d.draw_rect(Rect2(r.position.x, top_y + 14.0, 6.0, fy - top_y - 14.0), Color(1, 1, 1, 0.05))
		d.draw_rect(Rect2(r.position.x + r.size.x - 8.0, top_y + 14.0, 8.0, fy - top_y - 14.0), Color(0, 0, 0, 0.3))
	elif r.size.x <= 260.0:
		var cx := r.position.x + r.size.x * 0.5
		var base_y := top_y + r.size.y
		d.draw_rect(Rect2(cx - 20.0, base_y, 40.0, fy - base_y), _stone(-0.08).darkened(0.25))
		d.draw_rect(Rect2(cx - 14.0, base_y, 28.0, fy - base_y), _stone(-0.02))
		d.draw_rect(Rect2(cx - 5.0, base_y, 10.0, fy - base_y), _stone(0.12))
		d.draw_rect(Rect2(cx - 30.0, fy - 18.0, 60.0, 18.0), _stone(-0.06))
		# Konsol (kaideyi tutan iki taş destek)
		for s in [-1.0, 1.0]:
			var br := PackedVector2Array([Vector2(cx + s * 20.0, base_y), Vector2(cx + s * r.size.x * 0.4, base_y), Vector2(cx + s * 20.0, base_y + 34.0)])
			d.draw_colored_polygon(br, _stone(-0.12))
	else:
		var base_y2 := top_y + r.size.y
		var n := maxi(int(r.size.x / 190.0), 1)
		var seg := r.size.x / float(n)
		for i in n + 1:
			var px := r.position.x + seg * float(i)
			px = clampf(px, r.position.x + 16.0, r.position.x + r.size.x - 16.0)
			d.draw_rect(Rect2(px - 16.0, base_y2, 32.0, fy - base_y2), _stone(-0.08).darkened(0.2))
			d.draw_rect(Rect2(px - 10.0, base_y2, 20.0, fy - base_y2), _stone(-0.02))
			d.draw_rect(Rect2(px - 3.0, base_y2, 6.0, fy - base_y2), _stone(0.12))
			d.draw_rect(Rect2(px - 22.0, fy - 16.0, 44.0, 16.0), _stone(-0.06))
		# Kemerler (sütunlar arası, platformun altında karanlık boşluk)
		for i in n:
			var cx2 := r.position.x + seg * (float(i) + 0.5)
			var hw := seg * 0.5 - 18.0
			var rise := minf(hw, (fy - base_y2) * 0.5)
			var arch := _arch_poly(cx2, base_y2 + rise, hw, fy - 16.0, rise)
			d.draw_colored_polygon(arch, Color(0, 0, 0, 0.5))
			d.draw_polyline(arch, _stone(0.14), 3.0)
	# Üst levha (çarpışma alanı) + alt silme
	d.draw_rect(Rect2(r.position.x - 6.0, top_y, r.size.x + 12.0, r.size.y), slab.lightened(0.04))
	d.draw_rect(Rect2(r.position.x - 6.0, top_y, r.size.x + 12.0, 3.0), _accent(0.55))
	d.draw_rect(Rect2(r.position.x - 10.0, top_y + r.size.y, r.size.x + 20.0, 12.0), slab.darkened(0.2))
	d.draw_rect(Rect2(r.position.x - 10.0, top_y + r.size.y, r.size.x + 20.0, 2.0), slab.lightened(0.18))
	var bx := r.position.x - 4.0
	while bx < r.position.x + r.size.x:
		d.draw_line(Vector2(bx, top_y + 3.0), Vector2(bx, top_y + r.size.y), slab.darkened(0.4), 1.0)
		bx += 46.0


func _brick_fill(d: Node2D, r: Rect2, c: Color) -> void:
	var y := r.position.y
	var row := 0
	while y < r.end.y:
		var h := minf(24.0, r.end.y - y)
		var x := r.position.x - (22.0 if row % 2 == 1 else 0.0)
		while x < r.end.x:
			var x0 := maxf(x, r.position.x)
			var x1 := minf(x + 46.0, r.end.x)
			if x1 - x0 > 3.0:
				var cc := _vary(c, 0.12)
				d.draw_rect(Rect2(x0 + 1.0, y + 1.0, x1 - x0 - 2.0, h - 2.0), cc)
				d.draw_line(Vector2(x0 + 1.0, y + 1.0), Vector2(x1 - 1.0, y + 1.0), cc.lightened(0.15), 1.0)
			x += 46.0
		y += h
		row += 1


# ---------------------------------------------------------------- ev (lobi)

func _house_back(d: Node2D) -> void:
	var fy := RoomLayouts.FLOOR_Y
	var h := RoomLayouts.CAMERA_HEIGHT
	var paper := _pal("wall").lightened(0.1)
	d.draw_rect(Rect2(0.0, 0.0, width, h), paper.darkened(0.3))
	# Duvar kâğıdı: dikey çizgiler + küçük desen
	d.draw_rect(Rect2(0.0, 0.0, width, fy), paper)
	var x := 0.0
	while x < width:
		d.draw_rect(Rect2(x, 0.0, 34.0, fy), paper.lightened(0.04))
		d.draw_rect(Rect2(x + 34.0, 0.0, 2.0, fy), paper.darkened(0.2))
		var y := 90.0
		while y < fy - 150.0:
			d.draw_circle(Vector2(x + 17.0, y), 3.0, paper.lightened(0.16))
			d.draw_circle(Vector2(x + 17.0 + 34.0, y + 34.0), 3.0, paper.lightened(0.16))
			y += 68.0
		x += 68.0
	# Lambri (alt yarı ahşap panel)
	var wain := Color(0.2, 0.13, 0.09)
	d.draw_rect(Rect2(0.0, fy - 150.0, width, 150.0), wain)
	var px := 0.0
	while px < width:
		d.draw_rect(Rect2(px + 8.0, fy - 134.0, 98.0, 110.0), wain.lightened(0.05))
		d.draw_rect(Rect2(px + 8.0, fy - 134.0, 98.0, 110.0), wain.darkened(0.35), false, 2.0)
		d.draw_rect(Rect2(px + 16.0, fy - 126.0, 82.0, 94.0), wain.darkened(0.08), false, 1.0)
		px += 114.0
	d.draw_rect(Rect2(0.0, fy - 156.0, width, 8.0), wain.lightened(0.22))
	d.draw_rect(Rect2(0.0, fy - 28.0, width, 28.0), wain.darkened(0.25))  # süpürgelik
	d.draw_rect(Rect2(0.0, fy - 30.0, width, 3.0), wain.lightened(0.2))
	# Tavan silmesi
	d.draw_rect(Rect2(0.0, 0.0, width, 36.0), wain.darkened(0.3))
	d.draw_rect(Rect2(0.0, 30.0, width, 8.0), wain.lightened(0.1))
	# Ahşap parke
	var floor_c := _pal("floor")
	var yy := fy
	var row := 0
	while yy < h:
		var rh := 30.0 - minf(float(row) * 2.0, 10.0)
		d.draw_rect(Rect2(0.0, yy, width, rh), floor_c.darkened(clampf(float(row) * 0.07, 0.0, 0.6)))
		var xx := -(float((row * 53) % 140))
		while xx < width:
			var pw := 140.0 + float((row * 37) % 40)
			d.draw_line(Vector2(xx, yy), Vector2(xx, yy + rh), floor_c.darkened(0.5), 2.0)
			xx += pw
		d.draw_line(Vector2(0.0, yy), Vector2(width, yy), floor_c.darkened(0.45), 2.0)
		yy += rh
		row += 1
	d.draw_rect(Rect2(0.0, fy, width, 4.0), _pal("edge"))
	# Karartma
	for i in 7:
		d.draw_rect(Rect2(float(i) * 22.0, 0.0, 22.0, fy), Color(0, 0, 0, 0.32 * (1.0 - float(i) / 7.0)))
		d.draw_rect(Rect2(width - float(i + 1) * 22.0, 0.0, 22.0, fy), Color(0, 0, 0, 0.32 * (1.0 - float(i) / 7.0)))


## Lobinin duvarı: pencereler (perdeli), çerçeveli resimler, şömine, kitaplık, duvar saati, aplikler.
func _house_wall(d: Node2D) -> void:
	var fy := RoomLayouts.FLOOR_Y
	var count := maxi(int(width / 460.0), 3)
	var gap := width / float(count)
	var kinds := ["window", "frame", "shelf", "window", "fireplace", "frame", "clock", "window", "shelf", "frame"]
	var order: Array = []
	for i in count:
		order.append(kinds[i % kinds.size()])
	# Şömine her lobide bir kez, soldan üçüncüde
	for i in count:
		var cx := gap * (float(i) + 0.5)
		var k: String = order[i]
		match k:
			"window":
				var ww := 120.0
				var wy := 150.0
				d.draw_rect(Rect2(cx - ww * 0.5 - 8.0, wy - 8.0, ww + 16.0, 218.0), Color(0.3, 0.2, 0.12))
				d.draw_rect(Rect2(cx - ww * 0.5, wy, ww, 202.0), Color(0.06, 0.08, 0.2))
				for s in 10:
					d.draw_circle(Vector2(cx + _rng.randf_range(-ww * 0.45, ww * 0.45), wy + _rng.randf_range(10.0, 180.0)), _rng.randf_range(0.8, 1.7), Color(1, 1, 0.9, 0.8))
				d.draw_line(Vector2(cx, wy), Vector2(cx, wy + 202.0), Color(0.3, 0.2, 0.12), 5.0)
				d.draw_line(Vector2(cx - ww * 0.5, wy + 100.0), Vector2(cx + ww * 0.5, wy + 100.0), Color(0.3, 0.2, 0.12), 5.0)
				d.draw_rect(Rect2(cx - ww * 0.5 - 14.0, wy + 202.0, ww + 28.0, 10.0), Color(0.36, 0.25, 0.15))
				# Perdeler
				var cur := Color(_pal("accent").r * 0.5, _pal("accent").g * 0.22, _pal("accent").b * 0.2)
				d.draw_rect(Rect2(cx - ww * 0.5 - 20.0, wy - 14.0, ww + 40.0, 5.0), Color(0.5, 0.4, 0.2))
				for s2 in [-1.0, 1.0]:
					var pts := PackedVector2Array([Vector2(cx + s2 * (ww * 0.5 + 16.0), wy - 10.0), Vector2(cx + s2 * (ww * 0.5 - 22.0), wy - 10.0), Vector2(cx + s2 * (ww * 0.5 - 14.0), wy + 150.0), Vector2(cx + s2 * (ww * 0.5 + 20.0), wy + 170.0)])
					d.draw_colored_polygon(pts, cur)
					d.draw_polyline(pts, cur.lightened(0.2), 1.5)
				_lights.append({"pos": Vector2(cx, wy + 202.0), "kind": "ray", "phase": _rng.randf() * 6.28, "size": 1.0, "w": ww * 0.8})
				var beam := PackedVector2Array([Vector2(cx - ww * 0.4, wy + 202.0), Vector2(cx + ww * 0.4, wy + 202.0), Vector2(cx + ww * 1.0, fy), Vector2(cx - ww * 0.2, fy)])
				d.draw_colored_polygon(beam, Color(0.7, 0.75, 1.0, 0.03))
			"frame":
				var fw := 76.0
				d.draw_rect(Rect2(cx - fw * 0.5 - 7.0, 170.0, fw + 14.0, 108.0), Color(0.45, 0.32, 0.15))
				d.draw_rect(Rect2(cx - fw * 0.5, 177.0, fw, 94.0), Color(0.11, 0.14, 0.2))
				# Resim: tepede küçük bir kule ve ay
				d.draw_circle(Vector2(cx + 14.0, 200.0), 8.0, Color(0.9, 0.88, 0.7))
				d.draw_rect(Rect2(cx - 10.0, 220.0, 14.0, 51.0), Color(0.05, 0.05, 0.08))
				d.draw_rect(Rect2(cx - 14.0, 216.0, 22.0, 6.0), Color(0.05, 0.05, 0.08))
			"shelf":
				var sw := 130.0
				d.draw_rect(Rect2(cx - sw * 0.5, 190.0, sw, 8.0), Color(0.3, 0.2, 0.12))
				d.draw_rect(Rect2(cx - sw * 0.5, 270.0, sw, 8.0), Color(0.3, 0.2, 0.12))
				for r2 in 2:
					var by := 190.0 if r2 == 0 else 270.0
					var bx := cx - sw * 0.5 + 8.0
					while bx < cx + sw * 0.5 - 14.0:
						var bw3 := _rng.randf_range(7.0, 14.0)
						var bh3 := _rng.randf_range(34.0, 54.0)
						d.draw_rect(Rect2(bx, by - bh3, bw3, bh3), Color.from_hsv(_rng.randf(), 0.35, 0.4 + _rng.randf() * 0.2))
						bx += bw3 + 1.0
				d.draw_rect(Rect2(cx - sw * 0.5 + 6.0, 198.0, 6.0, 12.0), Color(0.3, 0.2, 0.12))
			"clock":
				d.draw_circle(Vector2(cx, 230.0), 46.0, Color(0.38, 0.27, 0.14))
				d.draw_circle(Vector2(cx, 230.0), 38.0, Color(0.85, 0.8, 0.65))
				for t in 12:
					var a := TAU * float(t) / 12.0
					d.draw_line(Vector2(cx, 230.0) + Vector2(cos(a), sin(a)) * 32.0, Vector2(cx, 230.0) + Vector2(cos(a), sin(a)) * 37.0, Color(0.2, 0.15, 0.1), 2.0)
				d.draw_line(Vector2(cx, 230.0), Vector2(cx + 4.0, 208.0), Color(0.15, 0.1, 0.08), 3.0)
				d.draw_line(Vector2(cx, 230.0), Vector2(cx - 18.0, 238.0), Color(0.15, 0.1, 0.08), 3.0)
				d.draw_rect(Rect2(cx - 14.0, 276.0, 28.0, 120.0), Color(0.3, 0.2, 0.12))
				d.draw_circle(Vector2(cx, 380.0), 12.0, Color(0.7, 0.55, 0.25))
			"fireplace":
				var fw2 := 190.0
				d.draw_rect(Rect2(cx - fw2 * 0.5 - 14.0, fy - 270.0, fw2 + 28.0, 270.0), Color(0.22, 0.17, 0.16))
				d.draw_rect(Rect2(cx - fw2 * 0.5 - 14.0, fy - 270.0, fw2 + 28.0, 12.0), Color(0.34, 0.26, 0.24))
				d.draw_rect(Rect2(cx - fw2 * 0.5 + 18.0, fy - 180.0, fw2 - 36.0, 180.0), Color(0.03, 0.02, 0.02))
				d.draw_rect(Rect2(cx - fw2 * 0.5 + 30.0, fy - 22.0, fw2 - 60.0, 14.0), Color(0.18, 0.1, 0.07))
				# Odunlar
				d.draw_line(Vector2(cx - 40.0, fy - 12.0), Vector2(cx + 36.0, fy - 22.0), Color(0.3, 0.18, 0.1), 12.0)
				d.draw_line(Vector2(cx - 30.0, fy - 22.0), Vector2(cx + 40.0, fy - 12.0), Color(0.25, 0.15, 0.08), 10.0)
				_lights.append({"pos": Vector2(cx, fy - 56.0), "kind": "furnace", "phase": _rng.randf() * 6.28, "size": 1.5})
				d.draw_rect(Rect2(cx - 30.0, fy - 292.0, 60.0, 22.0), Color(0.3, 0.2, 0.12))  # rafın üstünde bir tabela/sandık
			_:
				pass
	# Aplikler
	var ax := gap
	while ax < width - gap * 0.4:
		d.draw_rect(Rect2(ax - 3.0, 320.0, 6.0, 20.0), Color(0.5, 0.4, 0.2))
		_lights.append({"pos": Vector2(ax, 312.0), "kind": "candle", "phase": _rng.randf() * 6.28, "size": 1.0})
		ax += gap


func _house_floor_items(d: Node2D) -> void:
	var fy := RoomLayouts.FLOOR_Y
	# Halı (zemine yatık): merkezde, desenli
	var cx := width * 0.5
	var rw := 520.0
	var rug := Color(_pal("accent").r * 0.42, _pal("accent").g * 0.2, _pal("accent").b * 0.2)
	d.draw_rect(Rect2(cx - rw * 0.5, fy + 8.0, rw, 26.0), rug)
	d.draw_rect(Rect2(cx - rw * 0.5 + 10.0, fy + 12.0, rw - 20.0, 18.0), rug.darkened(0.25))
	d.draw_rect(Rect2(cx - rw * 0.5, fy + 8.0, rw, 26.0), rug.lightened(0.3), false, 2.0)
	var dx := cx - rw * 0.5 + 40.0
	while dx < cx + rw * 0.5 - 30.0:
		d.draw_colored_polygon(PackedVector2Array([Vector2(dx, fy + 21.0), Vector2(dx + 10.0, fy + 15.0), Vector2(dx + 20.0, fy + 21.0), Vector2(dx + 10.0, fy + 27.0)]), rug.lightened(0.4))
		dx += 46.0
	# Köşelerde saksı
	for sx in [90.0, width - 90.0]:
		d.draw_rect(Rect2(sx - 20.0, fy - 38.0, 40.0, 38.0), Color(0.4, 0.2, 0.12))
		d.draw_rect(Rect2(sx - 24.0, fy - 44.0, 48.0, 8.0), Color(0.5, 0.26, 0.15))
		for k in 7:
			var a := -PI * 0.5 + (float(k) - 3.0) * 0.4
			d.draw_line(Vector2(sx, fy - 44.0), Vector2(sx, fy - 44.0) + Vector2(cos(a), sin(a)) * (46.0 + float(k % 3) * 10.0), Color(0.2, 0.42, 0.22), 6.0)


# ---------------------------------------------------------------- ışık katmanı

class DecorGlow extends Node2D:
	## Pencereden zemine inen ışık hüzmesi: katmanlı eğik şerit, içinde süzülen toz.
	func _draw_ray(p: Vector2, w: float, ph: float) -> void:
		var fy := RoomLayouts.FLOOR_Y
		var amp := 0.75 + 0.25 * sin(_t * 0.5 + ph)
		var shift := w * 0.7
		for i in 4:
			var f := float(i) / 4.0
			var inset := w * 0.5 * f
			var poly := PackedVector2Array([
				Vector2(p.x - w * 0.5 + inset, p.y),
				Vector2(p.x + w * 0.5 - inset, p.y),
				Vector2(p.x + w * 0.5 - inset + shift, fy),
				Vector2(p.x - w * 0.5 + inset + shift * 0.9, fy),
			])
			draw_colored_polygon(poly, Color(0.6, 0.7, 1.0, 0.022 * amp))
		for k in 7:
			var u := fposmod(_t * 0.025 + float(k) / 7.0 + ph, 1.0)
			var y := lerpf(p.y, fy, u)
			var cx := lerpf(p.x, p.x + shift * 0.95, u) + sin(_t * 0.6 + float(k) * 2.3) * w * 0.28
			draw_circle(Vector2(cx, y), 1.6, Color(0.85, 0.9, 1.0, 0.5 * amp * sin(u * PI)))

	var decor: RoomDecor
	var _t := 0.0
	var _spawned := false

	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

	func _process(delta: float) -> void:
		_t += delta
		if not _spawned and _t > 0.1 and not decor.lights().is_empty():
			_spawned = true
			_spawn_fx()
		queue_redraw()

	## Her ışık noktası için gerçek ışık + kıvılcım + duman (bir kez).
	func _spawn_fx() -> void:
		for l in decor.lights():
			var kind := str(l["kind"])
			var p: Vector2 = l["pos"]
			var k: float = l["size"]
			var node := Node2D.new()
			node.position = p
			node.z_index = -2
			add_child(node)
			match kind:
				"torch":
					var li := FlickerLight.make(Color(1.0, 0.68, 0.34), 1.7, 440.0 * k, node, Vector2(0.0, -14.0))
					li.flicker = 1.0
					li.phase = float(l["phase"])
					node.add_child(LightFx.embers(Vector2(0.0, -10.0), 5, 1.0 * k))
					node.add_child(LightFx.smoke(Vector2(0.0, -26.0), 3, 1.0 * k))
				"candle":
					var li2 := FlickerLight.make(Color(1.0, 0.74, 0.4), 0.9, 210.0 * k, node, Vector2(0.0, -8.0))
					li2.flicker = 1.0
					li2.phase = float(l["phase"])
					node.add_child(LightFx.embers(Vector2(0.0, -8.0), 2, 0.5 * k))
				"furnace":
					var li3 := FlickerLight.make(Color(1.0, 0.5, 0.2), 1.9, 500.0 * k, node, Vector2(0.0, -20.0))
					li3.flicker = 0.7
					li3.pulse = 0.25
					li3.pulse_speed = 1.6
					li3.phase = float(l["phase"])
					node.add_child(LightFx.embers(Vector2(0.0, -16.0), 9, 1.4 * k))
					node.add_child(LightFx.smoke(Vector2(0.0, -34.0), 3, 1.6 * k))
				"glow":
					var gc: Color = l.get("col", Color(1, 1, 1))
					var gl := FlickerLight.make(gc, 0.85, 190.0 * k, node)
					gl.pulse = 0.35
					gl.pulse_speed = 1.8
					gl.phase = float(l["phase"])
					node.add_child(LightFx.motes(60.0 * k, 50.0 * k, Color(gc, 0.8), 3, 8.0, 0.14))
				"ray":
					var wd: float = l.get("w", 60.0)
					var rl := FlickerLight.make(Color(0.62, 0.72, 1.0), 0.55, 300.0, node, Vector2(wd * 0.6, RoomLayouts.FLOOR_Y - p.y - 40.0))
					rl.pulse = 0.2
					rl.pulse_speed = 0.7
					rl.phase = float(l["phase"])
				_:
					var li4 := FlickerLight.make(Color(1.0, 0.8, 0.5), 0.7, 240.0 * k, node)
					li4.flicker = 0.5

	func _draw() -> void:
		if decor == null:
			return
		for l in decor.lights():
			var p: Vector2 = l["pos"]
			var k: float = l["size"]
			var ph: float = l["phase"]
			var flick := 0.5 + 0.5 * sin(_t * 9.0 + ph) * sin(_t * 5.3 + ph * 1.7)
			match str(l["kind"]):
				"ray":
					_draw_ray(p, float(l.get("w", 60.0)), ph)
				"glow":
					var gcol: Color = l.get("col", Color(1, 1, 1))
					var pul := 0.7 + 0.3 * sin(_t * 1.8 + ph)
					for gi in 3:
						draw_circle(p, (10.0 + 12.0 * float(2 - gi)) * k, Color(gcol, 0.05 * pul))
				"torch", "candle":
					var s := (1.0 if str(l["kind"]) == "torch" else 0.55) * k
					var warm := Color(1.0, 0.7, 0.3)
					for i in 5:
						draw_circle(p + Vector2(0.0, -8.0), (28.0 + 46.0 * float(4 - i)) * s * (0.85 + 0.15 * flick), Color(warm, 0.008 + 0.003 * flick))
					var fh := (16.0 + 8.0 * flick) * s
					draw_colored_polygon(PackedVector2Array([p + Vector2(-5.0 * s, 0.0), p + Vector2(5.0 * s, 0.0), p + Vector2(sin(_t * 7.0 + ph) * 2.0, -fh)]), Color(1.0, 0.72, 0.25, 0.95))
					draw_colored_polygon(PackedVector2Array([p + Vector2(-2.5 * s, 0.0), p + Vector2(2.5 * s, 0.0), p + Vector2(0.0, -fh * 0.55)]), Color(1.0, 0.95, 0.75))
				"furnace":
					for i in 5:
						draw_circle(p, (50.0 + 64.0 * float(4 - i)) * k * (0.9 + 0.1 * flick), Color(1.0, 0.45, 0.12, 0.01 + 0.003 * flick))
					for j in 3:
						var fh2 := (22.0 + 14.0 * sin(_t * 6.0 + ph + float(j) * 2.0)) * k
						var fx := p.x + (float(j) - 1.0) * 14.0 * k
						draw_colored_polygon(PackedVector2Array([Vector2(fx - 8.0 * k, p.y + 6.0 * k), Vector2(fx + 8.0 * k, p.y + 6.0 * k), Vector2(fx + sin(_t * 5.0 + float(j)) * 3.0, p.y - fh2)]), Color(1.0, 0.55, 0.15, 0.85))
