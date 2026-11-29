class_name Comet
extends Sagitta
## Comet (Kuyruklu Yıldız): BOMBACI. Mesafeyi korur, kırmızı uyarıyla yay çizerek BOMBA atar. Bomba yere inince fitil yanar,
## yerde patlama halkası dolar: halkadan çık ya da bombaya VUR: geri fırlar ve bu kez düşmanları patlatır (3 hasar).
## Parry'lenmez; çözüm bombayı düşmanların üstüne geri yollamaktır.

const BOMB_FLIGHT_MIN := 0.65
const BOMB_FLIGHT_MAX := 1.05


func anim_folder() -> String:
	return "res://assets/sprites/comet"


func _apply_tuning() -> void:
	super._apply_tuning()
	gold_every = 0  # bomba parry'lenmez: uyarı hep kırmızı


func _fire() -> void:
	if target == null:
		return
	var origin := global_position + Vector2(facing * 18.0, -22.0)
	var goal := Vector2(target.global_position.x + target.velocity.x * 0.35, target.feet_y() - Bomb.BODY_R)
	var dist := absf(goal.x - origin.x)
	var t := clampf(dist / 420.0, BOMB_FLIGHT_MIN, BOMB_FLIGHT_MAX)
	var vx := (goal.x - origin.x) / t
	var vy := (goal.y - origin.y - 0.5 * Bomb.GRAVITY * t * t) / t
	Bomb.spawn(get_parent(), origin, Vector2(vx, vy), tuning.scale_damage(1), self)
	anim.trigger("attack", 0.35)
	Sfx.play("shoot", -4.0, 0.5, 0.05)
