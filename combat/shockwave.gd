class_name Shockwave
extends Node2D
## Oğlak'ın yere inince yolladığı zemin şok dalgası: yerde alçak bir tümsek, yatayda koşar (kırmızı, parry'lenmez).
## Üstünden ZIPLA ya da dash'le geç.

const HEIGHT := 22.0
const WIDTH := 34.0

var direction := 1
var speed := 330.0
var life := 1.5
var damage := 1
var source: Node = null
var hitbox: Hitbox = null
var _t := 0.0


## `feet`: zemin noktası (tümsek buraya oturur).
static func spawn(parent: Node, feet: Vector2, dir: int, dmg: int, src: Node, spd: float = 330.0) -> Shockwave:
	var w := Shockwave.new()
	w.direction = dir
	w.damage = dmg
	w.speed = spd
	w.source = src if src != null and is_instance_valid(src) else null
	parent.add_child(w)
	w.global_position = feet
	return w


func _ready() -> void:
	add_to_group("shockwaves")
	z_index = -1
	hitbox = Hitbox.new()
	hitbox.faction = "enemy"
	hitbox.parryable = false
	hitbox.damage = damage
	hitbox.source = source
	hitbox.original_source = source
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(WIDTH, HEIGHT)
	shape.shape = rect
	hitbox.add_child(shape)
	hitbox.position = Vector2(0.0, -HEIGHT * 0.5)
	add_child(hitbox)
	hitbox.active = true


func _physics_process(delta: float) -> void:
	if TimeStop.active:
		return
	_t += delta
	global_position.x += direction * speed * delta
	if _t >= life:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var fade := clampf((life - _t) / 0.3, 0.0, 1.0)
	var col := Color(1.0, 0.3, 0.25, 0.85 * fade)
	var pts := PackedVector2Array([Vector2(-WIDTH * 0.5, 0.0), Vector2(direction * WIDTH * 0.25, -HEIGHT), Vector2(WIDTH * 0.5, 0.0)])
	if direction < 0:
		pts = PackedVector2Array([Vector2(-WIDTH * 0.5, 0.0), Vector2(WIDTH * 0.5, 0.0), Vector2(-WIDTH * 0.25, -HEIGHT)])
	draw_colored_polygon(pts, col)
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2]]), Color(1.0, 0.85, 0.7, fade), 2.0)
