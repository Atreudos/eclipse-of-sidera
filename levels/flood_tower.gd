class_name FloodTower
extends RefCounted
## Su baskını kulesinin PLANI (saf veri, düğüm yok): Doodle Jump gibi yukarı doğru zikzak giden platformlar, yaylar (fırlatıcı)
## ve en tepede, sağ duvarın dibinde bir çukur. `FloodEvent` bu planı kurar; testler erişilebilirliği buradan sınar.
##
## Koordinatlar oda-yereldir (y yukarı doğru eksiye gider; zemin y = RoomLayouts.FLOOR_Y).
## Erişilebilirlik kuralı (oyuncu çift zıplamayla ~210 px, tek zıplamayla ~105 px çıkar):
##  - Ardışık iki platformun yüzeyi arası en çok RISE_MAX (128 px) yükselir;
##  - kenarlar arası yatay boşluk en çok GAP_MAX (150 px).

## Zeminden sonra gelen platform sayısı (tepedeki yürüyüş yolu hariç).
const STEPS := 34
const RISE_MIN := 92.0
const RISE_MAX := 128.0
const GAP_MAX := 150.0
const THICK := 22.0
## Her bu kadar platformda bir geniş dinlenme platformu.
const REST_EVERY := 8
const REST_W := 360.0
## Tepedeki çukurun genişliği (sağ duvara bitişik).
const PIT_W := 260.0
const WALK_W := 150.0
## Kenar payı: platformlar duvara bu kadar yaklaşmaz.
const MARGIN := 80.0
## Yaylı platformlar (fırlatıcı): her bu kadar platformdan birinde (son platformlarda yok).
const SPRING_EVERY := 6
const SPRING_FROM := 4
const SPRING_POWER := 1120.0
## Çukurun altındaki karanlık sütun ve suyun tepeden ne kadar altında duracağı.
const PIT_DEPTH := 900.0
const WATER_BELOW_TOP := 560.0


## Planı üretir. Dönüş:
##  rungs     Array[Rect2]  basamak platformları (sol üst köşe + boyut), aşağıdan yukarıya
##  springs   Array[Vector2] yay (fırlatıcı) konumları (platform yüzeyinin ortası)
##  walk      Rect2          tepedeki yürüyüş yolu (çukura giden)
##  pit       Rect2          çukur boşluğu (yüzeyden aşağı PIT_DEPTH)
##  top_y     float          yürüyüş yolunun yüzeyi
##  water_stop float         suyun duracağı en yüksek yer
static func plan(seed_value: int, width: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var rungs: Array[Rect2] = []
	var springs: Array[Vector2] = []
	var y := RoomLayouts.FLOOR_Y
	var cx := width * 0.5
	var prev_w := 420.0
	var hi_limit := width - PIT_W - MARGIN
	for i in STEPS:
		var rise := rng.randf_range(RISE_MIN, RISE_MAX)
		var w := rng.randf_range(160.0, 220.0)
		var spring := i >= SPRING_FROM and i % SPRING_EVERY == SPRING_FROM % SPRING_EVERY and i < STEPS - 8
		if i == 0:
			rise = 96.0
			w = 420.0
		elif i % REST_EVERY == REST_EVERY - 1:
			w = REST_W
		elif spring:
			w = maxf(w, 210.0)
		y -= rise
		var lo := MARGIN + w * 0.5
		var hi := (hi_limit if i >= STEPS - 10 else width - MARGIN) - w * 0.5
		var nx := cx
		if i > 0:
			var reach := minf((prev_w + w) * 0.5 + GAP_MAX - 24.0, 330.0)
			var dx := rng.randf_range(minf(120.0, reach), reach)
			var dir := -1.0 if rng.randf() < 0.5 else 1.0
			nx = cx + dir * dx
			if nx < lo or nx > hi:
				nx = cx - dir * dx
			nx = clampf(nx, lo, hi)
		else:
			nx = clampf(cx + rng.randf_range(-120.0, 120.0), lo, hi)
		rungs.append(Rect2(nx - w * 0.5, y, w, THICK))
		if spring:
			springs.append(Vector2(nx, y))
		cx = nx
		prev_w = w
	var top_y := y - rng.randf_range(RISE_MIN, RISE_MAX - 10.0)
	var walk_x0 := MARGIN
	var walk_x1 := width - PIT_W
	var walk := Rect2(walk_x0, top_y, walk_x1 - walk_x0, THICK)
	var pit := Rect2(walk_x1, top_y, PIT_W, PIT_DEPTH)
	return {
		"rungs": rungs, "springs": springs, "walk": walk, "pit": pit,
		"top_y": top_y, "water_stop": top_y + WATER_BELOW_TOP,
	}


## Plandaki yükseklik (zeminden tepeye) px.
static func height_of(p: Dictionary) -> float:
	return RoomLayouts.FLOOR_Y - float(p["top_y"])


## Plan kurallara uyuyor mu? Sorunların listesi (boşsa sağlam). Testler ve geliştirme denetimi kullanır.
static func problems(p: Dictionary, width: float) -> Array[String]:
	var out: Array[String] = []
	var rungs: Array = p["rungs"]
	var prev := Rect2(0.0, RoomLayouts.FLOOR_Y, width, 0.0)  # zemin
	for i in rungs.size():
		var r: Rect2 = rungs[i]
		var rise := prev.position.y - r.position.y
		if rise < 60.0 or rise > RISE_MAX + 0.01:
			out.append("platform %d: yükseliş %.0f (60..%.0f olmalı)" % [i, rise, RISE_MAX])
		var gap := maxf(maxf(r.position.x - prev.end.x, prev.position.x - r.end.x), 0.0)
		if i > 0 and gap > GAP_MAX + 0.01:
			out.append("platform %d: yatay boşluk %.0f (en çok %.0f)" % [i, gap, GAP_MAX])
		if r.position.x < MARGIN - 0.01 or r.end.x > width - MARGIN + 0.01:
			out.append("platform %d duvara çok yakın" % i)
		if i >= rungs.size() - 10 and r.end.x > width - PIT_W - MARGIN + 0.01:
			out.append("platform %d çukur sütununa giriyor" % i)
		prev = r
	var walk: Rect2 = p["walk"]
	var last: Rect2 = rungs[rungs.size() - 1]
	var rise_top := last.position.y - walk.position.y
	if rise_top < 60.0 or rise_top > RISE_MAX + 0.01:
		out.append("yürüyüş yoluna yükseliş %.0f" % rise_top)
	if last.end.x < walk.position.x or last.position.x > walk.end.x:
		out.append("son platform yürüyüş yolunun altında değil")
	var pit: Rect2 = p["pit"]
	if absf(pit.end.x - width) > 0.01:
		out.append("çukur sağ duvara bitişik değil")
	if absf(walk.end.x - pit.position.x) > 0.01:
		out.append("yürüyüş yolu çukurda bitmiyor")
	for s: Vector2 in (p["springs"] as Array):
		var on := false
		for r: Rect2 in rungs:
			if absf(r.position.y - s.y) < 0.5 and s.x >= r.position.x + 40.0 and s.x <= r.end.x - 40.0:
				on = true
		if not on:
			out.append("yay platformun üstünde değil (%.0f, %.0f)" % [s.x, s.y])
	return out
