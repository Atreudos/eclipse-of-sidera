class_name FogFx
extends Node2D
## Odaya sis: yer boyunca ve orta yükseklikte yavaşça kayan yumuşak bulutlar. Meşale ışığında parlar, karanlıkta koyulaşır.
## Her bulut tek bir Sprite2D'dir (yumuşak elips dokusu); ucuz ve GL Compatibility uyumludur.

var color := Color(0.6, 0.65, 0.8, 0.12)
var _puffs: Array = []  # {node, base_x, amp, speed, phase}
var _t := 0.0


## `kind`: tema adı ("dust", "gold", "ember", "stars", "ash", "rain"). "house" sis taşımaz.
static func color_for(kind: String) -> Color:
	match kind:
		"gold":
			return Color(0.8, 0.64, 0.45, 0.11)
		"ember":
			return Color(0.9, 0.52, 0.34, 0.1)
		"stars":
			return Color(0.55, 0.7, 1.0, 0.13)
		"ash":
			return Color(0.62, 0.46, 0.88, 0.15)
		"rain":
			return Color(0.6, 0.7, 0.82, 0.14)
		_:
			return Color(0.6, 0.64, 0.8, 0.13)


## `layout_id` verilirse yer sisi, kabartmalı zeminin yüksekliğini izler.
func build(width: float, rng_seed: int = 1, layout_id: String = "") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var fy := RoomLayouts.FLOOR_Y
	var ground := maxi(int(ceil(width / 520.0)), 2)
	for i in ground:
		var gx := (float(i) + 0.5) * width / float(ground)
		var gy := RoomLayouts.ground_y(layout_id, gx) if layout_id != "" else fy
		_add(rng, gx, gy - rng.randf_range(10.0, 70.0), rng.randf_range(620.0, 980.0), rng.randf_range(110.0, 190.0), 1.0, 5)
	var mid := maxi(int(ceil(width / 900.0)), 1)
	for j in mid:
		_add(rng, (float(j) + 0.5) * width / float(mid), rng.randf_range(250.0, 420.0), rng.randf_range(800.0, 1300.0), rng.randf_range(160.0, 260.0), 0.55, -3)


func _add(rng: RandomNumberGenerator, x: float, y: float, w: float, h: float, strength: float, z: int) -> void:
	var s := Sprite2D.new()
	s.texture = FlickerLight.radial_texture()
	s.position = Vector2(x, y)
	s.scale = Vector2(w / 256.0, h / 256.0)
	s.modulate = Color(color.r, color.g, color.b, color.a * strength)
	s.z_index = z
	add_child(s)
	_puffs.append({"node": s, "base_x": x, "amp": rng.randf_range(30.0, 90.0), "speed": rng.randf_range(0.08, 0.2), "phase": rng.randf() * TAU, "alpha": s.modulate.a})


func _process(delta: float) -> void:
	_t += delta
	for p in _puffs:
		var n := p["node"] as Sprite2D
		n.position.x = float(p["base_x"]) + sin(_t * float(p["speed"]) + float(p["phase"])) * float(p["amp"])
		var m := n.modulate
		m.a = float(p["alpha"]) * (0.8 + 0.2 * sin(_t * float(p["speed"]) * 1.7 + float(p["phase"]) * 2.0))
		n.modulate = m
