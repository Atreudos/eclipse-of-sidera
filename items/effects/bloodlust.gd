extends ItemEffect
## Kan Tutkusu: her öldürme 4 saniye boyunca hasarını %12, hızını %10 artırır (süre yenilenir, üst üste binmez).
## Bedeli: en çok can -1.


func on_acquire() -> void:
	listen(EventBus.enemy_died, _on_kill)


func _on_kill(_enemy: Node) -> void:
	owner.apply_status("kan", 4.0, [["attack_damage", 0.0, 1.12], ["move_speed", 0.0, 1.1]], "KAN")


func on_remove() -> void:
	owner.remove_status("kan")
