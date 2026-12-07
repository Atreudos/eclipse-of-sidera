extends ItemEffect
## Diken Kalkan: başarılı her parry çevrendeki düşmanlara 2 hasar çarpar. Bedeli: aldığın hasar %15 artar (ItemDB).


func on_acquire() -> void:
	listen(EventBus.parry_success, _on_parry)


func _on_parry(actor: Node, _hitbox: Node) -> void:
	if actor == owner:
		hit_near(150.0, 2)
