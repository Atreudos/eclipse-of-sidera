class_name Splash
extends Control
## Açılış: stüdyo logosu (solarak girer/çıkar), ardından oyun logosu (normal -> parlak), sonra ana menü.
## Herhangi bir tuş / tıklama atlatır. Yalnız oyun açılırken gösterilir; oyundan menüye dönüşte doğrudan menü açılır.

const MENU_SCENE := "res://ui/menu/main_menu.tscn"
const W := 1280.0
const H := 720.0

## Zaman çizelgesi (sn).
const STUDIO_IN := [0.4, 1.2]
const STUDIO_OUT := [2.6, 3.3]
const LOGO_IN := [3.6, 4.5]
const SHINY_IN := [4.6, 5.4]
const FADE_OUT := [6.4, 7.1]
const TOTAL := 7.2

var studio: Texture2D = null
var logo: Texture2D = null
var shiny: Texture2D = null
var _t := 0.0
var _done := false
var _stars: Array[Dictionary] = []


func _ready() -> void:
	GameSettings.load_and_apply()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	studio = _load("res://art/ui/studio_logo.png")
	logo = _load("res://art/ui/game_logo.png")
	shiny = _load("res://art/ui/game_logo_shiny.png")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 60:
		_stars.append({"x": rng.randf(), "y": rng.randf(), "p": rng.randf() * TAU, "s": 1.0 + float(rng.randi() % 2)})
	get_tree().paused = false


func _load(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _ramp(range_: Array) -> float:
	return clampf((_t - float(range_[0])) / (float(range_[1]) - float(range_[0])), 0.0, 1.0)


func _process(delta: float) -> void:
	_t += minf(delta, 0.05)
	if _t >= TOTAL:
		finish()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var skip := false
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		skip = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		skip = true
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		skip = true
	if skip and _t > 0.25:
		get_viewport().set_input_as_handled()
		finish()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and _t > 0.25:
		finish()


## Ana menüye geçer (bir kez).
func finish() -> void:
	if _done:
		return
	_done = true
	get_tree().change_scene_to_file(MENU_SCENE)


func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, W, H), MenuUi.BG)
	var out := 1.0 - _ramp(FADE_OUT)
	# Stüdyo logosu
	if studio != null:
		var a := _ramp(STUDIO_IN) * (1.0 - _ramp(STUDIO_OUT))
		if a > 0.0:
			var w := 780.0
			var h := w * float(studio.get_height()) / float(studio.get_width())
			var k := 0.97 + 0.03 * _ramp(STUDIO_IN)
			var r := Rect2(Vector2(W - w * k, H - h * k) * 0.5, Vector2(w, h) * k)
			draw_texture_rect(studio, r, false, Color(1, 1, 1, a))
	# Oyun logosu
	if _t >= LOGO_IN[0]:
		_draw_stars(out)
		var a1 := _ramp(LOGO_IN) * out
		var a2 := _ramp(SHINY_IN) * out
		var w2 := 760.0
		var h2 := w2 * float(logo.get_height()) / float(logo.get_width()) if logo != null else 350.0
		var k2 := 0.95 + 0.05 * _ramp(LOGO_IN) + 0.02 * sin(_t * 1.2)
		var r2 := Rect2(Vector2(W - w2 * k2, H - h2 * k2) * 0.5, Vector2(w2, h2) * k2)
		if logo != null:
			draw_texture_rect(logo, r2, false, Color(1, 1, 1, a1 * (1.0 - a2 * 0.0)))
		if shiny != null:
			var pulse := 0.8 + 0.2 * sin(_t * 2.4)
			draw_texture_rect(shiny, r2, false, Color(1, 1, 1, a2 * pulse))
		# Yıldız parıltısı
		var sc := r2.position + r2.size * Vector2(0.28, 0.5)
		for i in 6:
			draw_circle(sc, 80.0 + 40.0 * float(i), Color(1.0, 0.85, 0.3, 0.012 * a2))


func _draw_stars(a: float) -> void:
	var fade := _ramp(LOGO_IN)
	for s in _stars:
		var tw := 0.4 + 0.6 * (0.5 + 0.5 * sin(_t * 1.4 + float(s["p"])))
		var sz: float = s["s"]
		draw_rect(Rect2(float(s["x"]) * W, float(s["y"]) * H, sz, sz), Color(0.85, 0.88, 1.0, 0.5 * tw * fade * a))
