class_name Bomb
extends Node2D
## Kuyruklu Yıldız'ın (Comet) bombası: yay çizerek düşer, yere inince fitil yanar (yerde kırmızı patlama halkası dolar),
## fitil bitince patlar (kırmızı, parry'lenmez). Oyuncu bombaya VURURSA geri fırlar: bu kez patlaması DÜŞMANLARA vurur (3 hasar).

const FUSE := 1.35
const REFLECTED_FUSE := 0.9
const RADIUS := 78.0
const GRAVITY := 1500.0
const BODY_R := 11.0
const MAX_LIFE := 10.0

var velocity := Vector2.ZERO
var damage := 1
var source: Node = null
var reflected := false
var landed := false
var exploded := false
var _fuse_left := 0.0
var _age := 0.0
var _hurt: Hurtbox = null


## Hurtbox, sahibini ActorBase sanır; bombanın kendi alt sınıfı vuruşu Bomb'a iletir.
class BombHurt extends Hurtbox:
	func receive_hit(hitbox: Hitbox) -> bool:
		var b := get_parent() as Bomb
		return b != null and b.on_hit_by(hitbox)


static func spawn(parent: Node, pos: Vector2, vel: Vector2, dmg: int, src: Node) -> Bomb:
	var b := Bomb.new()
	b.velocity = vel
	b.damage = dmg
	b.source = src if src != null and is_instance_valid(src) else null
	parent.add_child(b)
	b.global_position = pos
	return b


func _ready() -> void:
	add_to_group("bombs")
	z_index = 2
	_hurt = BombHurt.new()
	_hurt.faction = "enemy"
	var shape := CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = BODY_R + 6.0
	shape.shape = circ
	_hurt.add_child(shape)
	add_child(_hurt)


func _physics_process(delta: float) -> void:
	if TimeStop.active or exploded:
		return
	_age += delta
	if _age >= MAX_LIFE or global_position.y > 3000.0:
		queue_free()
		return
	if not landed:
		_fly(delta)
	else:
		_fuse_left -= delta
		if _fuse_left <= 0.0:
			_explode()
	queue_redraw()


func _fly(delta: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, 1100.0)
	var from := global_position
	var to := from + velocity * delta
	var q := PhysicsRayQueryParameters2D.create(from, to + Vector2(0.0, BODY_R * signf(velocity.y)), Layers.WORLD | Layers.PLATFORM)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		global_position = to
		return
	var normal: Vector2 = hit["normal"]
	var pos: Vector2 = hit["position"]
	if normal.y < -0.5 and velocity.y > 0.0:
		global_position = Vector2(to.x, pos.y - BODY_R)
		velocity = Vector2.ZERO
		landed = true
		_fuse_left = REFLECTED_FUSE if reflected else FUSE
		DustFx.puff(get_parent(), global_position + Vector2(0.0, BODY_R), 0.0, 0.4)
		Sfx.play("land", -8.0, 1.4)
	else:
		# duvar/tavan: sekip yön değiştirir
		velocity.x = -velocity.x * 0.35
		velocity.y = absf(velocity.y) * 0.2 if normal.y > 0.5 else velocity.y
		global_position = from


## Oyuncunun vuruşu (kılıç, yumruk, sapan taşı) bombayı geri fırlatır.
func on_hit_by(hitbox: Hitbox) -> bool:
	if exploded or hitbox.faction != "player":
		return false
	reflected = true
	damage = 3
	landed = false
	var dir := signf(global_position.x - hitbox.global_position.x)
	if dir == 0.0:
		dir = 1.0
	velocity = Vector2(dir * 480.0, -430.0)
	global_position.y -= 6.0
	var p := get_tree().get_first_node_in_group("player")
	if p != null:
		source = p
	RingFx.spawn(get_parent(), global_position, Color(0.5, 0.95, 1.0, 0.9), 6.0, 34.0, 0.2)
	Sfx.play("hit", -4.0, 0.9)
	return true


func _explode() -> void:
	exploded = true
	var hb := Hitbox.new()
	hb.faction = "player" if reflected else "enemy"
	hb.parryable = false
	hb.damage = damage
	var src: Node = source if source != null and is_instance_valid(source) else null
	hb.source = src
	hb.original_source = src
	var shape := CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = RADIUS
	shape.shape = circ
	hb.add_child(shape)
	get_parent().add_child(hb)
	hb.global_position = global_position
	hb.active = true
	var col := Color(0.5, 0.95, 1.0, 0.9) if reflected else Color(1.0, 0.4, 0.2, 0.9)
	RingFx.spawn(get_parent(), global_position, col, 10.0, RADIUS, 0.3)
	BurstFx.spawn(get_parent(), global_position, col, 18, 380.0)
	EventBus.screen_shake.emit(5.0, 0.2)
	Sfx.play("kill", 0.0, 0.6)
	_hurt.monitorable = false
	_hurt.collision_layer = 0
	visible = false
	get_tree().create_timer(0.12).timeout.connect(func() -> void:
		if is_instance_valid(hb):
			hb.queue_free()
		queue_free())


func _draw() -> void:
	if exploded:
		return
	var now := float(Time.get_ticks_msec()) / 1000.0
	if landed:
		var total := REFLECTED_FUSE if reflected else FUSE
		var k := clampf(1.0 - _fuse_left / total, 0.0, 1.0)
		var base := Vector2(0.0, BODY_R)
		var col := Color(0.5, 0.95, 1.0) if reflected else Color(1.0, 0.25, 0.2)
		draw_set_transform(base, 0.0, Vector2(1.0, 0.28))
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 40, Color(col, 0.35 + 0.35 * sin(now * (10.0 + 18.0 * k))), 3.0)
		draw_circle(Vector2.ZERO, RADIUS * k, Color(col, 0.18))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if Art.draw(self, "fx_bomb", Rect2(-16.0, -16.0, 32.0, 32.0), now):
		return
	var body := Color(0.16, 0.14, 0.2)
	draw_circle(Vector2.ZERO, BODY_R, body)
	draw_arc(Vector2.ZERO, BODY_R, 0.0, TAU, 20, Color(0.7, 0.7, 0.8), 2.0)
	var spark := Color(1.0, 0.85, 0.3) if int(now * 12.0) % 2 == 0 else Color(1.0, 0.4, 0.2)
	draw_circle(Vector2(5.0, -BODY_R - 2.0), 3.5, spark)
