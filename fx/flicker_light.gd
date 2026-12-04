class_name FlickerLight
extends PointLight2D
## Dinamik 2B ışık: titreyen meşale/mum, nabız atan kristal, sabit parıltı. Tek yumuşak radyal doku paylaşılır.
## Işık yalnız oyun dünyasını (CanvasModulate'in karardığı katman) aydınlatır; HUD ayrı katmandır.

static var _tex: GradientTexture2D = null
static var _dot: GradientTexture2D = null

var base_energy := 1.0
## 0 = sabit; 1 = güçlü titreme (meşale).
var flicker := 0.0
var flicker_speed := 1.0
## Nabız: enerji `pulse` oranında yavaşça inip çıkar (kristal, fener).
var pulse := 0.0
var pulse_speed := 2.0
var phase := 0.0
var base_scale := 1.0
## Dışarıdan çarpan (ör. fener yanarken artar, söner).
var gain := 1.0
var _t := 0.0


## Yarıçap (piksel) verilen yumuşak ışık. Doku 256 px, `texture_scale` = yarıçap*2/256.
static func make(color: Color, energy: float, radius: float, parent: Node = null, pos: Vector2 = Vector2.ZERO) -> FlickerLight:
	var l := FlickerLight.new()
	l.texture = radial_texture()
	l.color = color
	l.base_energy = energy
	l.energy = energy
	l.base_scale = radius * 2.0 / 256.0
	l.texture_scale = l.base_scale
	l.position = pos
	l.shadow_enabled = false
	l.phase = randf() * TAU
	if parent != null:
		parent.add_child(l)
	return l


static func radial_texture() -> GradientTexture2D:
	if _tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.55))
		g.add_point(0.7, Color(1, 1, 1, 0.14))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 256
		t.height = 256
		_tex = t
	return _tex


## Parçacıklar için küçük yumuşak yuvarlak nokta.
static func dot_texture() -> GradientTexture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.4, Color(1, 1, 1, 0.5))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 32
		t.height = 32
		_dot = t
	return _dot


func _process(delta: float) -> void:
	_t += delta
	var k := 1.0
	if flicker > 0.0:
		var f := sin(_t * 11.0 * flicker_speed + phase) * sin(_t * 6.3 * flicker_speed + phase * 1.7)
		k += flicker * (0.18 * f + 0.07 * sin(_t * 23.0 + phase))
	if pulse > 0.0:
		k += pulse * 0.5 * sin(_t * pulse_speed + phase)
	energy = base_energy * k * gain
	texture_scale = base_scale * (1.0 + (k - 1.0) * 0.25) * (0.6 + 0.4 * minf(gain, 1.5))
	visible = energy > 0.01
