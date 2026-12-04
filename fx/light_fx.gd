class_name LightFx
extends RefCounted
## Işık efekti yardımcıları: meşale kıvılcımı, duman, süzülen ışıltılar (yumuşak noktalı, toplamalı karışım).


static func _additive() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


static func _ramp(a: Color, mid: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	g.add_point(0.35, mid)
	return g


## Yükselen kıvılcımlar (alevin tepesinden).
static func embers(pos: Vector2, amount: int, size: float = 1.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Embers"
	p.position = pos
	p.amount = amount
	p.lifetime = 1.5
	p.preprocess = 1.5
	p.texture = FlickerLight.dot_texture()
	p.material = _additive()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 4.0 * size
	p.direction = Vector2(0.0, -1.0)
	p.spread = 22.0
	p.gravity = Vector2(6.0, -26.0)
	p.initial_velocity_min = 16.0
	p.initial_velocity_max = 54.0 * size
	p.scale_amount_min = 0.12 * size
	p.scale_amount_max = 0.3 * size
	p.color_ramp = _ramp(Color(1.0, 0.9, 0.5, 0.95), Color(1.0, 0.55, 0.18, 0.7), Color(1.0, 0.3, 0.08, 0.0))
	p.emitting = true
	return p


## Yavaş yükselen koyu duman (normal karışım, düşük opaklık).
static func smoke(pos: Vector2, amount: int, size: float = 1.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Smoke"
	p.position = pos
	p.amount = amount
	p.lifetime = 2.8
	p.preprocess = 2.8
	p.texture = FlickerLight.dot_texture()
	p.direction = Vector2(0.0, -1.0)
	p.spread = 14.0
	p.gravity = Vector2(8.0, -10.0)
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 22.0
	p.scale_amount_min = 0.5 * size
	p.scale_amount_max = 1.1 * size
	p.scale_amount_curve = null
	p.color_ramp = _ramp(Color(0.5, 0.48, 0.5, 0.0), Color(0.5, 0.48, 0.52, 0.14), Color(0.4, 0.4, 0.45, 0.0))
	p.emitting = true
	return p


## Süzülen ışıltı/toz (oda genişliğince): `color`, toplamalı yumuşak noktalar.
static func motes(width: float, height: float, color: Color, amount: int, speed: float = 10.0, size: float = 0.22) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Motes"
	p.position = Vector2(width * 0.5, height * 0.5)
	p.amount = amount
	p.lifetime = 11.0
	p.preprocess = 11.0
	p.texture = FlickerLight.dot_texture()
	p.material = _additive()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(width * 0.5, height * 0.5)
	p.direction = Vector2(0.4, -1.0)
	p.spread = 180.0
	p.gravity = Vector2(0.0, -1.5)
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size
	var c0 := Color(color, 0.0)
	var c1 := Color(color, color.a)
	p.color_ramp = _ramp(c0, c1, c0)
	p.emitting = true
	return p


## Kısa ışık çakması (parry, vuruş, ölüm, patlama): `life` sn'de söner ve kendini siler. Oyun zamanına bağlı (hitstop'ta donar).
static func flash(parent: Node, global_pos: Vector2, color: Color, energy: float = 1.5, radius: float = 180.0, life: float = 0.25) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var l := FlickerLight.make(color, energy, radius, parent)
	l.global_position = global_pos
	l.z_index = 30
	var tw := l.create_tween()
	tw.tween_property(l, "gain", 0.0, life).from(1.0).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)
