extends ItemEffect
## Kurban Hançeri: her odaya girişte 1 can feda edersin (en az 3 canın varsa) ve o oda boyunca hasarın %50 artar.

func on_acquire() -> void:
	listen(EventBus.room_entered, _on_room)


func _on_room(_index: int) -> void:
	if owner.health >= 3:
		owner.health -= 1
		owner.damaged.emit(1, null)
		owner.apply_status("kurban", 600.0, [["attack_damage", 0.0, 1.5]], "KURBAN")


func on_remove() -> void:
	owner.remove_status("kurban")
