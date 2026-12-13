class_name TowerBack
extends Node2D
## Su baskını kulesinin arka planı. Oda tavanının üstünde yükselen taş şaft, en tepede fırtınalı gökyüzü ve TUTULMA
## (altın halkalı siyah güneş). Şaftın dibi (y >= 0) odanın kendi dekoruyla çizilir; burası y < 70'ten yukarısıdır.
## Statik çizim bir kez yapılır (önbelleğe alınır); meşale alevleri `TowerLights` çocuğunda canlanır. Yer tutucu görsel.

const BRICK_H := 64.0
const BRICK_W := 128.0
const NICHE_EVERY := 560.0
const TORCH_EVERY := 480.0
## Şaft duvarının bittiği yer, yürüyüş yolunun bu kadar üstü; ondan yukarısı gökyüzü.
const SHAFT_OVER := 280.0
const SKY_H := 1500.0

var width := 1600.0
var top_y := -3500.0
var palette: Dictionary = {}

var _lights: TowerLights = null


func shaft_top() -> float:
	return top_y - SHAFT_OVER


func _ready() -> void:
	_lights = TowerLights.new()
	_lights.name = "TowerLights"
	_lights.width = width
	_lights.top_y = shaft_top()
	_lights.accent = palette.get("accent", Color(0.4, 0.9, 0.85))
	add_child(_lights)
	queue_redraw()


func _pal(key: String, fallback: Color) -> Color:
	return palette.get(key, fallback)


func _draw() -> void:
	var wall := _pal("wall", Color(0.05, 0.08, 0.09))
	var pillar := _pal("pillar", Color(0.07, 0.11, 0.12))
	var accent := _pal("accent", Color(0.4, 0.9, 0.85))
	var st := shaft_top()
	var bottom := 70.0
	_draw_sky(st, accent)
	# Şaftın arka duvarı
	draw_rect(Rect2(-60.0, st, width + 120.0, bottom - st), wall)
	var brick_line := wall.lightened(0.07)
	brick_line.a = 0.55
	var rows := int((bottom - st) / BRICK_H) + 1
	for r in rows:
		var y := st + float(r) * BRICK_H
		draw_line(Vector2(0.0, y), Vector2(width, y), brick_line, 2.0)
		var off := 0.0 if r % 2 == 0 else BRICK_W * 0.5
		var x := off
		while x < width:
			draw_line(Vector2(x, y), Vector2(x, y + BRICK_H), brick_line, 2.0)
			x += BRICK_W
	# Yükseklik arttıkça duvar yavaşça aydınlanır (gökyüzüne yaklaşılıyor): üstte açık bir sis.
	var haze_h := 1500.0
	var strips := 15
	for i in strips:
		var k := float(i) / float(strips)
		var y0 := st + haze_h * k
		draw_rect(Rect2(-60.0, y0, width + 120.0, haze_h / float(strips) + 1.0), Color(accent.r, accent.g, accent.b, 0.05 * (1.0 - k)))
	# Yan sütunlar (şaftın kenarları)
	for side in 2:
		var x0 := -20.0 if side == 0 else width - 70.0
		draw_rect(Rect2(x0, st - 30.0, 90.0, bottom - st + 30.0), pillar)
		draw_rect(Rect2(x0 + (70.0 if side == 0 else 0.0), st - 30.0, 20.0, bottom - st + 30.0), pillar.darkened(0.35))
		var yy := bottom - 150.0
		while yy > st:
			draw_rect(Rect2(x0, yy, 90.0, 12.0), pillar.lightened(0.1))
			yy -= 300.0
	# Duvar nişleri: yüksekliği hissettiren, hafif parlayan kemerli pencereler
	var n := 0
	var ny := bottom - 420.0
	while ny > st + 160.0:
		var nx := width * (0.27 if n % 2 == 0 else 0.73)
		_niche(Vector2(nx, ny), accent)
		ny -= NICHE_EVERY
		n += 1
	# Siperlik: şaftın üst kenarında dişler
	var mx := -10.0
	while mx < width:
		draw_rect(Rect2(mx, st - 46.0, 92.0, 48.0), pillar)
		draw_rect(Rect2(mx, st - 46.0, 92.0, 5.0), pillar.lightened(0.14))
		mx += 156.0


func _niche(c: Vector2, accent: Color) -> void:
	var w := 92.0
	var h := 170.0
	var body := Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h)
	draw_rect(body, Color(0.01, 0.02, 0.03))
	draw_circle(Vector2(c.x, body.position.y), w * 0.5, Color(0.01, 0.02, 0.03))
	draw_rect(Rect2(body.position.x + 10.0, body.position.y - w * 0.5 + 10.0, w - 20.0, h + w * 0.5 - 20.0), Color(accent.r, accent.g, accent.b, 0.1))
	draw_arc(Vector2(c.x, body.position.y), w * 0.5, PI, TAU, 16, Color(accent.r, accent.g, accent.b, 0.55), 3.0)
	draw_line(body.position, body.position + Vector2(0.0, h), Color(accent.r, accent.g, accent.b, 0.55), 3.0)
	draw_line(body.position + Vector2(w, 0.0), body.position + Vector2(w, h), Color(accent.r, accent.g, accent.b, 0.55), 3.0)
	draw_line(body.position + Vector2(0.0, h), body.position + Vector2(w, h), Color(accent.r, accent.g, accent.b, 0.55), 3.0)


## Fırtınalı gece gökyüzü, yıldızlar, bulutlar ve tutulma.
func _draw_sky(st: float, accent: Color) -> void:
	var sky_top := st - SKY_H
	var strips := 40
	var c0 := Color(0.012, 0.014, 0.04)
	var c1 := Color(0.07, 0.12, 0.16)
	for i in strips:
		var k := float(i) / float(strips - 1)
		var y0 := sky_top + SKY_H * float(i) / float(strips)
		draw_rect(Rect2(-400.0, y0, width + 800.0, SKY_H / float(strips) + 1.5), c0.lerp(c1, pow(k, 1.6)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	for i in 110:
		var sx := rng.randf_range(-300.0, width + 300.0)
		var sy := sky_top + pow(rng.randf(), 1.5) * SKY_H * 0.9
		var sr := rng.randf_range(0.8, 2.4)
		draw_circle(Vector2(sx, sy), sr, Color(1.0, 0.96, 0.85, rng.randf_range(0.35, 0.9)))
	# Tutulma: altın halka, siyah disk
	var ec := Vector2(width * 0.34, st - 640.0)
	for j in 7:
		var rr := 150.0 + 26.0 * float(j)
		draw_circle(ec, rr, Color(1.0, 0.82, 0.4, 0.035 * float(7 - j) / 7.0 + 0.004))
	draw_circle(ec, 142.0, Color(1.0, 0.85, 0.5, 0.9))
	draw_circle(ec + Vector2(-9.0, 4.0), 140.0, Color(0.008, 0.008, 0.02))
	draw_arc(ec, 143.0, 0.0, TAU, 72, Color(1.0, 0.9, 0.6, 0.85), 3.0)
	# Bulutlar: koyu, düz tabanlı yığınlar
	rng.seed = 311
	for i in 16:
		var cx := rng.randf_range(-200.0, width + 200.0)
		var cy := sky_top + rng.randf_range(0.2, 0.98) * SKY_H
		var cw := rng.randf_range(260.0, 520.0)
		for j in 4:
			draw_circle(Vector2(cx + (float(j) - 1.5) * cw * 0.22, cy - float(j % 2) * 26.0), cw * rng.randf_range(0.12, 0.2), Color(0.03, 0.05, 0.07, 0.62))
		draw_rect(Rect2(cx - cw * 0.45, cy, cw * 0.9, 30.0), Color(0.03, 0.05, 0.07, 0.62))
	# Ufukta yakın soluk ışık (şaftın dışı)
	draw_rect(Rect2(-400.0, st - 120.0, width + 800.0, 130.0), Color(accent.r, accent.g, accent.b, 0.06))
