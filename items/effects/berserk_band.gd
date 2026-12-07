extends ItemEffect
## Kudurma Bandı: canın yarının altına inince hasarın %60 artar, parry penceren %10 küçülür... canın dolunca etki biter.
## Bedeli: en çok can -1.

const KEY := "kudurma"


func on_acquire() -> void:
	listen(owner.damaged, _refresh_cb)
	listen(EventBus.healed, _refresh_heal)
	_refresh()


func _refresh_cb(_a: int, _s: Node) -> void:
	_refresh()


func _refresh_heal(_actor: Node, _amount: int) -> void:
	_refresh()


func _refresh() -> void:
	var low := owner.health * 2 <= owner.stats.int_value("max_health")
	if low and not owner.has_status(KEY):
		owner.apply_status(KEY, 99999.0, [["attack_damage", 0.0, 1.6], ["move_speed", 0.0, 1.1]], "KUDURMA")
	elif not low and owner.has_status(KEY):
		owner.remove_status(KEY)


func on_remove() -> void:
	owner.remove_status(KEY)
