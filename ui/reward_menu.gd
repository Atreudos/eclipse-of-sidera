class_name RewardMenu
extends GameMenu
## Ödül menüsü (Gölge'yi yenince sunağa E): iki eşyadan birini seç; SEÇMEDİĞİN Gölge'ye gider. Açıkken oyun durur.
## Görünüm: ekran ortadan eğik bir yarıkla ikiye bölünür; her seçenek kendi çizgi roman panelinde durur, aralarında "YA DA" patlaması vardır.
## Seçili panel öne çıkıp büyür ve bedelini ("bunu alırsan Gölge şunu alır") kendi içinde gösterir. Mantık (RewardChoice.take) aynı kalır.
##
## Kontroller: sol/sağ ya da A/D gezinir. Enter / Space / E / J ya da fare (seçiliye tekrar tıkla) alır. Esc kapatır (sonra yine seçebilirsin).
## Seçim geri alınmaz: alınan eşya sende kalır, diğeri Gölge'nin envanterine gider ve sonraki katlarda sana karşı kullanılır.

## Sahnenin tamamı: dışına tıklamak menüyü kapatır.
const PANEL := Rect2(40.0, 24.0, 1200.0, 672.0)
## Alttaki bilgi şeridi (eylem düğmesi + mesaj). Kutular buraya taşmaz.
const DETAIL := Rect2(70.0, 614.0, 1140.0, 76.0)
## Eşya kutusu (kartın içinde, üstte ortalı).
const CELL := 104.0
## Kartlar arası boşluk (ikisi arasında "YA DA" patlaması durur).
const GAP := 96.0
## Kartın üst ve alt kenarı arasındaki yatay kayma (hafif eğiklik).
const SKEW := 16.0
## Kartlar `ui_reward_card` çizimiyle (260x380) aynı oranda dikey; ikinci sayı çizimin ölçeğidir.
const CARD_W := 330.0
const CARD_H := 482.0
const CARD_TOP := 120.0
## Seçilmeyen kartların en çok eğildiği açı (radyan; sol kart sola, sağ kart sağa).
const TILT := 0.05
## Açılış animasyonunun süresi (sn).
const OPEN_TIME := 0.38

var choice: RewardChoice
## Oyuncunun bu menüyü açtığı sunak (kapanınca sunak yeniden çizilir).
var stand: RewardStand

## Eşya kutuları (panellerin içinde; testler ve fare buna bakar).
var _rects: Array[Rect2] = []
## Panellerin eğiksiz sınırları ve odak yumuşatması (0 = geride, 1 = öne çıkmış).
var _cards: Array[Rect2] = []
var _card_k: Array[float] = []
var _open_t := 0.0
var _cursor := 0


## Menüyü bir ödül için açar. Açılamazsa (seçim yok / zaten yapılmış, başka menü açık, oyuncu ölü) false.
func open_reward(p: Player, c: RewardChoice, s: RewardStand = null) -> bool:
	if c == null or c.is_done() or c.size() == 0:
		return false
	choice = c
	stand = s
	if not open(p):
		choice = null
		stand = null
		return false
	return true


func _on_open() -> void:
	_build_layout()
	_cursor = 0
	_open_t = 0.0
	for i in _card_k.size():
		_card_k[i] = 1.0 if i == _cursor else 0.0


func close() -> void:
	super.close()
	if stand != null and is_instance_valid(stand):
		stand.queue_redraw()


# ---------------------------------------------------------------- düzen

func _build_layout() -> void:
	_rects.clear()
	_cards.clear()
	_card_k.clear()
	if choice == null:
		return
	var n := choice.size()
	var gap := GAP if n <= 2 else 56.0
	var cw := minf(CARD_W, (1160.0 - gap * float(n - 1)) / float(n))
	var total := cw * float(n) + gap * float(n - 1)
	var x0 := 640.0 - total * 0.5
	for i in n:
		var x := x0 + float(i) * (cw + gap)
		_cards.append(Rect2(x, CARD_TOP, cw, CARD_H))
		_rects.append(Rect2(x + cw * 0.5 - CELL * 0.5, CARD_TOP + 52.0, CELL, CELL))
		_card_k.append(0.0)


func cell_count() -> int:
	return _rects.size()


func cell_rect(i: int) -> Rect2:
	return _rects[i]


func cursor_index() -> int:
	return _cursor


## İmlecin üstündeki eşya (menü kapalıysa null).
func cursor_item() -> ItemData:
	if not is_open or choice == null or _cursor < 0 or _cursor >= choice.size():
		return null
	return choice.items[_cursor]


## İmleci `i`. eşyaya götürür (testler).
func focus(i: int) -> bool:
	if choice == null or i < 0 or i >= choice.size():
		return false
	_cursor = i
	return true


# ---------------------------------------------------------------- giriş

func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	var vp := get_viewport()
	if event.is_action_pressed("ui_cancel"):
		vp.set_input_as_handled()
		close()
		return
	var step := 0
	if event.is_action_pressed("ui_left", true):
		step = -1
	elif event.is_action_pressed("ui_right", true):
		step = 1
	var key := event as InputEventKey
	if step == 0 and key != null and key.pressed:
		match key.physical_keycode:
			KEY_A:
				step = -1
			KEY_D:
				step = 1
	if step != 0:
		vp.set_input_as_handled()
		_move_cursor(step)
		return
	var accept := event.is_action_pressed("ui_accept")
	if key != null and key.pressed and not key.echo and (key.physical_keycode == KEY_E or key.physical_keycode == KEY_J):
		accept = true
	if accept:
		vp.set_input_as_handled()
		take_cursor()
		return
	# Açıkken oyun tuşları (dash, parry...) alta geçmesin.
	if key != null or event is InputEventJoypadButton:
		vp.set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not is_open:
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		var i := _cell_at(motion.position)
		if i >= 0 and i != _cursor:
			_set_cursor(i)
		return
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		var i := _cell_at(button.position)
		if i >= 0:
			if i == _cursor:
				take_cursor()  # seçiliye ikinci tıklama: al
			else:
				_set_cursor(i)
		elif not PANEL.has_point(button.position):
			close()
		accept_event()


## Fare noktası hangi kartın içinde? (kartın o anki eğimi/ölçeği hesaba katılır; kart dışı -1)
func _cell_at(pos: Vector2) -> int:
	for i in range(_cards.size() - 1, -1, -1):
		var xf := _card_xf(i, Vector2.ZERO)
		var pts := PackedVector2Array()
		for q in _poly(_cards[i], -6.0):
			pts.append(xf * q)
		if Geometry2D.is_point_in_polygon(pos, pts):
			return i
	return -1


func _set_cursor(i: int) -> void:
	if i == _cursor:
		return
	_cursor = i
	Sfx.play("ui_move", -8.0, 1.0, 0.03)


func _move_cursor(step: int) -> void:
	if _rects.size() < 2:
		return
	_set_cursor(posmod(_cursor + step, _rects.size()))


# ---------------------------------------------------------------- işlem

## İmlecin üstündeki eşyayı alır; diğeri Gölge'ye gider. Başarılıysa menü kapanır ve true döner.
func take_cursor() -> bool:
	if not is_open or choice == null or player == null:
		return false
	if cursor_item() == null:
		return false
	var reason := choice.take(player, _cursor)
	if reason != "":
		_say(reason, false)
		Sfx.play("ui_deny", -4.0)
		return false
	close()
	return true


# ---------------------------------------------------------------- çizim

func _process(delta: float) -> void:
	super._process(delta)
	if not is_open:
		return
	_open_t = minf(_open_t + _dt / OPEN_TIME, 1.0)
	for i in _card_k.size():
		_card_k[i] = move_toward(_card_k[i], 1.0 if i == _cursor else 0.0, _dt * 7.5)


## Hafif taşıp yerine oturan (geri-çıkış) yumuşatma: 0..1 -> 0..1 (kısa süre 1'i aşar).
static func _back_out(t: float) -> float:
	var u := clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + 2.2 * u * u * u + 1.2 * u * u


## Kartın eğik dörtgeni: üst kenar sağa, alt kenar sola kayık. `inset` içeri çeker (eksi = dışarı).
static func _poly(card: Rect2, inset: float = 0.0) -> PackedVector2Array:
	var x := card.position.x
	var y := card.position.y
	return PackedVector2Array([
		Vector2(x + SKEW + inset, y + inset), Vector2(x + card.size.x + SKEW - inset, y + inset),
		Vector2(x + card.size.x - SKEW - inset, y + card.size.y - inset), Vector2(x - SKEW + inset, y + card.size.y - inset)])


## Kartın `y` yüksekliğindeki sol (ya da sağ) kenarının x'i.
static func _edge_x(card: Rect2, y: float, right: bool) -> float:
	var k := clampf((y - card.position.y) / card.size.y, 0.0, 1.0)
	return card.position.x + SKEW * (1.0 - 2.0 * k) + (card.size.x if right else 0.0)


## `y0`-`y1` arasında kartın kenarlarına oturan eğik şerit (kenarlardan `pad` içeride).
static func _band(card: Rect2, y0: float, y1: float, pad: float = 0.0) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(_edge_x(card, y0, false) + pad, y0), Vector2(_edge_x(card, y0, true) - pad, y0),
		Vector2(_edge_x(card, y1, true) - pad, y1), Vector2(_edge_x(card, y1, false) + pad, y1)])


## Kartın o anki dönüşümü: seçili kart düzelir, öne çıkar; diğeri yana yatıp biraz küçülür. `off` açılış kayması.
func _card_xf(i: int, off: Vector2) -> Transform2D:
	var n := _cards.size()
	var k := _card_k[i] if i < _card_k.size() else 0.0
	var dir := 0.0
	if n > 1:
		dir = (float(i) - float(n - 1) * 0.5) / (float(n - 1) * 0.5)
	var ang := dir * TILT * (1.0 - k) + sin(_t * 1.7 + float(i)) * 0.004
	var sc := lerpf(0.94, 1.0, k)
	var c := _cards[i].get_center()
	var shift := Vector2(0.0, lerpf(14.0, -6.0, k)) + off
	var rs := Transform2D(ang, Vector2(sc, sc), 0.0, Vector2.ZERO)
	return Transform2D(ang, Vector2(sc, sc), 0.0, c + shift - rs.basis_xform(c))


func _draw() -> void:
	if not is_open or choice == null or player == null or not is_instance_valid(player):
		return
	var w := _w()
	var h := _h()
	var ok := _back_out(_open_t)
	var fade := minf(_open_t * 2.2, 1.0)
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.0, 0.0, 0.03, 0.84 * fade))
	_draw_rays(Vector2(w * 0.5, CARD_TOP + CARD_H * 0.46), fade)
	# Başlık: yukarıdan iner.
	var ty := -70.0 * (1.0 - ok)
	if not Art.draw(self, "ui_reward_title", Rect2(w * 0.5 - 240.0, 8.0 + ty, 480.0, 72.0), _t):
		MenuStyle.draw_ribbon(self, "ÖDÜL", Vector2(w * 0.5, 46.0 + ty), 38)
	GameFont.draw_centered(self, "GÖLGE YENİLDİ.  BİRİNİ SEÇ; SEÇMEDİĞİN GÖLGE'NİN OLUR.", Vector2(w * 0.5, 90.0 + ty), 17, Color(ItemView.DIM, 0.95 * fade), false)
	# Kartlar: soldakiler soldan, sağdakiler sağdan kayar; seçili olan en son (üstte) çizilir.
	var order: Array[int] = []
	for i in _cards.size():
		if i != _cursor:
			order.append(i)
	order.append(_cursor)
	var n := _cards.size()
	for i in order:
		var side := 0.0
		if n > 1:
			side = -1.0 if float(i) < float(n - 1) * 0.5 - 0.01 else (1.0 if float(i) > float(n - 1) * 0.5 + 0.01 else 0.0)
		var off := Vector2(side * 520.0 * (1.0 - ok), (1.0 - ok) * (140.0 if side == 0.0 else 0.0))
		_draw_card(i, off, fade)
	if n == 2:
		_draw_versus(Vector2(w * 0.5, CARD_TOP + CARD_H * 0.42), ok)
	_draw_footer(fade)


## Yarığın ortasından açılan ince ışınlar (çizgi roman hız çizgileri).
func _draw_rays(center: Vector2, fade: float) -> void:
	var rays := 30
	var spin := _t * 0.05
	for i in rays:
		var a0 := spin + TAU * float(i) / float(rays)
		var a1 := a0 + TAU / float(rays) * 0.42
		var r := 1100.0
		draw_colored_polygon(PackedVector2Array([center, center + Vector2.from_angle(a0) * r, center + Vector2.from_angle(a1) * r]), Color(MenuStyle.GOLD, 0.035 * fade))


## Tek bir seçenek kartı. `off`: açılış kayması; `fade`: açılış solması.
func _draw_card(i: int, off: Vector2, fade: float) -> void:
	var item := choice.items[i]
	var card := _cards[i]
	var k := _card_k[i]
	var c := item.color()
	var center := card.get_center()
	draw_set_transform_matrix(_card_xf(i, off))
	var poly := _poly(card)
	# Çizim varsa (ui_reward_card / ui_reward_card_focus: 260x380) kartın zemini odur; yoksa kod çizimi.
	var art_card := Art.has("ui_reward_card")
	if art_card:
		var key := "ui_reward_card_focus" if (k > 0.5 and Art.has("ui_reward_card_focus")) else "ui_reward_card"
		var grow := 8.0 / 260.0 * card.size.x if key == "ui_reward_card_focus" else 0.0
		Art.draw(self, key, Rect2(card.position - Vector2(grow, grow * 1.46), card.size + Vector2(grow, grow * 1.46) * 2.0), _t, Color.WHITE, true)
	else:
		var shadow := PackedVector2Array()
		for q in poly:
			shadow.append(q + Vector2(11.0, 12.0))
		draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.62 * fade))
		draw_colored_polygon(poly, Color(0.05, 0.034, 0.1, 0.98).lerp(Color(0.14, 0.065, 0.22, 0.98), k))
		# Nadirlik renginde üst şerit.
		draw_colored_polygon(_band(card, card.position.y, card.position.y + 40.0), Color(c, lerpf(0.4, 0.92, k)))
		draw_colored_polygon(_band(card, card.position.y, card.position.y + 17.0), Color(1.0, 1.0, 1.0, 0.16))
	GameFont.draw_runs_centered(self, [[item.rarity_name(), Color.WHITE], ["   " + item.slot_name(), Color(1.0, 1.0, 1.0, 0.72)]], Vector2(center.x, card.position.y + 21.0), 18, 1.0, true)
	# Eşya: arkasında dönen ışık ve nadirlik renginde hale.
	var icon := _rects[i]
	var ic := icon.get_center()
	if k > 0.02:
		var beams := 14
		for b in beams:
			var a0 := _t * 0.35 + TAU * float(b) / float(beams)
			var a1 := a0 + TAU / float(beams) * 0.45
			draw_colored_polygon(PackedVector2Array([ic, ic + Vector2.from_angle(a0) * 150.0, ic + Vector2.from_angle(a1) * 150.0]), Color(c, 0.13 * k))
	draw_circle(ic, 90.0, Color(c, 0.07 + 0.08 * k))
	draw_circle(ic, 72.0, Color(c, 0.06 + 0.06 * k))
	ItemView.draw_cell(self, icon, item, 1, false, _t)
	# Ad, açıklama.
	var text_w := card.size.x - 64.0
	var y := icon.end.y + 28.0
	var name_size := 28 if text_w > 250.0 else 24
	for line in GameFont.wrap(item.upper_name(), name_size, text_w):
		GameFont.draw_centered(self, line, Vector2(center.x, y), name_size, c)
		y += float(name_size) + 6.0
	y += 8.0
	var cost := _shadow_lines(i, text_w)
	var cost_h := _cost_height(cost)
	var cost_top := card.end.y - 18.0 - cost_h
	var fit := int(maxf(cost_top - y - 12.0, 0.0) / 21.0)
	var lines := GameFont.wrap(item.description, 16, text_w)
	for li in mini(lines.size(), fit):
		var line := lines[li]
		if li == fit - 1 and lines.size() > fit:
			line = line.rstrip(" .,;") + "…"
		GameFont.draw_centered(self, line, Vector2(center.x, y), 16, GameFont.WHITE)
		y += 21.0
	_draw_cost(card, cost, cost_top, cost_h, k)
	# Kenar: mürekkep + (seçiliyse) sarı, nefes alan parıltı.
	if not art_card:
		var loop := poly.duplicate()
		loop.append(poly[0])
		draw_polyline(loop, MenuStyle.INK, 9.0)
		if k > 0.01:
			var pulse := 0.8 + 0.2 * sin(_t * 6.0)
			draw_polyline(loop, Color(MenuStyle.GOLD, k * pulse), 4.5)
			draw_polyline(loop, Color(1.0, 1.0, 1.0, 0.55 * k), 1.5)
			for q in poly:
				var r := 9.0 * k
				var d := PackedVector2Array([q + Vector2(0.0, -r), q + Vector2(r, 0.0), q + Vector2(0.0, r), q + Vector2(-r, 0.0)])
				draw_colored_polygon(d, MenuStyle.GOLD)
				d.append(d[0])
				draw_polyline(d, MenuStyle.INK, 2.5)
		else:
			draw_polyline(loop, Color(0.5, 0.45, 0.72, 0.85), 2.0)
	# Geride kalan kart kararır.
	if k < 0.99:
		draw_colored_polygon(poly, Color(0.0, 0.0, 0.03, 0.4 * (1.0 - k)))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Bu eşyayı alırsan Gölge'ye ne gider: [metin, boyut, renk] satırları.
func _shadow_lines(i: int, width: float) -> Array:
	var focused := choice.items[i]
	var rows: Array = []
	var others: Array[ItemData] = []
	for it in choice.items:
		if it != focused:
			others.append(it)
	if others.is_empty():
		var one := GameFont.wrap("BUNU ALIRSAN GÖLGE'YE BİR ŞEY KALMAZ", 15, width - 40.0)
		for line in one:
			rows.append([line, 15, ItemView.SHADOW])
		return rows
	rows.append(["BUNU ALIRSAN GÖLGE ALIR", 14, Color(ItemView.SHADOW, 0.8)])
	for other in others:
		rows.append([other.upper_name(), 19, other.color()])
		var text := other.shadow_text
		if not other.umbra_allowed:
			text = "Bu eşya Gölge'ye gitmez; yok olur."
		elif text == "":
			text = "Gölge bu eşyayı alır."
		var wrapped := GameFont.wrap(text, 16, width - 56.0)
		for li in mini(wrapped.size(), 2):
			var line := wrapped[li]
			if li == 1 and wrapped.size() > 2:
				line = line.rstrip(" .,;") + "…"
			rows.append([line, 16, Color(ItemView.SHADOW, 0.95)])
	return rows


func _cost_height(rows: Array) -> float:
	var hh := 22.0
	for r in rows:
		hh += float(int(r[1])) + 7.0
	return hh


## Kartın altındaki mor şerit: bedel. Yalnız seçili kartta tam görünür (diğerinde soluk).
func _draw_cost(card: Rect2, rows: Array, top: float, height: float, k: float) -> void:
	var a := lerpf(0.28, 1.0, k)
	var band := _band(card, top, top + height, 14.0)
	var box := Rect2(Vector2(_edge_x(card, top, false) + 14.0, top), Vector2(card.size.x - 28.0, height))
	if not Art.draw_nine(self, "ui_reward_shadow_box", box):
		draw_colored_polygon(band, Color(0.22, 0.09, 0.34, 0.8 * a))
		var loop := band.duplicate()
		loop.append(band[0])
		draw_polyline(loop, Color(ItemView.SHADOW, 0.6 * a), 1.5)
	Art.draw(self, "ui_umbra_icon", Rect2(box.end.x - 46.0, box.position.y + 4.0, 40.0, 40.0), _t)
	var y := top + 20.0
	var cx := card.get_center().x
	for r in rows:
		var col: Color = r[2]
		col.a *= a
		GameFont.draw_centered(self, str(r[0]), Vector2(cx, y), int(r[1]), col, false)
		y += float(int(r[1])) + 7.0


## "YA DA" patlaması: iki kartın arasındaki yarıkta, hafifçe dönüp nefes alır.
func _draw_versus(center: Vector2, ok: float) -> void:
	var s := ok * (1.0 + 0.04 * sin(_t * 5.0))
	if s < 0.02:
		return
	var pts := PackedVector2Array()
	var spikes := 14
	for i in spikes * 2:
		var r := (62.0 if i % 2 == 0 else 43.0) * s
		pts.append(center + Vector2.from_angle(TAU * float(i) / float(spikes * 2) + _t * 0.4) * r)
	var sh := PackedVector2Array()
	for q in pts:
		sh.append(q + Vector2(5.0, 6.0))
	draw_colored_polygon(sh, Color(0.0, 0.0, 0.0, 0.6))
	draw_colored_polygon(pts, MenuStyle.GOLD)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, MenuStyle.INK, 4.0)
	draw_set_transform(center, -0.14, Vector2(s, s))
	GameFont.draw_centered(self, "YA", Vector2(0.0, -12.0), 25, MenuStyle.INK, false)
	GameFont.draw_centered(self, "DA", Vector2(0.0, 13.0), 25, MenuStyle.INK, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Alt şerit: eylem düğmesi (ya da neden alınamadığı), mesaj, tuşlar.
func _draw_footer(fade: float) -> void:
	var cx := DETAIL.get_center().x
	var reason := choice.why_not(player, _cursor)
	var text := "ENTER  AL"
	var col := GameFont.YELLOW
	if reason != "":
		text = reason
		col = Color(1.0, 0.45, 0.45)
	var bw := maxf(GameFont.width(text, 24) + 90.0, 220.0)
	var btn := Rect2(cx - bw * 0.5, DETAIL.position.y + 2.0, bw, 40.0)
	MenuStyle.draw_slab(self, btn, reason == "", MenuStyle.GOLD)
	GameFont.draw_centered(self, text, btn.get_center() + Vector2(0.0, 1.0), 24, Color(col, fade))
	if _msg != reason:  # engel zaten düğmede yazıyor; aynısını ikinci kez gösterme
		_draw_message(Vector2(cx, DETAIL.position.y + 62.0), 760.0)
	GameFont.draw_centered(self, "SOL / SAĞ GEZİN     ENTER AL     ESC KAPAT (SONRA SEÇ)", Vector2(cx, PANEL.end.y - 10.0), 15, Color(ItemView.DIM, 0.85 * fade), false)
