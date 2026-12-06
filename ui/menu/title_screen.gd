class_name TitleScreen
extends MenuScreen
## Başlık ekranı: logo ve OYNA / KREDİLER / ÇIKIŞ.
## Logo çizimin (`ui_logo`) gelince onun yerine çizilir; o zamana kadar yazı ve tutulma yer tutucudur.

const VERSION_TEXT := "SÜRÜM 0.1"

var list := MenuList.new()
var _logo: Texture2D = null
var _shiny: Texture2D = null


func screen_id() -> String:
	return "title"


func on_enter() -> void:
	if ResourceLoader.exists("res://art/ui/game_logo.png"):
		_logo = load("res://art/ui/game_logo.png") as Texture2D
	if ResourceLoader.exists("res://art/ui/game_logo_shiny.png"):
		_shiny = load("res://art/ui/game_logo_shiny.png") as Texture2D
	list.clear()
	list.centered = false
	list.plain = true
	list.top_center = Vector2(250.0, 318.0)
	list.row_size = Vector2(400.0, 84.0)
	list.font_size = 52
	list.add("play", "Başla")
	list.add("settings", "Ayarlar", false, "YAKINDA")
	list.add("credits", "Krediler")
	list.add("quit", "Çıkış")


## Oyun logosu sol üstte; her vuruşta hafifçe büyür, parlak sürüm ritimle karışır.
func _draw_logo(ci: CanvasItem, t: float) -> void:
	var pulse := MenuUi.beat_pulse(t)
	var w := 440.0 * (1.0 + 0.02 * pulse)
	var h := w * float(_logo.get_height()) / float(_logo.get_width())
	var r := Rect2(Vector2(46.0, 26.0 - 4.0 * pulse), Vector2(w, h))
	ci.draw_texture_rect(_logo, r, false, Color.WHITE)
	if _shiny != null:
		ci.draw_texture_rect(_shiny, r, false, Color(1, 1, 1, 0.2 + 0.8 * pulse))


func split_panel() -> bool:
	return true


func eclipse() -> Vector3:
	return ECLIPSE_TITLE


func hint() -> String:
	return "YÖN TUŞLARI / WASD GEZİN     ENTER SEÇ"


func on_action(action: String) -> void:
	match action:
		"up":
			if list.move(-1):
				menu.play_move()
		"down":
			if list.move(1):
				menu.play_move()
		"accept":
			activate()


func activate() -> void:
	match list.current_id():
		"play":
			menu.play_select()
			menu.push(SlotsScreen.new())
		"credits":
			menu.play_select()
			menu.push(CreditsScreen.new())
		"quit":
			menu.quit_game()


func on_hover(pos: Vector2) -> void:
	var i := list.index_at(pos)
	if i >= 0 and list.set_cursor(i):
		menu.play_move()


func on_click(pos: Vector2) -> void:
	var i := list.index_at(pos)
	if i >= 0:
		list.set_cursor(i)
		activate()


func draw(ci: CanvasItem, t: float) -> void:
	if Art.draw(ci, "ui_logo", Rect2(46.0, 26.0, 440.0, 240.0), t):
		pass
	elif _logo != null:
		_draw_logo(ci, t)
	else:
		GameFont.draw_left(ci, "ECLIPSE OF", Vector2(60.0, 80.0), 30, Color(1.0, 0.93, 0.7))
		GameFont.draw_left(ci, "SIDERA", Vector2(60.0, 160.0), 84, MenuUi.GOLD)
	list.draw(ci, t)
	GameFont.draw_left(ci, VERSION_TEXT, Vector2(40.0, 698.0), 14, Color(MenuUi.DIM, 0.6), false)
