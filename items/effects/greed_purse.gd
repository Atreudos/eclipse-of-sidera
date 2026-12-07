extends ItemEffect
## Açgözlü Kese: her düşman fazladan bir antika para düşürür. Bedeli: hasar yediğinde altınının %10'u (en az 1) dökülür.


func on_acquire() -> void:
	listen(EventBus.enemy_died, _on_kill)
	listen(owner.damaged, _on_hurt)


func _on_kill(enemy: Node) -> void:
	var e := enemy as Node2D
	if e != null and is_instance_valid(e) and e.get_parent() != null:
		Coin.drop(e.get_parent(), e.global_position + Vector2(0.0, -14.0), 1, false)


func _on_hurt(_amount: int, _source: Node) -> void:
	var lose := maxi(owner.gold / 10, 1)
	if owner.gold > 0:
		owner.spend_gold(mini(lose, owner.gold))
