class_name Capricorn
extends EnemyBase
## Capricorn (Oğlak): ZIPLAYAN. Çömelip (kırmızı uyarı) sana doğru yüksek bir zıplayış yapar; indiği yerde yer sarsılır:
## iki yana ZEMİN ŞOK DALGASI yollar (üstünden zıpla / dash). İnişten sonra bir süre savunmasız kalır; o an vur.
## Parry'si yoktur: öğrenilecek şey yön ve zamanlamadır.

@export var walk_speed := 85.0
@export var leap_range := 430.0
@export var crouch_time := 0.7
@export var leap_speed := 1.0
@export var recover_time := 1.1

enum Phase { CHASE, CROUCH, LEAP, RECOVER }

const CROUCH_FLOOR := 0.4
const RECOVER_FLOOR := 0.5
const LEAP_VY := 800.0
## Zıplayıştan sonra en erken bu kadar sn geçince iniş sayılır (kalkış anında zeminde sayılmasın).
const MIN_AIR := 0.18
const MAX_LEAP_VX := 520.0
const WAVE_SPEED := 340.0

var _phase := Phase.CHASE
var _timer := 0.0
var _cooldown := 0.0

@onready var attack_hitbox: Hitbox = $AttackHitbox


func anim_folder() -> String:
	return "res://assets/sprites/capricorn"


func _ready() -> void:
	super._ready()
	attack_hitbox.source = self
	attack_hitbox.set_faction("enemy")
	attack_hitbox.parryable = false
	attack_hitbox.active = false
	_cooldown = tuning.wait(randf_range(0.8, 1.5))


func _apply_tuning() -> void:
	walk_speed *= tuning.speed
	leap_range *= tuning.reach
	crouch_time = tuning.warn(crouch_time, CROUCH_FLOOR)
	recover_time = tuning.open_time(recover_time, RECOVER_FLOOR)


func _ai(delta: float) -> void:
	if target == null or target.dead:
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	var dx := target.global_position.x - global_position.x
	match _phase:
		Phase.CHASE:
			if not is_on_floor():
				return
			facing = 1 if dx > 0.0 else -1
			# Yüksekteyse platforma doğru çıkmaya çalışır (zıplayışı yukarı da uzanır), değilse yürür.
			if absf(dx) > leap_range * 0.45:
				velocity.x = facing * walk_speed
			else:
				velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _cooldown <= 0.0 and absf(dx) <= leap_range and absf(dx) > 90.0:
				_begin_crouch()
		Phase.CROUCH:
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			facing = 1 if dx > 0.0 else -1
			_timer -= delta
			if _timer <= 0.0:
				_begin_leap()
		Phase.LEAP:
			_timer += delta
			if _timer >= MIN_AIR and is_on_floor():
				_land()
		Phase.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
			_timer -= delta
			if _timer <= 0.0:
				_phase = Phase.CHASE
				_cooldown = tuning.wait(randf_range(1.0, 1.8))


func _begin_crouch() -> void:
	_phase = Phase.CROUCH
	_timer = crouch_time
	set_tell(Tell.RED)
	anim.trigger("telegraph", crouch_time)


func _begin_leap() -> void:
	_phase = Phase.LEAP
	_timer = 0.0
	set_tell(Tell.NONE)
	var flight := 2.0 * LEAP_VY / gravity
	var dx := target.global_position.x - global_position.x
	velocity.y = -LEAP_VY
	velocity.x = clampf(dx / flight, -MAX_LEAP_VX, MAX_LEAP_VX) * leap_speed
	facing = 1 if dx > 0.0 else -1
	anim.trigger("attack", flight)
	Sfx.play("dash", -6.0, 0.7, 0.05)


func _land() -> void:
	velocity.x = 0.0
	_phase = Phase.RECOVER
	_timer = recover_time
	anim.trigger("recover", recover_time)
	var feet := Vector2(global_position.x, feet_y())
	# Yer sarsılır: iniş noktasında kısa süreli hasar alanı + iki yana şok dalgası.
	attack_hitbox.damage = tuning.scale_damage(1)
	attack_hitbox.position = Vector2(0.0, 12.0)
	attack_hitbox.active = true
	get_tree().create_timer(0.12).timeout.connect(_stomp_end)
	for dir in [-1, 1]:
		Shockwave.spawn(get_parent(), feet + Vector2(dir * 30.0, 0.0), dir, tuning.scale_damage(1), self, WAVE_SPEED * tuning.speed)
	DustFx.puff(get_parent(), feet, 0.0, 0.8)
	RingFx.spawn(get_parent(), feet, Color(1.0, 0.45, 0.3, 0.8), 10.0, 70.0, 0.3)
	Sfx.play("hit", -2.0, 0.55)


func _stomp_end() -> void:
	if is_instance_valid(self) and attack_hitbox != null:
		attack_hitbox.active = false


func pick_animation() -> String:
	if not dead and stun_t <= 0.0 and knock_t <= 0.0:
		match _phase:
			Phase.CROUCH:
				return "telegraph"
			Phase.LEAP:
				return "attack"
			Phase.RECOVER:
				return "recover"
	return super.pick_animation()


func _on_interrupted() -> void:
	if _phase == Phase.CROUCH:
		_phase = Phase.CHASE
		_cooldown = maxf(_cooldown, tuning.wait(randf_range(0.8, 1.3)))
	elif _phase == Phase.LEAP:
		# Havada vurulan Oğlak iner ama yer sarsmaz.
		_phase = Phase.RECOVER
		_timer = 0.5


func _on_stunned() -> void:
	attack_hitbox.active = false


func _on_death() -> void:
	attack_hitbox.active = false
