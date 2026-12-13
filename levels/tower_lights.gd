class_name TowerLights
extends Node2D
## Kule şaftının meşaleleri: yan sütunlara dönüşümlü asılı, titreyen alev + gerçek ışık (FlickerLight).
## Yalnız kameranın yakınındaki alevler çizilir. Yer tutucu görsel.

const EVERY := 480.0

var width := 1600.0
## Şaftın en üst yeri (bunun üstünde meşale yok).
var top_y := -3500.0
var accent := Color(0.4, 0.9, 0.85)

var _t := 0.0
var _spots: Array[Vector2] = []


func _ready() -> void:
	var y := 70.0 - 300.0
	var i := 0
	while y > top_y + 200.0:
		var x := 52.0 if i % 2 == 0 else width - 52.0
		_spots.append(Vector2(x, y))
		FlickerLight.make(Color(1.0, 0.78, 0.45), 0.85, 420.0, self, Vector2(x, y - 22.0)).flicker = 0.6
		y -= EVERY
		i += 1


func spots() -> Array[Vector2]:
	return _spots


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var cam := get_viewport().get_camera_2d()
	var cy := 0.0
	if cam != null:
		cy = to_local(cam.get_screen_center_position()).y
	for k in _spots.size():
		var p := _spots[k]
		if absf(p.y - cy) > 700.0:
			continue
		var dir := 1.0 if p.x < width * 0.5 else -1.0
		# Demir kol ve çanak
		draw_line(p + Vector2(-dir * 16.0, 10.0), p + Vector2(0.0, 4.0), Color(0.28, 0.26, 0.3), 5.0)
		draw_rect(Rect2(p.x - 9.0, p.y - 2.0, 18.0, 10.0), Color(0.22, 0.2, 0.24))
		var fl := 1.0 + 0.16 * sin(_t * 9.0 + float(k) * 2.3) + 0.07 * sin(_t * 17.0 + float(k))
		var flame := PackedVector2Array([
			p + Vector2(-8.0, -2.0), p + Vector2(-5.0, -16.0 * fl), p + Vector2(0.0, -30.0 * fl),
			p + Vector2(5.0, -16.0 * fl), p + Vector2(8.0, -2.0),
		])
		draw_colored_polygon(flame, Color(1.0, 0.62, 0.2, 0.95))
		var inner := PackedVector2Array([p + Vector2(-4.0, -2.0), p + Vector2(0.0, -17.0 * fl), p + Vector2(4.0, -2.0)])
		draw_colored_polygon(inner, Color(1.0, 0.92, 0.55, 0.95))
		draw_circle(p + Vector2(0.0, -14.0), 44.0 * fl, Color(1.0, 0.72, 0.3, 0.07))
