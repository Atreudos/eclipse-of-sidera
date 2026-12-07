extends ItemEffect
## Kıvılcım Çizmeler: dash attığın anda çevrendeki düşmanlara 1 hasar çarpar. Bedeli: dash şarjı %25 geç dolar.


func on_acquire() -> void:
	listen(EventBus.dash_used, _on_dash)


func _on_dash(actor: Node) -> void:
	if actor == owner:
		hit_near(120.0, 1)
