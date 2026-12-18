class_name RunOverlay
extends Control
## Koşu bilgileri, oyunun fontuyla: oda numarası, dalga, "ilerle" oku, ölüm özeti.
## Gerçek zamanla akar (hitstop sırasında da düzgün görünür).
##
## Yazı tipinde ok ve "·" karakterleri yok; oklar çizgiyle çizilir.

const MARGIN_RIGHT := 112.0

## Ekranda görünen oda numarası (1'den başlar). 0 = oda sistemi yok (test arenası).
var room_number := 0
## Kat numarası (1'den). 0 = kat sistemi yok (eski tek şerit): yalnız "ODA n" yazılır.
var floor_number := 0
## Yanan fener sayısı ve toplam (alt ortada küçük bir sıra). Kat sistemi yoksa çizilmez.
var lanterns := 0
var lantern_total := 12
## Odanın türü (FloorPlan.Kind): lobi ve Gölge odasında numara yerine ad yazılır.
var room_kind: FloorPlan.Kind = FloorPlan.Kind.COMBAT
## Test arenasındaki sonsuz dalga sayacı (oda yokken kullanılır).
var arena_wave := 0
var wave := 0
var wave_total := 0
## Oda temizlendi: sağa ilerle okunu göster.
var cleared := false
var dead := false
## Ölüm ekranının altında görünen tek satırlık fısıltı (hikâye kipinde dolar; boşsa çizilmez).
var whisper := ""
## Deneme (god) modu açık: üstte rozet gösterilir.
var god_mode := false
## Altın miktarı (sağ üstte).
var gold := 0
## Zaman durdu: kalan oran (0 = durmuyor). Üstte ince bir çubuk çizilir.
var time_stop_k := 0.0
## Etkin durumların kısa satırları ("YORGUN 4.2"), sol üstte.
var statuses: Array[String] = []
## Takılı eşyalar (sol altta küçük simgeler).
var equipped: Array = []
## Ölüm / zafer özeti: kills, rooms_cleared, best_combo, time, room, floor
var summary := {}
## Koşu başarıyla bitti (son katın Gölge'si yenildi): ölüm ekranı yerine zafer ekranı.
var victory := false
## Zafer sonu: "" (hikâyesiz koşu), "yen", "tutulma" ya da "birlikte". Doluysa zaferden önce o sonun KAPANIŞ kartları oynar.
var ending := ""
## Bu koşuda toplanan yıldız kırıntısı (zafer özeti satırı için; -1 = gösterme).
var shards := -1
## Ekran kararması (0 = açık, 1 = simsiyah). Kat geçişinde koşu denetleyicisi sürer.
var fade := 0.0
## Kararmanın üstünde görünen kat kartı: başlık (örn. "KAT 2"), alt yazı ve görünürlük (0..1).
var card_title := ""
var card_sub := ""
var card_k := 0.0

var _t := 0.0
## Altın sayacı: ekranda gösterilen değer hedefe doğru sayarak akar, alınca sayı "pat" diye büyür.
var _gold_shown := 0.0
var _gold_last := 0
var _gold_pop := 0.0
## Ölüm ekranı, ölüm sinematiği (yavaş çekim + yaklaşma) bitince açılır: `_dead_t` bu kadar eksiden başlar.
const DEAD_DELAY := 0.8

var _dead_t := -DEAD_DELAY
var _victory_t := 0.0
var _last_usec := 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var dt := 0.0
	if _last_usec != 0:
		dt = clampf(float(now - _last_usec) / 1000000.0, 0.0, 0.05)
	_last_usec = now
	_t += dt
	if gold != _gold_last:
		if gold > _gold_last:
			_gold_pop = 1.0
		_gold_last = gold
	_gold_pop = maxf(_gold_pop - dt * 3.5, 0.0)
	_gold_shown = move_toward(_gold_shown, float(gold), maxf(30.0, absf(float(gold) - _gold_shown) * 7.0) * dt)
	if dead:
		_dead_t += dt
	else:
		_dead_t = -DEAD_DELAY
	if victory:
		_victory_t += dt
	else:
		_victory_t = 0.0
	queue_redraw()


func _w() -> float:
	return size.x if size.x > 1.0 else 1280.0


func _h() -> float:
	return size.y if size.y > 1.0 else 720.0


func _draw() -> void:
	var w := _w()
	var h := _h()
	if room_number > 0:
		var cx := w - MARGIN_RIGHT
		Art.draw(self, "ui_room_banner", Rect2(cx - 120.0, 6.0, 240.0, 72.0), 0.0, Color.WHITE, true)
		var wave_y := 84.0
		if floor_number > 0:
			GameFont.draw_runs_centered(self, [["KAT ", GameFont.WHITE], [str(floor_number), GameFont.YELLOW]], Vector2(cx, 44.0), 38)
			GameFont.draw_runs_centered(self, _room_runs(), Vector2(cx, 84.0), 28)
			wave_y = 116.0
		else:
			GameFont.draw_runs_centered(self, [["ODA ", GameFont.WHITE], [str(room_number), GameFont.YELLOW]], Vector2(cx, 44.0), 38)
		if wave_total > 1 and not cleared and room_kind != FloorPlan.Kind.LOBBY:
			var shown := clampi(wave, 1, wave_total)
			GameFont.draw_runs_centered(self, [["DALGA ", GameFont.WHITE], [str(shown), GameFont.YELLOW], ["/%d" % wave_total, GameFont.WHITE]], Vector2(cx, wave_y), 22)
	elif arena_wave > 0:
		GameFont.draw_runs_centered(self, [["DALGA ", GameFont.WHITE], [str(arena_wave), GameFont.YELLOW]], Vector2(w - MARGIN_RIGHT, 44.0), 30)
	if god_mode and not dead:
		var pulse := 0.7 + 0.3 * sin(_t * 3.0)
		GameFont.draw_runs_centered(self, [["DENEME MODU", GameFont.YELLOW]], Vector2(w * 0.5, 28.0), 24, pulse)
	if not dead and not victory:
		_draw_hud_extras(w, h)
		if floor_number > 0:
			_draw_lantern_row(w, h)
	# Lobide ve Gölge odasında "ilerle" oku yok: lobide kapı baştan açık, Gölge odasında kat geçidi kendi yazısını taşır.
	if cleared and not dead and not victory and room_kind == FloorPlan.Kind.COMBAT:
		_draw_go_hint(w, h)
	if dead:
		_draw_death(w, h)
	if victory and not dead:
		_draw_victory(w, h)
	if fade > 0.0:
		# ui_transition_wipe çizimi varsa kare, kararma oranına göre seçilir (kapanırken ileri, açılırken geri); tam karardıysa düz siyah.
		if fade >= 0.999 or not Art.draw(self, "ui_transition_wipe", Rect2(0.0, 0.0, w, h), clampf(fade, 0.0, 1.0) * 0.8, Color.WHITE, true):
			draw_rect(Rect2(0.0, 0.0, w, h), Color(0.0, 0.0, 0.0, clampf(fade, 0.0, 1.0)))
	if card_k > 0.0 and card_title != "":
		_draw_card(w, h)


## Altın, zaman durdu çubuğu, durumlar ve takılı eşya simgeleri.
func _draw_hud_extras(w: float, h: float) -> void:
	if room_number > 0 or arena_wave > 0:
		var has_wave_line := room_number > 0 and wave_total > 1 and not cleared and room_kind != FloorPlan.Kind.LOBBY
		var gy := 126.0 if has_wave_line else 96.0
		if floor_number > 0:
			gy = 158.0 if has_wave_line else 128.0
		var gx := w - MARGIN_RIGHT
		var coin_t := float(Time.get_ticks_msec()) / 1000.0
		var pop_s := 1.0 + 0.4 * _gold_pop * _gold_pop
		var coin_c := Vector2(gx - 62.0, gy)
		draw_set_transform(coin_c, 0.0, Vector2(pop_s, pop_s))
		if not Art.draw(self, "ui_coin_icon", Rect2(-14.0, -14.0, 28.0, 28.0), coin_t):
			draw_circle(Vector2.ZERO, 9.0, Color(0.55, 0.36, 0.05))
			draw_circle(Vector2.ZERO, 7.5, Color(1.0, 0.82, 0.2))
		draw_set_transform(Vector2(gx + 6.0, gy), 0.0, Vector2(pop_s, pop_s))
		GameFont.draw_runs_centered(self, [[str(int(round(_gold_shown))), GameFont.YELLOW]], Vector2.ZERO, 26)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if time_stop_k > 0.0:
		var bw := 260.0
		var bx := w * 0.5 - bw * 0.5
		GameFont.draw_runs_centered(self, [["ZAMAN DURDU", Color(0.75, 0.92, 1.0)]], Vector2(w * 0.5, 62.0), 24)
		if Art.has("ui_timestop_bar_bg") and Art.has("ui_timestop_bar_fill"):
			Art.draw(self, "ui_timestop_bar_bg", Rect2(w * 0.5 - 140.0, 75.0, 280.0, 16.0), 0.0, Color.WHITE, true)
			Art.draw_partial(self, "ui_timestop_bar_fill", Rect2(w * 0.5 - 136.0, 79.0, 272.0, 8.0), time_stop_k)
		else:
			draw_rect(Rect2(bx, 80.0, bw, 6.0), Color(0.05, 0.08, 0.2, 0.7))
			draw_rect(Rect2(bx, 80.0, bw * time_stop_k, 6.0), Color(0.75, 0.92, 1.0))
	var sy := 150.0
	for line in statuses:
		GameFont.draw_left(self, line, Vector2(24.0, sy), 18, GameFont.WHITE)
		sy += 22.0
	var ex := 24.0
	for it in equipped:
		var item := it as ItemData
		if item == null:
			continue
		var r := Rect2(ex, h - 76.0, 30.0, 30.0)
		draw_rect(r, Color(0.05, 0.03, 0.09, 0.75))
		draw_rect(r, item.color(), false, 2.0)
		GameFont.draw_centered(self, item.glyph(), r.get_center(), 20, item.color(), false)
		ex += 36.0


## Sağ kenarda nabız gibi atan oklar ve "İLERLE": kapı açık, sağa git.
func _draw_go_hint(w: float, h: float) -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	var cy := h * 0.5
	var base_x := w - 86.0
	if Art.draw(self, "ui_go_arrow", Rect2(w - 110.0, cy - 32.0, 64.0, 64.0), _t):
		GameFont.draw_centered(self, "İLERLE", Vector2(w - 78.0, cy - 52.0 - 4.0 * pulse), 26, Color(GameFont.YELLOW, 0.75 + 0.25 * pulse))
		return
	for i in 3:
		var phase := sin(_t * 6.0 - float(i) * 0.9)
		var a := 0.2 + 0.8 * maxf(phase, 0.0)
		var cx := base_x + float(i) * 22.0
		var pts := PackedVector2Array([Vector2(cx - 10.0, cy - 20.0), Vector2(cx + 10.0, cy), Vector2(cx - 10.0, cy + 20.0)])
		draw_polyline(pts, Color(0.05, 0.03, 0.09, a * 0.85), 12.0, true)
		draw_polyline(pts, Color(GameFont.YELLOW, a), 6.0, true)
	GameFont.draw_centered(self, "İLERLE", Vector2(w - 108.0, cy - 52.0 - 4.0 * pulse), 26, Color(GameFont.YELLOW, 0.75 + 0.25 * pulse))


## Sağ üstte odanın adı: "ODA 3", "LOBİ" ya da "GÖLGE".
func _room_runs() -> Array:
	match room_kind:
		FloorPlan.Kind.LOBBY:
			return [["LOBİ", GameFont.YELLOW]]
		FloorPlan.Kind.BOSS:
			return [["GÖLGE", Color(0.78, 0.55, 1.0)]]
	return [["ODA ", GameFont.WHITE], [str(room_number), GameFont.YELLOW]]


## Kararmanın üstündeki kat kartı: büyük "KAT 2" ve altında küçük bir yazı.
func _draw_card(w: float, h: float) -> void:
	var a := clampf(card_k, 0.0, 1.0)
	var pop := lerpf(0.9, 1.0, 1.0 - pow(1.0 - a, 3.0))
	draw_set_transform(Vector2(w * 0.5, h * 0.44), 0.0, Vector2(pop, pop))
	Art.draw(self, "ui_floor_title_card", Rect2(-320.0, -80.0, 640.0, 160.0), a * 1.2, Color(1.0, 1.0, 1.0, a), true)
	GameFont.draw_centered(self, card_title, Vector2.ZERO, 120, Color(GameFont.YELLOW, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if card_sub != "":
		GameFont.draw_centered(self, card_sub, Vector2(w * 0.5, h * 0.44 + 96.0), 26, Color(GameFont.WHITE, a * 0.9))


## Sonlara göre kapanış kartları (her biri CARD_T sn); son kartın ardından "SON: ..." başlığı gelir.
const EPILOGUES := {
	"birlikte": {"title": "SON: BİRLİKTE", "cards": [
		"On bir kırıntı birleşti. Kule aldığı her hatırayı geri verdi: yağmuru, açık kapıyı, tek bir küçük eldiveni.",
		"Sidera, Umbra'nın elini tuttu. 'Hemen dönerim' diyen ses ile 'beni de götür' diyen ses ilk kez aynı yerde buluştu.",
		"Kapıda küçük bir ışık bekliyordu. 'Döndüm,' dedi Sidera. 'Geç kaldın,' dedi Mira. Sonra ekledi: 'Gel.'",
		"Üçü kapıdan yan yana çıktı. Yağmur dinmişti. Kimse kimseyi beklemedi.",
		"Arkalarında kule boş kaldı ve yine de yandı. Uzun zamandır soran fenere Sidera nihayet cevap verdi: 'Duyuyorum.'",
	]},
	"yen": {"title": "SON: YALNIZ IŞIK", "cards": [
		"Dönmek istemeyi bıraktı. Umbra ışığın içinde yumuşakça söndü; 'hemen dönerim' sözü ilk kez ağırlığını yitirdi.",
		"Mira kapıda durdu. Sidera 'hemen dönerim' demedi. Mira da ilk kez 'bekliyorum' demedi; 'hoşça kal' dedi.",
		"Sidera ışığa yürüdü. Yol hiç bu kadar aydınlık olmamıştı.",
		"Aşağıdan, çok uzaktan bir ses sordu: 'Beni duyabiliyor musun?' Sidera duydu. Dönmedi; ama el salladı.",
		"Fenerler hep yandı. Gökyüzü ayakta kaldı. Yanında yalnızca kendi ışığı vardı.",
	]},
	"tutulma": {"title": "SON: TUTULMA", "cards": [
		"Sidera özlemini taşımayı seçti. Umbra gölgesine katıldı; sözün ağırlığı ikiye bölündü.",
		"Işık ve gölge birbirine karıştı. Küçük el, ikisinin arasında sıcak kaldı.",
		"Mira fenerini indirdi. 'Dönerim,' dedi Sidera. Bu kez 'hemen' demedi. Mira başını salladı: 'Biliyorum.'",
		"Kule ikisini de taşıdı. Kimse geride kalmadı; ama kimse de tam olarak dönmedi.",
		"Tutulma bitmedi; sadece artık korkutmuyordu. Aşağıdan biri sordu: 'Beni duyabiliyor musun?' Sidera, yukarıdan: 'Duyuyorum.'",
	]},
}
const CARD_T := 4.4
const LANTERNS := 12


func epilogue_cards() -> Array:
	return (EPILOGUES.get(ending, {}) as Dictionary).get("cards", [])


## Kapanış kartlarının toplam süresi (kart yoksa 0).
func epilogue_time() -> float:
	return float(epilogue_cards().size()) * CARD_T + (2.2 if not epilogue_cards().is_empty() else 0.0)


func epilogue_active() -> bool:
	return victory and not dead and _victory_t < epilogue_time()


## Kapanış kartını geçer: şimdiki karttan sonrakine atlar; sonuncuysa doğrudan özet ekranına.
func skip_epilogue() -> void:
	if not epilogue_active():
		return
	var idx := int(_victory_t / CARD_T)
	if idx + 1 >= epilogue_cards().size():
		_victory_t = epilogue_time()
	else:
		_victory_t = float(idx + 1) * CARD_T


func _draw_epilogue(w: float, h: float) -> void:
	var cards := epilogue_cards()
	var total := float(cards.size()) * CARD_T
	var fade_in := clampf(_victory_t / 1.2, 0.0, 1.0)
	var fade_out := clampf((epilogue_time() - _victory_t) / 0.8, 0.0, 1.0)
	var bg := fade_in * fade_out
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.02, 0.015, 0.05, 0.96 * bg))
	# Yıldızlar: sabit tohumlu, yavaş süzülür.
	for i in 70:
		var sx := fposmod(float((i * 7919) % 1280) + _t * (2.0 + float(i % 5)), w)
		var sy := float((i * 104729) % int(h * 0.7))
		var tw := 0.35 + 0.65 * absf(sin(_t * (0.6 + float(i % 7) * 0.15) + float(i)))
		draw_circle(Vector2(sx, sy), 1.0 + float(i % 3) * 0.6, Color(1.0, 0.95, 0.8, 0.5 * tw * bg))
	# Fenerler: 12 kat = 12 fener; kartlar ilerledikçe sırayla yanar.
	var lit := int(clampf((_victory_t / maxf(total, 0.1)) * float(LANTERNS) * 1.4, 0.0, float(LANTERNS)))
	for i in LANTERNS:
		var lx := w * 0.5 + (float(i) - float(LANTERNS - 1) * 0.5) * 56.0
		var ly := h * 0.88
		var on := i < lit
		var flick := 0.85 + 0.15 * sin(_t * 5.0 + float(i) * 1.7)
		if on:
			draw_circle(Vector2(lx, ly), 22.0 * flick, Color(1.0, 0.75, 0.3, 0.16 * bg))
		draw_rect(Rect2(lx - 5.0, ly - 9.0, 10.0, 18.0), Color(1.0, 0.82, 0.35, bg) if on else Color(0.25, 0.22, 0.3, bg))
		draw_line(Vector2(lx, ly - 9.0), Vector2(lx, ly - 18.0), Color(0.5, 0.45, 0.55, bg), 2.0)
	# Kart yazısı
	if _victory_t < total:
		var idx := int(_victory_t / CARD_T)
		var local := _victory_t - float(idx) * CARD_T
		var a := clampf(local / 0.9, 0.0, 1.0) * clampf((CARD_T - local) / 0.8, 0.0, 1.0)
		var lines := GameFont.wrap(str(cards[idx]), 34, w - 280.0)
		var y0 := h * 0.42 - float(lines.size() - 1) * 26.0
		for j in lines.size():
			GameFont.draw_centered(self, lines[j], Vector2(w * 0.5, y0 + 52.0 * float(j)), 34, Color(GameFont.WHITE, a))
		GameFont.draw_centered(self, "%d / %d" % [idx + 1, cards.size()], Vector2(w * 0.5, h * 0.62), 18, Color(GameFont.WHITE, 0.4 * a))
	else:
		var tk := clampf((_victory_t - total) / 1.0, 0.0, 1.0)
		GameFont.draw_centered(self, str((EPILOGUES[ending] as Dictionary)["title"]), Vector2(w * 0.5, h * 0.42), 64, Color(GameFont.YELLOW, tk))
	GameFont.draw_centered(self, "E  GEÇ", Vector2(w - 90.0, h - 28.0), 18, Color(GameFont.WHITE, 0.45 * bg))


func _draw_victory(w: float, h: float) -> void:
	if epilogue_active():
		_draw_epilogue(w, h)
		return
	var vt := _victory_t - epilogue_time()
	var k := clampf(vt / 1.2, 0.0, 1.0)
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.03, 0.02, 0.0, 0.8 * k))
	var pop := clampf(vt / 0.4, 0.0, 1.0)
	var s := lerpf(1.5, 1.0, 1.0 - pow(1.0 - pop, 3.0))
	draw_set_transform(Vector2(w * 0.5, h * 0.26), 0.0, Vector2(s, s))
	GameFont.draw_centered(self, "ZAFER", Vector2.ZERO, 120, Color(GameFont.YELLOW, k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var sub := "GÖLGE YENİLDİ. TUTULMA SONA ERDİ."
	if ending != "" and EPILOGUES.has(ending):
		sub = str((EPILOGUES[ending] as Dictionary)["title"])
	GameFont.draw_centered(self, sub, Vector2(w * 0.5, h * 0.26 + 104.0), 26, Color(GameFont.WHITE, k * 0.9))
	_draw_summary_rows(w, h * 0.5, vt - 0.5, false)
	var blink := 0.65 + 0.35 * sin(_t * 4.0)
	var k_hint := clampf((vt - 1.4) / 0.3, 0.0, 1.0)
	GameFont.draw_runs_centered(self, [["R", GameFont.YELLOW], ["  YENİ KOŞU", GameFont.WHITE]], Vector2(w * 0.5, h * 0.82), 28, k_hint * blink)
	GameFont.draw_runs_centered(self, [["M", GameFont.YELLOW], ["  ANA MENÜ", GameFont.WHITE]], Vector2(w * 0.5, h * 0.82 + 42.0), 28, k_hint * 0.85)


## Alt ortada küçük fener sırası: yanan fenerler altın, yanmayanlar soluk çerçeve. Yeni yanan fener kısa süre parlar.
func _draw_lantern_row(w: float, h: float) -> void:
	var n := lantern_total
	var step := 26.0
	var x0 := w * 0.5 - float(n - 1) * 0.5 * step
	var y := h - 30.0
	for i in n:
		var x := x0 + float(i) * step
		var on := i < lanterns
		var pulse := 0.0
		if on and i == lanterns - 1:
			pulse = 0.5 + 0.5 * sin(_t * 3.0)
		draw_rect(Rect2(x - 4.0, y - 7.0, 8.0, 14.0), Color(1.0, 0.8, 0.3, 0.95) if on else Color(0.2, 0.18, 0.25, 0.7))
		draw_rect(Rect2(x - 4.0, y - 7.0, 8.0, 14.0), Color(0.07, 0.06, 0.09, 0.9), false, 1.5)
		draw_line(Vector2(x, y - 7.0), Vector2(x, y - 12.0), Color(0.45, 0.4, 0.5, 0.8), 2.0)
		if on:
			draw_circle(Vector2(x, y), 11.0 + 4.0 * pulse, Color(1.0, 0.75, 0.3, 0.1 + 0.1 * pulse))


## Özet satırları (ölüm ve zafer ekranı ortak). `t`: satırlar sırayla belirir.
func _draw_summary_rows(w: float, y0: float, t: float, show_reached: bool) -> void:
	if summary.is_empty():
		return
	var rows: Array = []
	var endless := int(summary.get("wave", 0)) > 0
	if show_reached:
		if endless:
			rows.append([["ULAŞILAN DALGA ", GameFont.WHITE], [str(int(summary.get("wave", 1))), GameFont.YELLOW]])
		elif int(summary.get("floor", 0)) > 0:
			rows.append([["ULAŞILAN KAT ", GameFont.WHITE], [str(int(summary.get("floor", 1))), GameFont.YELLOW], ["  ODA ", GameFont.WHITE], [str(int(summary.get("room", 1))), GameFont.YELLOW]])
		else:
			rows.append([["ULAŞILAN ODA ", GameFont.WHITE], [str(int(summary.get("room", 1))), GameFont.YELLOW]])
	if not endless:
		rows.append([["TEMİZLENEN ODA ", GameFont.WHITE], [str(int(summary.get("rooms_cleared", 0))), GameFont.YELLOW]])
	rows.append([["ÖLDÜRÜLEN ", GameFont.WHITE], [str(int(summary.get("kills", 0))), GameFont.YELLOW]])
	rows.append([["EN İYİ KOMBO ", GameFont.WHITE], [str(int(summary.get("best_combo", 0))), GameFont.YELLOW]])
	if victory and shards >= 0:
		rows.append([["YILDIZ KIRINTISI ", GameFont.WHITE], ["%d/%d" % [shards, NpcTalk.SHARD_TOTAL], GameFont.YELLOW]])
	rows.append([["SÜRE ", GameFont.WHITE], [format_time(float(summary.get("time", 0.0))), GameFont.YELLOW]])
	var panel_k := clampf((t + 0.2) / 0.3, 0.0, 1.0)
	Art.draw_nine(self, "ui_summary_panel", Rect2(w * 0.5 - 270.0, y0 - 38.0, 540.0, 46.0 * float(rows.size()) + 30.0), 0.0, Color(1.0, 1.0, 1.0, panel_k))
	for i in rows.size():
		var row_k := clampf((t - 0.1 * float(i)) / 0.25, 0.0, 1.0)
		GameFont.draw_runs_centered(self, rows[i], Vector2(w * 0.5, y0 + 46.0 * float(i)), 30, row_k)


func _draw_death(w: float, h: float) -> void:
	if _dead_t <= 0.0:
		return
	var k := clampf(_dead_t / 0.6, 0.0, 1.0)
	if not Art.draw(self, "ui_death_overlay", Rect2(0.0, 0.0, w, h), _dead_t, Color(1.0, 1.0, 1.0, k), true):
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.03, 0.01, 0.06, 0.72 * k))
	# Başlık pat diye büyüyüp yerine oturur.
	var pop := clampf(_dead_t / 0.25, 0.0, 1.0)
	var s := lerpf(1.6, 1.0, 1.0 - pow(1.0 - pop, 3.0))
	draw_set_transform(Vector2(w * 0.5, h * 0.3), 0.0, Vector2(s, s))
	if not Art.draw(self, "ui_death_title", Rect2(-320.0, -80.0, 640.0, 160.0), _dead_t, Color(1.0, 1.0, 1.0, k), true):
		GameFont.draw_centered(self, "ÖLDÜN", Vector2.ZERO, 112, Color(GameFont.YELLOW, k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_summary_rows(w, h * 0.47, _dead_t - 0.35, true)
	var blink := 0.65 + 0.35 * sin(_t * 4.0)
	var k_hint := clampf((_dead_t - 0.9) / 0.3, 0.0, 1.0)
	GameFont.draw_runs_centered(self, [["M", GameFont.YELLOW], ["  ANA MENÜ", GameFont.WHITE]], Vector2(w * 0.5, h * 0.82), 28, k_hint * blink)
	if whisper != "":
		var k_whisper := clampf((_dead_t - 1.4) / 0.8, 0.0, 1.0)
		GameFont.draw_centered(self, whisper, Vector2(w * 0.5, h * 0.92), 26, Color(0.82, 0.62, 1.0, 0.85 * k_whisper))


## 83.4 -> "1:23"
static func format_time(seconds: float) -> String:
	var total := maxi(int(seconds), 0)
	return "%d:%02d" % [total / 60, total % 60]
