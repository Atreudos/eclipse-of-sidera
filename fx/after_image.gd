class_name AfterImage
extends Node2D
## Hayalet izi (dash): bir aktörün o anki görselini kopyalar, renklendirir ve söndürür. Çizim (sprite) de olsa yer tutucu da olsa çalışır.


## `src`un görselinin donuk bir kopyasını bırakır. `tint`: iz rengi (alfa başlangıç görünürlüğü), `life`: sönme süresi (sn).
static func spawn(src: ActorBase, tint: Color = Color(0.55, 0.82, 1.0, 0.5), life: float = 0.24) -> AfterImage:
	if src == null or src.visual == null or src.get_parent() == null:
		return null
	var vis := src.visual as Node2D
	if vis == null:
		return null
	var copy := vis.duplicate() as Node2D
	if copy == null:
		return null
	var a := AfterImage.new()
	a.add_child(copy)
	_freeze(copy)
	copy.position = vis.position
	copy.scale = vis.scale
	a.modulate = tint
	var parent := src.get_parent()
	parent.add_child(a)
	parent.move_child(a, src.get_index())  # oyuncunun arkasında çizilsin
	a.global_position = src.global_position
	a.z_index = src.z_index
	var tw := a.create_tween()
	tw.tween_property(a, "modulate:a", 0.0, life)
	tw.tween_callback(a.queue_free)
	return a


## Kopyanın bayrak malzemesini kaldırır, animasyonlu spritelari durdurur.
static func _freeze(node: Node) -> void:
	if node is CanvasItem:
		(node as CanvasItem).material = null
	if node is AnimatedSprite2D:
		(node as AnimatedSprite2D).pause()
	for c in node.get_children():
		_freeze(c)
