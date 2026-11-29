class_name Virgo
extends Sagitta
## Virgo (Başak): DESTEK. Kendi savaşmaz gibidir; mesafeyi korur ve yakındaki bir dostuna KORUMA KALKANI verir
## (ilk vuruşu yutan yeşil balon). Kalkan verirken dostuna ışık bağı çeker: o sırada vurursan büyü bozulur.
## Çözüm: önce Başak'ı bul ve düşür. Yalnız kalırsa zayıf bir mermi atar.

const CAST_TIME := 0.75
const CAST_RANGE := 520.0
const WARD_INTERVAL := 3.4

var _cast_t := 0.0
var _cast_target: EnemyBase = null
var _ward_cd := 1.2


func anim_folder() -> String:
	return "res://assets/sprites/virgo"


func _apply_tuning() -> void:
	super._apply_tuning()
	gold_every = 0  # destek: mermisi hep kırmızı (parry'ye güvenme, dostuna odaklan)


func _ai(delta: float) -> void:
	if target == null or target.dead:
		super._ai(delta)
		return
	if _cast_t > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		if _cast_target == null or not is_instance_valid(_cast_target) or _cast_target.dead:
			_cancel_cast()
			return
		_cast_t -= delta
		if _cast_t <= 0.0:
			_cast_target.give_ward()
			Sfx.play("tell_gold", -8.0, 1.5)
			_cast_target = null
			_ward_cd = tuning.wait(WARD_INTERVAL)
			anim.trigger("attack", 0.3)
		queue_redraw()
		return
	_ward_cd -= delta
	if _phase == Phase.IDLE and _ward_cd <= 0.0:
		var ally := _pick_ally()
		if ally != null:
			_cast_target = ally
			_cast_t = CAST_TIME
			facing = 1 if ally.global_position.x > global_position.x else -1
			anim.trigger("telegraph", CAST_TIME)
			return
		_ward_cd = 0.5
	super._ai(delta)


## Kalkanı olmayan, en yakın (ve menzildeki) dost.
func _pick_ally() -> EnemyBase:
	var best: EnemyBase = null
	var best_d := CAST_RANGE
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as EnemyBase
		if e == null or e == self or e.dead or e is Virgo or e.ward_t > 0.0:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _cancel_cast() -> void:
	_cast_t = 0.0
	_cast_target = null
	_ward_cd = maxf(_ward_cd, 1.0)
	queue_redraw()


func casting() -> bool:
	return _cast_t > 0.0


func pick_animation() -> String:
	if not dead and stun_t <= 0.0 and knock_t <= 0.0 and _cast_t > 0.0:
		return "telegraph"
	return super.pick_animation()


func _on_interrupted() -> void:
	super._on_interrupted()
	_cancel_cast()


func _on_stunned() -> void:
	super._on_stunned()
	_cancel_cast()


func _on_death() -> void:
	_cancel_cast()


func _process(delta: float) -> void:
	super._process(delta)
	if _cast_t > 0.0:
		queue_redraw()


## Işık bağı: Başak'tan dostuna uzanan parlayan çizgi (yerel koordinat).
func _draw() -> void:
	super._draw()
	if _cast_t <= 0.0 or _cast_target == null or not is_instance_valid(_cast_target) or dead:
		return
	var k := 1.0 - _cast_t / CAST_TIME
	var to := to_local(_cast_target.global_position + Vector2(0.0, -8.0))
	var a := 0.35 + 0.4 * k
	draw_line(Vector2(0.0, -8.0), to, Color(WARD_COLOR, a), 2.0 + 3.0 * k)
	draw_circle(to, 8.0 + 22.0 * k, Color(WARD_COLOR, 0.15 + 0.2 * k))
