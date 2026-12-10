class_name HudArt
extends Control
## Can kalpleri ve dash şarjları için çizim katmanı: Hud her karede hangi çizimin nerede durduğunu `hearts` / `pips` listelerine yazar;
## çizim yoksa ilgili girdi "" olur ve Hud eski renk kutularını gösterir. Gerçek zamanla akar. Godot'ta henüz koşulmadı.

## Kalp başına çizim adı ("ui_heart_full" / "ui_heart_empty" / "ui_heart_immunity" ya da "").
var hearts: Array[String] = []
## Dash şarjı başına çizim adı ("ui_dash_full" / "ui_dash_empty" / "ui_dash_charging" ya da "").
var pips: Array[String] = []

var _t := 0.0
var _events: Array = []
## Şarjı yeni dönen dash kutuları: kutu sırası -> yaş (sn). Bu sürede kutu parlayıp büyür.
var _pip_pops := {}
const PIP_POP_TIME := 0.34


## Kalp kırılma / dolma animasyonu (ui_heart_break, ui_heart_gain; 48x48): `idx`. kalbin üstünde kısa süre oynar. Çizim yoksa bir şey olmaz.
func pulse(file: String, idx: int) -> void:
	if Art.has(file):
		_events.append({"file": file, "idx": idx, "age": 0.0})


## Dash şarjı geri döndüğünde o kutuyu kısa süre parlatıp büyütür (çizim yoksa Hud yer tutucuyu kendisi oynatır).
func flash_pip(idx: int) -> void:
	_pip_pops[idx] = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_t += delta
	var i := _events.size() - 1
	while i >= 0:
		var ev: Dictionary = _events[i]
		ev["age"] = float(ev["age"]) + delta
		if float(ev["age"]) > 0.4:
			_events.remove_at(i)
		i -= 1
	for k in _pip_pops.keys():
		var age := float(_pip_pops[k]) + delta
		if age > PIP_POP_TIME:
			_pip_pops.erase(k)
		else:
			_pip_pops[k] = age
	queue_redraw()


func _draw() -> void:
	for i in hearts.size():
		var f := hearts[i]
		if f != "":
			# 32x32 çizim, 26x26'lık kalp yuvasının ortasına oturur.
			Art.draw(self, f, Rect2(24.0 + float(i) * 34.0 - 3.0, 22.0 - 3.0, 32.0, 32.0), _t + float(i) * 0.13)
	for ev in _events:
		var d: Dictionary = ev
		var hx := 24.0 + float(int(d["idx"])) * 34.0 - 11.0
		Art.draw(self, str(d["file"]), Rect2(hx, 22.0 - 11.0, 48.0, 48.0), float(d["age"]))
	for i in pips.size():
		var f := pips[i]
		if f == "":
			continue
		var rect := Rect2(24.0 + float(i) * 52.0 - 2.0, 55.0, 48.0, 20.0)
		if _pip_pops.has(i):
			var k := 1.0 - float(_pip_pops[i]) / PIP_POP_TIME
			var sc := 1.0 + 0.45 * k * k
			draw_set_transform(rect.get_center(), 0.0, Vector2(sc, sc * 1.15))
			Art.draw(self, f, Rect2(-rect.size * 0.5, rect.size), _t, Color(1.0 + 1.6 * k, 1.0 + 1.6 * k, 1.0 + 1.8 * k, 1.0))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			Art.draw(self, f, rect, _t)
