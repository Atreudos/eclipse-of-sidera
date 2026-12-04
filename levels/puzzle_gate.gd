class_name PuzzleGate
extends Node2D
## Bulmaca odasının mühürlü hazine kapısı: taş çerçeve, demir kuşaklı sürgülü kapak, alın taşında 5 rün yuvası.
## Bulmaca ilerledikçe (`frac` 0..1) yuvalar sırayla yanar; çözülünce kapak yukarı kayar, içerideki mum odası görünür.
## Orijin = kapının zemindeki orta noktası. Çizim: `puzzle_gate` (yoksa yer tutucu).

const OPEN_W := 164.0
const OPEN_H := 200.0
const FRAME := 24.0
const SOCKETS := 5
const SLIDE_TIME := 1.6

var frac := 0.0
var solved := false
var accent := Color(1.0, 0.82, 0.3)

var _open := 0.0
var _t := 0.0
var _dust := 0.0
var _last_open := 0.0


var _light: FlickerLight = null


func _ready() -> void:
	z_index = -2
	_light = FlickerLight.make(Color(1.0, 0.78, 0.4), 0.0, 380.0, self, Vector2(0.0, -110.0))
	_light.flicker = 0.5
	add_to_group("puzzle_gates")


func _process(delta: float) -> void:
	_t += delta
	if solved and _open < 1.0:
		_open = minf(_open + delta / SLIDE_TIME, 1.0)
		_dust = 1.0
	elif not solved and _open > 0.0:
		_open = 0.0
	_dust = maxf(_dust - delta * 0.6, 0.0)
	_light.base_energy = 0.12 + 0.55 * frac + 1.5 * open_amount()
	queue_redraw()


## Açılma 0..1 (yumuşatılmış).
func open_amount() -> float:
	return _open * _open * (3.0 - 2.0 * _open)


func _draw() -> void:
	if Art.draw(self, "puzzle_gate", Rect2(-128.0, -320.0, 256.0, 320.0), _t):
		return
	var o := open_amount()
	var stone := Color(0.25, 0.23, 0.29)
	var stone_hi := Color(0.38, 0.36, 0.43)
	var stone_lo := Color(0.13, 0.12, 0.16)
	var arch_c := Vector2(0.0, -OPEN_H)
	# --- iç mekân: mum odası (kapı açıldıkça görünür)
	var inner := PackedVector2Array([Vector2(-OPEN_W * 0.5, 0.0), Vector2(-OPEN_W * 0.5, -OPEN_H)])
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		inner.append(arch_c + Vector2(cos(a), sin(a)) * OPEN_W * 0.5)
	inner.append(Vector2(OPEN_W * 0.5, 0.0))
	draw_colored_polygon(inner, Color(0.05, 0.04, 0.06))
	if o > 0.02:
		var warm := Color(1.0, 0.72, 0.32)
		draw_colored_polygon(inner, Color(warm.r, warm.g, warm.b, 0.34 * o))
		for k in 2:
			var cx := -46.0 + 92.0 * float(k)
			var fl := 1.0 + 0.12 * sin(_t * 9.0 + float(k) * 2.0)
			draw_rect(Rect2(cx - 3.0, -52.0, 6.0, 30.0), Color(0.82, 0.78, 0.7, o))
			draw_colored_polygon(PackedVector2Array([Vector2(cx, -76.0 * fl), Vector2(cx + 7.0, -56.0), Vector2(cx, -50.0), Vector2(cx - 7.0, -56.0)]), Color(1.0, 0.8, 0.35, o))
			draw_circle(Vector2(cx, -58.0), 30.0, Color(1.0, 0.7, 0.3, 0.14 * o))
		# zemine dökülen ışık
		draw_colored_polygon(PackedVector2Array([Vector2(-OPEN_W * 0.5, 0.0), Vector2(OPEN_W * 0.5, 0.0), Vector2(OPEN_W * 0.9, 24.0), Vector2(-OPEN_W * 0.9, 24.0)]), Color(1.0, 0.72, 0.32, 0.16 * o))
	# --- sürgülü kapak (yukarı kayar; alın taşının arkasında kalır)
	var lift := o * (OPEN_H + 10.0)
	var top := -OPEN_H
	var y1 := minf(0.0 - lift, 0.0)
	if y1 > top:
		var slab := Rect2(-OPEN_W * 0.5, top, OPEN_W, y1 - top)
		draw_rect(slab, stone)
		draw_rect(slab, stone_hi, false, 2.0)
		# demir kuşaklar ve perçinler (kapakla birlikte kayar)
		for by in [-150.0, -52.0]:
			var yy: float = by - lift
			if yy > top + 6.0 and yy < 0.0 + 1.0:
				draw_rect(Rect2(-OPEN_W * 0.5, yy, OPEN_W, 14.0), Color(0.16, 0.15, 0.2))
				draw_rect(Rect2(-OPEN_W * 0.5, yy, OPEN_W, 14.0), Color(0.3, 0.29, 0.34), false, 1.5)
				for rx in [-62.0, -20.0, 20.0, 62.0]:
					draw_circle(Vector2(rx, yy + 7.0), 2.6, Color(0.44, 0.42, 0.48))
		# orta rün halkası: ilerlemeyle dolar
		var rc := Vector2(0.0, -101.0 - lift)
		if rc.y > top + 36.0:
			draw_arc(rc, 30.0, 0.0, TAU, 40, Color(0.12, 0.11, 0.15), 6.0)
			draw_arc(rc, 30.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 40, Color(accent, 0.9), 4.0)
			var star := PackedVector2Array()
			for i in 10:
				var r := 16.0 if i % 2 == 0 else 7.0
				var a := -PI * 0.5 + float(i) * PI / 5.0
				star.append(rc + Vector2(cos(a), sin(a)) * r)
			var sc := Color(0.1, 0.09, 0.13).lerp(accent, clampf(frac, 0.0, 1.0) * 0.9)
			draw_colored_polygon(star, sc)
		# kapak çatlakları (açılırken toz)
		for cx in [-58.0, 44.0]:
			draw_line(Vector2(cx, top + 8.0), Vector2(cx + 6.0, minf(top + 60.0, y1)), stone_lo, 1.5)
	# --- yan sütunlar + alın taşı (arkada kalan kapağı örter)
	var outer := PackedVector2Array([Vector2(-OPEN_W * 0.5 - FRAME, 0.0), Vector2(-OPEN_W * 0.5 - FRAME, -OPEN_H)])
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		outer.append(arch_c + Vector2(cos(a), sin(a)) * (OPEN_W * 0.5 + FRAME))
	outer.append(Vector2(OPEN_W * 0.5 + FRAME, 0.0))
	outer.append(Vector2(OPEN_W * 0.5, 0.0))
	for i in range(12, -1, -1):
		var a := PI + PI * float(i) / 12.0
		outer.append(arch_c + Vector2(cos(a), sin(a)) * OPEN_W * 0.5)
	outer.append(Vector2(-OPEN_W * 0.5, 0.0))
	draw_colored_polygon(outer, stone)
	draw_polyline(outer + PackedVector2Array([outer[0]]), stone_hi, 2.0)
	# kemer taşları (derz çizgileri)
	for i in range(1, 12):
		var a := PI + PI * float(i) / 12.0
		var d := Vector2(cos(a), sin(a))
		draw_line(arch_c + d * OPEN_W * 0.5, arch_c + d * (OPEN_W * 0.5 + FRAME), stone_lo, 2.0)
	for sy in range(-20, int(-OPEN_H), -34):
		draw_line(Vector2(-OPEN_W * 0.5 - FRAME, float(sy)), Vector2(-OPEN_W * 0.5, float(sy)), stone_lo, 2.0)
		draw_line(Vector2(OPEN_W * 0.5, float(sy - 17)), Vector2(OPEN_W * 0.5 + FRAME, float(sy - 17)), stone_lo, 2.0)
	# --- rün yuvaları: alın taşında yay üzerinde
	var lit_n := frac * float(SOCKETS)
	for k in SOCKETS:
		var a := PI + PI * (float(k) + 0.5) / float(SOCKETS)
		var p := arch_c + Vector2(cos(a), sin(a)) * (OPEN_W * 0.5 + FRAME * 0.5)
		var f := clampf(lit_n - float(k), 0.0, 1.0)
		if solved:
			f = 1.0
		draw_circle(p, 8.5, Color(0.07, 0.06, 0.09))
		draw_arc(p, 8.5, 0.0, TAU, 20, stone_hi, 1.5)
		if f > 0.0:
			var pulse := 0.85 + 0.15 * sin(_t * 4.0 + float(k))
			draw_circle(p, 5.5 * (0.5 + 0.5 * f), Color(accent, pulse))
			draw_circle(p, 17.0, Color(accent, 0.16 * f))
	# --- taban basamağı
	draw_rect(Rect2(-OPEN_W * 0.5 - FRAME - 10.0, -8.0, OPEN_W + FRAME * 2.0 + 20.0, 8.0), stone_lo)
	draw_rect(Rect2(-OPEN_W * 0.5 - FRAME - 10.0, -8.0, OPEN_W + FRAME * 2.0 + 20.0, 8.0), stone_hi, false, 1.5)
	# --- toz (açılırken)
	if _dust > 0.0:
		for i in 14:
			var h := float((i * 7919) % 100) / 100.0
			var px := -OPEN_W * 0.5 + OPEN_W * h
			var py := -4.0 - (1.0 - _dust) * (30.0 + 50.0 * h)
			draw_circle(Vector2(px, py), 3.0 + 4.0 * h, Color(0.7, 0.66, 0.6, 0.22 * _dust))
