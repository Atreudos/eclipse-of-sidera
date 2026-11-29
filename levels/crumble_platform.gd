class_name CrumblePlatform
extends StaticBody2D
## Çöken platform: üstünde STAND sn durursan titrer ve düşer; GONE sn sonra geri gelir. Tek yönlü (alttan geçilir).
## `size` ve `color` kurulumdan önce verilir; orijin = sol üst köşe. Godot'ta henüz koşulmadı.

const STAND := 0.55
const GONE := 2.6
const SHAKE := 3.0

var size := Vector2(160.0, 22.0)
var color := Color(0.4, 0.4, 0.5)
## Parçalanmış mı (çarpışma kapalı).
var broken := false

var _shape: CollisionShape2D
var _stand_t := 0.0
var _gone_t := 0.0
var _t := 0.0
var _player: Player


func _ready() -> void:
	collision_layer = Layers.PLATFORM
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = size
	_shape.shape = rs
	_shape.position = size * 0.5
	_shape.one_way_collision = true
	_shape.add_to_group("platforms")
	add_child(_shape)
	add_to_group("crumble_platforms")


func _physics_process(delta: float) -> void:
	_t += delta
	if broken:
		_gone_t -= delta
		if _gone_t <= 0.0:
			_restore()
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	if _player.dead:
		_stand_t = maxf(_stand_t - delta, 0.0)
		return
	if _player_on_top():
		_stand_t += delta
		if _stand_t >= STAND:
			_break()
	else:
		_stand_t = maxf(_stand_t - delta * 0.5, 0.0)


func _player_on_top() -> bool:
	var local := to_local(_player.global_position)
	var dy := _player.feet_y() - global_position.y
	return local.x > -6.0 and local.x < size.x + 6.0 and dy > -8.0 and dy < 10.0 and _player.is_on_floor()


func _break() -> void:
	broken = true
	_gone_t = GONE
	_stand_t = 0.0
	_shape.set_deferred("disabled", true)
	Sfx.play("hit", -10.0, 0.6, 0.05)
	DustFx.puff(get_parent(), global_position + Vector2(size.x * 0.5, size.y), 0.0, 0.8)


func _restore() -> void:
	broken = false
	_stand_t = 0.0
	_shape.set_deferred("disabled", false)
	Sfx.play("spawn", -14.0, 1.6)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if broken:
		# Geri gelmeden önce silik bir hayalet çizgisi.
		var k := clampf(1.0 - _gone_t / GONE, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(color, 0.08 + 0.12 * k), false, 2.0)
		return
	var shake := Vector2.ZERO
	if _stand_t > 0.0:
		var k := _stand_t / STAND
		shake = Vector2(sin(_t * 70.0) * SHAKE * k, 0.0)
	var r := Rect2(shake, size)
	draw_rect(r, color.darkened(0.15))
	draw_rect(Rect2(r.position, Vector2(size.x, 3.0)), color.lightened(0.25))
	# Çatlaklar
	var ck := Color(0.05, 0.04, 0.07, 0.8)
	for i in 3:
		var x := size.x * (0.2 + 0.3 * float(i))
		draw_polyline(PackedVector2Array([Vector2(x, 3.0) + shake, Vector2(x + 6.0, size.y * 0.5) + shake, Vector2(x - 3.0, size.y - 2.0) + shake]), ck, 1.5)
