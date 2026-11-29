class_name Pisces
extends EnemyBase
## Pisces (Balık): UÇAN. Yerçekimi yok: başının üstünde süzülür, kılıç menziline girmez. Uyarı verip (altın = parry'le,
## kırmızı = kaç) dikine DALAR; dalış sonunda "karaya vurur": yerde çırpınırken savunmasızdır. Parry'lenirse ya da
## vurulursa düşer. Çözüm: dalışa göre yana kaç, sonra karaya vurmuşken cezalandır (ya da zıplayıp havada vur).

@export var hover_speed := 190.0
@export var hover_height := 125.0
@export var telegraph_time := 0.6
@export var dive_speed := 600.0
@export var recover_time := 1.1
@export_range(0.0, 1.0) var red_chance := 0.5

enum Phase { HOVER, TELEGRAPH, DIVE, RECOVER }

const FALL_GRAVITY := 1900.0
const TELEGRAPH_FLOOR := 0.35
const RECOVER_FLOOR := 0.5
const PARRY_STUN_FLOOR := 0.5
const DIVE_MAX := 0.85
const DIVE_RANGE := 520.0

var _phase := Phase.HOVER
var _timer := 0.0
var _cooldown := 0.0
var _red := false
var _side := 1
var _dive_dir := Vector2.DOWN
var _bob := 0.0

@onready var attack_hitbox: Hitbox = $AttackHitbox


func anim_folder() -> String:
	return "res://assets/sprites/pisces"


func _ready() -> void:
	super._ready()
	gravity = 0.0
	attack_hitbox.source = self
	attack_hitbox.set_faction("enemy")
	attack_hitbox.active = false
	attack_hitbox.parried.connect(_on_attack_parried)
	_cooldown = tuning.wait(randf_range(1.0, 1.8))
	_side = 1 if randf() < 0.5 else -1
	_bob = randf() * TAU


func _apply_tuning() -> void:
	hover_speed *= tuning.speed
	dive_speed *= tuning.speed
	telegraph_time = tuning.warn(telegraph_time, TELEGRAPH_FLOOR)
	recover_time = tuning.open_time(recover_time, RECOVER_FLOOR)
	red_chance = clampf(red_chance + tuning.red, 0.0, EnemyScaling.MAX_RED_SHARE)
	if tuning.gold_only:
		red_chance = 0.0
	elif tuning.red_only:
		red_chance = 1.0


func _ai(delta: float) -> void:
	if target == null or target.dead:
		velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	var dx := target.global_position.x - global_position.x
	match _phase:
		Phase.HOVER:
			_bob += delta * 3.0
			var goal := Vector2(target.global_position.x + _side * 150.0, target.feet_y() - hover_height + sin(_bob) * 14.0)
			var to := goal - global_position
			var want := to.limit_length(hover_speed) * clampf(to.length() / 50.0, 0.0, 1.0)
			velocity = velocity.move_toward(want, 800.0 * delta)
			facing = 1 if dx > 0.0 else -1
			if _cooldown <= 0.0 and absf(dx) <= DIVE_RANGE and global_position.y < target.feet_y() - 50.0:
				_begin_telegraph()
		Phase.TELEGRAPH:
			velocity = velocity.move_toward(Vector2(0.0, -20.0), 1200.0 * delta)
			facing = 1 if dx > 0.0 else -1
			_timer -= delta
			if _timer <= 0.0:
				_begin_dive()
		Phase.DIVE:
			_timer -= delta
			if is_on_floor() or is_on_wall() or _timer <= 0.0:
				_end_dive()
		Phase.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
			_timer -= delta
			if _timer <= 0.0:
				_resume_hover()


func _begin_telegraph() -> void:
	_red = randf() < red_chance
	_phase = Phase.TELEGRAPH
	_timer = telegraph_time
	set_tell(Tell.RED if _red else Tell.GOLD)
	anim.trigger("telegraph", telegraph_time)


func _begin_dive() -> void:
	_phase = Phase.DIVE
	_timer = DIVE_MAX
	var aim := Vector2(target.global_position.x, target.feet_y() - 10.0)
	_dive_dir = (aim - global_position).normalized()
	if _dive_dir.y < 0.35:  # hep aşağı dalar (yatay uçuş değil)
		_dive_dir = Vector2(signf(_dive_dir.x) * 0.9, 0.45).normalized()
	velocity = _dive_dir * dive_speed
	attack_hitbox.position = Vector2.ZERO
	attack_hitbox.parryable = not _red
	attack_hitbox.damage = tuning.scale_damage(2 if _red else 1)
	attack_hitbox.active = true
	anim.trigger("attack", DIVE_MAX)
	Sfx.play("dash", -6.0, 1.2, 0.05)


func _end_dive() -> void:
	attack_hitbox.active = false
	set_tell(Tell.NONE)
	_phase = Phase.RECOVER
	_timer = recover_time
	gravity = FALL_GRAVITY  # karaya vurdu
	velocity = Vector2(velocity.x * 0.25, 0.0)
	_side = -_side
	anim.trigger("recover", recover_time)
	if is_on_floor():
		DustFx.puff(get_parent(), Vector2(global_position.x, feet_y()), 0.0, 0.6)


func _resume_hover() -> void:
	gravity = 0.0
	_phase = Phase.HOVER
	_cooldown = tuning.wait(randf_range(1.6, 2.6))
	velocity.y = -120.0


func pick_animation() -> String:
	if not dead and stun_t <= 0.0 and knock_t <= 0.0:
		match _phase:
			Phase.HOVER:
				return "run" if velocity.length() > 30.0 else "idle"
			Phase.TELEGRAPH:
				return "telegraph"
			Phase.DIVE:
				return "attack"
			Phase.RECOVER:
				return "recover"
	return super.pick_animation()


func _on_attack_parried(_by: Node) -> void:
	attack_hitbox.active = false
	stun(tuning.stun_time(1.0, PARRY_STUN_FLOOR))


## Sersemleyen Balık havada duramaz: düşer, kalkınca yeniden yüzer.
func _on_stunned() -> void:
	attack_hitbox.active = false
	gravity = FALL_GRAVITY
	_phase = Phase.RECOVER
	_timer = 0.3


func _on_stun_end() -> void:
	_resume_hover()


## Vurulan Balık dalışını bırakır (yaralı: kısa süre düşer) ve yeniden yüzmeye başlar.
func _on_interrupted() -> void:
	if _phase == Phase.TELEGRAPH or _phase == Phase.DIVE:
		attack_hitbox.active = false
		_phase = Phase.RECOVER
		_timer = 0.5
		gravity = FALL_GRAVITY


func _on_death() -> void:
	attack_hitbox.active = false
