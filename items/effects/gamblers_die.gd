extends ItemEffect
## Kumarbaz Zarı: her odaya girişte zar atılır; o oda boyunca rastgele bir etki başlar (iyi de olabilir, kötü de).

const OUTCOMES := [
	["zar_guc", "ZAR: GÜÇ", [["attack_damage", 0.0, 1.35]]],
	["zar_hiz", "ZAR: HIZ", [["move_speed", 0.0, 1.25], ["dash_recharge", 0.0, 0.8]]],
	["zar_zirh", "ZAR: ZIRH", [["damage_taken", 0.0, 0.7]]],
	["zar_zayif", "ZAR: ZAYIF", [["attack_damage", 0.0, 0.75]]],
	["zar_agir", "ZAR: AĞIR", [["move_speed", 0.0, 0.8], ["jump_velocity", 0.0, 0.9]]],
	["zar_cam", "ZAR: CAM", [["damage_taken", 0.0, 1.4]]],
]
var _current := ""


func on_acquire() -> void:
	listen(EventBus.room_entered, _on_room)


func _on_room(_index: int) -> void:
	if _current != "":
		owner.remove_status(_current)
	var o: Array = OUTCOMES[randi() % OUTCOMES.size()]
	_current = o[0]
	owner.apply_status(o[0], 600.0, o[2], o[1])


func on_remove() -> void:
	if _current != "":
		owner.remove_status(_current)
