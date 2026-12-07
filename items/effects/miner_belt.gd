extends ItemEffect
## Madenci Kemeri: taşıdığın her 25 altın hasarını %2 artırır (en çok %30). Bedeli: %5 yavaşsın (ItemDB).

const STEP := 25
const PER := 0.02
const CAP := 0.30


func on_acquire() -> void:
	listen(owner.gold_changed, _on_gold)
	_on_gold(owner.gold)


func _on_gold(total: int) -> void:
	owner.stats.remove_modifiers(self)
	var bonus := minf(float(total / STEP) * PER, CAP)
	if bonus > 0.0:
		owner.stats.add_modifier(self, "attack_damage", 0.0, 1.0 + bonus)


func on_remove() -> void:
	owner.stats.remove_modifiers(self)


func hud_text() -> String:
	var b := minf(float(owner.gold / STEP) * PER, CAP)
	return "+%d%%" % roundi(b * 100.0)
