extends ItemEffect
## Aç Yüzük: her 6 öldürmede 1 can yeniler. Bedeli: parry pencereni %20 küçültür (ItemDB).

const KILLS := 6
var _n := 0


func on_acquire() -> void:
	listen(EventBus.enemy_died, _on_kill)


func _on_kill(_enemy: Node) -> void:
	_n += 1
	if _n >= KILLS:
		_n = 0
		owner.heal(1)


func hud_text() -> String:
	return "%d/%d" % [_n, KILLS]
