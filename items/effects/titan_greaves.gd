extends ItemEffect
## Titan Tabanlıklar: sert inişin yere şok dalgası yapar; çevrendeki düşmanlara 3 hasar. Bedeli: %10 yavaş, zıplaman kısa (ItemDB).


func on_acquire() -> void:
	listen(owner.landed, _on_land)


func _on_land(speed: float) -> void:
	if speed >= Player.HARD_LANDING_SPEED:
		if hit_near(170.0, 3) > 0:
			EventBus.screen_shake.emit(7.0, 0.25)
