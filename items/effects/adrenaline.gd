extends ItemEffect
## Adrenalin Şişesi: hasar yediğinde 4 saniye hızın %40 artar ve dash şarjların dolar. Bedeli: hasar sonrası dokunulmazlık %30 kısalır (ItemDB).


func on_acquire() -> void:
	listen(owner.damaged, _on_hurt)


func _on_hurt(_amount: int, _source: Node) -> void:
	if owner.dead:
		return
	owner.apply_status("adrenalin", 4.0, [["move_speed", 0.0, 1.4]], "ADRENALİN")
	owner.dash_charges = owner.stats.int_value("dash_charges")
	owner.dash_charges_changed.emit(owner.dash_charges, owner.dash_charges)


func on_remove() -> void:
	owner.remove_status("adrenalin")
