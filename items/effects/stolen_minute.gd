extends ItemEffect
## Çalıntı Dakika: odayı temizlemek 1 can yeniler. Bedeli: hasar yedikten sonra 3 saniye %30 yavaşsın.


func on_acquire() -> void:
	listen(EventBus.room_cleared, _on_clear)
	listen(owner.damaged, _on_hurt)


func _on_clear(_index: int) -> void:
	owner.heal(1)


func _on_hurt(_amount: int, _source: Node) -> void:
	owner.apply_status("sendele", 3.0, [["move_speed", 0.0, 0.7]], "SENDELEME")


func on_remove() -> void:
	owner.remove_status("sendele")
