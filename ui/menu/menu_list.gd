class_name MenuList
extends RefCounted
## Dikey seçenek listesi: imleç, kapalı satırlar, fareyle seçme ve çizim. Ana menü ekranları kullanır.
## Satır: {"id": String, "text": String, "note": String, "enabled": bool}
## Kapalı satıra imleç gelebilir (notu görünür: "YAKINDA"), ama seçilemez.

const GAP := 10.0

var rows: Array[Dictionary] = []
var cursor := 0
## İlk satırın üst-orta noktası.
var top_center := Vector2(640.0, 400.0)
var row_size := Vector2(380.0, 52.0)
var font_size := 30
## true: yazı satırın ortasında; false: solda (sağda not yazılır).
var centered := true
## true: kutusuz, çizgi roman tarzı büyük yazılı liste (başlık ekranı).
var plain := false
var _foc: Array[float] = []

# Animasyon durumu (çizimde ilerler)
var _vis_y := -1.0
var _last_t := -1.0
var _age := 0.0


func clear() -> void:
	rows.clear()
	cursor = 0


func add(id: String, text: String, enabled: bool = true, note: String = "") -> void:
	rows.append({"id": id, "text": text, "enabled": enabled, "note": note})


func count() -> int:
	return rows.size()


func current() -> Dictionary:
	return rows[cursor] if cursor >= 0 and cursor < rows.size() else {}


func current_id() -> String:
	return String(current().get("id", ""))


func current_enabled() -> bool:
	return bool(current().get("enabled", false))


func index_of(id: String) -> int:
	for i in rows.size():
		if rows[i]["id"] == id:
			return i
	return -1


## İmleci `id` satırına koyar (yoksa dokunmaz).
func focus(id: String) -> void:
	var i := index_of(id)
	if i >= 0:
		cursor = i


## İmleci `step` satır kaydırır (uçlarda döner). Değiştiyse true.
func move(step: int) -> bool:
	if rows.size() < 2:
		return false
	cursor = posmod(cursor + step, rows.size())
	return true


func set_cursor(i: int) -> bool:
	if i < 0 or i >= rows.size() or i == cursor:
		return false
	cursor = i
	return true


func rect_of(i: int) -> Rect2:
	var pos := Vector2(top_center.x - row_size.x * 0.5, top_center.y + float(i) * (row_size.y + GAP))
	return Rect2(pos, row_size)


## Fare konumundaki satır (yoksa -1).
func index_at(pos: Vector2) -> int:
	for i in rows.size():
		if rect_of(i).has_point(pos):
			return i
	return -1


func draw(ci: CanvasItem, t: float) -> void:
	var dt := clampf(t - _last_t, 0.0, 0.1) if _last_t >= 0.0 else 0.0
	_last_t = t
	_age += dt
	if rows.is_empty():
		return
	if plain:
		_draw_plain(ci, t, dt)
		return
	var target_y := rect_of(cursor).position.y
	if _vis_y < 0.0:
		_vis_y = target_y
	_vis_y = lerpf(_vis_y, target_y, 1.0 - exp(-16.0 * dt))
	var coded := not Art.has("ui_menu_button_focus")
	# Hareketli vurgu çubuğu (satırlar arasında kayar): parıltı + dolgu + altın kenar
	if coded:
		var hr := Rect2(rect_of(cursor).position.x, _vis_y, row_size.x, row_size.y)
		if bool(rows[cursor]["enabled"]):
			for g in 4:
				ci.draw_rect(hr.grow(6.0 + 5.0 * float(g)), Color(MenuUi.GOLD, 0.035 - 0.007 * float(g)))
			ci.draw_rect(hr, Color(0.2, 0.14, 0.34, 0.95))
			ci.draw_rect(Rect2(hr.position, Vector2(hr.size.x, hr.size.y * 0.5)), Color(1.0, 0.9, 0.5, 0.06))
			ci.draw_rect(Rect2(hr.position.x, hr.position.y, 5.0, hr.size.y), MenuUi.GOLD)
			ci.draw_rect(Rect2(hr.end.x - 5.0, hr.position.y, 5.0, hr.size.y), MenuUi.GOLD)
			MenuUi.focus_frame(ci, hr, t, 2.0)
		else:
			ci.draw_rect(hr, Color(0.14, 0.12, 0.2, 0.9))
			ci.draw_rect(hr, Color(MenuUi.PANEL_EDGE, 0.6), false, 2.0)
	for i in rows.size():
		var row := rows[i]
		var k := clampf((_age - float(i) * 0.07) / 0.3, 0.0, 1.0)
		k = 1.0 - pow(1.0 - k, 3.0)
		var r := rect_of(i)
		r.position.x += (1.0 - k) * 70.0
		var focused := i == cursor
		var enabled: bool = row["enabled"]
		var art := "ui_menu_button_focus" if focused else "ui_menu_button_normal"
		var tint := Color(1, 1, 1, k) if enabled else Color(1.0, 1.0, 1.0, 0.45 * k)
		if not Art.draw(ci, art, r, t, tint, true):
			if not focused:
				ci.draw_rect(r, Color(0.07, 0.055, 0.13, 0.62 * k))
				ci.draw_rect(r, Color(MenuUi.PANEL_EDGE, (0.8 if enabled else 0.35) * k), false, 2.0)
				ci.draw_rect(Rect2(r.position.x + 2.0, r.position.y + 2.0, r.size.x - 4.0, 2.0), Color(1, 1, 1, 0.04 * k))
		if focused:
			var wob := sin(t * 6.0) * 3.0
			MenuUi.arrow(ci, Vector2(r.position.x - 22.0 + wob, r.get_center().y), 1, 8.0, MenuUi.GOLD if enabled else MenuUi.OFF)
			MenuUi.arrow(ci, Vector2(r.end.x + 22.0 - wob, r.get_center().y), -1, 8.0, MenuUi.GOLD if enabled else MenuUi.OFF)
		var color := MenuUi.OFF
		if enabled:
			color = MenuUi.GOLD if focused else MenuUi.WHITE
		color.a *= k
		var note: String = row["note"]
		var note_w := GameFont.width(note, 16) + 24.0 if note != "" else 0.0
		var avail := r.size.x - 40.0 - note_w
		if centered:
			MenuStyle.fit_centered(ci, row["text"], r.get_center() + Vector2(0.0, -2.0), font_size, avail, color)
		else:
			MenuUi.fit_left(ci, row["text"], Vector2(r.position.x + 22.0, r.get_center().y - 2.0), font_size, avail, color)
		if note != "":
			var nc := Color(0.9, 0.9, 1.0, 0.95) if enabled else Color(MenuUi.GOLD, 0.7)
			nc.a *= k
			GameFont.draw_left(ci, note, Vector2(r.end.x - GameFont.width(note, 16) - 16.0, r.get_center().y), 16, nc, false)


## Kutusuz liste: büyük baş harfli yazılar; seçili satır sağa kayar, eğik bir vurgu şeridi ve atan elmas işaretiyle.
func _draw_plain(ci: CanvasItem, t: float, dt: float) -> void:
	while _foc.size() < rows.size():
		_foc.append(0.0)
	var pulse := MenuUi.beat_pulse(t)
	for i in rows.size():
		_foc[i] = move_toward(_foc[i], 1.0 if i == cursor else 0.0, dt * 7.0)
		var f := _foc[i]
		var k := clampf((_age - float(i) * 0.08) / 0.35, 0.0, 1.0)
		k = 1.0 - pow(1.0 - k, 3.0)
		var r := rect_of(i)
		var enabled: bool = rows[i]["enabled"]
		var x := r.position.x + (1.0 - k) * -120.0 + f * 22.0
		var cy := r.get_center().y
		if f > 0.01:
			# eğik vurgu şeridi
			var bw := MenuStyle.width(rows[i]["text"], font_size) + 120.0 + (GameFont.width(rows[i]["note"], 16) + 18.0 if rows[i]["note"] != "" else 0.0)
			var a := f * k
			var bar := PackedVector2Array([Vector2(x - 54.0, cy + r.size.y * 0.42), Vector2(x - 34.0, cy - r.size.y * 0.42), Vector2(x - 34.0 + bw, cy - r.size.y * 0.42), Vector2(x - 54.0 + bw, cy + r.size.y * 0.42)])
			var sh := PackedVector2Array()
			for q in bar:
				sh.append(q + Vector2(6.0, 6.0))
			ci.draw_colored_polygon(sh, Color(0, 0, 0, 0.55 * a))
			ci.draw_colored_polygon(bar, Color(0.28, 0.1, 0.34, 0.92 * a))
			var edge := bar.duplicate()
			edge.append(bar[0])
			ci.draw_polyline(edge, Color(1, 1, 1, a), 3.0)
			# atan elmas
			var dr := 11.0 + 5.0 * pulse
			var dc := Vector2(x - 24.0, cy)
			ci.draw_colored_polygon(PackedVector2Array([dc + Vector2(0, -dr), dc + Vector2(dr, 0), dc + Vector2(0, dr), dc + Vector2(-dr, 0)]), Color(MenuUi.GOLD, a))
		var col := MenuStyle.CREAM
		if not enabled:
			col = Color(0.5, 0.45, 0.6)
		elif i == cursor:
			col = MenuStyle.GOLD
		col.a *= k
		MenuStyle.draw_left(ci, rows[i]["text"], Vector2(x, cy), font_size, col)
		var note: String = rows[i]["note"]
		if note != "":
			var nx := x + MenuStyle.width(rows[i]["text"], font_size) + 18.0
			GameFont.draw_left(ci, note, Vector2(nx, cy + 6.0), 16, Color(MenuUi.GOLD, 0.8 * k))
