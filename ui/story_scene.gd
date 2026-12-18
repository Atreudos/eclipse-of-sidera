class_name StoryScene
extends Control
## Undertale tarzı kısa hikâye sahnesi: siyah zemin, üstte küçük bir resim (`StoryArt`), altında daktilo gibi yazılan satırlar.
## Açılışta (menüden) ve final patronundan önce (koşunun içinde, oyun durdurulmuşken) kullanılır.
##
## `beats` bir dizi "beat"tir: {"art": "sky", "args": {...}, "lines": [...], "auto": 0.0}
##   - `lines` içinde düz yazı ya da {"t": yazı, "c": renk, "wait": true} (satırdan sonra tuş bekler).
##   - Satırlar sırayla yazılır, önceki satırlar ekranda kalır; son satırdan sonra tuş beklenir (`auto` > 0 ise o kadar sn sonra kendiliğinden geçer).
## Tuşlar: E / Enter / Boşluk / herhangi bir tuş / sol tık = yazıyı bitir ya da ilerle; Esc = sahneyi geç.
## Bitince `finished(atlandı_mı)` yayınlanır ve düğüm kendini siler (`free_on_finish`).

signal finished(skipped: bool)

enum State { IN, PLAY, OUT, DONE }

const CPS := 30.0                  # saniyede harf
const LINE_PAUSE := 1.0            # tam yazılan satırdan sonra bir sonrakine geçmeden önce
const BG_IN := 0.5
const CONTENT_OUT := 0.5
const BG_OUT := 0.6
const ART_FADE := 0.9
const SWAP_TIME := 0.35            # beat'ler arası kararma
const ACCEPT_GUARD := 0.35         # beat başında basış sayılmaz (tuş yığılması atlatmasın)
const TEXT_SIZE := 30
const TEXT_TOP := 470.0
const LINE_H := 40.0
const LINE_GAP := 12.0
const WRAP_W := 980.0
const ART_RECT := Rect2(260.0, 32.0, 760.0, 392.0)

var beats: Array = []
var skippable := true
var free_on_finish := true
var play_sounds := true

var _state := State.IN
var _state_t := 0.0
var _beat := -1
var _beat_t := 0.0
var _entries: Array = []
var _line := 0
var _chars := 0.0
var _pause := 0.0
var _swap := -1.0
var _pending := -1
var _bg := 0.0
var _content := 0.0
var _skipped := false
var _blip_at := 0
var _art_view: _ArtView = null


class _ArtView:
	extends Control
	var art := ""
	var args: Dictionary = {}
	var t := 0.0

	func _draw() -> void:
		if art != "":
			StoryArt.draw(self, art, Rect2(Vector2.ZERO, size), t, args)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if get_parent() is Control:
		set_anchors_preset(Control.PRESET_FULL_RECT)
	else:
		# CanvasLayer / düz düğüm altında bağlayacak üst Control yok: ekranı elle kapla.
		position = Vector2.ZERO
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_art_view = _ArtView.new()
	_art_view.position = ART_RECT.position
	_art_view.size = ART_RECT.size
	_art_view.clip_contents = true
	_art_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art_view)


## Beat dizisini ve satırlarını tek biçime getirir: {"art", "args", "lines": [{"t","c","wait"}], "auto"}.
static func normalize(raw_beats: Array) -> Array:
	var out: Array = []
	for raw in raw_beats:
		var b: Dictionary = raw
		var lines: Array = []
		for l in b.get("lines", []):
			if l is Dictionary:
				lines.append({"t": str((l as Dictionary).get("t", "")), "c": (l as Dictionary).get("c", GameFont.WHITE), "wait": bool((l as Dictionary).get("wait", false))})
			else:
				lines.append({"t": str(l), "c": GameFont.WHITE, "wait": false})
		out.append({"art": str(b.get("art", "")), "args": b.get("args", {}), "lines": lines, "auto": float(b.get("auto", 0.0))})
	return out


func beat_count() -> int:
	return beats.size()


func current_beat() -> int:
	return _beat


func is_playing() -> bool:
	return _state != State.DONE


## Sahneyi hemen kapatmaya başlar (kararır, sonra `finished(true)`).
func skip() -> void:
	if _state == State.OUT or _state == State.DONE:
		return
	_skipped = true
	_begin_out()


func _process(delta: float) -> void:
	var d := minf(delta, 0.05)
	_state_t += d
	match _state:
		State.IN:
			_bg = clampf(_state_t / BG_IN, 0.0, 1.0)
			if _state_t >= BG_IN + 0.25:
				if beats.is_empty():
					_begin_out()
				else:
					_state = State.PLAY
					_state_t = 0.0
					_content = 1.0
					beats = normalize(beats)
					_go_beat(0)
		State.PLAY:
			_beat_t += d
			_tick(d)
		State.OUT:
			_content = clampf(1.0 - _state_t / CONTENT_OUT, 0.0, 1.0)
			_bg = clampf(1.0 - maxf(_state_t - CONTENT_OUT, 0.0) / BG_OUT, 0.0, 1.0)
			if _state_t >= CONTENT_OUT + BG_OUT:
				_finish()
	if _art_view != null:
		_art_view.t = _beat_t
		var swap_a := 1.0 if _swap < 0.0 else clampf(1.0 - _swap / SWAP_TIME, 0.0, 1.0)
		_art_view.modulate.a = _content * swap_a * clampf(_beat_t / ART_FADE, 0.0, 1.0)
		_art_view.queue_redraw()
	queue_redraw()


func _tick(d: float) -> void:
	if _swap >= 0.0:
		_swap += d
		if _swap >= SWAP_TIME:
			var nxt := _pending
			_swap = -1.0
			_pending = -1
			_go_beat(nxt)
		return
	if _line >= _entries.size():
		return
	var e: Dictionary = _entries[_line]
	var total := (e["t"] as String).length()
	if _chars < float(total):
		var before := int(_chars)
		_chars = minf(_chars + CPS * d, float(total))
		_blips(e["t"], before, int(_chars))
		return
	_pause += d
	var last := _line >= _entries.size() - 1
	if not last and not bool(e["wait"]) and _pause >= LINE_PAUSE:
		_line += 1
		_chars = 0.0
		_pause = 0.0
	elif last and float(beats[_beat]["auto"]) > 0.0 and _pause >= float(beats[_beat]["auto"]):
		_next_beat()


func _blips(text: String, from_i: int, to_i: int) -> void:
	if not play_sounds:
		return
	for i in range(from_i, to_i):
		if i - _blip_at >= 3 and i < text.length() and text[i] != " ":
			_blip_at = i
			Sfx.play("ui_move", -26.0, 1.5, 0.08)


func _go_beat(i: int) -> void:
	_beat = i
	_beat_t = 0.0
	_line = 0
	_chars = 0.0
	_pause = 0.0
	_blip_at = 0
	var b: Dictionary = beats[i]
	_entries.clear()
	for l in b["lines"]:
		var e: Dictionary = (l as Dictionary).duplicate()
		var wrapped: Array = []
		for ln in GameFont.wrap(str(e["t"]), TEXT_SIZE, WRAP_W):
			wrapped.append(ln)
		e["wrapped"] = wrapped
		_entries.append(e)
	if _art_view != null:
		_art_view.art = str(b["art"])
		_art_view.args = b["args"]
		_art_view.t = 0.0


func _next_beat() -> void:
	if _beat + 1 >= beats.size():
		_begin_out()
	else:
		_pending = _beat + 1
		_swap = 0.0


func _begin_out() -> void:
	_state = State.OUT
	_state_t = 0.0


func _finish() -> void:
	_state = State.DONE
	_bg = 0.0
	_content = 0.0
	finished.emit(_skipped)
	if free_on_finish:
		queue_free()


## Yazıyı bitirir; bitmişse sıradaki satıra ya da beat'e geçer.
func _accept() -> void:
	if _state != State.PLAY or _swap >= 0.0 or _line >= _entries.size():
		return
	if _beat_t < ACCEPT_GUARD:
		return
	var e: Dictionary = _entries[_line]
	var total := (e["t"] as String).length()
	if _chars < float(total):
		_chars = float(total)
		return
	if _line < _entries.size() - 1:
		_line += 1
		_chars = 0.0
		_pause = 0.0
		return
	_next_beat()


func _input(event: InputEvent) -> void:
	if _state == State.DONE or not is_inside_tree():
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if k.keycode == KEY_ESCAPE:
			if skippable:
				skip()
			get_viewport().set_input_as_handled()
			return
		_accept()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		if m.pressed and m.button_index == MOUSE_BUTTON_LEFT:
			_accept()
			get_viewport().set_input_as_handled()


func _draw() -> void:
	var w := size.x
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, _bg))
	if _content <= 0.01 or _beat < 0:
		return
	var swap_a := 1.0 if _swap < 0.0 else clampf(1.0 - _swap / SWAP_TIME, 0.0, 1.0)
	var a := _content * swap_a
	draw_rect(ART_RECT.grow(2.0), Color(1.0, 1.0, 1.0, 0.1 * a), false, 2.0)
	var y := TEXT_TOP
	var waiting := false
	for i in mini(_line + 1, _entries.size()):
		var e: Dictionary = _entries[i]
		var col: Color = e["c"]
		col.a *= a
		var left := _chars if i == _line else 1.0e9
		for ln in (e["wrapped"] as Array):
			var s := str(ln)
			var shown := s
			if left < float(s.length()):
				shown = s.substr(0, maxi(int(left), 0))
			left -= float(s.length() + 1)
			if shown != "":
				var fw := GameFont.width(s, TEXT_SIZE)
				GameFont.draw_left(self, shown, Vector2((w - fw) * 0.5, y), TEXT_SIZE, col)
			y += LINE_H
		y += LINE_GAP
		if i == _line and _chars >= float((e["t"] as String).length()):
			waiting = true
	if waiting and _swap < 0.0:
		var blink := 0.35 + 0.65 * absf(sin(_beat_t * 3.2))
		var tip := Vector2(w * 0.5, minf(y + 8.0, size.y - 40.0))
		draw_colored_polygon(PackedVector2Array([tip + Vector2(-8.0, -4.0), tip + Vector2(8.0, -4.0), tip + Vector2(0.0, 7.0)]), Color(1.0, 1.0, 1.0, 0.55 * blink * a))
	if skippable:
		GameFont.draw_left(self, "ESC  GEÇ", Vector2(size.x - 150.0, size.y - 26.0), 18, Color(1.0, 1.0, 1.0, 0.32 * a), false)
