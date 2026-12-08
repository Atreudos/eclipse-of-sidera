class_name SettingsScreen
extends MenuScreen
## Ayarlar: ses, ekran sarsıntısı, tam ekran. Sol/sağ değeri değiştirir; her değişiklik hemen uygulanıp kaydedilir.

var list := MenuList.new()


func screen_id() -> String:
	return "settings"


func on_enter() -> void:
	list.clear()
	list.plain = true
	list.top_center = Vector2(110.0 + 480.0, 250.0)
	list.row_size = Vector2(960.0, 88.0)
	list.font_size = 52
	list.add("volume", "Ses")
	list.add("shake", "Ekran sarsıntısı")
	list.add("fullscreen", "Tam ekran")
	list.add("back", "Geri")


func hint() -> String:
	return "YUKARI / AŞAĞI SEÇ     SOL / SAĞ DEĞİŞTİR     ESC GERİ"


func value_text(id: String) -> String:
	match id:
		"volume":
			return str(GameSettings.volume) + " / 10"
		"shake":
			return GameSettings.SHAKE_NAMES[GameSettings.shake]
		"fullscreen":
			return "AÇIK" if GameSettings.fullscreen else "KAPALI"
	return ""


## `step`: -1 azalt, +1 artır (ya da değiştir).
func change(step: int) -> void:
	match list.current_id():
		"volume":
			GameSettings.volume = clampi(GameSettings.volume + step, 0, 10)
		"shake":
			GameSettings.shake = posmod(GameSettings.shake + step, 3)
		"fullscreen":
			GameSettings.fullscreen = not GameSettings.fullscreen
		_:
			return
	GameSettings.apply()
	GameSettings.save_settings()
	menu.play_move()
	if list.current_id() == "shake" and GameSettings.shake > 0:
		EventBus.screen_shake.emit(8.0, 0.2)


func on_action(action: String) -> void:
	match action:
		"up":
			if list.move(-1):
				menu.play_move()
		"down":
			if list.move(1):
				menu.play_move()
		"left":
			change(-1)
		"right":
			change(1)
		"accept":
			if list.current_id() == "back":
				menu.play_select()
				menu.pop()
			else:
				change(1)
		"back":
			menu.pop()


func on_hover(pos: Vector2) -> void:
	var i := list.index_at(pos)
	if i >= 0 and list.set_cursor(i):
		menu.play_move()


func on_click(pos: Vector2) -> void:
	var i := list.index_at(pos)
	if i < 0:
		return
	list.set_cursor(i)
	on_action("accept")


func draw(ci: CanvasItem, t: float) -> void:
	MenuStyle.draw_heading(ci, "Ayarlar", Vector2(110.0, 120.0), 84)
	list.draw(ci, t)
	for i in list.count():
		var id: String = list.rows[i]["id"]
		var v := value_text(id)
		if v == "":
			continue
		var r := list.rect_of(i)
		var on := i == list.cursor
		var col := MenuUi.GOLD if on else MenuStyle.CREAM
		var right := r.end.x - 30.0
		var vw := GameFont.width(v, 28)
		GameFont.draw_left(ci, v, Vector2(right - vw, r.get_center().y), 28, col)
		var seg := 0
		var of := 0
		match id:
			"volume":
				seg = GameSettings.volume
				of = 10
			"shake":
				seg = GameSettings.shake
				of = 2
		if of > 0:
			var bx := right - vw - 36.0 - float(of) * 22.0
			for k in of:
				var rr := Rect2(bx + float(k) * 22.0, r.get_center().y - 14.0, 15.0, 28.0)
				var pts := PackedVector2Array([rr.position + Vector2(5.0, 0.0), rr.position + Vector2(15.0, 0.0), rr.position + Vector2(10.0, 28.0), rr.position + Vector2(0.0, 28.0)])
				ci.draw_colored_polygon(pts, MenuUi.GOLD if k < seg else Color(0.25, 0.2, 0.36))
