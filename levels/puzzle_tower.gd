class_name PuzzleTower
extends Node2D
## Bulmaca kulesi: oyuncu menzildeyken belli aralıkla yatay yönde ALTIN (parry'lenebilir) mermi atar.
## Parry'lenen mermi kuleye döner; kule ile oyuncu arasındaki kristal onu yakalar. Atıştan önce kısa bir parlama uyarısı verir.
## Orijin = merminin çıktığı yükseklik. Çizim: `puzzle_tower` (yoksa yer tutucu).

const PROJECTILE := preload("res://combat/projectile.tscn")
const TELEGRAPH := 0.55
const SPEED := 330.0
const RANGE_X := 760.0

## +1 sağa, -1 sola atar.
var dir := -1
var interval := 3.0
## Merminin hızı (px/sn). Bulmaca tarifi (`spec["speed"]`) kata göre artırır.
var speed := SPEED
var active := false
## Atışlar arası beklemeye eklenen başlangıç gecikmesi (iki kule aynı anda atmasın).
var phase := 0.0
var shots := 0

var _t := 0.0
var _timer := 0.0
var _tell := 0.0


func _ready() -> void:
	z_index = -1
	add_to_group("puzzle_towers")
	_timer = interval + phase


func _process(delta: float) -> void:
	_t += delta
	if TimeStop.active:
		return
	if not active:
		_tell = 0.0
		_timer = maxf(_timer, 1.0)  # menzile girince hemen sıkıştırmasın
		queue_redraw()
		return
	_timer -= delta
	if _timer <= TELEGRAPH:
		_tell = clampf(1.0 - _timer / TELEGRAPH, 0.0, 1.0)
	if _timer <= 0.0:
		fire()
		_timer = interval
		_tell = 0.0
	queue_redraw()


## Bir altın mermi atar (testler de çağırır).
func fire() -> Projectile:
	var p := PROJECTILE.instantiate() as Projectile
	get_parent().add_child(p)
	p.global_position = global_position + Vector2(float(dir) * 26.0, 0.0)
	p.launch(Vector2(float(dir) * speed, 0.0), true, self, 1)
	p.lifetime = 4.0
	shots += 1
	Sfx.play("shoot", -4.0, 0.9)
	return p


func _draw() -> void:
	if Art.draw(self, "puzzle_tower", Rect2(-48.0, -64.0, 96.0, 128.0), _t):
		return
	var d := float(dir)
	var stone := Color(0.22, 0.2, 0.26)
	var hi := Color(0.38, 0.36, 0.43)
	var lo := Color(0.11, 0.1, 0.14)
	var drop := maxf(RoomLayouts.FLOOR_Y - position.y, 24.0)
	# kaide bloğu
	draw_rect(Rect2(-24.0, 22.0, 48.0, drop - 22.0), stone)
	draw_rect(Rect2(-24.0, 22.0, 48.0, drop - 22.0), hi.darkened(0.2), false, 1.5)
	for yy in range(40, int(drop) - 4, 17):
		draw_line(Vector2(-24.0, float(yy)), Vector2(24.0, float(yy)), lo, 1.0)
	draw_rect(Rect2(-30.0, 18.0, 60.0, 8.0), hi.darkened(0.25))
	# kanatlar (arkada)
	var wing := PackedVector2Array([Vector2(-d * 6.0, -8.0), Vector2(-d * 30.0, -40.0), Vector2(-d * 38.0, -14.0), Vector2(-d * 26.0, 6.0), Vector2(-d * 8.0, 14.0)])
	draw_colored_polygon(wing, lo.lightened(0.05))
	draw_polyline(wing + PackedVector2Array([wing[0]]), stone.lightened(0.1), 1.5)
	# gövde (oturan gargoyl)
	var body := PackedVector2Array([Vector2(-16.0, 20.0), Vector2(-14.0, -6.0), Vector2(-4.0, -20.0), Vector2(10.0, -22.0), Vector2(18.0, -8.0), Vector2(16.0, 20.0)])
	draw_colored_polygon(body, stone)
	draw_polyline(body + PackedVector2Array([body[0]]), hi, 2.0)
	# baş + çıkıntılı ağız (atış yönüne bakar)
	var head := PackedVector2Array([Vector2(d * 2.0, -20.0), Vector2(d * 22.0, -14.0), Vector2(d * 34.0, -2.0), Vector2(d * 28.0, 8.0), Vector2(d * 8.0, 8.0), Vector2(-d * 2.0, -4.0)])
	draw_colored_polygon(head, stone.lightened(0.05))
	draw_polyline(head + PackedVector2Array([head[0]]), hi, 2.0)
	# boynuzlar
	draw_line(Vector2(d * 4.0, -20.0), Vector2(-d * 4.0, -36.0), hi, 3.0)
	draw_line(Vector2(d * 12.0, -17.0), Vector2(d * 10.0, -33.0), hi, 3.0)
	# göz + ağız ışığı (atıştan önce parlar)
	var glow := 0.25 + 0.75 * _tell
	var gold := Color(1.0, 0.8, 0.25)
	draw_circle(Vector2(d * 15.0, -9.0), 4.5 + 2.5 * _tell, Color(gold, 0.55 + 0.45 * glow))
	draw_circle(Vector2(d * 15.0, -9.0), 2.0, Color(1, 1, 1, 0.95))
	var mouth := Vector2(d * 31.0, 1.0)
	draw_circle(mouth, 5.0 + 9.0 * _tell, Color(gold, 0.15 + 0.5 * _tell))
	if _tell > 0.0:
		draw_circle(mouth, 20.0 * _tell + 6.0, Color(gold, 0.18 * _tell))

