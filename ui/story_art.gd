class_name StoryArt
extends RefCounted
## Hikâye sahnelerinin (açılış, final) koddan çizilen küçük resimleri: çizim dosyası beklemez, yer tutucudur.
## `draw(ci, ad, rect, t, args)` resmi `rect` içine çizer; `t` resmin başlangıcından beri geçen süredir (sn).
## Animasyonlu resimler `<ad>_from` / `<ad>_to` / `span` ayarlarıyla `span` saniyede bir değerden ötekine akar.
##
## Resimler: "flame" (fener ve alev), "sky" (on iki fener, kule), "rain_door" (yağmurlu kapı, iki kişi),
## "hand" (kapanan kapıya uzanan küçük el), "eclipse" (güneş, ay, korona).

const GOLD := Color(1.0, 0.8, 0.35)
const SKY_TOP := Color(0.02, 0.03, 0.09)
const SKY_LOW := Color(0.11, 0.07, 0.18)
const STONE := Color(0.09, 0.08, 0.13)
const METAL := Color(0.48, 0.43, 0.52)


static func draw(ci: CanvasItem, art: String, rect: Rect2, t: float, args: Dictionary = {}) -> void:
	match art:
		"flame":
			_flame(ci, rect, t, args)
		"sky":
			_sky(ci, rect, t, args)
		"rain_door":
			_rain_door(ci, rect, t, args)
		"hand":
			_hand(ci, rect, t, args)
		"eclipse":
			_eclipse(ci, rect, t, args)


const KNOWN := ["flame", "sky", "rain_door", "hand", "eclipse"]


## `<anahtar>_from` ile `<anahtar>_to` arasında `span` saniyede akan değer (ayar yoksa `default`).
static func ramp(args: Dictionary, key: String, t: float, default: float) -> float:
	var a := float(args.get(key + "_from", args.get(key, default)))
	var b := float(args.get(key + "_to", a))
	var span := maxf(float(args.get("span", 4.0)), 0.1)
	var k := clampf(t / span, 0.0, 1.0)
	return lerpf(a, b, k * k * (3.0 - 2.0 * k))


## Yağmur çizgileri: sabit tohumlu, zamanla akar.
static func _rain(ci: CanvasItem, rect: Rect2, t: float, count: int, alpha: float) -> void:
	for i in count:
		var fx := fposmod(float(i * 7919 % 1000) / 1000.0 + t * 0.03 * (0.8 + float(i % 4) * 0.12), 1.0)
		var fy := fposmod(float(i * 104729 % 1000) / 1000.0 + t * (0.9 + float(i % 5) * 0.15), 1.0)
		var p := rect.position + Vector2(fx * rect.size.x, fy * rect.size.y)
		ci.draw_line(p, p + Vector2(-3.0, 15.0), Color(0.7, 0.8, 1.0, alpha), 1.5)


## Küçük fener: cam gövde, kapak, kulp ve içinde titreyen alev. `k` 0 = sönük, 1 = tam yanık.
static func lantern(ci: CanvasItem, c: Vector2, scale: float, k: float, t: float) -> void:
	var s := scale
	var flick := 0.88 + 0.12 * sin(t * 9.0) * sin(t * 5.3 + 1.0)
	if k > 0.02:
		for i in 6:
			ci.draw_circle(c + Vector2(0.0, -8.0 * s), (150.0 - float(i) * 22.0) * s * flick * (0.35 + 0.65 * k), Color(1.0, 0.7, 0.25, 0.03 * k))
	var body := Rect2(c.x - 20.0 * s, c.y - 40.0 * s, 40.0 * s, 64.0 * s)
	ci.draw_rect(body, Color(0.1, 0.09, 0.14))
	ci.draw_rect(Rect2(c.x - 14.0 * s, c.y - 34.0 * s, 28.0 * s, 52.0 * s), Color(1.0, 0.78, 0.4, 0.06 + 0.3 * k))
	ci.draw_rect(body, METAL, false, maxf(2.0 * s, 1.0))
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(c.x - 27.0 * s, c.y - 40.0 * s), Vector2(c.x + 27.0 * s, c.y - 40.0 * s),
		Vector2(c.x + 13.0 * s, c.y - 54.0 * s), Vector2(c.x - 13.0 * s, c.y - 54.0 * s)]), METAL.darkened(0.15))
	ci.draw_arc(Vector2(c.x, c.y - 56.0 * s), 12.0 * s, PI, TAU, 14, METAL, maxf(2.0 * s, 1.0))
	ci.draw_rect(Rect2(c.x - 25.0 * s, c.y + 24.0 * s, 50.0 * s, 8.0 * s), METAL.darkened(0.15))
	if k > 0.02:
		var h := 30.0 * s * k * (0.85 + 0.15 * sin(t * 11.0))
		var sway := sin(t * 7.0) * 2.0 * s
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(c.x - 9.0 * s, c.y + 12.0 * s), Vector2(c.x - 6.0 * s, c.y - 4.0 * s),
			Vector2(c.x + sway, c.y - 4.0 * s - h), Vector2(c.x + 6.0 * s, c.y - 4.0 * s), Vector2(c.x + 9.0 * s, c.y + 12.0 * s)]),
			Color(1.0, 0.6, 0.18, 0.95))
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(c.x - 4.0 * s, c.y + 12.0 * s), Vector2(c.x - 3.0 * s, c.y + 2.0 * s),
			Vector2(c.x + sway * 0.5, c.y + 2.0 * s - h * 0.45), Vector2(c.x + 3.0 * s, c.y + 2.0 * s), Vector2(c.x + 4.0 * s, c.y + 12.0 * s)]),
			Color(1.0, 0.92, 0.6, 0.95))


static func _flame(ci: CanvasItem, rect: Rect2, t: float, args: Dictionary) -> void:
	lantern(ci, rect.get_center() + Vector2(0.0, 24.0), float(args.get("scale", 1.7)), ramp(args, "k", t, 1.0), t)


## On iki fener bir yay çizer; kulenin tepesinde dururlar. `lit`: yanan fener sayısı (kesirli: sönen/yanan geçiş).
## `pulse_last`: son (12.) fener yavaşça atar (final). Fenerler söndükçe gökyüzü de kararır.
static func _sky(ci: CanvasItem, rect: Rect2, t: float, args: Dictionary) -> void:
	var lit := ramp(args, "lit", t, 12.0)
	var glow := clampf(lit / 12.0, 0.0, 1.0)
	var bands := 10
	for i in bands:
		var y0 := rect.position.y + rect.size.y * float(i) / float(bands)
		var col := SKY_TOP.lerp(SKY_LOW, float(i) / float(bands - 1)).lerp(Color(0.01, 0.01, 0.03), 0.65 * (1.0 - glow))
		ci.draw_rect(Rect2(rect.position.x, y0, rect.size.x, rect.size.y / float(bands) + 1.0), col)
	for i in 46:
		var p := rect.position + Vector2(float(i * 7919 % 1000) / 1000.0 * rect.size.x, float(i * 104729 % 1000) / 1000.0 * rect.size.y * 0.8)
		var tw := 0.4 + 0.6 * absf(sin(t * (0.6 + float(i % 7) * 0.2) + float(i)))
		ci.draw_circle(p, 1.0 + float(i % 3) * 0.4, Color(1.0, 0.95, 0.85, (0.25 + 0.4 * glow) * tw))
	var base := rect.get_center() + Vector2(0.0, 56.0)
	var sag := (1.0 - glow) * 26.0
	for i in 12:
		var a := lerpf(PI * 1.08, PI * 1.92, float(i) / 11.0)
		var p := base + Vector2(cos(a) * rect.size.x * 0.43, sin(a) * rect.size.y * 0.5 + sag * sin(float(i) / 11.0 * PI))
		var on := clampf(lit - float(i), 0.0, 1.0)
		if bool(args.get("pulse_last", false)) and i == 11:
			on = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 2.4))
		var fl := 0.85 + 0.15 * sin(t * 6.0 + float(i) * 1.7)
		if on > 0.01:
			ci.draw_circle(p, 26.0 * fl * on, Color(1.0, 0.75, 0.3, 0.12 * on))
			ci.draw_circle(p, 12.0 * fl * on, Color(1.0, 0.8, 0.4, 0.2 * on))
		ci.draw_rect(Rect2(p.x - 5.0, p.y - 8.0, 10.0, 16.0), Color(0.2, 0.18, 0.25).lerp(GOLD, on))
		ci.draw_line(p + Vector2(0.0, -8.0), p + Vector2(0.0, -14.0), Color(0.45, 0.4, 0.5), 2.0)
	# Kule: aşağı doğru genişleyen koyu gövde, küçük pencereler, tepede bir ışık hüzmesi.
	var bottom := rect.end.y + 4.0
	var top := base.y - 8.0
	var cx := rect.get_center().x
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 34.0, top), Vector2(cx + 34.0, top), Vector2(cx + 62.0, bottom), Vector2(cx - 62.0, bottom)]), STONE)
	ci.draw_polyline(PackedVector2Array([Vector2(cx - 34.0, top), Vector2(cx - 62.0, bottom)]), Color(1, 1, 1, 0.08), 2.0)
	ci.draw_rect(Rect2(cx - 40.0, top - 8.0, 80.0, 10.0), STONE.lightened(0.05))
	for i in 5:
		var wy := top + 30.0 + float(i) * 42.0
		if wy < bottom - 20.0:
			var wl := clampf(lit / 12.0 * 2.0 - float(i) * 0.15, 0.0, 1.0)
			ci.draw_rect(Rect2(cx - 5.0, wy, 10.0, 16.0), Color(0.12, 0.1, 0.16).lerp(Color(1.0, 0.8, 0.4), 0.8 * wl))


## Kule kapısı, yağmur ve iki kişi. `phase` 0'da ikisi de kapıda; 1'e doğru uzun olan yukarı, içeri çıkıp kaybolur,
## küçük olan kapıda tek başına kalır.
static func _rain_door(ci: CanvasItem, rect: Rect2, t: float, args: Dictionary) -> void:
	var phase := ramp(args, "phase", t, 0.0)
	ci.draw_rect(rect, Color(0.03, 0.04, 0.08))
	var cx := rect.get_center().x
	var ground := rect.end.y - 46.0
	# Kulenin alt kısmı
	ci.draw_rect(Rect2(cx - 170.0, rect.position.y - 4.0, 340.0, ground - rect.position.y + 4.0), STONE)
	for r in 7:
		var y := rect.position.y + 20.0 + float(r) * 46.0
		ci.draw_line(Vector2(cx - 170.0, y), Vector2(cx + 170.0, y), Color(1, 1, 1, 0.04), 2.0)
	# Kapı: kemerli, içeriden sıcak ışık
	var dw := 96.0
	var dh := 150.0
	var arch := PackedVector2Array([Vector2(cx - dw * 0.5, ground), Vector2(cx - dw * 0.5, ground - dh)])
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		arch.append(Vector2(cx + cos(a) * dw * 0.5, ground - dh + sin(a) * dw * 0.5))
	arch.append(Vector2(cx + dw * 0.5, ground))
	ci.draw_colored_polygon(arch, Color(0.95, 0.66, 0.28, 0.55 + 0.08 * sin(t * 3.0)))
	ci.draw_rect(Rect2(cx - dw * 0.5 - 6.0, ground - dh, 6.0, dh), STONE.darkened(0.3))
	ci.draw_rect(Rect2(cx + dw * 0.5, ground - dh, 6.0, dh), STONE.darkened(0.3))
	# Basamak ve zemin
	ci.draw_rect(Rect2(rect.position.x, ground, rect.size.x, rect.end.y - ground), Color(0.05, 0.05, 0.09))
	ci.draw_rect(Rect2(cx - 130.0, ground, 260.0, 10.0), STONE.lightened(0.1))
	ci.draw_rect(Rect2(cx - 150.0, ground + 10.0, 300.0, 10.0), STONE.lightened(0.06))
	# Kapıdan sızan ışık zemine vurur
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(cx - dw * 0.5, ground + 20.0), Vector2(cx + dw * 0.5, ground + 20.0), Vector2(cx + 120.0, rect.end.y), Vector2(cx - 120.0, rect.end.y)]),
		Color(0.95, 0.66, 0.28, 0.07))
	# Küçük olan: kapıda, kolu uzun olana doğru kalkık
	var sx := cx + 44.0
	_person(ci, Vector2(sx, ground + 10.0), 0.62, Color(0.82, 0.72, 0.6), 1.0, -1.0, 0.8 + 0.2 * sin(t * 2.0))
	# Uzun olan: phase arttıkça kapıya doğru yürür ve kaybolur
	var walk := clampf(phase, 0.0, 1.0)
	var tx := lerpf(cx - 70.0, cx - 6.0, walk)
	var fade := 1.0 - clampf((phase - 0.55) / 0.45, 0.0, 1.0)
	if fade > 0.01:
		_person(ci, Vector2(tx, ground + 10.0 - walk * 12.0), 1.0, Color(0.62, 0.6, 0.78), fade, 1.0, 0.0)
	_rain(ci, rect, t, 70, 0.32)


## Bir insan silueti: pelerin, baş ve (isteğe bağlı) kalkık kol. `reach`: kolun kalkma miktarı (0..1), `dir`: kolun yönü.
static func _person(ci: CanvasItem, foot: Vector2, scale: float, col: Color, alpha: float, dir: float, reach: float) -> void:
	var c := Color(col.r, col.g, col.b, alpha)
	var h := 70.0 * scale
	var w := 26.0 * scale
	ci.draw_colored_polygon(PackedVector2Array([
		foot + Vector2(-w * 0.5, 0.0), foot + Vector2(w * 0.5, 0.0), foot + Vector2(w * 0.28, -h), foot + Vector2(-w * 0.28, -h)]), c)
	ci.draw_circle(foot + Vector2(0.0, -h - 8.0 * scale), 9.0 * scale, c.lightened(0.1))
	if reach > 0.0:
		var shoulder := foot + Vector2(dir * w * 0.28, -h * 0.8)
		ci.draw_line(shoulder, shoulder + Vector2(dir * 22.0 * scale, -22.0 * scale * reach), c, maxf(3.0 * scale, 2.0))


## Kapanan kapı ve ona uzanan küçük el: ışık aralığı daralır, el titrer.
static func _hand(ci: CanvasItem, rect: Rect2, t: float, args: Dictionary) -> void:
	var close := ramp(args, "close", t, 0.0)
	ci.draw_rect(rect, Color(0.02, 0.02, 0.04))
	var c := rect.get_center()
	var dw := 220.0
	var dh := 300.0
	var door := Rect2(c.x - dw * 0.5, c.y - dh * 0.5 + 10.0, dw, dh)
	ci.draw_rect(door, Color(0.1, 0.07, 0.07))
	ci.draw_rect(door, Color(0.28, 0.2, 0.17), false, 3.0)
	var slit := lerpf(64.0, 0.0, close)
	if slit > 0.5:
		var sr := Rect2(c.x - slit * 0.5, door.position.y + 4.0, slit, dh - 4.0)
		ci.draw_rect(sr, Color(1.0, 0.82, 0.5, 0.9))
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(sr.position.x, sr.end.y), Vector2(sr.end.x, sr.end.y), Vector2(sr.end.x + slit * 1.6, rect.end.y), Vector2(sr.position.x - slit * 1.6, rect.end.y)]),
			Color(1.0, 0.82, 0.5, 0.1))
	# Kapı kanatları (sol ve sağ) aralığı örter
	ci.draw_rect(Rect2(door.position.x, door.position.y, dw * 0.5 - slit * 0.5, dh), Color(0.16, 0.11, 0.1))
	ci.draw_rect(Rect2(c.x + slit * 0.5, door.position.y, dw * 0.5 - slit * 0.5, dh), Color(0.16, 0.11, 0.1))
	# Küçük el: kapıya doğru uzanır; kapı kapandıkça yavaşça düşer.
	var tremble := Vector2(sin(t * 17.0), cos(t * 13.0)) * 1.2 * (1.0 - close * 0.6)
	var base := Vector2(door.position.x - 64.0 + close * 12.0, door.end.y - 96.0 + close * 34.0) + tremble
	_small_hand(ci, base, 1.0 - close * 0.35)
	_rain(ci, rect, t, 40, 0.18)


static func _small_hand(ci: CanvasItem, p: Vector2, alpha: float) -> void:
	var skin := Color(0.92, 0.76, 0.62, alpha)
	var shade := Color(0.5, 0.4, 0.34, alpha)
	ci.draw_rect(Rect2(p.x - 70.0, p.y - 6.0, 62.0, 22.0), shade)                     # kol (yağmurda ıslak)
	ci.draw_rect(Rect2(p.x - 10.0, p.y - 10.0, 30.0, 26.0), skin)                       # avuç
	for i in 4:
		var fy := p.y - 10.0 + float(i) * 6.5
		ci.draw_rect(Rect2(p.x + 20.0, fy, 22.0 - float(absi(i - 1)) * 2.0, 5.0), skin)  # parmaklar
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(p.x - 6.0, p.y - 10.0), Vector2(p.x + 8.0, p.y - 10.0), Vector2(p.x + 20.0, p.y - 26.0), Vector2(p.x + 12.0, p.y - 28.0)]), skin)  # başparmak


## Tutulma: güneş diski, üstünden geçen ay ve korona. `k` 0 = ay uzakta, 1 = tam örtülü.
static func _eclipse(ci: CanvasItem, rect: Rect2, t: float, args: Dictionary) -> void:
	var k := ramp(args, "k", t, 0.0)
	var dark := Color(0.02, 0.025, 0.07).lerp(Color(0.0, 0.0, 0.01), k)
	ci.draw_rect(rect, dark)
	for i in 50:
		var p := rect.position + Vector2(float(i * 7919 % 1000) / 1000.0 * rect.size.x, float(i * 104729 % 1000) / 1000.0 * rect.size.y)
		var tw := 0.4 + 0.6 * absf(sin(t * (0.5 + float(i % 6) * 0.2) + float(i)))
		ci.draw_circle(p, 1.0 + float(i % 3) * 0.4, Color(1.0, 0.95, 0.85, (0.05 + 0.5 * k * k) * tw))
	var c := rect.get_center() + Vector2(0.0, -8.0)
	var r := 74.0
	# Korona: ışınlar, örtülme ilerledikçe belirginleşir.
	var ray_a := 0.04 + 0.5 * k * k
	for i in 30:
		var a := TAU * float(i) / 30.0 + t * 0.05
		var ray_len := r * (1.5 + 0.9 * absf(sin(float(i) * 2.3 + t * 0.7))) * (0.6 + 0.4 * k)
		var d := Vector2(cos(a), sin(a))
		var n := Vector2(-d.y, d.x)
		ci.draw_colored_polygon(PackedVector2Array([c + d * r * 0.9 + n * 5.0, c + d * (r + ray_len), c + d * r * 0.9 - n * 5.0]), Color(1.0, 0.85, 0.5, ray_a))
	for i in 5:
		ci.draw_circle(c, r + 40.0 - float(i) * 8.0, Color(1.0, 0.8, 0.4, 0.05 + 0.03 * k))
	ci.draw_circle(c, r, Color(1.0, 0.86, 0.5))
	ci.draw_circle(c, r * 0.86, Color(1.0, 0.93, 0.7))
	# Ay: soldan gelir.
	var mx := c.x - lerpf(r * 2.7, 0.0, k)
	ci.draw_circle(Vector2(mx, c.y + lerpf(-10.0, 0.0, k)), r * 1.02, Color(0.0, 0.0, 0.01))
	ci.draw_arc(Vector2(mx, c.y + lerpf(-10.0, 0.0, k)), r * 1.02, 0.0, TAU, 48, Color(0.5, 0.4, 0.7, 0.35), 2.0)
	# Tam örtülmede kenarda elmas halka parlaması.
	if k > 0.9:
		var f := clampf((k - 0.9) / 0.1, 0.0, 1.0)
		ci.draw_circle(c + Vector2(r * 0.72, -r * 0.7), 9.0 * f, Color(1.0, 1.0, 0.9, 0.95))
		ci.draw_circle(c + Vector2(r * 0.72, -r * 0.7), 24.0 * f, Color(1.0, 0.95, 0.8, 0.2))
	# Altta küçük kule siluet'i: sahne yerli yerinde dursun.
	var gy := rect.end.y - 8.0
	ci.draw_colored_polygon(PackedVector2Array([Vector2(c.x - 16.0, gy - 64.0), Vector2(c.x + 16.0, gy - 64.0), Vector2(c.x + 26.0, gy), Vector2(c.x - 26.0, gy)]), Color(0.0, 0.0, 0.01))
