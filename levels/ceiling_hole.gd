class_name CeilingHole
extends Node2D
## Slime lobisinin tavanındaki delik: üstteki katın taşkınından su damlar. Oyuncu bu delikten düşüp Slime'ın üstüne iner.
## Orijin = deliğin tavandaki orta noktası (y = 0). Yer tutucu görsel.

const HALF_W := 96.0

var _t := 0.0


func _ready() -> void:
	z_index = -2


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# Karanlık, kırık kenarlı açıklık
	var pts := PackedVector2Array([
		Vector2(-HALF_W, -12.0), Vector2(HALF_W, -12.0), Vector2(HALF_W - 6.0, 22.0), Vector2(HALF_W - 26.0, 40.0),
		Vector2(HALF_W - 52.0, 26.0), Vector2(HALF_W - 80.0, 52.0), Vector2(0.0, 34.0), Vector2(-HALF_W + 70.0, 58.0),
		Vector2(-HALF_W + 38.0, 30.0), Vector2(-HALF_W + 14.0, 46.0), Vector2(-HALF_W + 4.0, 20.0),
	])
	draw_colored_polygon(pts, Color(0.01, 0.015, 0.03))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.45, 0.5, 0.58, 0.8), 2.0)
	# Damlalar
	for i in 5:
		var phase := fposmod(_t * (0.55 + 0.11 * float(i)) + float(i) * 0.37, 1.0)
		var x := (float(i) - 2.0) * 34.0 + 6.0 * sin(float(i) * 3.1)
		var y := 20.0 + phase * 560.0
		draw_line(Vector2(x, y), Vector2(x, y + 12.0), Color(0.62, 0.82, 1.0, 0.55 * (1.0 - phase * 0.4)), 2.0)
