class_name ShopMenu
extends GameMenu
## Dükkân menüsü (lobide tezgâha E): rafta duran eşyaları ve yemekleri altınla satın al. Açıkken oyun durur.
## Görünüm: solda tüccar ve altın/çanta levhası, sağda "raflar" (her satır bir tahta raf; eşyalar rafın üstünde durur, fiyat etiketleri rafın altına asılıdır),
## altta seçili eşyanın ayrıntı şeridi. Mantık (ShopStock.buy) aynı kalır.
##
## Kontroller: yön tuşları / WASD gezinir. Enter / Space / E / J ya da fare (seçiliye tekrar tıkla) satın alır. Esc kapatır.
## Satış kuralları ShopStock.buy'da: altın ya da çantada yer yoksa satış reddedilir ve altın düşmez.

## Sahnenin tamamı (rafların, levhanın ve şeridin içinde durduğu alan).
const PANEL := Rect2(0.0, 0.0, 1280.0, 720.0)
## Alttaki ayrıntı şeridi. Kutular ve fiyat etiketleri buraya taşmaz.
const DETAIL := Rect2(392.0, 548.0, 858.0, 152.0)
const CELL := 84.0
const GAP := 40.0
## Raf satırlarının ortası (x) ve ilk satırın üst kenarı (y). Satırlar: EŞYA, YEMEK, SİLAH (boş olan satır atlanır).
## Satır arası: eşyalar + raf tahtası + asılı fiyat etiketi sığacak kadar.
const GRID_CENTER_X := 830.0
const GRID_TOP := 56.0
const ROW_STEP := 150.0
const SHELF_X0 := 392.0
const SHELF_X1 := 1262.0
## Sol levhanın üst ve alt kenardaki sağ sınırı (eğik).
const SLAB_TOP_X := 350.0
const SLAB_BOT_X := 300.0
const OPEN_TIME := 0.34

var stock: ShopStock
## Oyuncunun bu menüyü açtığı tezgâh (kapanınca tezgâh yeniden çizilir).
var stand: ShopStand

## Teklif i'nin kutusu (stock.offers ile aynı sırada).
var _rects: Array[Rect2] = []
## Satır başlıkları: {"text", "pos"}
var _captions: Array[Dictionary] = []
var _cursor := 0
## Teklif başına odak yumuşatması (0..1): odaktaki eşya raftan hafifçe kalkar.
var _focus_k: Array[float] = []
var _open_t := 0.0
## Son işlem ("bought" / "gold" / "bag" / "denied") ve kalan süresi: tüccarın repliğini belirler.
var _event := ""
var _event_t := 0.0


## Menüyü bir raf için açar. Açılamazsa (raf yok, başka menü açık, oyuncu ölü) false.
func open_shop(p: Player, shop_stock: ShopStock, shop_stand: ShopStand = null) -> bool:
	if shop_stock == null:
		return false
	stock = shop_stock
	stand = shop_stand
	if not open(p):
		stock = null
		stand = null
		return false
	return true


func _on_open() -> void:
	_build_layout()
	_cursor = _first_unsold()
	_open_t = 0.0
	_event = ""
	_event_t = 0.0
	for i in _focus_k.size():
		_focus_k[i] = 1.0 if i == _cursor else 0.0


func close() -> void:
	super.close()
	if stand != null and is_instance_valid(stand):
		stand.queue_redraw()


# ---------------------------------------------------------------- düzen

## Eşyalar üst satırda, yemekler ortada, silah teklifleri (yeni silah / yükseltme) altta; her satır kendi içinde ortalanır.
func _build_layout() -> void:
	_rects.clear()
	_captions.clear()
	_focus_k.clear()
	if stock == null:
		return
	var gear: Array[int] = []
	var food: Array[int] = []
	var weapons: Array[int] = []
	for i in stock.size():
		if stock.offers[i].is_weapon():
			weapons.append(i)
		elif stock.offers[i].item.is_food():
			food.append(i)
		else:
			gear.append(i)
	_rects.resize(stock.size())
	_focus_k.resize(stock.size())
	_focus_k.fill(0.0)
	var row := 0
	for group in [["EŞYA", gear], ["YEMEK", food], ["SİLAH", weapons]]:
		var idxs: Array = group[1]
		if idxs.is_empty():
			continue
		var y := GRID_TOP + ROW_STEP * float(row)
		for k in idxs.size():
			var x := GRID_CENTER_X + (float(k) - float(idxs.size() - 1) * 0.5) * (CELL + GAP) - CELL * 0.5
			_rects[idxs[k]] = Rect2(x, y, CELL, CELL)
		_captions.append({"text": group[0], "pos": Vector2(SHELF_X0, y)})
		row += 1


func cell_count() -> int:
	return _rects.size()


func cell_rect(i: int) -> Rect2:
	return _rects[i]


func cursor_index() -> int:
	return _cursor


func cursor_offer() -> ShopStock.Offer:
	if not is_open or stock == null or _cursor < 0 or _cursor >= stock.size():
		return null
	return stock.offers[_cursor]


## İmleci `i`. teklife götürür (testler).
func focus(i: int) -> bool:
	if stock == null or i < 0 or i >= stock.size():
		return false
	_cursor = i
	return true


func _first_unsold() -> int:
	if stock == null:
		return 0
	for i in stock.size():
		if not stock.offers[i].sold:
			return i
	return 0


# ---------------------------------------------------------------- giriş

func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	# Eylem sahneyi değiştirmez ama kalıp aynı kalsın: önce işaretle.
	var vp := get_viewport()
	if event.is_action_pressed("ui_cancel"):
		vp.set_input_as_handled()
		close()
		return
	var dir := Vector2.ZERO
	if event.is_action_pressed("ui_left", true):
		dir = Vector2.LEFT
	elif event.is_action_pressed("ui_right", true):
		dir = Vector2.RIGHT
	elif event.is_action_pressed("ui_up", true):
		dir = Vector2.UP
	elif event.is_action_pressed("ui_down", true):
		dir = Vector2.DOWN
	var key := event as InputEventKey
	if dir == Vector2.ZERO and key != null and key.pressed:
		match key.physical_keycode:
			KEY_A:
				dir = Vector2.LEFT
			KEY_D:
				dir = Vector2.RIGHT
			KEY_W:
				dir = Vector2.UP
			KEY_S:
				dir = Vector2.DOWN
	if dir != Vector2.ZERO:
		vp.set_input_as_handled()
		_move_cursor(dir)
		return
	var accept := event.is_action_pressed("ui_accept")
	if key != null and key.pressed and not key.echo and (key.physical_keycode == KEY_E or key.physical_keycode == KEY_J):
		accept = true
	if accept:
		vp.set_input_as_handled()
		buy_cursor()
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
				buy_cursor()  # seçiliye ikinci tıklama: satın al
			else:
				_set_cursor(i)
		elif not PANEL.has_point(button.position):
			close()
		accept_event()


func _cell_at(pos: Vector2) -> int:
	for i in _rects.size():
		if _rects[i].grow(GAP * 0.5).has_point(pos):
			return i
	return -1


func _set_cursor(i: int) -> void:
	if i == _cursor:
		return
	_cursor = i
	Sfx.play("ui_move", -8.0, 1.0, 0.03)


## İmleci `dir` yönündeki en yakın kutuya taşır. Yatay hamle aynı satırda kalmaya çalışır (yönde ilerleme + yana sapma cezası);
## dikey hamle ÖNCE en yakın satırı seçer (satır atlamaz), sonra o satırda x'i en yakın kutuyu.
func _move_cursor(dir: Vector2) -> void:
	if _rects.is_empty():
		return
	var from := _rects[_cursor].get_center()
	var best := -1
	var best_score := INF
	for i in _rects.size():
		if i == _cursor:
			continue
		var d := _rects[i].get_center() - from
		var along := d.dot(dir)
		if along <= 4.0:
			continue
		var cross := absf(d.cross(dir))
		var score := along * 6.0 + cross if absf(dir.y) > 0.5 else along + cross * 2.5
		if score < best_score:
			best_score = score
			best = i
	if best >= 0:
		_set_cursor(best)


# ---------------------------------------------------------------- işlem

## Satın alma başarılı / reddedildi (tüccar animasyonları için).
signal bought
signal denied


## İmlecin üstündeki teklifi satın alır. Başarılıysa true.
func buy_cursor() -> bool:
	if not is_open or stock == null or player == null:
		return false
	var offer := cursor_offer()
	if offer == null:
		return false
	var item_name := offer.item.upper_name()
	var reason := stock.buy(player, _cursor)
	if reason != "":
		_say(reason, false)
		_set_event("gold" if reason == "YETERLİ ALTIN YOK" else ("bag" if reason == "ÇANTA DOLU" else "denied"))
		Sfx.play("ui_deny", -4.0)
		denied.emit()
		return false
	if offer.is_weapon():
		if offer.weapon_kind == ShopStock.WEAPON_UPGRADE:
			_say("YÜKSELDİ  %s  SEVİYE %d" % [WeaponDB.display_name(offer.weapon_id), offer.to_level], true)
		else:
			_say("SATIN ALINDI  %s" % WeaponDB.display_name(offer.weapon_id), true)
	else:
		_say("SATIN ALINDI  " + item_name, true)
	_set_event("bought")
	Sfx.play("coin", -2.0)
	if not offer.item.is_food():
		Sfx.play("equip", -3.0)
	bought.emit()
	return true




# ---------------------------------------------------------------- tüccar sözleri

## Boştayken: imlecin yerine göre değişen sohbet.
const QUIPS := [
	"HOŞ GELDİN, DOSTUM. BAK, İNCELE.",
	"ACELE ETME. KULE KAÇMAZ.",
	"ALTIN SESİ HEP HOŞTUR.",
	"GÖZÜNE BİR ŞEY ÇARPTI MI?",
	"SİDERA'DA BUNDAN İYİSİ YOK.",
	"PAZARLIK MI? ŞAKA YAPIYORSUN.",
	"YEMEK SOĞUMADAN AL.",
	"BU ESYA SENİ SEVDİ, BELLİ.",
]
const BOUGHT_LINES := ["ANLAŞTIK, DOSTUM!", "AKILLI SEÇİM.", "BİR DAHA BEKLERİM!"]


func _set_event(e: String) -> void:
	_event = e
	_event_t = 3.2


## Tüccarın şu anki repliği: son işleme göre, yoksa imlecin yerine göre değişen sohbet.
func _quip() -> String:
	if _event_t > 0.0:
		match _event:
			"bought":
				return BOUGHT_LINES[(stock.size() - stock.unsold_count()) % BOUGHT_LINES.size()]
			"gold":
				return "CEBİNDE YETMİYOR... BİR DAHA GEL."
			"bag":
				return "ÇANTAN DOLU, DOSTUM. ÖNCE BİR ŞEYLER BIRAK."
			_:
				return "BU OLMAZ, DOSTUM."
	return QUIPS[(_cursor + stock.size()) % QUIPS.size()]


# ---------------------------------------------------------------- çizim

func _process(delta: float) -> void:
	super._process(delta)
	if not is_open:
		return
	_open_t = minf(_open_t + _dt / OPEN_TIME, 1.0)
	_event_t = maxf(_event_t - _dt, 0.0)
	for i in _focus_k.size():
		_focus_k[i] = move_toward(_focus_k[i], 1.0 if i == _cursor else 0.0, _dt * 8.0)


static func _back_out(t: float) -> float:
	var u := clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + 2.0 * u * u * u + 1.0 * u * u


func _draw() -> void:
	if not is_open or stock == null or player == null or not is_instance_valid(player):
		return
	var w := _w()
	var h := _h()
	var ok := _back_out(_open_t)
	var fade := minf(_open_t * 2.4, 1.0)
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.0, 0.0, 0.03, 0.86 * fade))
	# Sıcak dükkân ışığı: raf alanının ortasında yumuşak bir hale.
	for k in 6:
		draw_circle(Vector2(GRID_CENTER_X, 270.0), 420.0 - float(k) * 62.0, Color(1.0, 0.6, 0.28, 0.026 * fade))
	# Raflar sağdan kayar.
	draw_set_transform(Vector2((1.0 - ok) * 300.0, 0.0), 0.0, Vector2.ONE)
	for cap in _captions:
		_draw_shelf(float(cap["pos"].y), str(cap["text"]))
	for i in _rects.size():
		_draw_offer(i)
	var focused: ShopStock.Offer = cursor_offer()
	_draw_info(focused)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_message(Vector2(GRID_CENTER_X, DETAIL.position.y - 26.0), 700.0)
	GameFont.draw_centered(self, "YÖN TUŞLARI / WASD GEZİN     ENTER SATIN AL     ESC KAPAT", Vector2(DETAIL.get_center().x, h - 12.0), 14, Color(ItemView.DIM, 0.85 * fade), false)
	# Sol levha soldan kayar.
	draw_set_transform(Vector2(-(1.0 - ok) * 380.0, 0.0), 0.0, Vector2.ONE)
	_draw_slab_column()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Sol levha: başlık, altın, tüccar ve repliği, çanta doluluğu.
func _draw_slab_column() -> void:
	MenuStyle.draw_side_slab(self, _t, _h(), SLAB_TOP_X, SLAB_BOT_X)
	if not Art.draw(self, "ui_shop_title", Rect2(24.0, 18.0, 240.0, 64.0), _t):
		MenuStyle.draw_heading(self, "Dükkân", Vector2(34.0, 52.0), 56)
	# Altın
	GameFont.draw_left(self, "ALTIN", Vector2(36.0, 118.0), 14, Color(ItemView.DIM, 0.9), false)
	var gold_text := str(player.gold)
	if not Art.draw(self, "ui_coin_icon", Rect2(30.0, 134.0, 32.0, 32.0), _t):
		draw_circle(Vector2(46.0, 150.0), 14.0, Color(0.55, 0.36, 0.05))
		draw_circle(Vector2(46.0, 150.0), 11.5, Color(1.0, 0.82, 0.2))
	GameFont.draw_left(self, gold_text, Vector2(74.0, 150.0), 40, GameFont.YELLOW)
	# Tüccar + replik balonu
	_draw_bubble(Rect2(26.0, 190.0, 238.0, 112.0), _quip(), Vector2(112.0, 368.0))
	_draw_merchant(Vector2(126.0, 476.0))
	# Çanta: 24 hücre
	var inv := player.inventory
	if inv != null:
		var used := inv.bag.size()
		GameFont.draw_runs_left(self, [["ÇANTA  ", ItemView.DIM], ["%d/%d" % [used, Inventory.BAG_SIZE], GameFont.WHITE]], Vector2(36.0, 636.0), 17)
		for n in Inventory.BAG_SIZE:
			var col := n % 12
			var row := n / 12
			var r := Rect2(36.0 + float(col) * 15.0, 654.0 + float(row) * 16.0, 11.0, 12.0)
			if n < used:
				draw_rect(r, Color(GameFont.YELLOW, 0.95))
			else:
				draw_rect(r, Color(0.16, 0.12, 0.26, 0.9))
			draw_rect(r, MenuStyle.INK, false, 1.5)


## Yuvarlak köşeli konuşma balonu (krem zemin, mürekkep kenar); kuyruğu `tail_to` noktasına uzanır.
func _draw_bubble(rect: Rect2, text: String, tail_to: Vector2) -> void:
	var pts := _round_rect(rect, 18.0)
	var shadow := PackedVector2Array()
	for q in pts:
		shadow.append(q + Vector2(5.0, 6.0))
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.5))
	var cream := Color(0.97, 0.93, 0.8)
	draw_colored_polygon(pts, cream)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, MenuStyle.INK, 4.0)
	var bx := clampf(tail_to.x, rect.position.x + 30.0, rect.end.x - 30.0)
	var tri := PackedVector2Array([Vector2(bx - 16.0, rect.end.y - 2.0), Vector2(bx + 14.0, rect.end.y - 2.0), tail_to])
	draw_colored_polygon(tri, cream)
	draw_polyline(PackedVector2Array([tri[0], tri[2], tri[1]]), MenuStyle.INK, 4.0)
	draw_line(Vector2(bx - 14.0, rect.end.y - 1.0), Vector2(bx + 12.0, rect.end.y - 1.0), cream, 5.0)
	var lines := GameFont.wrap(text, 18, rect.size.x - 34.0)
	var y := rect.get_center().y - float(lines.size() - 1) * 12.0
	for line in lines:
		GameFont.draw_centered(self, line, Vector2(rect.get_center().x, y), 18, MenuStyle.INK, false)
		y += 24.0


static func _round_rect(rect: Rect2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var corners := [
		[rect.position + Vector2(r, r), PI, PI * 1.5],
		[Vector2(rect.end.x - r, rect.position.y + r), PI * 1.5, TAU],
		[rect.end - Vector2(r, r), 0.0, PI * 0.5],
		[Vector2(rect.position.x + r, rect.end.y - r), PI * 0.5, PI],
	]
	for cn in corners:
		for k in 6:
			var a := lerpf(float(cn[1]), float(cn[2]), float(k) / 5.0)
			pts.append((cn[0] as Vector2) + Vector2.from_angle(a) * r)
	return pts


## Tüccar: kukuletalı gölge, parlayan gözler, sırıtış ve yanında sallanan fener (çizim gelince `ui_shop_merchant` onun yerine geçer).
func _draw_merchant(c: Vector2) -> void:
	if Art.draw(self, "ui_shop_merchant", Rect2(c.x - 110.0, c.y - 130.0, 220.0, 260.0), _t):
		return
	c.y += sin(_t * 1.6) * 3.0
	# Fener
	var sway := sin(_t * 1.3) * 0.14
	var hook := c + Vector2(80.0, -88.0)
	var lamp := hook + Vector2(sin(sway) * 24.0, 38.0)
	draw_line(hook, lamp - Vector2(0.0, 12.0), Color(0.35, 0.28, 0.22), 3.0)
	draw_circle(lamp, 52.0, Color(1.0, 0.7, 0.3, 0.07))
	draw_circle(lamp, 32.0, Color(1.0, 0.75, 0.3, 0.1))
	var lr := Rect2(lamp - Vector2(10.0, 12.0), Vector2(20.0, 26.0))
	draw_rect(lr, Color(1.0, 0.8, 0.36))
	draw_rect(lr, MenuStyle.INK, false, 3.0)
	# Pelerin
	var body := PackedVector2Array([c + Vector2(-88.0, 128.0), c + Vector2(-62.0, 12.0), c + Vector2(-36.0, -30.0), c + Vector2(36.0, -30.0), c + Vector2(62.0, 12.0), c + Vector2(88.0, 128.0)])
	var bs := PackedVector2Array()
	for q in body:
		bs.append(q + Vector2(7.0, 7.0))
	draw_colored_polygon(bs, Color(0.0, 0.0, 0.0, 0.5))
	draw_colored_polygon(body, Color(0.11, 0.06, 0.19))
	draw_colored_polygon(PackedVector2Array([body[0], body[1], body[2], c + Vector2(-20.0, -30.0), c + Vector2(-34.0, 40.0), c + Vector2(-48.0, 128.0)]), Color(0.2, 0.1, 0.3, 0.55))
	var bl := body.duplicate()
	bl.append(body[0])
	draw_polyline(bl, MenuStyle.INK, 4.0)
	# Kukuleta
	var hc := c + Vector2(0.0, -36.0)
	var hood := PackedVector2Array()
	for k in 17:
		var a := PI + PI * float(k) / 16.0
		hood.append(hc + Vector2(cos(a) * 60.0, sin(a) * 74.0))
	hood.append(c + Vector2(54.0, 6.0))
	hood.append(c + Vector2(-54.0, 6.0))
	draw_colored_polygon(hood, Color(0.15, 0.08, 0.25))
	var hl := hood.duplicate()
	hl.append(hood[0])
	draw_polyline(hl, MenuStyle.INK, 4.0)
	# Yüz boşluğu, gözler, sırıtış
	var face := PackedVector2Array()
	for k in 24:
		var a := TAU * float(k) / 24.0
		face.append(c + Vector2(0.0, -40.0) + Vector2(cos(a) * 36.0, sin(a) * 42.0))
	draw_colored_polygon(face, Color(0.008, 0.004, 0.02))
	var blink := 0.12 if fmod(_t, 4.3) < 0.13 else 1.0
	for sx in [-1.0, 1.0]:
		var ec: Vector2 = c + Vector2(13.0 * sx, -50.0)
		draw_circle(ec, 15.0, Color(1.0, 0.82, 0.3, 0.16))
		var eye := PackedVector2Array()
		for k in 12:
			var a := TAU * float(k) / 12.0
			eye.append(ec + Vector2(cos(a) * 7.5, sin(a) * 5.4 * blink))
		draw_colored_polygon(eye, Color(1.0, 0.86, 0.32))
	draw_arc(c + Vector2(0.0, -42.0), 21.0, PI * 0.2, PI * 0.8, 14, Color(1.0, 0.86, 0.32), 3.0)


## Bir raf satırı: arkada karanlık oyuk, altında tahta raf, rafın solunda satır plakası.
func _draw_shelf(y_top: float, label: String) -> void:
	var x0 := SHELF_X0
	var x1 := SHELF_X1
	var plank_y := y_top + CELL + 14.0
	draw_rect(Rect2(x0 + 4.0, y_top - 16.0, x1 - x0 - 8.0, CELL + 30.0), Color(0.0, 0.0, 0.02, 0.34))
	# Destek konsolları
	for bx in [x0 + 70.0, x1 - 150.0]:
		var br := PackedVector2Array([Vector2(bx, plank_y + 14.0), Vector2(bx + 34.0, plank_y + 14.0), Vector2(bx, plank_y + 52.0)])
		draw_colored_polygon(br, Color(0.17, 0.085, 0.13))
		var bl := br.duplicate()
		bl.append(br[0])
		draw_polyline(bl, MenuStyle.INK, 3.0)
	# Tahta: üst yüz + ön yüz
	var top_face := PackedVector2Array([Vector2(x0 + 18.0, plank_y - 9.0), Vector2(x1 + 18.0, plank_y - 9.0), Vector2(x1, plank_y), Vector2(x0, plank_y)])
	draw_colored_polygon(top_face, Color(0.4, 0.22, 0.2))
	var front := Rect2(x0, plank_y, x1 - x0, 16.0)
	draw_rect(Rect2(front.position + Vector2(6.0, 8.0), front.size), Color(0.0, 0.0, 0.0, 0.5))
	draw_rect(front, Color(0.25, 0.13, 0.17))
	draw_line(Vector2(x0, plank_y + 4.0), Vector2(x1, plank_y + 4.0), Color(0.45, 0.26, 0.24, 0.7), 2.0)
	draw_rect(front, MenuStyle.INK, false, 4.0)
	draw_polyline(PackedVector2Array([Vector2(x0, plank_y), Vector2(x0 + 18.0, plank_y - 9.0), Vector2(x1 + 18.0, plank_y - 9.0), Vector2(x1, plank_y)]), MenuStyle.INK, 3.0)
	# Satır plakası
	var tw := GameFont.width(label, 17)
	MenuStyle.draw_slab(self, Rect2(x0 + 26.0, y_top + CELL * 0.5 - 17.0, tw + 30.0, 34.0), false, MenuStyle.GOLD, true)
	GameFont.draw_centered(self, label, Vector2(x0 + 26.0 + (tw + 30.0) * 0.5, y_top + CELL * 0.5 + 1.0), 17, MenuStyle.CREAM, false)


func _draw_offer(i: int) -> void:
	var o := stock.offers[i]
	var base := _rects[i]
	var k := _focus_k[i] if i < _focus_k.size() else 0.0
	var plank_y := base.position.y + CELL + 14.0
	var r := Rect2(base.position + Vector2(0.0, -9.0 * k), base.size)
	# Eşyanın rafa düşen gölgesi (kalkınca küçülüp solar)
	var sh := PackedVector2Array()
	for n in 14:
		var a := TAU * float(n) / 14.0
		sh.append(Vector2(base.get_center().x + cos(a) * (CELL * 0.48 - 6.0 * k), plank_y - 4.0 + sin(a) * 5.0))
	draw_colored_polygon(sh, Color(0.0, 0.0, 0.0, 0.42 - 0.12 * k))
	if o.sold:
		draw_rect(r, Color(0.05, 0.03, 0.08, 0.78))
		draw_rect(r, Color(0.3, 0.26, 0.38, 0.8), false, 2.0)
		if not Art.draw(self, "ui_sold_stamp", Rect2(r.get_center() - Vector2(48.0, 20.0), Vector2(96.0, 40.0)), _t):
			draw_set_transform_matrix(Transform2D(-0.2, Vector2.ONE, 0.0, r.get_center()))
			var sw := GameFont.width("SATILDI", 16) + 18.0
			draw_rect(Rect2(-sw * 0.5, -14.0, sw, 28.0), Color(0.06, 0.03, 0.1, 0.9))
			draw_rect(Rect2(-sw * 0.5, -14.0, sw, 28.0), Color(1.0, 0.45, 0.45, 0.9), false, 2.0)
			GameFont.draw_centered(self, "SATILDI", Vector2.ZERO, 16, Color(1.0, 0.5, 0.5), false)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		if i == _cursor:
			var pulse := 0.65 + 0.35 * sin(_t * 7.0)
			draw_rect(r.grow(3.0), Color(GameFont.YELLOW, pulse), false, 3.0)
		return
	ItemView.draw_cell(self, r, o.item, 1, i == _cursor, _t)
	_draw_tag(base.get_center().x, plank_y + 26.0, o.price, player.gold >= o.price, k)


## Rafın altına asılı fiyat etiketi: ucuzsa krem, yetmiyorsa kırmızı; seçiliyken büyür ve sallanır.
func _draw_tag(cx: float, top: float, price: int, affordable: bool, k: float) -> void:
	var txt := str(price)
	var tw := maxf(GameFont.width(txt, 20) + 28.0, 56.0)
	var th := 28.0
	draw_line(Vector2(cx, top - 14.0), Vector2(cx, top + 3.0), MenuStyle.INK, 2.5)
	var sc := 1.0 + 0.14 * k
	draw_set_transform_matrix(Transform2D(sin(_t * 3.2) * 0.07 * k, Vector2(sc, sc), 0.0, Vector2(cx, top)))
	var pts := PackedVector2Array([Vector2(-tw * 0.5 + 9.0, 0.0), Vector2(tw * 0.5 - 9.0, 0.0), Vector2(tw * 0.5, 9.0), Vector2(tw * 0.5, th), Vector2(-tw * 0.5, th), Vector2(-tw * 0.5, 9.0)])
	var sh := PackedVector2Array()
	for q in pts:
		sh.append(q + Vector2(3.0, 4.0))
	draw_colored_polygon(sh, Color(0.0, 0.0, 0.0, 0.5))
	draw_colored_polygon(pts, Color(0.96, 0.89, 0.68) if affordable else Color(0.62, 0.2, 0.26))
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, MenuStyle.INK, 3.0)
	draw_circle(Vector2(0.0, 6.5), 2.2, MenuStyle.INK)
	GameFont.draw_centered(self, txt, Vector2(0.0, th * 0.5 + 5.0), 19, MenuStyle.INK if affordable else Color(1.0, 0.88, 0.88), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Alttaki şerit: seçili eşyanın adı, açıklaması, fiyatı ve ne yapılacağı (ya da neden yapılamayacağı).
func _draw_info(offer: ShopStock.Offer) -> void:
	var r := Rect2(DETAIL.position.x + 20.0, DETAIL.position.y, DETAIL.size.x - 44.0, DETAIL.size.y)
	MenuStyle.draw_slab(self, r, true, MenuStyle.GOLD)
	var x := r.position.x + 44.0
	if offer == null or offer.sold:
		var text := "Raf boş." if offer == null else "Bu eşya satıldı."
		GameFont.draw_left(self, text, Vector2(x, r.get_center().y), 22, ItemView.DIM)
		return
	var item := offer.item
	var tw := r.size.x - 88.0 - 230.0
	var title := item.upper_name()
	var size := 30
	while size > 18 and GameFont.width(title, size) > tw:
		size -= 2
	GameFont.draw_left(self, title, Vector2(x, r.position.y + 32.0), size, item.color())
	GameFont.draw_runs_left(self, [[item.rarity_name(), item.color()], ["   " + item.slot_name(), ItemView.DIM]], Vector2(x, r.position.y + 62.0), 16)
	var y := r.position.y + 92.0
	var lines := GameFont.wrap(item.description, 17, tw)
	for li in mini(lines.size(), 3):
		GameFont.draw_left(self, lines[li], Vector2(x, y), 17, GameFont.WHITE)
		y += 21.0
	if not item.tags.is_empty() and lines.size() <= 2:
		GameFont.draw_left(self, "ETİKET  " + "  ".join(item.tags), Vector2(x, y + 4.0), 14, ItemView.DIM)
	# Sağ blok: fiyat + eylem
	var bx := r.end.x - 120.0
	GameFont.draw_centered(self, "FİYAT", Vector2(bx, r.position.y + 28.0), 14, Color(ItemView.DIM, 0.95), false)
	var price_text := str(offer.price)
	var pw := GameFont.width(price_text, 46)
	var coin_x := bx - pw * 0.5 - 22.0
	if not Art.draw(self, "ui_coin_icon", Rect2(coin_x - 14.0, r.position.y + 50.0, 28.0, 28.0), _t):
		draw_circle(Vector2(coin_x, r.position.y + 64.0), 12.0, Color(0.55, 0.36, 0.05))
		draw_circle(Vector2(coin_x, r.position.y + 64.0), 9.8, Color(1.0, 0.82, 0.2))
	GameFont.draw_left(self, price_text, Vector2(coin_x + 20.0, r.position.y + 64.0), 46, GameFont.YELLOW if player.gold >= offer.price else Color(1.0, 0.45, 0.45))
	var text := "ENTER  SATIN AL"
	var col := GameFont.YELLOW
	if offer.is_weapon() and offer.weapon_kind == ShopStock.WEAPON_UPGRADE:
		text = "ENTER  YÜKSELT"
	if player.gold < offer.price:
		text = "YETERLİ ALTIN YOK"
		col = Color(1.0, 0.45, 0.45)
	elif not offer.is_weapon() and player.inventory != null and not player.inventory.can_give(offer.item):
		text = "ÇANTA DOLU"
		col = Color(1.0, 0.45, 0.45)
	var btn := Rect2(bx - 92.0, r.position.y + 94.0, 184.0, 34.0)
	MenuStyle.draw_slab(self, btn, col == GameFont.YELLOW, MenuStyle.GOLD)
	GameFont.draw_centered(self, text, btn.get_center() + Vector2(0.0, 1.0), 17, col)
