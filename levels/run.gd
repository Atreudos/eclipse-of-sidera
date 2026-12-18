class_name RunController
extends Node2D
## Koşu (run). Normal kipte koşu 18 KATtan oluşur; her kat 6 odadır:
##
##   1. LOBİ (düşmansız: hazırlık + dükkân) -> 2-5. SAVAŞ odaları -> 6. GÖLGE odası (patron) -> kat geçidi -> sonraki katın lobisi
##
## Bir katın odaları SAĞA doğru soldan sağa dizilir. Savaş odasında dalgalar sırayla doğar; temizlenince sağ kapı açılır,
## yeni odanın içine ~130 px girince kapı arkandan kapanır. Gölge odasının sonunda kapı yerine KAT GEÇİDİ vardır: açık geçide
## yürüyünce ekran kararır, eski kat silinir, yeni katın lobisi x = 0'dan kurulur ve "KAT n" kartı çıkar.
## Oda içeriği (yerleşim, dalgalar, dükkân rafı) yalnız (tohum, oda no)'ya bağlıdır: aynı tohum = aynı koşu.
## `floors_enabled = false`: eski davranış (kat ve lobi yok; odalar tek sonsuz şeritte akar). Testler ve geliştirme içindir.
## Kamera sınırları: yalnızca bulunduğun oda; oda temizlenince sağdaki oda da eklenir, geçince eskisi çıkar.

signal room_changed(index: int)
## Yeni bir katın lobisine girildi.
signal floor_changed(floor_no: int)
## Son katın Gölge'si yenildi.
signal run_won

const SAGITTA := preload("res://actors/enemies/sagitta.tscn")
const TAURUS := preload("res://actors/enemies/taurus.tscn")
const SCORPIUS := preload("res://actors/enemies/scorpius.tscn")
const UMBRA := preload("res://actors/enemies/umbra.tscn")

## Scorpius ilk kez bu tur ilerlemesinde (0'dan sayılır) görünür: 3. savaş odası, 2. dalga.
const SCORPIUS_FIRST_ROOM := 2

## İlk savaş odası: test arenasına benzer (iki platform), oyuncu alışsın.
const FIRST_LAYOUT := "iki_kule"
## Oyuncu yeni odanın sol sınırından bu kadar içeri girince kapı arkasından kapanır.
const ENTER_DEPTH := 130.0
## Odaya girdikten sonra ilk dalganın başlama gecikmesi (sn).
const ENTER_DELAY := 1.0
## Mevcut odadan bu kadar geride kalan odalar silinir.
const KEEP_BEHIND := 1
## Oyuncunun odanın sol sınırından başlama uzaklığı (kat başı ve kayıttan devam).
const START_OFFSET := 180.0
## Slime katına düşüş: oyuncu tavanın bu kadar üstünden doğar, kamera bu kadar yukarı da görebilir; slime'a inince bu hızla zıplar.
const DROP_FROM := 330.0
const DROP_TOP := 380.0
const SLIME_BOUNCE := 540.0
## Kat geçişi: kararma, kat kartı bekleme, açılma süreleri (sn).
const FADE_OUT_TIME := 0.8
const CARD_TIME := 1.4
const FADE_IN_TIME := 0.9
## Son Gölge yenildikten sonra zafer ekranı bu kadar sonra açılır (sn).
const VICTORY_DELAY := 2.5

enum Trans { NONE, OUT, HOLD, IN }

## Ara oda dünyada odaların çok solunda kurulur.
const SIDE_ROOM_X := -5200.0
## Bulmaca odasının katın içindeki sırası (0 = lobi): 3. oda. Kat 1 hariç.
const SIDE_FADE := 0.45
## Ara odadaki oyuncu (içeride mi, geçiş hangi yönde: "" / "in" / "out").
var side_room: SideRoom = null
var in_side_room := false
var _side_dir := ""
## Lobide etiketli "ARA ODA" kapısı (eski, amaçsız ara oda). Kapalı; gizli etiketsiz kapılar (StoryFloors.SECRETS) bundan bağımsızdır.
var lobby_side_door := false
var _side_kind := "npc"
var _pending_arrival := ""
## Slime katına düşüş: oyuncu tavandaki delikten Slime'ın tam üstüne indirilir (`_prepare_slime_drop`, `_begin_slime_drop`).
var _drop_pending := false
var _drop_active := false
var _drop_bounced := false
var _drop_t := 0.0
var _slime: Prop = null
var _side_door: SideDoor = null
var _side_t := 0.0
var _side_switched := false
## ZİRVE (son kat sonrası anı koridoru) bitti mi: bittiyse zafer ekranından önce eski final konuşması oynanmaz.
var finale_done := false

## 0 = her seferinde rastgele tohum.
@export var seed_value := 0
## Normal kip: katlar + lobi + Gölge. false: eski tek sonsuz şerit (testler).
@export var floors_enabled := true
## Kayıttan devam: kaydedilmiş koşunun anlık görüntüsü (RunSnapshot). Boşsa (ve GameState'te de bekleyen yoksa) yeni koşu.
var restore: Dictionary = {}

var run_seed := 0
## oda no -> Room
var rooms := {}
var current := -1
var stats := {"kills": 0, "rooms_cleared": 0, "best_combo": 0, "time": 0.0, "room": 1, "floor": 0}
var player: Player
## Bu koşuda karşılaşılan düşman türleri (sahne yolu -> true). Taurus ve Sagitta baştan tanıdıktır.
var seen_enemies := {SAGITTA.resource_path: true, TAURUS.resource_path: true}
## Şu anki lobinin dükkân rafı (lobide değilsen son lobinin rafı; kayda yalnız lobideyken yazılır).
var shop_stock: ShopStock = null
## Son Gölge ödülü: Gölge yenilince kurulur (son kat hariç), seçilince `is_done()` olur. Yeni katta sıfırlanır.
var reward_choice: RewardChoice = null
## Son katın Gölge'si yenildi.
var won := false
## false iken hikâye konuşmaları (Gölge'nin kat sonu sözleri, final, açılış öncesi sahneler) açılmaz. Testler kapatır.
var story_enabled := true
## Son Gölge odasına girişte oynayan hikâye sahnesi (oynamıyorsa null). Sahne bitene kadar oyun durur, savaş sonra başlar.
var final_cut: StoryScene = null
## Geliştirme/ekran görüntüsü: oda numarası -> zorunlu yerleşim adı.
var dev_layouts := {}
## Zafer ekranı açıldı.
var victory_shown := false
## Kat 1 öğretici rehberi (yalnız kat 1'de ve profilde öğretici bitmemişse; yoksa null).
var tutorial: TutorialGuide = null
## Dünyanın ortam ışığı (CanvasModulate); odaya girince temaya göre geçiş yapar.
var ambient: AmbientLight = null

var _trans: Trans = Trans.NONE
var _trans_t := 0.0
var _victory_t := -1.0
var _run_finished := false
## Kayıttan gelen raf (lobiye girilince bir kez kullanılır).
var _restored_shop: ShopStock = null

@onready var camera: ShakeCamera = $Camera
@onready var rooms_root: Node2D = $Rooms
@onready var enemies_root: Node2D = $Enemies
@onready var hud: Hud = $Hud


# ---------------------------------------------------------------- oda içeriği (saf fonksiyonlar)

## Savaş odasındaki dalga sayısı: ilk odalar tek dalga, sonra artar. `progress`: bu odadan önceki savaş odası sayısı.
static func wave_count_for(progress: int) -> int:
	if progress < 2:
		return 1
	if progress < 5:
		return 2
	return 3


## Bir dalgadaki düşman sayısı (ilerledikçe artar, 6'da durur).
static func enemies_in_wave(progress: int, wave_index: int) -> int:
	return clampi(2 + (progress + wave_index) / 2, 2, 6)


## Odanın tur ilerlemesi (EnemyScaling `n`). Katlı kipte: bu odadan önceki savaş odası sayısı (kat başına 4);
## kapalıyken oda numarasının kendisi.
static func progress_of(room_index: int, floors: bool = false) -> int:
	if floors:
		return int(FloorPlan.locate(room_index, true)["progress"])
	return maxi(room_index, 0)


## Bir dalgada kaç Scorpius olacağı. Zorlayıcı bir düşman: ilk kez 3. savaş odasının 2. dalgasında tek bir tane tanışır,
## sonra yavaşça artar; dalganın en fazla yarısı olabilir.
static func scorpius_in_wave(progress: int, wave_index: int, enemy_count: int) -> int:
	if progress < SCORPIUS_FIRST_ROOM:
		return 0
	if progress == SCORPIUS_FIRST_ROOM and wave_index == 0:
		return 0
	var n := 1 + (progress - SCORPIUS_FIRST_ROOM) / 4
	return clampi(n, 0, enemy_count / 2)


## Düşman sahnesinin duyuru adı: dosya adından ("scorpius.tscn" -> "SCORPIUS").
static func enemy_title(scene: PackedScene) -> String:
	return scene.resource_path.get_file().get_basename().to_upper()


## Yeni düşman duyurusunun altındaki tek satırlık ipucu (mekaniği tanıtır).
const ENEMY_HINTS := {
	"capricorn": "YERE İNİNCE ŞOK DALGASI: ÜSTÜNDEN ZIPLA",
	"pisces": "DALIŞTAN SONRA KARAYA VURUR: O AN VUR",
	"virgo": "DOSTLARINA KALKAN VERİR: ÖNCE ONU DÜŞÜR",
	"comet": "BOMBAYA VUR: DÜŞMANLARA GERİ GİDER",
	"aquarius": "SU BİRİKİNTİSİNDEN ÇIK",
}


## Katın Gölge odasındaki patron: hep Umbra; kata göre yeteneği ve gücü `Room.spawn_meta["floor"]` ile belirlenir (UmbraKit).
static func boss_scene_for(_floor_no: int) -> PackedScene:
	return UMBRA


## Gölge odasının dalgaları: tek dalga, tek patron.
static func boss_waves(floor_no: int) -> Array:
	if FloorPlan.is_final_floor(floor_no):
		# Final: Gölge + bütün burçlar (her biri bir tane) bir arada.
		var all: Array = [boss_scene_for(floor_no), EnemyRoster.TAURUS, EnemyRoster.GEMINI]
		all.append_array(EnemyRoster.LIT_ORDER)
		return [all]
	return [[boss_scene_for(floor_no)]]


# ---------------------------------------------------------------- oda içeriği (koşuya bağlı)

## Oda numarasının yeri (FloorPlan.locate): kat, kat içi sıra, tür, tur ilerlemesi...
func loc_of(room_index: int) -> Dictionary:
	return FloorPlan.locate(room_index, floors_enabled)


func current_loc() -> Dictionary:
	return loc_of(maxi(current, 0))


func current_floor() -> int:
	return int(current_loc()["floor"])


## Oda `i`'nin tur ilerlemesi.
func progress_for(room_index: int) -> int:
	return int(loc_of(room_index)["progress"])


## Oda `i`'nin düşman ayarı: seçili zorluk seviyesi + odanın tur ilerlemesi.
func tuning_for(room_index: int) -> EnemyTuning:
	return EnemyScaling.tuning(GameState.difficulty, progress_for(room_index))


## Oda `i` için bağımsız rastgele akış: oda içeriği oyuncunun yaptıklarından etkilenmesin.
func rng_for(room_index: int, channel: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d/%d/%s" % [run_seed, room_index, channel])
	return r


## Bu odanın bulmaca türü ("" = bulmaca değil). Hangi odanın bulmaca olduğu `StoryFloors`'ta statik yazılıdır (herkes için aynı); diğer odalar savaştır.
## Kat 1 öğretici müfredattır (bulmaca yok). Tür kata göre seçilir; aynı tohum = aynı bulmaca.
func puzzle_kind_of(room_index: int) -> String:
	if not floors_enabled:
		return ""
	var loc := loc_of(room_index)
	var f := int(loc["floor"])
	if int(loc["kind"]) != FloorPlan.Kind.COMBAT or f <= 1:
		return ""
	return StoryFloors.puzzle_kind(f, int(loc["slot"]))


## Oda `i`'nin yerleşimi. Katlı kipte lobi ve Gölge odasının yerleşimi sabit; savaş odalarında bir öncekiyle aynı olmaz.
func layout_for(room_index: int) -> String:
	if dev_layouts.has(room_index):
		return str(dev_layouts[room_index])
	if not floors_enabled:
		if room_index <= 0:
			return FIRST_LAYOUT
		return RoomLayouts.pick(rng_for(room_index, "layout"), layout_for(room_index - 1))
	var loc := loc_of(room_index)
	match int(loc["kind"]):
		FloorPlan.Kind.LOBBY:
			return RoomLayouts.LOBBY_ID
		FloorPlan.Kind.BOSS:
			return RoomLayouts.BOSS_ID
	var pk := puzzle_kind_of(room_index)
	if pk != "":
		return PuzzleLogic.layout_for_kind(pk, int(loc["floor"]))
	if int(loc["floor"]) == 1 and int(loc["slot"]) == 1:
		return FIRST_LAYOUT
	var avoid := layout_for(room_index - 1) if int(loc["slot"]) > 1 else ""
	return RoomLayouts.pick(rng_for(room_index, "layout"), avoid, int(loc["floor"]))


## Oda `i`'nin dalgaları: her dalga bir PackedScene dizisi. Lobide dalga yok.
func make_waves(room_index: int) -> Array:
	var loc := loc_of(room_index)
	var kind := int(loc["kind"])
	if kind == FloorPlan.Kind.LOBBY:
		return []
	if kind == FloorPlan.Kind.BOSS:
		return boss_waves(int(loc["floor"]))
	if puzzle_kind_of(room_index) != "":
		return []  # bulmaca odası: düşman yok
	if floors_enabled and Tutorial.applies(loc):
		return Tutorial.waves(int(loc["slot"]))  # kat 1: elle yazılmış müfredat (tek tek, yavaş)
	var n := int(loc["progress"])
	var r := rng_for(room_index, "waves")
	var waves: Array = []
	for w in wave_count_for(n):
		var count := enemies_in_wave(n, w)
		var flip := r.randi_range(0, 1)
		var wave: Array = []
		for k in count:
			wave.append(SAGITTA if (k + flip) % 2 == 0 else TAURUS)
		var scorpions := scorpius_in_wave(n, w, count)
		if scorpions > 0:
			var slots: Array = range(count)
			for i in range(slots.size() - 1, 0, -1):
				var j := r.randi_range(0, i)
				var tmp = slots[i]
				slots[i] = slots[j]
				slots[j] = tmp
			for i in scorpions:
				wave[slots[i]] = SCORPIUS
		if floors_enabled and int(loc["floor"]) >= 2:
			EnemyRoster.apply_lit(wave, int(loc["floor"]), r)  # yalnız Boğa + feneri yanmış burçlar
		else:
			EnemyRoster.apply(wave, int(loc["tier"]), r, w == 0)
		waves.append(wave)
	if n == 0:
		waves[0] = [TAURUS, SAGITTA]  # ilk savaş odasında her aileden bir tane
	return waves


## Odanın sol kenarının dünya x'i: aynı kattaki önceki odaların genişliklerinin toplamı (odaları kurmadan hesaplanır).
func x_left_of(index: int) -> float:
	var first := int(loc_of(index)["first"]) if floors_enabled else 0
	var x := 0.0
	for k in range(first, index):
		x += RoomLayouts.width_of(layout_for(k))
	return x


## Odadan sonra aynı şeritte başka oda var mı? (Katın son odasından sonra yok: orada kat geçidi var.)
func has_next_room(index: int) -> bool:
	return not floors_enabled or not bool(loc_of(index)["last"])


# ---------------------------------------------------------------- kurulum

func _ready() -> void:
	Hitstop.reset()
	TimeStop.reset()
	hud.spawn_menu.spawn_requested.connect(spawn_demo_enemy)
	hud.spawn_menu.kill_requested.connect(demo_clear_room)
	if restore.is_empty():
		restore = GameState.take_resume()
	run_seed = seed_value if seed_value != 0 else int(Time.get_ticks_usec() & 0x7fffffff)
	var start := 0
	if not restore.is_empty():
		run_seed = SaveSlot._int(restore.get("seed", run_seed), run_seed)
	Chest.opened_ids = {}
	if not restore.is_empty():
		var lc: Variant = restore.get("chests", [])
		if lc is Array:
			for cid in lc:
				Chest.opened_ids[str(cid)] = true
		start = _restore_start(restore)
	player = get_tree().get_first_node_in_group("player") as Player
	if player == null:
		player = $Player as Player
	player.died.connect(_on_player_died)
	var art_fx := ArtFxDirector.new()
	art_fx.name = "ArtFxDirector"
	add_child(art_fx)
	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.combo_ended.connect(_on_combo_ended)
	EventBus.boss_phase.connect(_on_boss_phase)
	var has_prev := start > 0 and (not floors_enabled or int(loc_of(start)["slot"]) > 0)
	if has_prev:
		_build_room(start - 1)  # sol sınır: önceki odanın kapısı (kapanır)
	_build_room(start)
	if not restore.is_empty():
		_apply_restore(start)
	_enter_room(start, true)
	_setup_tutorial()


## Kat 1'de, profilde öğretici daha bitmediyse ekrandaki ipuçlarını başlatır.
func _setup_tutorial() -> void:
	if not floors_enabled or current_floor() != 1 or not Tutorial.hints_wanted(GameState.slot):
		return
	tutorial = TutorialGuide.new()
	tutorial.name = "Tutorial"
	add_child(tutorial)
	tutorial.setup(self, player, hud.tutorial_hint)


func _exit_tree() -> void:
	if EventBus.enemy_died.is_connected(_on_enemy_died):
		EventBus.enemy_died.disconnect(_on_enemy_died)
	if EventBus.combo_ended.is_connected(_on_combo_ended):
		EventBus.combo_ended.disconnect(_on_combo_ended)
	if EventBus.boss_phase.is_connected(_on_boss_phase):
		EventBus.boss_phase.disconnect(_on_boss_phase)
	if final_cut != null and get_tree() != null:
		get_tree().paused = false  # sahne oynarken çıkıldıysa oyun donuk kalmasın


## Odayı (yoksa) kurar. Odalar sıralı yan yana dizilir: oda i, oda i-1'in sağ kenarında başlar (kat başında x = 0).
func _build_room(index: int) -> Room:
	if rooms.has(index):
		return rooms[index]
	var loc := loc_of(index)
	var room := Room.new()
	rooms_root.add_child(room)
	room.tuning = tuning_for(index)
	if floors_enabled and Tutorial.applies(loc):
		room.wave_tunings = Tutorial.wave_tunings(int(loc["slot"]), room.tuning)
	var opts := {}
	if floors_enabled:
		var kind := int(loc["kind"])
		var f := int(loc["floor"])
		var lobby := kind == FloorPlan.Kind.LOBBY
		opts = {
			"kind": kind, "floor": f, "slot": int(loc["slot"]),
			"theme": FloorPlan.LOBBY_THEME if lobby else FloorPlan.theme_of(f),
			"palette": Room.LOBBY_PALETTE if lobby else Room.palette_for_floor(f),
			"left_wall": lobby,
			"exit": bool(loc["last"]) and not FloorPlan.is_final_floor(f),
			"seal": bool(loc["last"]),
		}
		var pk := puzzle_kind_of(index)
		if pk != "":
			opts["puzzle"] = pk
		if kind == FloorPlan.Kind.BOSS:
			room.spawn_meta = {"floor": FloorPlan.tier_of(f)}
			room.hold_exit = not FloorPlan.is_final_floor(f)  # kat geçidi, Gölge ödülü seçilene kadar kapalı
	room.build(index, x_left_of(index), layout_for(index), enemies_root, rng_for(index, "room"), make_waves(index), opts)
	if floors_enabled and room.kind == FloorPlan.Kind.BOSS and lantern_mode() and not FloorPlan.is_final_floor(room.floor_no):
		_setup_lantern(room)
	if room.puzzle != null:
		room.puzzle_progress.connect(_on_puzzle_progress)
		room.puzzle_solved.connect(_on_puzzle_solved)
		room.reward_chest.looted.connect(_on_chest_looted)
	else:
		_place_room_chest(room, loc)
		if floors_enabled and int(loc["kind"]) == FloorPlan.Kind.COMBAT and int(loc["floor"]) > 1:
			_place_secret_door(room, loc)
			_place_props(room, 1)
			_place_vases(room)
			Prop.attach(room, room.rect.size.x - 70.0, Prop.DOOR_LINES)
			_hook_props(room)
	room.cleared.connect(_on_room_cleared)
	room.wave_started.connect(_on_wave_started)
	if room.floor_exit != null:
		room.floor_exit.used.connect(_on_floor_exit_used)
	if floors_enabled:
		AmbientFx.attach(room)
	rooms[index] = room
	return room


func current_room() -> Room:
	return rooms.get(current) as Room


## Oyuncu `index`. odaya girdi: arkadaki kapı kapanır, kamera yeni odaya geçer, dalgalar başlar (lobide dükkân kurulur).
## `announce`: oda adı duyurulsun (kat geçişinde "KAT n" kartı zaten gösterildi).
func _enter_room(index: int, first: bool = false, announce: bool = true) -> void:
	var loc := loc_of(index)
	var prev := rooms.get(index - 1) as Room
	if prev != null and not (floors_enabled and int(loc["slot"]) == 0):
		prev.door.close(true)
	current = index
	var room := _build_room(index)
	_set_ambient(room, first)
	camera.set_bounds(room.camera_rect(), first)
	if has_next_room(index):
		_build_room(index + 1)
	_free_old_rooms()
	stats["room"] = int(loc["number"]) if floors_enabled else index + 1
	stats["floor"] = int(loc["floor"]) if floors_enabled else 0
	_set_hud_room(room, 1, maxi(room.waves.size(), 1), false)
	if room.kind == FloorPlan.Kind.LOBBY:
		_setup_shop(room)
		if lobby_side_door:
			_setup_side_door(room)
		_place_lobby_extras(room)
		floor_changed.emit(room.floor_no)
		EventBus.floor_entered.emit(room.floor_no)
	if _wants_final_cut(room):
		_play_final_cut(room)  # duyuru ve savaş sahne bitince başlar
	else:
		if announce:
			_announce_room(room)
		room.begin_encounter(ENTER_DELAY)
	EventBus.room_entered.emit(index)
	room_changed.emit(index)
	save_checkpoint()


## Oda temasına göre ortam ışığı. Lobi sıcak ve aydınlık, Gölge odası biraz daha karanlık ve mor.
func _set_ambient(room: Room, instant: bool = false) -> void:
	if ambient == null:
		ambient = AmbientLight.new()
		ambient.name = "Ambient"
		add_child(ambient)
	if room == null:
		return
	var c := AmbientLight.HOUSE
	if floors_enabled and room.kind != FloorPlan.Kind.LOBBY:
		c = AmbientLight.for_theme(FloorPlan.theme_index(room.floor_no), room.kind == FloorPlan.Kind.BOSS)
	elif not floors_enabled:
		c = AmbientLight.for_theme(0)
	ambient.fade_to(c, instant)


func _set_hud_room(room: Room, wave_now: int, wave_total: int, is_cleared: bool) -> void:
	if floors_enabled:
		hud.set_room(room.slot + 1, wave_now, wave_total, is_cleared, room.floor_no, room.kind)
		hud.overlay.lanterns = lanterns_lit(room) if lantern_mode() else 0
		hud.overlay.lantern_total = FloorPlan.FLOOR_COUNT
	else:
		hud.set_room(room.index + 1, wave_now, wave_total, is_cleared)


## Son kattaki Gölge odasına girilirken kısa bir hikâye sahnesi oynar mı (hikâye modu, sahne zaten oynamıyorsa).
func _wants_final_cut(room: Room) -> bool:
	return story_enabled and floors_enabled and final_cut == null and room.kind == FloorPlan.Kind.BOSS and FloorPlan.is_final_floor(room.floor_no)


## Final sahnesini üst bir katmanda oynatır; oyun durur. İlk görüşte uzun, sonrakilerde kısa sürüm (`cut_final_seen`).
func _play_final_cut(room: Room) -> void:
	var first := not Story.has("cut_final_seen")
	Story.set_flag("cut_final_seen")
	var layer := CanvasLayer.new()
	layer.name = "FinalCutLayer"
	layer.layer = 120
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var sc := StoryScene.new()
	sc.name = "FinalCut"
	sc.beats = StoryScripts.final_boss(first)
	layer.add_child(sc)
	final_cut = sc
	get_tree().paused = true
	sc.finished.connect(_on_final_cut_finished.bind(room, layer), CONNECT_ONE_SHOT)


func _on_final_cut_finished(_skipped: bool, room: Room, layer: CanvasLayer) -> void:
	final_cut = null
	if is_instance_valid(layer):
		layer.queue_free()
	if is_inside_tree():
		get_tree().paused = false
	if room == null or not is_instance_valid(room) or current_room() != room:
		return
	_announce_room(room)
	room.begin_encounter(ENTER_DELAY)


## Son Gölge ikinci evreye geçerken (yalnız bu savaşta): yarım saniyelik ağır çekim ve tek satırlık çığlık.
func _on_boss_phase(boss: Node, phase: int) -> void:
	if phase < 2 or not story_enabled or not floors_enabled or hud == null:
		return
	var room := current_room()
	if room == null or not FloorPlan.is_final_floor(room.floor_no) or boss == null or not is_instance_valid(boss):
		return
	hud.announcer.push("BENİ DE GÖTÜR.", Color(0.82, 0.62, 1.0), 60, 2.4)
	EventBus.screen_shake.emit(9.0, 0.5)


func _announce_room(room: Room) -> void:
	if not floors_enabled:
		hud.announcer.push_runs([["ODA ", GameFont.WHITE], [str(room.index + 1), GameFont.YELLOW]], 64, 1.5)
		return
	match room.kind:
		FloorPlan.Kind.LOBBY:
			hud.announcer.push_runs([["KAT ", GameFont.WHITE], [str(room.floor_no), GameFont.YELLOW]], 64, 1.8)
		FloorPlan.Kind.BOSS:
			hud.announcer.push("GÖLGE", Color(0.78, 0.55, 1.0), 72, 2.0)
		_:
			if room.puzzle != null:
				hud.announcer.push(str(PuzzleLogic.KIND_TITLES.get(room.puzzle_kind, "BULMACA")), Color(0.6, 0.85, 1.0), 56, 2.0)
			else:
				hud.announcer.push_runs([["ODA ", GameFont.WHITE], [str(room.slot + 1), GameFont.YELLOW]], 64, 1.5)


func _free_old_rooms() -> void:
	for k in rooms.keys():
		if int(k) < current - KEEP_BEHIND:
			var old: Room = rooms[k]
			rooms.erase(k)
			if is_instance_valid(old):
				old.queue_free()


# ---------------------------------------------------------------- dükkân

## Lobiye tezgâhı koyar. Raf: kayıttan gelen varsa o, yoksa tohumdan üretilir (sahip olunan ve Umbra'ya kalan eşyalar çıkmaz).
## Silah teklifleri (yeni silah / yükseltme) oyuncunun o anki silahlarından kurulur; silah sistemi öncesi bir kayıttan gelen rafa da eklenir.
func _setup_shop(room: Room) -> void:
	if room.shop != null:
		return
	var stock: ShopStock = null
	if _restored_shop != null and _restored_shop.size() > 0:
		stock = _restored_shop
	_restored_shop = null
	var loadout: WeaponLoadout = player.loadout if player != null else null
	if stock == null:
		var owned: Array = player.inventory.owned_ids() if player != null and player.inventory != null else []
		stock = ShopStock.generate(rng_for(room.index, "shop"), FloorPlan.tier_of(room.floor_no), owned, GameState.umbra_ids(), loadout)
	else:
		stock.add_weapon_offers(loadout, FloorPlan.tier_of(room.floor_no))
	shop_stock = stock
	var stand := ShopStand.new()
	stand.name = "Shop"
	stand.position = Vector2(RoomLayouts.shop_x(room.layout_id), RoomLayouts.FLOOR_Y)
	stand.stock = stock
	room.add_child(stand)
	room.shop = stand
	stand.requested.connect(_on_shop_requested)
	Story.set_flag("floor_seen", room.floor_no)
	_place_npc(room, "mira", stand.position.x - 420.0)
	_place_lobby_chest(room)


## Etkileşimli nesnelerin çevresinde bırakılan boşluk (px): başka bir etkileşimli buraya konmaz (E alanları üst üste binmesin).
const PROP_GAP := 150.0
const SHOP_GAP := 240.0
## Lobide olay karakterinin / slime'ın yeri (başlangıç noktasının biraz sağı).
const EVENT_X := START_OFFSET + 150.0


## Odaya esprili eşyalar koyar. Konum tohumdan gelir (aynı koşu = aynı yerleşim); sandık, NPC, kapı ve dükkândan uzak durur.
func _place_props(room: Room, count: int, lo: float = 300.0, hi: float = -1.0) -> void:
	var r := rng_for(room.index, "props")
	var top := hi if hi > 0.0 else room.rect.size.x - 300.0
	var taken: Array[Vector2] = []
	for c in room.get_children():
		if c is ShopStand:
			taken.append(Vector2((c as Node2D).position.x, SHOP_GAP))
		elif c is Chest or c is Npc or c is SideDoor or c is Prop:
			taken.append(Vector2((c as Node2D).position.x, PROP_GAP))
	for i in count:
		for tries in 14:
			var x := r.randf_range(lo, maxf(top, lo + 50.0))
			var ok := not room.under_platform(x, 60.0)
			for t in taken:
				if absf(t.x - x) < t.y:
					ok = false
					break
			if not ok:
				continue
			taken.append(Vector2(x, PROP_GAP))
			var p := Prop.new()
			p.name = "Prop_%d" % i
			p.kind = str(Prop.KINDS[r.randi() % Prop.KINDS.size()])
			p.tint = room.palette["accent"]
			p.position = Vector2(x, room.ground_at(x))
			room.add_child(p)
			break


## Savaş odalarına (kat 2+) kırılabilir vazolar koyar: 1-3 adet, düz zemine. Kırınca para (nadiren antika) ya da kalp düşer;
## koşudaki İLK vazo +1 DOPAMİN verir. Konum tohumdan gelir; sandık, kapı, eşya ve havuzdan uzak durur.
func _place_vases(room: Room) -> void:
	var r := rng_for(room.index, "vases")
	var count := 1 + r.randi() % 3
	var w := room.rect.size.x
	var taken: Array[float] = []
	for c in room.get_children():
		if c is ShopStand or c is Chest or c is Npc or c is SideDoor or c is Prop:
			taken.append((c as Node2D).position.x)
	for i in count:
		for tries in 16:
			var x := r.randf_range(280.0, maxf(w - 280.0, 400.0))
			if room.under_platform(x, 50.0):
				continue
			var ok := true
			for t in taken:
				if absf(t - x) < 110.0:
					ok = false
					break
			if not ok:
				continue
			taken.append(x)
			var v := Vase.new()
			v.name = "Vase_%d" % i
			v.kind = r.randi() % 3
			v.color = Vase.CERAMICS[r.randi() % Vase.CERAMICS.size()]
			v.seed_value = r.randi() % 100000 + 1
			v.coins = 1 + r.randi() % 3
			v.antique = r.randf() < 0.08
			v.heart = r.randf() < 0.12
			v.position = Vector2(x, room.ground_at(x))
			room.add_child(v)
			v.broke.connect(_on_vase_broke)
			break


func _on_vase_broke(_v: Vase) -> void:
	if Story.has("dp_vase"):
		return
	Story.set_flag("dp_vase")
	var total := Story.add("dopamin", 1)
	if hud != null and hud.announcer != null:
		hud.announcer.push_runs([["VAZO KIRDIN  ", GameFont.WHITE], ["+1 DOPAMİN (%d)" % total, GameFont.YELLOW]], 34, 2.0)


## Odadaki (henüz bağlanmamış) bütün eşyaların `requested` sinyalini konuşma kutusuna bağlar.
func _hook_props(room: Node) -> void:
	for n in get_tree().get_nodes_in_group("props"):
		var p := n as Prop
		if p != null and room.is_ancestor_of(p) and not p.requested.is_connected(_on_prop_requested):
			p.requested.connect(_on_prop_requested)


## Savaş odasına ETİKETSİZ kapı koyar (StoryFloors.SECRETS). Oda temizlenince kullanılabilir.
## Tür "anahtar:parametre" biçimindedir ("talk:kedi" = konuşma odası, NPC kedi).
func _place_secret_door(room: Room, loc: Dictionary) -> void:
	var sk := StoryFloors.secret_kind(int(loc["floor"]), int(loc["slot"]))
	if sk == "":
		return
	var parts := sk.split(":")
	var w := room.rect.size.x
	var x := w * 0.62
	for frac in [0.62, 0.4, 0.8, 0.3, 0.7, 0.5, 0.9, 0.2]:
		x = w * float(frac)
		var clear := not room.under_platform(x, 110.0)
		for c in room.get_children():
			if c is Chest and absf((c as Chest).position.x - x) < 230.0:
				clear = false
		if clear:
			break
	var d := SideDoor.new()
	d.name = "SecretDoor"
	d.label = ""
	d.accent = room.palette["accent"]
	d.position = Vector2(x, room.ground_at(x))
	d.set_meta("side_kind", parts[0])
	if parts.size() > 1:
		d.set_meta("side_npc", parts[1])
	room.add_child(d)
	d.used.connect(_on_side_door_used)
	if parts[0] == "key":
		room.key_needed = true


## Bir eşyaya E basıldı: sıradaki esprili satır (türün ilk bakışında +1 DOPAMİN). `talk` meta'sı özel konuşma ister.
func _on_prop_requested(p: Prop) -> void:
	if player == null or not is_instance_valid(player) or player.dead or _trans != Trans.NONE:
		return
	if str(p.get_meta("talk", "")) == "slime":
		hud.dialogue_menu.talk(player, StoryFloors.slime_dialogue(current_floor()), "Slime")
		return
	var node := {"text": p.next_text(), "next": "end"}
	if not p.ghost:
		node["dopamin"] = 1
		node["dopamin_flag"] = "dp_prop_" + p.kind
		node["dopamin_repeat"] = false
	hud.dialogue_menu.talk(player, {"speaker": "", "start": "n0", "nodes": {"n0": node}}, "")


## Lobinin ekstraları (bir kez): olay karakteri ya da slime ve esprili eşyalar. Dükkân, Mira, sandık ve kapı konduktan SONRA çağrılır.
func _place_lobby_extras(room: Room) -> void:
	if room.get_node_or_null("LobbyExtras") != null:
		return
	var marker := Node.new()
	marker.name = "LobbyExtras"
	room.add_child(marker)
	if StoryFloors.has_slime(room.floor_no):
		_place_slime(room)
	var ev := StoryFloors.lobby_event(room.floor_no)
	if ev != "":
		var n := _place_npc(room, StoryFloors.event_npc(ev), EVENT_X)
		n.set_meta("event", ev)
	if StoryFloors.has_pocket_npc(room.floor_no):
		# Olay/slime sol uçta durur; hikâye karakteri o zaman dükkânın sağına geçer.
		var px := EVENT_X if ev == "" and not StoryFloors.has_slime(room.floor_no) else RoomLayouts.shop_x(room.layout_id) + 480.0
		var pn := _place_npc(room, NpcTalk.pocket_npc(room.floor_no), px)
		pn.set_meta("pocket", true)
	_place_props(room, 2, 300.0, room.rect.size.x - 300.0)
	_hook_props(room)


## Düşüp indiğin yumuşak slime (StoryFloors.SLIME_FLOORS lobileri).
func _place_slime(room: Room) -> void:
	var p := Prop.new()
	p.name = "Slime"
	p.kind = "slime"
	p.range_x = 120.0
	p.set_meta("talk", "slime")
	p.position = Vector2(EVENT_X, RoomLayouts.FLOOR_Y)
	room.add_child(p)
	var hole := CeilingHole.new()
	hole.name = "CeilingHole"
	hole.position = Vector2(EVENT_X, 0.0)
	room.add_child(hole)
	_announce_arrival(StoryFloors.SLIME_ARRIVAL)


## Geliş cümlesi: geçiş sürüyorsa kararma bitince, değilse hemen gösterilir.
func _announce_arrival(text: String) -> void:
	if _trans != Trans.NONE:
		_pending_arrival = text
	else:
		hud.announcer.push(text, GameFont.WHITE, 30, 2.4)


## Lobiye konuşulabilir bir karakter koyar.
func _place_npc(room: Room, id: String, x: float) -> Npc:
	var npc := Npc.new()
	npc.name = "Npc_" + id
	npc.npc_id = id
	npc.display_name = NpcTalk.display_name(id)
	npc.tint = NpcTalk.tint(id)
	npc.position = Vector2(clampf(x, 120.0, RoomLayouts.width_of(room.layout_id) - 120.0), RoomLayouts.FLOOR_Y)
	room.add_child(npc)
	npc.requested.connect(_on_npc_requested)
	return npc


func _on_npc_requested(npc: Npc) -> void:
	if player == null or not is_instance_valid(player) or player.dead or _trans != Trans.NONE:
		return
	var ev := str(npc.get_meta("event", ""))
	if ev != "":
		var d := StoryFloors.event_dialogue(ev)
		hud.dialogue_menu.talk(player, d, str(d.get("speaker", "")))
		return
	hud.dialogue_menu.talk(player, NpcTalk.dialogue(npc.npc_id, current_floor()), NpcTalk.display_name(npc.npc_id))


## Lobiye ara oda kapısı koyar.
func _setup_side_door(room: Room) -> void:
	if room.get_node_or_null("SideDoor") != null:
		return
	var door := SideDoor.new()
	door.name = "SideDoor"
	door.label = "ARA ODA"
	door.accent = room.palette["accent"]
	door.position = Vector2(RoomLayouts.width_of(room.layout_id) - 210.0, RoomLayouts.FLOOR_Y)
	room.add_child(door)
	door.used.connect(_on_side_door_used)


## Lobide bazen küçük bir sandık durur.
func _place_lobby_chest(room: Room) -> void:
	var r := rng_for(room.index, "lobby_chest")
	if r.randf() > 0.5:
		return
	_add_chest(room, RoomLayouts.shop_x(room.layout_id) + 230.0, "lobby", r)


## Savaş odalarına sandık serpiştirilir: %65 olasılıkla bir, bir de %25 ile ikinci (oda bitmeden de açılabilir).
## Konum rastgele; girişe (ilk 350 px) ve kapıya (son 200 px) yakın olmaz.
func _place_room_chest(room: Room, loc: Dictionary) -> void:
	if not floors_enabled or int(loc["kind"]) != FloorPlan.Kind.COMBAT:
		return
	var r := rng_for(room.index, "room_chest")
	var count := 0
	if r.randf() < 0.65:
		count = 1
		if r.randf() < 0.25:
			count = 2
	var w := room.rect.size.x
	var lo := 350.0
	var hi := maxf(w - 200.0, lo + 100.0)
	var used: Array[float] = []
	for i in count:
		var x := r.randf_range(lo, hi)
		for tries in 14:
			var far := not room.under_platform(x, 60.0)
			for u in used:
				if absf(u - x) < 260.0:
					far = false
			if far:
				break
			x = r.randf_range(lo, hi)
		if room.under_platform(x, 60.0):
			var cx := lo
			while cx <= hi:
				if not room.under_platform(cx, 60.0):
					x = cx
					break
				cx += 40.0
		used.append(x)
		_add_chest(room, x, "room%d" % i, r)


func _add_chest(room: Room, local_x: float, tag: String, r: RandomNumberGenerator) -> Chest:
	var c := Chest.new()
	c.name = "Chest_" + tag
	var roll := r.randf()
	c.kind = "gold" if roll < 0.5 else ("item" if roll < 0.8 else "heal")
	c.floor_no = FloorPlan.tier_of(room.floor_no)
	c.chest_id = "%s_f%d_s%d" % [tag, room.floor_no, room.slot]
	c.seed_value = r.randi() % 1000000 + 1
	c.position = Vector2(local_x, room.ground_at(local_x))
	room.add_child(c)
	c.looted.connect(_on_chest_looted)
	return c


func _on_chest_looted(_chest: Chest, text: String, color: Color) -> void:
	hud.announcer.push_runs([["SANDIK  ", GameFont.WHITE], [text, color]], 36, 2.2)


## Ara oda kapısı kullanıldı: karar, taşın, aç. Lobideki kapı içeri, ara odadaki kapı dışarı götürür.
func _on_puzzle_progress(text: String) -> void:
	hud.announcer.push(text, GameFont.YELLOW, 34, 1.2)


func _on_puzzle_solved(shard_total: int) -> void:
	hud.announcer.push("BULMACA ÇÖZÜLDÜ", GameFont.YELLOW, 52, 2.0)
	hud.announcer.push_runs([["ÖDÜL SANDIĞI AÇILDI", GameFont.WHITE]], 30, 2.2)
	if shard_total > 0:
		hud.announcer.push_runs([["YILDIZ KIRINTISI  ", Color(0.6, 0.85, 1.0)], [str(shard_total), GameFont.YELLOW]], 40, 2.6)


## Son Gölge yenilince oyun bitmez: boss odasında "ZİRVE" kapısı açılır (arkasında anı koridoru, `Finale`).
func _open_finale_door(room: Room) -> void:
	Finale.begin()
	finale_done = false
	var d := SideDoor.new()
	d.name = "FinaleEntry"
	d.label = "ZİRVE"
	d.accent = Color(1.0, 0.9, 0.55)
	d.position = Vector2(room.rect.size.x * 0.5, RoomLayouts.FLOOR_Y)
	d.set_meta("side_kind", "finale")
	room.add_child(d)
	d.used.connect(_on_side_door_used)
	hud.announcer.push("*Kulenin tepesinde bir kapı belirdi. Üstünde: ZİRVE.*", GameFont.WHITE, 30, 3.0)


## Test/bot: ZİRVE'yi atlayıp seçilen sonla zafere gider (gerçek akış: kapı, üç konuşma, KAPI).
func dev_finale(ending_name: String = "yen") -> void:
	Story.set_flag("fin_mira", true)
	Story.set_flag("fin_hand", true)
	Story.set_flag("ending", ending_name)
	_finale_exit()


## 12. (SON) FENER: Mira'yla konuşulup bir son seçilmeden yanmaz. Yanınca oyun biter (kapanış kartları).
func _on_final_lantern_used(_st: LanternStand) -> void:
	finale_done = true
	if player != null and is_instance_valid(player):
		player.input_locked = true


func _on_final_lantern_lit(st: LanternStand) -> void:
	hud.overlay.lanterns = FloorPlan.FLOOR_COUNT
	if is_instance_valid(st) and is_instance_valid(side_room):
		BurstFx.spawn(side_room, st.position + Vector2(0.0, -178.0), Color(1.0, 0.95, 0.75), 40, 600.0)
	hud.announcer.push_runs([["FENER ", GameFont.WHITE], ["%d / %d" % [FloorPlan.FLOOR_COUNT, FloorPlan.FLOOR_COUNT], GameFont.YELLOW], ["  YANDI", GameFont.WHITE]], 60, 2.6)
	_begin_victory()


## Test/bot kısayolu: (kapı denetimi dahil) son feneri atlayıp zafere gider.
func _finale_exit() -> void:
	var why := Finale.door_block_reason()
	if why != "":
		hud.announcer.push(why, GameFont.WHITE, 28, 2.4)
		return
	finale_done = true
	if player != null and is_instance_valid(player):
		player.input_locked = true
	Sfx.play("door_open", -4.0, 1.2)
	_begin_victory()


func _on_side_door_used(door: SideDoor) -> void:
	if _trans != Trans.NONE or _side_dir != "" or player == null or not is_instance_valid(player) or player.dead:
		return
	if not in_side_room:
		var cr := current_room()
		if cr == null:
			return
		var secret := str(door.get_meta("side_kind", "")) != ""
		if cr.kind != FloorPlan.Kind.LOBBY and not secret:
			return
		if secret and not cr.is_cleared():
			hud.announcer.push("*Kapı kıpırdamıyor. Önce şu gürültüyü kes.*", GameFont.WHITE, 28, 2.0)
			return
		_side_kind = str(door.get_meta("side_kind", "npc"))
		_side_door = door
	_side_dir = "out" if in_side_room else "in"
	_side_t = 0.0
	_side_switched = false
	player.input_locked = true
	Sfx.play("door_open", -4.0, 1.2)


func _tick_side_room(delta: float) -> void:
	if _side_dir == "":
		return
	_side_t += delta
	var k := clampf(_side_t / SIDE_FADE, 0.0, 1.0)
	if not _side_switched:
		hud.set_fade(k)
		if _side_t >= SIDE_FADE:
			_side_switch()
			_side_switched = true
			_side_t = 0.0
	else:
		hud.set_fade(1.0 - k)
		if _side_t >= SIDE_FADE:
			hud.set_fade(0.0)
			_side_dir = ""
			if player != null and is_instance_valid(player) and not won:
				player.input_locked = false


func _side_switch() -> void:
	if player == null or not is_instance_valid(player):
		return
	player.velocity = Vector2.ZERO
	if _side_dir == "in":
		var f := current_floor()
		var r := rng_for(current, "side_room")
		side_room = SideRoom.new()
		rooms_root.add_child(side_room)
		var side_npc := ""
		if _side_kind == "npc":
			side_npc = NpcTalk.pocket_npc(f)
		elif _side_kind == "talk" and is_instance_valid(_side_door):
			side_npc = str(_side_door.get_meta("side_npc", ""))
		side_room.build(SIDE_ROOM_X, f, side_npc, r, _side_kind)
		for ch in side_room.chests:
			ch.looted.connect(_on_chest_looted)
		if side_room.npc != null:
			side_room.npc.requested.connect(_on_npc_requested)
		for st in side_room.stations:
			st.requested.connect(_on_npc_requested)
		if side_room.final_lantern != null:
			side_room.final_lantern.gate = Finale.door_block_reason
			side_room.final_lantern.blocked.connect(func(why: String) -> void: hud.announcer.push(why, GameFont.WHITE, 28, 2.4))
			side_room.final_lantern.used.connect(_on_final_lantern_used)
			side_room.final_lantern.lit.connect(_on_final_lantern_lit)
		side_room.return_door.used.connect(_on_side_door_used)
		player.global_position = side_room.entry_pos()
		camera.set_bounds(side_room.camera_rect(), true)
		in_side_room = true
		if ambient != null:
			ambient.fade_to(AmbientLight.HOUSE if _side_kind == "finale" else AmbientLight.for_theme(FloorPlan.theme_index(side_room.floor_no)).lightened(0.1), true)
		if _side_kind == "npc":
			hud.announcer.push("ARA ODA", GameFont.YELLOW, 52, 1.4)
		elif _side_kind == "finale":
			hud.announcer.push("ZİRVE", GameFont.YELLOW, 60, 2.0)
			hud.announcer.push("*Koridorda üç şey seni bekliyor: bir bekleyen, bir iz, bir söz.*", GameFont.WHITE, 28, 2.6)
		elif _side_kind == "key":
			hud.announcer.push("Parkurun sonunda bir şey parlıyor.", GameFont.WHITE, 28, 2.4)
	else:
		var room := current_room()
		var door: Node2D = null
		if room != null:
			door = (_side_door if _side_kind != "npc" and is_instance_valid(_side_door) else room.get_node_or_null("SideDoor")) as Node2D
			player.global_position = door_exit_pos(room, door)
			camera.set_bounds(room.camera_rect(), true)
			_set_ambient(room, true)
			var next := rooms.get(current + 1) as Room
			if next != null and room.is_cleared():
				camera.extend_bounds(next.camera_rect())
		get_tree().call_group("coins", "queue_free")
		if is_instance_valid(side_room) and side_room.kind == "key" and side_room.key_taken and room != null and room.key_needed and not room.key_taken:
			room.give_key()
			hud.announcer.push("ANAHTAR ALINDI  kapı açıldı", GameFont.YELLOW, 36, 2.4)
		if is_instance_valid(side_room):
			side_room.queue_free()
		side_room = null
		in_side_room = false


## Ara odadan dönünce oyuncunun duracağı yer: kapının tam üstü, ayakları kapının zemin çizgisinin azıcık üstünde.
## (Eskiden y=600 sabitti; kabartmalı odada tepe 600'ün üstüne çıkınca oyuncu zeminin içine doğuyordu.)
func door_exit_pos(room: Room, door: Node2D) -> Vector2:
	var x := door.global_position.x if door != null else room.rect.position.x + 200.0
	var ground := door.global_position.y if door != null else room.global_position.y + room.ground_at(200.0)
	var half := 26.0
	if player != null and is_instance_valid(player):
		half = player.feet_y() - player.global_position.y
	return Vector2(x, ground - half - 6.0)


func _on_shop_requested(stand: ShopStand) -> void:
	if player == null or not is_instance_valid(player) or player.dead or _trans != Trans.NONE:
		return
	hud.shop_menu.open_shop(player, stand.stock, stand)


# ---------------------------------------------------------------- Gölge ödülü

## Gölge yenildi (son kat hariç): odanın ortasında iki sunak yükselir. Biri alınınca diğeri Gölge'ye gider ve kat geçidi açılır.
## Sunaklardaki çift yalnız (tohum, oda no)'ya ve sahip olunan eşyalara bağlıdır: aynı koşu = aynı ödül.
func _setup_reward(room: Room) -> void:
	if room.reward != null or player == null or not is_instance_valid(player):
		return
	var owned: Array = player.inventory.owned_ids() if player.inventory != null else []
	reward_choice = RewardChoice.generate(rng_for(room.index, "reward"), FloorPlan.tier_of(room.floor_no), owned, GameState.umbra_ids())
	if reward_choice.size() == 0:
		_after_reward(room)  # eşya havuzu boş (olmaz): geçit kilitli kalmasın
		return
	reward_choice.taken.connect(_on_reward_taken.bind(room))
	var stand := RewardStand.new()
	stand.name = "RewardStand"
	stand.accent = room.palette["accent"]
	stand.position = Vector2(room.rect.size.x * 0.5, RoomLayouts.FLOOR_Y)
	room.add_child(stand)
	stand.set_choice(reward_choice)
	room.reward = stand
	stand.picked.connect(_on_reward_picked)


func _on_reward_picked(_stand: RewardStand, index: int) -> void:
	if player == null or not is_instance_valid(player) or player.dead or _trans != Trans.NONE:
		return
	var why := take_reward(index)
	if why != "":
		hud.announcer.push(why, GameFont.WHITE, 30, 1.6)


## Ödülden `index`. eşyayı alır (menüyle aynı yol; testler ve geliştirme için). Başarılıysa "", değilse neden.
func take_reward(index: int) -> String:
	if reward_choice == null:
		return "ÖDÜL YOK"
	return reward_choice.take(player, index)


## Eşya alındı: kat geçidi açılır, ne olduğu duyurulur, koşu bir sonraki katın başına kaydedilir.
func _on_reward_taken(item: ItemData, left: Array, room: Room) -> void:
	if is_instance_valid(room):
		_after_reward(room)
	hud.announcer.push_runs([["ALINDI  ", GameFont.WHITE], [item.upper_name(), item.color()]], 40, 2.0)
	if is_instance_valid(room):
		_save_floor_checkpoint(room.floor_no + 1)


## Ödül seçildi (ya da yok): hikâye kipinde sıra fenerde, değilse kat geçidi hemen açılır ve kat sonu olayı başlar.
func _after_reward(room: Room) -> void:
	if room.lantern != null and is_instance_valid(room.lantern):
		room.lantern.make_ready()
		hud.announcer.push_runs([["FENERİ YAK", GameFont.YELLOW]], 40, 2.6)
		return
	room.release_exit()
	if floors_enabled:
		start_end_event(room)


# ---------------------------------------------------------------- fener

## Hikâye kipinde (kat sistemiyle) her katın sonunda bir fener yakılır; testlerin kısa koşuları fener istemez.
func lantern_mode() -> bool:
	return story_enabled and floors_enabled


## Yanan fener sayısı: biten katlar + (şu anki katın feneri yanıksa) 1.
func lanterns_lit(room: Room = null) -> int:
	var r := room if room != null else current_room()
	if r == null or not floors_enabled:
		return 0
	var n := r.floor_no - 1
	if r.lantern != null and is_instance_valid(r.lantern) and r.lantern.is_lit():
		n += 1
	if won and FloorPlan.is_final_floor(r.floor_no):
		n = FloorPlan.FLOOR_COUNT
	return clampi(n, 0, FloorPlan.FLOOR_COUNT)


func _setup_lantern(room: Room) -> void:
	var st := LanternStand.new()
	st.name = "Lantern"
	st.number = room.floor_no
	if EnemyRoster.lit_name(room.floor_no) != "":
		st.caption = "%s FENERİ" % EnemyRoster.lit_name(room.floor_no)
	st.accent = room.palette["accent"]
	st.position = Vector2(float(room.layout.get("lantern_x", room.rect.size.x - 420.0)), RoomLayouts.FLOOR_Y)
	room.add_child(st)
	room.lantern = st
	st.used.connect(_on_lantern_used.bind(room))
	st.lit.connect(_on_lantern_lit.bind(room))


func _on_lantern_used(st: LanternStand, room: Room) -> void:
	if is_instance_valid(st) and is_instance_valid(room):
		BurstFx.spawn(room, st.position + Vector2(0.0, -178.0), Color(1.0, 0.82, 0.4), 26, 460.0)


func _on_lantern_lit(st: LanternStand, room: Room) -> void:
	if not is_instance_valid(room):
		return
	var n := lanterns_lit(room)
	hud.overlay.lanterns = n
	hud.announcer.push_runs([["FENER ", GameFont.WHITE], ["%d / %d" % [n, FloorPlan.FLOOR_COUNT], GameFont.YELLOW], ["  YANDI", GameFont.WHITE]], 52, 2.4)
	var zname := EnemyRoster.lit_name(room.floor_no)
	if zname != "":
		hud.announcer.push("%s FENERİ" % zname, GameFont.YELLOW, 30, 2.6)
	if is_instance_valid(st):
		BurstFx.spawn(room, st.position + Vector2(0.0, -178.0), Color(1.0, 0.9, 0.6), 30, 520.0)
	room.release_exit()
	if floors_enabled:
		start_end_event(room)


## Test/bot: bu katın fenerini yakar (hazırsa). Tören başladıysa true.
func dev_light_lantern() -> bool:
	var r := current_room()
	if r == null or r.lantern == null or not is_instance_valid(r.lantern):
		return false
	r.lantern.make_ready()
	return r.lantern.ignite()


## Katın sonu olayı (StoryFloors.end_event): su baskını, altın yağmuru, taş yağışı ya da ışıkların sönmesi. Bir kez; başlarsa true.
func start_end_event(room: Room) -> bool:
	if room == null or not is_instance_valid(room):
		return false
	var kind := StoryFloors.end_event(room.floor_no)
	match kind:
		"flood":
			if room.get_node_or_null("Flood") != null:
				return false
			var fl := FloodEvent.new()
			fl.name = "Flood"
			room.add_child(fl)
			fl.start(room, run_seed + room.floor_no * 131)
			fl.milestone.connect(_on_flood_milestone)
			hud.announcer.push(StoryFloors.FLOOD_START, GameFont.YELLOW, 40, 3.0)
		"gold_rain":
			if room.get_node_or_null("GoldRain") != null:
				return false
			var gr := GoldRainEvent.new()
			gr.name = "GoldRain"
			room.add_child(gr)
			gr.start(room)
			hud.announcer.push("ALTIN YAĞIYOR!  Topla.", GameFont.YELLOW, 40, 2.4)
			_later(6.5, "*Muhasebe bu yağmurdan haberdar değil.*")
		"rockfall":
			if room.get_node_or_null("Rockfall") != null:
				return false
			var rf := RockfallEvent.new()
			rf.name = "Rockfall"
			room.add_child(rf)
			rf.start(room)
			hud.announcer.push("TAVAN ÇATLIYOR!  Kırmızı işaretten kaç.", GameFont.YELLOW, 38, 3.0)
			_later(17.0, "*Sarsıntı bitti. Tavan 'özür' dedi.*")
		"wind":
			if room.get_node_or_null("Wind") != null:
				return false
			var wd := WindEvent.new()
			wd.name = "Wind"
			room.add_child(wd)
			wd.start(room)
			hud.announcer.push("RÜZGÂR!  Çizgilerin yönüne dikkat.", GameFont.YELLOW, 38, 3.0)
			_later(20.0, "*Rüzgâr dindi. Saçların hâlâ umursamıyor.*")
		"blackout":
			if get_node_or_null("Blackout") != null:
				return false
			var bo := BlackoutEvent.new()
			bo.name = "Blackout"
			add_child(bo)
			bo.start(room)
			hud.announcer.push("IŞIKLAR GİTTİ.  Karanlıkta bir şey parlıyor olabilir.", GameFont.YELLOW, 34, 3.0)
			bo.finished.connect(func() -> void:
				if is_instance_valid(hud):
					hud.announcer.push("*Işıklar geri geldi. Karanlıkta biri 'ben buradayım' demiş gibiydi.*", GameFont.WHITE, 28, 2.4))
		_:
			return false
	return true


## Tırmanış ilerledikçe kısa satırlar (StoryFloors.FLOOD_LINES).
func _on_flood_milestone(index: int) -> void:
	if hud == null or won or index < 0 or index >= StoryFloors.FLOOD_LINES.size():
		return
	hud.announcer.push(str(StoryFloors.FLOOD_LINES[index]), GameFont.WHITE, 28, 2.6)


## `sec` saniye sonra duyuru satırı (olay bitiş esprileri).
func _later(sec: float, text: String) -> void:
	get_tree().create_timer(sec).timeout.connect(func() -> void:
		if is_instance_valid(hud) and not won:
			hud.announcer.push(text, GameFont.WHITE, 28, 2.4))


## Gölge ödülü alınınca koşu bir sonraki katın başlangıcına kaydedilir: oyundan çıkıp dönersen Gölge'yi yeniden yenmen gerekmez.
func _save_floor_checkpoint(next_floor: int) -> bool:
	var slot := GameState.slot
	if slot == null or GameState.mode != GameMode.Kind.NORMAL or player == null or player.dead or won:
		return false
	var d := snapshot()
	d["floor"] = clampi(next_floor, 1, FloorPlan.FLOOR_COUNT)
	d["room"] = 0
	d.erase("shop")
	slot.set_run(GameMode.Kind.NORMAL, d)
	slot.touch()
	return SaveStore.save_slot(slot)


# ---------------------------------------------------------------- akış

func _process(delta: float) -> void:
	_tick_transition(delta)
	_tick_slime_drop(delta)
	_tick_side_room(delta)
	_tick_victory(delta)
	if player == null or not is_instance_valid(player) or player.dead:
		return
	if not victory_shown:
		stats["time"] = float(stats["time"]) + delta
		if GameState.slot != null:
			GameState.slot.playtime += delta
	var room := current_room()
	var next := rooms.get(current + 1) as Room
	if _trans == Trans.NONE and room != null and next != null and room.is_cleared() and player.global_position.x > next.rect.position.x + ENTER_DEPTH:
		_enter_room(current + 1)


## Baştan başla (R). Koşu sürerken basılırsa terk edilmiş sayılır: sayaçlara işlenir, yarım koşu silinir.
func restart() -> void:
	if player != null and is_instance_valid(player) and not player.dead:
		_finish_run(false)
	Hitstop.reset()
	TimeStop.reset()
	get_tree().reload_current_scene()


func _on_wave_started(wave_number: int, wave_total: int) -> void:
	var room := current_room()
	if room == null:
		return
	_set_hud_room(room, wave_number, wave_total, false)
	if wave_number >= 2:
		hud.announcer.push_runs([["DALGA ", GameFont.WHITE], [str(wave_number), GameFont.YELLOW]], 44, 1.1)
	if room.kind == FloorPlan.Kind.BOSS:
		_announce_boss_ability(FloorPlan.tier_of(room.floor_no))
	else:
		_announce_new_enemies(room.waves[wave_number - 1])


## Gölge'nin bu kattaki YENİ yeteneği duyurulur ("YENİ YETENEK  DUVAR TIRMANIŞI"); son katta "GERÇEK DÖVÜŞ".
func _announce_boss_ability(floor_no: int) -> void:
	if floor_no >= FloorPlan.TIER_COUNT:
		hud.announcer.push("GERÇEK DÖVÜŞ", Color(1.0, 0.4, 0.4), 60, 2.6)
	else:
		hud.announcer.push_runs([["YENİ YETENEK  ", GameFont.WHITE], [UmbraKit.ability_name(floor_no), GameFont.YELLOW]], 42, 2.4)


## Koşuda ilk kez karşılaşılan düşman türü duyurulur ("YENİ DÜŞMAN  SCORPIUS").
## İlk odanın düşmanları (Taurus, Sagitta) tanıdık sayılır: onlar için duyuru çıkmaz.
func _announce_new_enemies(wave: Array) -> void:
	for scene in wave:
		var key := (scene as PackedScene).resource_path
		if seen_enemies.has(key):
			continue
		seen_enemies[key] = true
		hud.announcer.push_runs([["YENİ DÜŞMAN  ", GameFont.WHITE], [enemy_title(scene), GameFont.YELLOW]], 46, 1.7)
		var hint := str(ENEMY_HINTS.get(key.get_file().get_basename(), ""))
		if hint != "":
			hud.announcer.push(hint, GameFont.WHITE, 26, 2.0)


## Odanın son düşmanı düşünce: kısa yavaş çekim, kamera yakınlaşması ve ses (başsız çalışmada yavaş çekim yok).
func _clear_flourish(scale: float, seconds: float) -> void:
	Hitstop.slowmo(scale, seconds)
	EventBus.camera_punch.emit(0.045)
	Sfx.play("slowmo", -8.0)


func _on_room_cleared(room: Room) -> void:
	var next := rooms.get(room.index + 1) as Room
	if next != null:
		camera.extend_bounds(next.camera_rect())
	if floors_enabled and room.kind == FloorPlan.Kind.LOBBY:
		_set_hud_room(room, 1, 1, true)
		EventBus.room_cleared.emit(room.index)
		return
	stats["rooms_cleared"] = int(stats["rooms_cleared"]) + 1
	_set_hud_room(room, maxi(room.waves.size(), 1), maxi(room.waves.size(), 1), true)
	if room.kind == FloorPlan.Kind.BOSS:
		if FloorPlan.is_final_floor(room.floor_no):
			hud.announcer.push("GÖLGE YENİLDİ", GameFont.YELLOW, 64, 2.2)
			if story_enabled and floors_enabled:
				_open_finale_door(room)
			else:
				_begin_victory()
		else:
			_clear_flourish(0.3, 0.6)
			hud.announcer.push_runs([["GÖLGE YENİLDİ", GameFont.YELLOW]], 58, 2.2)
			hud.announcer.push_runs([["SUNAKTAN BİR EŞYA SEÇ", GameFont.WHITE]], 32, 2.6)
			_setup_reward(room)
			_umbra_after_talk(room)
	elif room.puzzle != null:
		if room.puzzle_assisted:
			hud.announcer.push("KİLİT AÇILDI", GameFont.YELLOW, 52, 1.8)
	else:
		_clear_flourish(0.35, 0.45)
		hud.announcer.push("ODA TEMİZ", GameFont.YELLOW, 58, 1.8)
		if room.key_needed and not room.key_taken:
			hud.announcer.push("Kapı kilitli. Odada yazısız garip bir kapı var...", GameFont.WHITE, 28, 3.0)
	EventBus.room_cleared.emit(room.index)


func _on_enemy_died(_enemy: Node) -> void:
	stats["kills"] = int(stats["kills"]) + 1


func _on_combo_ended(hits: int, parries: int, _damage: int) -> void:
	stats["best_combo"] = maxi(int(stats["best_combo"]), hits + parries)


func _on_player_died() -> void:
	hud.set_summary(stats)
	if story_enabled and floors_enabled:
		hud.overlay.whisper = NpcTalk.death_whisper(NpcTalk.deaths() + 1)
	_finish_run(true)


# ---------------------------------------------------------------- kat geçişi

func is_transitioning() -> bool:
	return _trans != Trans.NONE or _side_dir != ""


## Kat geçidi kullanıldı: ekran kararır, yeni katın lobisi kurulur, "KAT n" kartı çıkar, ekran açılır.
## Başlatılamazsa (zaten geçişte, ölü, son kat) false.
func descend() -> bool:
	if _trans != Trans.NONE or player == null or not is_instance_valid(player) or player.dead:
		return false
	if FloorPlan.is_final_floor(current_floor()):
		return false
	var room := current_room()
	if room == null or room.floor_exit == null:
		return false  # yalnız kat geçidi olan odadan inilir
	_trans = Trans.OUT
	_trans_t = 0.0
	player.input_locked = true
	player.play_oneshot("ascend", FADE_OUT_TIME)
	return true


func _on_floor_exit_used(_floor_exit: FloorExit) -> void:
	descend()


func _tick_transition(delta: float) -> void:
	if _trans == Trans.NONE:
		return
	_trans_t += delta
	match _trans:
		Trans.OUT:
			hud.set_fade(clampf(_trans_t / FADE_OUT_TIME, 0.0, 1.0))
			if _trans_t >= FADE_OUT_TIME:
				_go_next_floor()
				_trans = Trans.HOLD
				_trans_t = 0.0
		Trans.HOLD:
			hud.set_card("KAT %d" % current_floor(), StoryFloors.floor_title(current_floor()) if floors_enabled else "", clampf(_trans_t / 0.3, 0.0, 1.0))
			if _trans_t >= CARD_TIME:
				_trans = Trans.IN
				_trans_t = 0.0
				if _drop_pending:
					_begin_slime_drop()
				elif player != null and is_instance_valid(player):
					player.play_oneshot("appear", 0.6)
		Trans.IN:
			hud.set_fade(1.0 - clampf(_trans_t / FADE_IN_TIME, 0.0, 1.0))
			hud.set_card("KAT %d" % current_floor(), StoryFloors.floor_title(current_floor()) if floors_enabled else "", 1.0 - clampf(_trans_t / (FADE_IN_TIME * 0.5), 0.0, 1.0))
			if _trans_t >= FADE_IN_TIME:
				hud.set_fade(0.0)
				hud.set_card("", "", 0.0)
				_trans = Trans.NONE
				if _pending_arrival != "":
					hud.announcer.push(_pending_arrival, GameFont.WHITE, 30, 2.4)
					_pending_arrival = ""
				if player != null and is_instance_valid(player) and not won:
					player.input_locked = false


## Eski katı siler, bir sonraki katın lobisini kurar ve oyuncuyu oraya koyar (kararmanın altında; geliştirme kısayolu da kullanır).
func _go_next_floor() -> void:
	var f := mini(current_floor() + 1, FloorPlan.FLOOR_COUNT)
	for k in rooms.keys():
		var old: Room = rooms[k]
		if is_instance_valid(old):
			old.queue_free()
	rooms.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.queue_free()
	get_tree().call_group("projectiles", "queue_free")
	shop_stock = null
	reward_choice = null
	var index := FloorPlan.index_of(f, 0)
	var room := _build_room(index)
	player.global_position = Vector2(room.rect.position.x + START_OFFSET, 600.0)
	player.velocity = Vector2.ZERO
	# Çukurdan inilen katlarda (slime): oyuncu tavandaki delikten, slime'ın tam üstüne düşer. Kararma bitene kadar dondurulur.
	var dropping := _trans == Trans.OUT and floors_enabled and StoryFloors.has_slime(f)
	if dropping:
		room.extra_top = DROP_TOP
		room.set_roof_open(true)
		player.global_position = Vector2(room.rect.position.x + EVENT_X, -DROP_FROM)
		player.process_mode = Node.PROCESS_MODE_DISABLED
	_drop_pending = dropping
	_drop_active = false
	_enter_room(index, true, false)


## Kararma bitti: dondurulmuş oyuncu serbest kalır ve tavandaki delikten Slime'a doğru düşmeye başlar.
func _begin_slime_drop() -> void:
	_drop_pending = false
	var room := current_room()
	_slime = room.get_node_or_null("Slime") as Prop if room != null else null
	if player != null and is_instance_valid(player):
		player.process_mode = Node.PROCESS_MODE_INHERIT
		player.velocity = Vector2.ZERO
	_drop_active = true
	_drop_bounced = false
	_drop_t = 0.0


## Düşüş sürerken: ayaklar slime'ın tepesine inince bir kez zıplatır (slime ezilir); yere inince tavanı kapatır, kamerayı eski haline getirir.
func _tick_slime_drop(delta: float) -> void:
	if not _drop_active:
		return
	var room := current_room()
	if player == null or not is_instance_valid(player) or room == null:
		_drop_active = false
		return
	_drop_t += delta
	if not _drop_bounced and _slime != null and is_instance_valid(_slime):
		var top := _slime.global_position.y - 44.0
		var dx := absf(player.global_position.x - _slime.global_position.x)
		if player.velocity.y > 120.0 and player.feet_y() >= top - 4.0 and dx < 110.0:
			_drop_bounced = true
			player.velocity.y = -SLIME_BOUNCE
			_slime.squash()
			Sfx.play("spawn", -3.0, 0.7)
			EventBus.screen_shake.emit(6.0, 0.25)
	var landed := _drop_bounced and player.is_on_floor() and _drop_t > 0.3
	if landed or _drop_t > 6.0:
		_end_slime_drop(room)


func _end_slime_drop(room: Room) -> void:
	_drop_active = false
	if room != null and is_instance_valid(room):
		room.extra_top = 0.0
		room.set_roof_open(false)
		camera.set_bounds(room.camera_rect(), false)


## Geliştirici kısayolu (F7): bir sonraki katın lobisine kararma olmadan geç.
func dev_next_floor() -> bool:
	if _trans != Trans.NONE or not floors_enabled or FloorPlan.is_final_floor(current_floor()):
		return false
	_go_next_floor()
	return true


# ---------------------------------------------------------------- zafer

func _begin_victory() -> void:
	if won:
		return
	won = true
	_victory_t = 0.0
	_finish_run(false, true)
	run_won.emit()


func _tick_victory(delta: float) -> void:
	if _victory_t < 0.0:
		return
	_victory_t += delta
	if _victory_t >= VICTORY_DELAY:
		_victory_t = -1.0
		show_victory()


## Gölge yenilince kısa bir konuşma açılır (ödül sunakları yine de hazırdır).
func _umbra_after_talk(room: Room) -> void:
	if not story_enabled or hud == null or FloorPlan.is_final_floor(room.floor_no):
		return
	var f := room.floor_no  # bekleme sırasında oda silinebilir (kat geçildi); önce numarayı al
	await get_tree().create_timer(1.8).timeout
	if player == null or not is_instance_valid(player) or player.dead or ItemView.active_menu != null or current_floor() != f:
		return
	hud.dialogue_menu.talk(player, NpcTalk.umbra_after(f), "Umbra")


## Zafer ekranını açar (gecikme beklenmeden de çağrılabilir: testler). Önce final konuşması: son seçilir.
func show_victory() -> void:
	if victory_shown:
		return
	victory_shown = true
	if story_enabled and not finale_done and player != null and is_instance_valid(player) and not player.dead and hud.dialogue_menu.talk(player, NpcTalk.ending_dialogue(int(Story.get_flag("shards", 0))), "Umbra"):
		hud.dialogue_menu.closed.connect(_show_victory_screen, CONNECT_ONE_SHOT)
		return
	_show_victory_screen()


func _show_victory_screen() -> void:
	hud.set_summary(stats)
	hud.set_victory(stats, str(Story.get_flag("ending", "")) if story_enabled else "", int(Story.get_flag("shards", 0)) if story_enabled else -1)
	if player != null and is_instance_valid(player):
		player.input_locked = true


# ---------------------------------------------------------------- kayıt

## Kayıt sürümü: 2 = katlı yapı. Sürümsüz ya da 1 (eski) kayıtlar tek sonsuz şeritteydi (`floors_enabled = false` koşular da 1 yazar).
const SAVE_VERSION := 2

## Koşunun anlık görüntüsü (kayıt için). Konum: odanın başı; devam edince oda baştan başlar.
func snapshot() -> Dictionary:
	var seen: Array = []
	for key in seen_enemies:
		seen.append(String(key).get_file().get_basename())
	var loc := current_loc()
	var d := {"v": SAVE_VERSION if floors_enabled else 1, "seed": run_seed, "floor": int(loc["floor"]), "room": int(loc["slot"]), "wave": 0, "seen": seen}
	d["chests"] = Chest.opened_ids.keys()
	d["player"] = RunSnapshot.capture_player(player)
	d.merge(RunSnapshot.capture_umbra())
	d["stats"] = RunSnapshot.capture_stats(stats)
	var room := current_room()
	if room != null and room.kind == FloorPlan.Kind.LOBBY and shop_stock != null:
		d["shop"] = shop_stock.to_array()
	return d


## Kayıt slotu açıksa (menüden başlandıysa) koşuyu yazar. Slot yoksa (test/geliştirme) hiçbir şey yapmaz.
func save_checkpoint() -> bool:
	var slot := GameState.slot
	if slot == null or GameState.mode != GameMode.Kind.NORMAL or player == null or player.dead or won:
		return false
	slot.set_run(GameMode.Kind.NORMAL, snapshot())
	slot.touch()
	return SaveStore.save_slot(slot)


## Kayıtlı koşunun başlayacağı oda numarası. Eski (sürümsüz) kayıt tek şeritteydi: aynı ilerleme için uygun katın lobisine alınır.
func _restore_start(data: Dictionary) -> int:
	var r := maxi(SaveSlot._int(data.get("room", 0)), 0)
	if not floors_enabled:
		return r
	if SaveSlot._int(data.get("v", 1), 1) < SAVE_VERSION:
		var guessed := clampi(r / FloorPlan.COMBAT_ROOMS + 1, 1, FloorPlan.FLOOR_COUNT)
		return FloorPlan.index_of(guessed, 0)
	var f := clampi(SaveSlot._int(data.get("floor", 1), 1), 1, FloorPlan.FLOOR_COUNT)
	return FloorPlan.index_of(f, r)


## Kayıttaki durumu oyuncuya, Umbra'ya, istatistiklere ve dükkâna işler.
func _apply_restore(start: int) -> void:
	var pl: Variant = restore.get("player")
	if pl is Dictionary:
		RunSnapshot.apply_player(player, pl as Dictionary)
	RunSnapshot.apply_umbra(restore)
	var st: Variant = restore.get("stats")
	if st is Dictionary:
		RunSnapshot.apply_stats(stats, st as Dictionary)
	var seen: Variant = restore.get("seen", [])
	if seen is Array:
		for n in seen:
			var path := "res://actors/enemies/%s.tscn" % str(n)
			if ResourceLoader.exists(path):
				seen_enemies[path] = true
	var shop: Variant = restore.get("shop")
	if shop is Array and SaveSlot._int(restore.get("v", 1), 1) >= SAVE_VERSION:
		_restored_shop = ShopStock.from_array(shop)
	if start > 0:
		var room := rooms[start] as Room
		player.global_position = Vector2(room.rect.position.x + START_OFFSET, 600.0)


## Koşu bitti (öldün, terk ettin ya da kazandın): rekorlar işlenir, yarım koşu silinir, slot yazılır. Bir koşu bir kez sayılır.
func _finish_run(died: bool, victory: bool = false) -> void:
	var slot := GameState.slot
	if slot == null or GameState.mode != GameMode.Kind.NORMAL or _run_finished:
		return
	_run_finished = true
	var loc := current_loc()
	slot.record_run(GameMode.Kind.NORMAL, {
		"kills": int(stats["kills"]), "best_combo": int(stats["best_combo"]), "floor": int(loc["floor"]), "room": int(loc["slot"]),
	}, died, victory)
	slot.touch()
	SaveStore.save_slot(slot)


## Ana menüye döner (duraklatma menüsü ve ölüm ekranı). Yarım koşu son oda başlangıcında kalır; süre yazılır.
func return_to_menu() -> void:
	_save_slot_time()
	SceneRouter.go_menu(get_tree())


## Oyundan çıkar (süre yazılır).
func quit_game() -> void:
	_save_slot_time()
	SceneRouter.quit(get_tree())


## Kayıt slotu açıksa oynama süresini ve son oynama tarihini yazar (yarım koşuya dokunmaz).
func _save_slot_time() -> void:
	var slot := GameState.slot
	if slot != null:
		slot.touch()
		SaveStore.save_slot(slot)


## Geliştirici kısayolları: F (ya da F6) = odadaki tüm düşmanları öldür, kalan dalgaları iptal et ve odayı temizle, F7 = bir sonraki kata geç (akışı hızlı denemek için).
## (F4 = deneme/god modu, F5 = eşya menüsü.) Ölüm ve zafer ekranında M = ana menü.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_F6 or (key.physical_keycode == KEY_F and ItemView.active_menu == null):
		skip_room()
	elif key.physical_keycode == KEY_F7:
		dev_next_floor()
	elif key.physical_keycode == KEY_E and victory_shown and hud != null and hud.overlay.epilogue_active():
		hud.overlay.skip_epilogue()
	elif key.physical_keycode == KEY_M and player != null and is_instance_valid(player) and (player.dead or victory_shown):
		return_to_menu()


## Demo: seçilen yaratığı oyuncunun önüne çağırır (kısa doğuş işaretiyle).
func spawn_demo_enemy(scene_path: String) -> bool:
	if player == null or not is_instance_valid(player) or not ResourceLoader.exists(scene_path):
		return false
	var room := current_room()
	var scene := load(scene_path) as PackedScene
	if scene == null:
		return false
	var dir := float(player.facing) if "facing" in player else 1.0
	var lo := 80.0
	var hi := 3000.0
	if in_side_room and side_room != null:
		lo = side_room.rect.position.x + 120.0
		hi = side_room.rect.end.x - 120.0
	elif room != null:
		lo = room.rect.position.x + 120.0
		hi = room.rect.end.x - 120.0
	var x := clampf(player.global_position.x + dir * 340.0, lo, maxf(hi, lo))
	var host: Node = room if room != null else self
	var m := SpawnMarker.spawn(host, Vector2(x, room.ground_at(x - room.rect.position.x) if room != null else RoomLayouts.FLOOR_Y), scene, enemies_root, 0.6)
	if room != null:
		m.tuning = room.tuning
	if scene_path.ends_with("umbra.tscn"):
		m.meta = {"floor": FloorPlan.tier_of(current_floor())}
	return true


## Demo: odadaki bütün düşmanları öldürür; oda henüz temizlenmediyse temizler.
func demo_clear_room() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		var a := e as ActorBase
		if a != null and not a.dead:
			a.die()
	var room := current_room()
	if room != null and not in_side_room and not room.is_cleared():
		room.force_clear()


## Odayı hemen temizler (geliştirici kısayolu ve testler için).
func skip_room() -> void:
	var room := current_room()
	if room == null or room.is_cleared():
		return
	room.abort_waves()
	for e in get_tree().get_nodes_in_group("enemies"):
		var a := e as ActorBase
		if a != null and not a.dead:
			a.die()
	room.force_clear()
