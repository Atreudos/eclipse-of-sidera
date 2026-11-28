class_name HudArt
extends Control
## Can kalpleri ve dash şarjları için çizim katmanı: Hud her karede hangi çizimin nerede durduğunu `hearts` / `pips` listelerine yazar;
## çizim yoksa ilgili girdi "" olur ve Hud eski renk kutularını gösterir. Gerçek zamanla akar. Godot'ta henüz koşulmadı.

## Kalp başına çizim adı ("ui_heart_full" / "ui_heart_empty" / "ui_heart_immunity" ya da "").
var hearts: Array[String] = []
## Dash şarjı başına çizim adı ("ui_dash_full" / "ui_dash_empty" / "ui_dash_charging" ya da "").
var pips: Array[String] = []

var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	for i in hearts.size():
		var f := hearts[i]
		if f != "":
			# 32x32 çizim, 26x26'lık kalp yuvasının ortasına oturur.
			Art.draw(self, f, Rect2(24.0 + float(i) * 34.0 - 3.0, 22.0 - 3.0, 32.0, 32.0), _t + float(i) * 0.13)
	for i in pips.size():
		var f := pips[i]
		if f != "":
			Art.draw(self, f, Rect2(24.0 + float(i) * 52.0 - 2.0, 55.0, 48.0, 20.0), _t)
