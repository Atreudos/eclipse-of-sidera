class_name Hud
extends CanvasLayer
## Can, dash şarjları, oda/dalga bilgisi, duyurular ve F3 ile açılan debug/ayar paneli.
## Debug panelinde sayı tuşlarıyla hissi CANLI ayarlayabilirsin:
##   1 / 2  parry penceresi  -/+ 0.01 sn
##   3 / 4  parry bölgesi yarıçapı  -/+ 4 px
##   5 / 6  dash hızı  -/+ 50
##   7 / 8  hitstop süresi çarpanı  -/+ 0.25

var player: Player
## Test arenasındaki sonsuz dalga sayacı (oda sistemi olmayan sahneler için).
var wave := 0:
	set(value):
		wave = value
		if overlay != null:
			overlay.arena_wave = value
## Oda/dalga/ilerle oku/ölüm özeti (oyunun fontuyla çizilir).
var overlay: RunOverlay
## Ekranın üstünde kısa süre görünen büyük duyurular.
var announcer: Announcer
## Kat 1 öğretici ipucu paneli (tuş ikonlu).
var tutorial_hint: TutorialHint
## Ritim (agresiflik) çubuğu.
var rhythm_bar: RhythmBar
## Altta ortada J / I silah kartları (ad, seviye, sapan soğuması).
var weapon_bar: WeaponBar
## Patron (Gölge) can barı: ekranın üstünde, patron belirince görünür.
var boss_bar: BossBar
## Envanter ekranı (Tab) ve F5 deneme menüsü: oyunu durdurur.
var inventory_screen: InventoryScreen
var dev_menu: DevMenu
var spawn_menu: SpawnMenu
## Dükkân menüsü (lobide tezgâhta E).
var shop_menu: ShopMenu
var dialogue_menu: DialogueMenu
var reward_menu: RewardMenu
## Duraklatma menüsü (Esc).
var pause_menu: PauseMenu

## Kalp / dash çizim katmanı (çizim gelince renk kutularının yerine geçer).
var hud_art: HudArt
var _last_health := -1
## Önceki karedeki dash şarjı: artınca kutu parlayıp büyür, azalınca kısa süre söner (-1 = henüz bilinmiyor).
var _last_dash := -1
var _hearts: Array[ColorRect] = []
var _pips: Array[ColorRect] = []
var _pip_fills: Array[ColorRect] = []
var _debug_label: Label
var _hint_label: Label
## Alttaki tuş ipucu satırı ilk saniyeler görünür, sonra söner (F3 hata ayıklama açıkken hep görünür).
var _hint_age := 0.0
const HINT_SHOW := 30.0


func _ready() -> void:
	layer = 10
	_build()
	player = get_tree().get_first_node_in_group("player") as Player
	EventBus.rhythm_tier_changed.connect(_on_rhythm_tier_changed)
	EventBus.food_eaten.connect(_on_food_eaten)
	EventBus.item_consumed.connect(_on_item_consumed)
	GameState.god_mode_changed.connect(_on_god_mode_changed)
	overlay.god_mode = GameState.god_mode


func _exit_tree() -> void:
	if EventBus.rhythm_tier_changed.is_connected(_on_rhythm_tier_changed):
		EventBus.rhythm_tier_changed.disconnect(_on_rhythm_tier_changed)
	if EventBus.food_eaten.is_connected(_on_food_eaten):
		EventBus.food_eaten.disconnect(_on_food_eaten)
	if EventBus.item_consumed.is_connected(_on_item_consumed):
		EventBus.item_consumed.disconnect(_on_item_consumed)
	if GameState.god_mode_changed.is_connected(_on_god_mode_changed):
		GameState.god_mode_changed.disconnect(_on_god_mode_changed)


func _on_god_mode_changed(enabled: bool) -> void:
	overlay.god_mode = enabled
	if enabled:
		announcer.push_runs([["DENEME MODU ", GameFont.YELLOW], ["AÇIK", GameFont.WHITE]], 40, 1.4)
	else:
		announcer.push_runs([["DENEME MODU ", GameFont.WHITE], ["KAPALI", GameFont.YELLOW]], 40, 1.2)


## Yemek yenince: ne kadar can doldu, ne kadar bağışıklık kalbi geldi.
func _on_food_eaten(_actor: Node, item: ItemData, healed: int, overflow: int) -> void:
	var runs: Array = [[item.upper_name() + "  ", GameFont.WHITE]]
	if healed > 0:
		runs.append(["+%d CAN" % healed, Color(1.0, 0.45, 0.5)])
	if healed > 0 and overflow > 0:
		runs.append(["  ", GameFont.WHITE])
	if overflow > 0:
		runs.append(["+%d BAĞIŞIKLIK" % overflow, Color(0.5, 0.78, 1.0)])
	announcer.push_runs(runs, 34, 1.5)


## Tek kullanımlık eşya kırılınca (Çatlak El Aynası).
func _on_item_consumed(_actor: Node, item: ItemData) -> void:
	announcer.push_runs([[item.upper_name(), GameFont.YELLOW], [" KIRILDI", GameFont.WHITE]], 42, 1.8)


## Kademe yükselince küçük bir duyuru (düşüşlerde sessiz).
func _on_rhythm_tier_changed(tier: int, previous: int) -> void:
	if tier > previous and tier >= 1:
		announcer.push(RhythmMeter.tier_name(tier), RhythmBar.TIER_COLORS[tier], 40, 0.9)


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	for i in 12:
		var h := ColorRect.new()
		h.size = Vector2(26, 26)
		h.position = Vector2(24 + i * 34, 22)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(h)
		_hearts.append(h)

	for i in 4:
		var bg := ColorRect.new()
		bg.size = Vector2(44, 10)
		bg.position = Vector2(24 + i * 52, 60)
		bg.color = Color(0.2, 0.2, 0.25)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bg)
		var fill := ColorRect.new()
		fill.size = Vector2(44, 10)
		fill.color = Color(0.85, 0.95, 1.0)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.add_child(fill)
		_pips.append(bg)
		_pip_fills.append(fill)

	hud_art = HudArt.new()
	hud_art.name = "HudArt"
	root.add_child(hud_art)

	_hint_label = _make_label(root, Vector2(24, 626), 14)
	_hint_label.text = "A/D hareket  Space zıpla  Shift dash  K parry\nJ / I silahlar  W / S bak  Tab envanter  Esc duraklat\nF3 debug  F4 deneme  F5 eşya menüsü  F odayı temizle"
	_hint_label.modulate = Color(1, 1, 1, 0.55)
	rhythm_bar = RhythmBar.new()
	rhythm_bar.name = "RhythmBar"
	rhythm_bar.position = Vector2(24, 82)
	rhythm_bar.size = Vector2(260, 60)
	root.add_child(rhythm_bar)
	weapon_bar = WeaponBar.new()
	weapon_bar.name = "WeaponBar"
	root.add_child(weapon_bar)
	_debug_label = _make_label(root, Vector2(24, 160), 15)
	_debug_label.visible = false
	overlay = RunOverlay.new()
	overlay.name = "Overlay"
	overlay.arena_wave = wave
	root.add_child(overlay)
	announcer = Announcer.new()
	announcer.name = "Announcer"
	root.add_child(announcer)
	tutorial_hint = TutorialHint.new()
	tutorial_hint.name = "TutorialHint"
	root.add_child(tutorial_hint)
	boss_bar = BossBar.new()
	boss_bar.name = "BossBar"
	root.add_child(boss_bar)
	inventory_screen = InventoryScreen.new()
	inventory_screen.name = "InventoryScreen"
	root.add_child(inventory_screen)
	dev_menu = DevMenu.new()
	dev_menu.name = "DevMenu"
	root.add_child(dev_menu)
	spawn_menu = SpawnMenu.new()
	spawn_menu.name = "SpawnMenu"
	root.add_child(spawn_menu)
	shop_menu = ShopMenu.new()
	shop_menu.name = "ShopMenu"
	root.add_child(shop_menu)
	dialogue_menu = DialogueMenu.new()
	dialogue_menu.name = "DialogueMenu"
	root.add_child(dialogue_menu)
	reward_menu = RewardMenu.new()
	reward_menu.name = "RewardMenu"
	root.add_child(reward_menu)
	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	root.add_child(pause_menu)


## Oda sistemi bilgisi: görünen oda no (1'den), mevcut dalga, toplam dalga, oda temizlendi mi.
## `floor_no` > 0 ise sağ üstte "KAT n" de yazılır; `kind` lobi/Gölge odasında numara yerine ad gösterir.
func set_room(room_number: int, wave_now: int, wave_count: int, is_cleared: bool = false, floor_no: int = 0, kind: FloorPlan.Kind = FloorPlan.Kind.COMBAT) -> void:
	overlay.room_number = room_number
	overlay.wave = wave_now
	overlay.wave_total = wave_count
	overlay.cleared = is_cleared
	overlay.floor_number = floor_no
	overlay.room_kind = kind


## Ekran kararması: 0 = açık, 1 = simsiyah. Kat geçişinde koşu denetleyicisi her kare sürer.
func set_fade(value: float) -> void:
	overlay.fade = clampf(value, 0.0, 1.0)


## Karartmanın üstünde büyük kat kartı ("KAT 2"): başlık, alt yazı, görünürlük (0..1).
func set_card(title: String, sub_text: String, k: float) -> void:
	overlay.card_title = title
	overlay.card_sub = sub_text
	overlay.card_k = clampf(k, 0.0, 1.0)


## Zafer ekranı (son katın Gölge'si yenildi).
func set_victory(data: Dictionary, ending: String = "", shards: int = -1) -> void:
	overlay.summary = data
	overlay.ending = ending
	overlay.shards = shards
	overlay.victory = true


## Ölüm ekranındaki özet (kills, rooms_cleared, best_combo, time, room).
func set_summary(data: Dictionary) -> void:
	overlay.summary = data


func _make_label(parent: Control, pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_override("font", GameFont.get_font())
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _process(delta: float) -> void:
	_hint_age += delta
	if _hint_label != null:
		var fade := 1.0 - clampf((_hint_age - HINT_SHOW) / 2.5, 0.0, 1.0)
		_hint_label.modulate.a = 0.55 * (1.0 if (_debug_label != null and _debug_label.visible) else fade)
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Player
		return
	var max_hp := player.stats.int_value("max_health")
	var imm := player.immunity
	for i in _hearts.size():
		if i < max_hp:
			_hearts[i].visible = true
			_hearts[i].color = Color(0.9, 0.18, 0.28) if i < player.health else Color(0.25, 0.12, 0.16)
		elif i < max_hp + imm:
			_hearts[i].visible = true  # bağışıklık kalbi: mavi
			_hearts[i].color = Color(0.35, 0.68, 1.0)
		else:
			_hearts[i].visible = false
	if _last_health >= 0 and player.health != _last_health:
		var lo := mini(player.health, _last_health)
		var hi := maxi(player.health, _last_health)
		for hi_idx in range(lo, mini(hi, _hearts.size())):
			hud_art.pulse("ui_heart_break" if player.health < _last_health else "ui_heart_gain", hi_idx)
			_pop_heart(hi_idx, player.health > _last_health)
	_last_health = player.health
	var heart_files: Array[String] = []
	for i in _hearts.size():
		var hf := ""
		if i < max_hp:
			hf = "ui_heart_full" if i < player.health else "ui_heart_empty"
		elif i < max_hp + imm:
			hf = "ui_heart_immunity"
		if hf != "" and Art.has(hf):
			_hearts[i].visible = false
		else:
			hf = ""
		heart_files.append(hf)
	hud_art.hearts = heart_files
	var max_dash := player.stats.int_value("dash_charges")
	var recharge := player.stats.value("dash_recharge")
	if _last_dash >= 0 and player.dash_charges != _last_dash:
		if player.dash_charges > _last_dash:
			for gi in range(_last_dash, mini(player.dash_charges, _pips.size())):
				hud_art.flash_pip(gi)
				_pop_pip(gi, true)
		else:
			for si in range(player.dash_charges, mini(_last_dash, _pips.size())):
				_pop_pip(si, false)
	_last_dash = player.dash_charges
	var pip_files: Array[String] = []
	for i in _pips.size():
		_pips[i].visible = i < max_dash
		var fill_w := 44.0
		if i == player.dash_charges and player.dash_charges < max_dash:
			fill_w = 44.0 * clampf(player._dash_recharge_t / recharge, 0.0, 1.0)
			_pip_fills[i].color = Color(0.5, 0.6, 0.7)
		elif i > player.dash_charges:
			fill_w = 0.0
		else:
			_pip_fills[i].color = Color(0.85, 0.95, 1.0)
		_pip_fills[i].size.x = fill_w
		var pf := ""
		if i < max_dash:
			if i < player.dash_charges:
				pf = "ui_dash_full"
			elif i == player.dash_charges and Art.has("ui_dash_charging"):
				pf = "ui_dash_charging"
			else:
				pf = "ui_dash_empty"
		if pf != "" and Art.has(pf):
			_pips[i].visible = false
		else:
			pf = ""
		pip_files.append(pf)
	hud_art.pips = pip_files
	overlay.dead = player.dead
	weapon_bar.player = player
	weapon_bar.visible = not player.dead and not overlay.victory
	overlay.gold = player.gold
	overlay.time_stop_k = TimeStop.progress()
	overlay.statuses = player.status_lines()
	overlay.equipped = player.inventory.items if player.inventory != null else []
	if rhythm_bar.meter == null and player.rhythm != null:
		rhythm_bar.bind(player.rhythm)
	_debug_label.text = _debug_text()


## Yer tutucu kalp kutusu: can değişince "pat" diye büyür ve parlar (çizimler gelince hud_art kendi animasyonunu oynar).
func _pop_heart(i: int, gain: bool) -> void:
	if i < 0 or i >= _hearts.size():
		return
	var h := _hearts[i]
	h.pivot_offset = h.size * 0.5
	h.scale = Vector2.ONE * (1.5 if gain else 1.8)
	h.modulate = Color(2.2, 2.2, 2.2) if not gain else Color(1.6, 2.0, 1.6)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(h, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(h, "modulate", Color.WHITE, 0.3)


## Yer tutucu dash kutusu: şarj dönünce parlayıp büyür ("hazır!"), harcanınca kısa süre daralır. Çizimlerde `HudArt.flash_pip` aynısını yapar.
func _pop_pip(i: int, gain: bool) -> void:
	if i < 0 or i >= _pips.size():
		return
	var p := _pips[i]
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2(1.35, 1.9) if gain else Vector2(0.8, 0.7)
	p.modulate = Color(2.4, 2.6, 3.0) if gain else Color(0.7, 0.7, 0.8)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(p, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate", Color.WHITE, 0.28)


func _debug_text() -> String:
	var s := player.stats
	return "FPS %d\nDurum: %s\nParry penceresi (1/2): %.2f sn\nParry bölgesi (3/4): %.0f px\nDash hızı (5/6): %.0f\nHitstop çarpanı (7/8): %.2f\nDash şarjı: %d\nRitim: %.0f (%s)" % [
		Engine.get_frames_per_second(),
		Player.State.keys()[player.state],
		s.value("parry_window"),
		s.value("parry_zone_radius"),
		s.value("dash_speed"),
		Hitstop.duration_mult,
		player.dash_charges,
		player.rhythm.value if player.rhythm != null else 0.0,
		RhythmMeter.tier_name(player.rhythm.tier) if player.rhythm != null else "-",
	]


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_F3:
		_debug_label.visible = not _debug_label.visible
		return
	if player == null:
		return
	var s := player.stats
	match key.physical_keycode:
		KEY_1:
			s.set_base("parry_window", maxf(s.value("parry_window") - 0.01, 0.03))
		KEY_2:
			s.set_base("parry_window", minf(s.value("parry_window") + 0.01, 0.4))
		KEY_3:
			s.set_base("parry_zone_radius", maxf(s.value("parry_zone_radius") - 4.0, 20.0))
		KEY_4:
			s.set_base("parry_zone_radius", minf(s.value("parry_zone_radius") + 4.0, 140.0))
		KEY_5:
			s.set_base("dash_speed", maxf(s.value("dash_speed") - 50.0, 400.0))
		KEY_6:
			s.set_base("dash_speed", minf(s.value("dash_speed") + 50.0, 1800.0))
		KEY_7:
			Hitstop.duration_mult = maxf(Hitstop.duration_mult - 0.25, 0.0)
		KEY_8:
			Hitstop.duration_mult = minf(Hitstop.duration_mult + 0.25, 3.0)
