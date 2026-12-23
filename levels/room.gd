class_name Room
extends Node2D
## Tek bir oda: SAVAŞ odası, LOBİ (düşman yok, dükkân) ya da GÖLGE odası (patron). Kodla kurulur (zemin, tavan, duvarlar,
## platformlar, arka plan, sağ kapı). Oda dünyada soldan sağa dizilir: bir odanın sağ kapısı sonraki odanın sol sınırıdır.
## Katın son odasında sağ kapı hiç açılmaz; onun yerine KAT GEÇİDİ (FloorExit) vardır.
##
## Akış:  PENDING (oyuncu girmedi) -> ACTIVE (dalgalar sırayla doğar) -> CLEARED (kapı / kat geçidi açılır).
## Düşmanlar doğmadan önce SpawnMarker (ışık sütunu) çıkar. Son dalga bitince kapı açılır. Lobi girişte hemen CLEARED olur.

enum State { PENDING, ACTIVE, CLEARED }

signal wave_started(wave_number: int, wave_total: int)
signal cleared(room: Room)

const ROOMS_PER_PALETTE := 3
## Doğma noktaları oyuncudan en az bu kadar uzakta seçilir (yeterince nokta varsa).
const MIN_SPAWN_DISTANCE := 380.0
## Aynı dalgadaki iki düşman birbirinin dibinde doğmaz: noktalar arasında en az bu kadar aralık aranır (yetmezse kalan en uzaklar).
const MIN_SPAWN_GAP := 170.0
## Oyuncunun daha az düşman doğan yanındaki noktaya verilen puan: düşmanlar iki yandan gelsin, tek sürü olmasın.
const SPAWN_SIDE_BONUS := 140.0
## Dalgadaki düşmanlar bu aralıkla sırayla belirir (hepsi aynı anda çıkıp tek sıra halinde koşmasın).
const SPAWN_STAGGER := 0.22
## Yedek doğma noktaları (dalga nokta sayısından kalabalıksa) oda uçlarına bu kadar yaklaşmaz.
const SPARE_MARGIN_LEFT := 260.0
const SPARE_MARGIN_RIGHT := 360.0
const NEXT_WAVE_DELAY := 1.0
## Gölge'nin doğuş süresi (uzun, gösterişli).
const BOSS_SPAWN_DELAY := 1.4
const CLEAR_DELAY := 0.5
const SPAWN_DELAY := 0.55
const WALL_THICKNESS := 80.0
## Kat geçidi sağ uçtan bu kadar içeride durur.
const EXIT_MARGIN := 170.0

## Her 3 odada bir renk teması değişir (kapıdan geçerken fark edilir).
const PALETTES := [
	{
		"wall": Color(0.075, 0.063, 0.094), "pillar": Color(0.095, 0.082, 0.118), "floor": Color(0.16, 0.135, 0.19),
		"edge": Color(0.95, 0.78, 0.3, 0.8), "platform": Color(0.22, 0.19, 0.27), "accent": Color(0.95, 0.78, 0.3),
	},
	{
		"wall": Color(0.05, 0.08, 0.09), "pillar": Color(0.07, 0.11, 0.12), "floor": Color(0.11, 0.17, 0.18),
		"edge": Color(0.35, 0.85, 0.8, 0.8), "platform": Color(0.14, 0.24, 0.25), "accent": Color(0.4, 0.9, 0.85),
	},
	{
		"wall": Color(0.095, 0.05, 0.06), "pillar": Color(0.125, 0.07, 0.08), "floor": Color(0.19, 0.11, 0.12),
		"edge": Color(0.95, 0.42, 0.35, 0.8), "platform": Color(0.27, 0.16, 0.17), "accent": Color(1.0, 0.5, 0.38),
	},
	{
		"wall": Color(0.055, 0.06, 0.115), "pillar": Color(0.075, 0.085, 0.15), "floor": Color(0.12, 0.13, 0.22),
		"edge": Color(0.55, 0.6, 1.0, 0.8), "platform": Color(0.17, 0.19, 0.32), "accent": Color(0.62, 0.68, 1.0),
	},
	# Tutulma (son katlar): simsiyah, beyaz-altın ışık.
	{
		"wall": Color(0.025, 0.025, 0.035), "pillar": Color(0.05, 0.05, 0.068), "floor": Color(0.09, 0.09, 0.105),
		"edge": Color(1.0, 0.94, 0.72, 0.85), "platform": Color(0.13, 0.13, 0.16), "accent": Color(1.0, 0.93, 0.7),
	},
]

## Lobi: sıcak, loş, güvenli.
const LOBBY_PALETTE := {
	"wall": Color(0.085, 0.062, 0.058), "pillar": Color(0.115, 0.085, 0.07), "floor": Color(0.2, 0.15, 0.115),
	"edge": Color(1.0, 0.72, 0.35, 0.8), "platform": Color(0.27, 0.2, 0.15), "accent": Color(1.0, 0.76, 0.38),
}
## Kat kat kayan ton: aynı temadaki katlar birbirinden hafifçe ayrılsın.
const HUE_STEP := 0.022

var index := 0
var layout_id := ""
var layout: Dictionary = {}
## Odanın türü (FloorPlan.Kind): savaş, lobi, Gölge. Kat/sıra/tema koşu denetleyicisinden gelir.
var kind: FloorPlan.Kind = FloorPlan.Kind.COMBAT
var floor_no := 1
var slot := 0
var theme_id := ""
## Katın son odası: sağ kapı kalıcı duvardır, kat geçidi vardır.
var has_exit := false
var floor_exit: FloorExit = null
## Lobideki dükkân tezgâhı (yoksa null).
var shop: ShopStand = null
## Gölge odasında, Gölge yenilince çıkan ödül sunakları (yoksa null).
var reward: RewardStand = null
## Gölge odasında bekleyen fener (hikâye kipinde; yoksa null). Ödül seçilince hazır olur, yakılınca kat geçidi açılır.
var lantern: LanternStand = null
## true iken oda temizlense de kat geçidi AÇILMAZ (ödül seçilene kadar). `release_exit()` açar.
var hold_exit := false
## Tavan çarpışması (kule olayında ve düşüş girişinde kapatılır; bkz. `set_roof_open`).
var roof_shape: CollisionShape2D = null
## Kameranın tavanın ÜSTÜNDE görebileceği ek yükseklik (taşkın kulesi).
var extra_top := 0.0
## Odanın DÜNYA dikdörtgeni (x, 0, genişlik, 720).
var rect := Rect2()
var state: State = State.PENDING
## Sağ kapı (sonraki odaya geçiş).
## Anahtar odası: oda temizlense de kapı `give_key()` gelene kadar kilitli kalır.
var key_needed := false
var key_taken := false
var door: Door
var palette: Dictionary = {}
## Her dalga: PackedScene dizisi.
var waves: Array = []
var wave_number := 0

## Bu odada doğan düşmanların zorluk/tur ayarı (null = ayarsız).
var tuning: EnemyTuning = null
## Dalga başına ayar (kat 1 öğretici dersleri: tempo, yalnız altın/kırmızı). Boşsa ya da eksikse `tuning` geçerlidir.
var wave_tunings: Array = []
## Doğan düşmanlara `set_meta` ile verilecek bilgiler (Gölge odasında {"floor": kat}).
var spawn_meta: Dictionary = {}

## Bulmaca odasıysa mantığı ve kilitli ödül sandığı (düşman yok; çözülünce oda temizlenir). Yoksa null.
var puzzle: PuzzleLogic = null
var puzzle_gate: PuzzleGate = null
var puzzle_kind := ""
var reward_chest: Chest = null
var puzzle_t := 0.0
var puzzle_assisted := false

## Bulmaca ilerleme yazısı ve çözüm (ilk çözümde yeni kırıntı sayısı, değilse 0).
signal puzzle_progress(text: String)
signal puzzle_solved(shard_total: int)

## Bulmaca bu kadar sn çözülmezse kilit gevşer (ödülsüz): takılan oyuncu yolunu kaybetmesin. (Bulmacalar zorlaştı: 3 dk -> 4 dk.)
const PUZZLE_ASSIST_AFTER := 240.0
const PUZZLE_CLEAR_DELAY := 1.4

var _enemies_root: Node
var _rng: RandomNumberGenerator
var _pending := 0
var _wait := 0.0


static func palette_for(room_index: int) -> Dictionary:
	return PALETTES[floori(float(room_index) / float(ROOMS_PER_PALETTE)) % PALETTES.size()]


## Katın paleti: tema her 4 katta değişir, temanın içinde her kat tonu azıcık kayar.
static func palette_for_floor(floor_no: int) -> Dictionary:
	var f := maxi(floor_no, 1) - 1
	var base: Dictionary = PALETTES[mini(FloorPlan.theme_index(f + 1), PALETTES.size() - 1)]
	var shift := float(FloorPlan.theme_step(f + 1)) * HUE_STEP
	if is_zero_approx(shift):
		return base
	var out := {}
	for k in base:
		var c: Color = base[k]
		out[k] = Color.from_hsv(fposmod(c.h + shift, 1.0), c.s, c.v, c.a)
	return out


## Odayı kurar. Odanın ağaca eklenmiş olması gerekir.
## `opts` (hepsi isteğe bağlı): kind (FloorPlan.Kind), floor, slot, theme, palette, left_wall (bool), exit (bool: kat geçidi var),
## seal (bool: sağ kapı hiç açılmaz; son katın Gölge odası gibi).
func build(room_index: int, x_left: float, layout_name: String, enemies_parent: Node, rng: RandomNumberGenerator, wave_list: Array, opts: Dictionary = {}) -> void:
	index = room_index
	layout_id = layout_name
	layout = RoomLayouts.get_layout(layout_name)
	_enemies_root = enemies_parent
	_rng = rng
	waves = wave_list
	kind = int(opts.get("kind", FloorPlan.Kind.COMBAT)) as FloorPlan.Kind
	floor_no = int(opts.get("floor", 1))
	slot = int(opts.get("slot", room_index))
	theme_id = String(opts.get("theme", ""))
	has_exit = bool(opts.get("exit", false))
	palette = opts.get("palette", palette_for(room_index))
	var left_wall := bool(opts.get("left_wall", room_index == 0))
	var width := RoomLayouts.width_of(layout_name)
	position = Vector2(x_left, 0.0)
	rect = Rect2(x_left, 0.0, width, RoomLayouts.HEIGHT)
	name = "Room%d" % index
	_build_background(width, opts)
	_build_terrain(width)
	_build_solids(width, left_wall)
	_build_pools()
	_build_platforms()
	door = Door.new()
	door.name = "Door"
	door.position = Vector2(width, 0.0)
	door.accent = palette["accent"]
	var sealed := has_exit or bool(opts.get("seal", false))
	door.permanent = sealed
	if sealed:
		door.look = Door.Look.SEALED
	add_child(door)
	if has_exit:
		floor_exit = FloorExit.new()
		floor_exit.name = "FloorExit"
		floor_exit.position = Vector2(width - EXIT_MARGIN, RoomLayouts.FLOOR_Y)
		floor_exit.next_floor = floor_no + 1
		floor_exit.accent = palette["accent"]
		add_child(floor_exit)
	if opts.has("puzzle"):
		_build_puzzle(String(opts["puzzle"]), width)


## Bulmaca parçalarını ve kilitli ödül sandığını kurar.
func _build_puzzle(kind_name: String, width: float) -> void:
	puzzle_kind = kind_name
	puzzle = PuzzleLogic.new()
	add_child(puzzle)
	puzzle.build(PuzzleLogic.spec_for(floor_no, kind_name), _rng if _rng != null else RandomNumberGenerator.new(), width, layout_id)
	puzzle.running = false
	reward_chest = Chest.new()
	reward_chest.name = "RewardChest"
	reward_chest.kind = "rich"
	reward_chest.locked = true
	reward_chest.floor_no = FloorPlan.tier_of(floor_no)
	reward_chest.chest_id = "puzzle_f%d_s%d" % [floor_no, slot]
	reward_chest.seed_value = (_rng.randi() if _rng != null else 7) % 1000000 + 1
	reward_chest.position = Vector2(PuzzleLogic.chest_x(width), RoomLayouts.FLOOR_Y)
	add_child(reward_chest)
	puzzle_gate = PuzzleGate.new()
	puzzle_gate.name = "PuzzleGate"
	puzzle_gate.accent = Color(palette["accent"]).lerp(Color(1.0, 0.82, 0.3), 0.5)
	puzzle_gate.position = Vector2(PuzzleLogic.chest_x(width), RoomLayouts.FLOOR_Y)
	add_child(puzzle_gate)
	puzzle.solved.connect(_on_puzzle_solved)
	puzzle.progress.connect(func(t: String) -> void: puzzle_progress.emit(t))


func _on_puzzle_solved() -> void:
	if puzzle_gate != null:
		puzzle_gate.solved = true
	if reward_chest != null and is_instance_valid(reward_chest):
		reward_chest.locked = false
	var total := 0
	var key := "shard_f%d" % floor_no
	if not Story.has(key):
		Story.set_flag(key)
		total = Story.add("shards")
	puzzle_solved.emit(total)
	_wait = PUZZLE_CLEAR_DELAY


func _tick_puzzle(delta: float) -> void:
	if puzzle_gate != null:
		puzzle_gate.frac = puzzle.fraction()
	if puzzle.is_solved:
		_wait -= delta
		if _wait <= 0.0:
			force_clear()
		return
	puzzle_t += delta
	if puzzle_t >= PUZZLE_ASSIST_AFTER:
		puzzle_assisted = true
		puzzle.assist()
		if puzzle_gate != null:
			puzzle_gate.solved = true
		puzzle_progress.emit("KİLİT GEVŞEDİ")
		force_clear()


func _build_background(width: float, opts: Dictionary = {}) -> void:
	var decor := RoomDecor.new()
	decor.name = "RoomDecor"
	decor.width = width
	decor.palette = palette
	decor.mode = RoomDecor.MODE_HOUSE if kind == FloorPlan.Kind.LOBBY else RoomDecor.MODE_DUNGEON
	var ti := FloorPlan.THEMES.find(theme_id)
	decor.theme_index = ti if ti >= 0 else mini(index / 3, FloorPlan.THEMES.size() - 1)
	decor.floor_no = floor_no
	decor.layout_id = layout_id
	decor.seed_value = (_rng.randi() if _rng != null else 1) & 0x7fffffff
	decor.platforms = RoomLayouts.fixed_platform_rects(layout_id)  # çöken platformların taş bacağı olmaz
	# Zemin eşyası: savaş odalarında; Gölge odası, bulmaca ve lobi (ev) dışında. Doğma noktaları ve kapılar boş kalır.
	decor.furnish = kind == FloorPlan.Kind.COMBAT and not opts.has("puzzle") and not RoomLayouts.has_relief(layout_id)
	var clear: Array = [[0.0, 220.0], [width - 300.0, width]]
	for sp in layout.get("spawns", []):
		clear.append([float(sp[0]) - 60.0, float(sp[0]) + 60.0])
	for pr in decor.platforms:
		clear.append([(pr as Rect2).position.x - 40.0, (pr as Rect2).end.x + 40.0])
	decor.keep_clear = clear
	add_child(decor)
	decor.build()


## Zeminin y'si (oda-yerel x); kabartmasız odalarda hep FLOOR_Y. Eşyalar, sandıklar ve kapılar buraya dizilir.
func ground_at(x: float) -> float:
	return RoomLayouts.ground_y(layout_id, x)


## Katın düzeyine uyan zemin havuzlarını kurar (`RoomLayouts.pools`).
func _build_pools() -> void:
	if kind != FloorPlan.Kind.COMBAT:
		return
	var ti := FloorPlan.THEMES.find(theme_id)
	var theme := ti if ti >= 0 else mini(index / 3, FloorPlan.THEMES.size() - 1)
	var n := 0
	for pl in RoomLayouts.pools_for_floor(layout_id, floor_no):
		var fp := FloorPool.new()
		fp.name = "Pool%d" % n
		fp.width = float(pl[1])
		fp.theme_index = theme
		fp.position = Vector2(float(pl[0]), ground_at(float(pl[0])))
		add_child(fp)
		n += 1


## Kabartmalı odada zemin görünümü (taş levha katmanları, yüzey süsleri). Kabartma yoksa hiçbir şey eklenmez.
func _build_terrain(width: float) -> void:
	if not RoomLayouts.has_relief(layout_id) and not RoomLayouts.has_ceiling(layout_id):
		return
	var t := RoomTerrain.new()
	t.name = "Terrain"
	t.width = width
	t.layout_id = layout_id
	t.palette = palette
	var ti := FloorPlan.THEMES.find(theme_id)
	t.theme_index = ti if ti >= 0 else mini(index / 3, FloorPlan.THEMES.size() - 1)
	t.seed_value = (_rng.randi() if _rng != null else 3) & 0x7fffffff
	add_child(t)
	t.build()


## `x` (oda yerel) bir platformun yapısının (bacaklar, kemerli galeri) önüne/altına düşüyor mu? Kapı, sandık ve eşyalar buradan uzak durur.
func under_platform(x: float, margin: float = 70.0) -> bool:
	# Havuzların üstüne eşya konmaz.
	for pl in RoomLayouts.pools_for_floor(layout_id, floor_no):
		if absf(x - float(pl[0])) < float(pl[1]) * 0.5 + margin:
			return true
	# Yokuşlar da "dolu" sayılır: eşya, kapı ve sandık düz zemine konur.
	if RoomLayouts.has_relief(layout_id):
		for dx in [-0.5, 0.0, 0.5]:
			if RoomLayouts.slope_at(layout_id, x + float(dx) * margin) > 0.06:
				return true
	for pr in RoomLayouts.platform_rects(layout_id):
		var r := pr as Rect2
		if x > r.position.x - margin and x < r.end.x + margin:
			return true
	return false


func _build_solids(width: float, left_wall: bool) -> void:
	var body := StaticBody2D.new()
	body.name = "World"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	add_child(body)
	# Zemin: komşu odalarla birleşsin diye 4 px taşar. Kabartmalı odada tek çokgen (yüzey çizgisi + alt kenar).
	if RoomLayouts.has_relief(layout_id):
		var poly := RoomLayouts.ground_polyline(layout_id, 16.0)
		var bottom := RoomLayouts.CAMERA_HEIGHT + 120.0
		poly.append(Vector2(width + 4.0, bottom))
		poly.append(Vector2(-4.0, bottom))
		var cp := CollisionPolygon2D.new()
		cp.name = "Ground"
		cp.polygon = poly
		body.add_child(cp)
	else:
		_add_shape(body, Vector2(width * 0.5, RoomLayouts.FLOOR_Y + 50.0), Vector2(width + 8.0, 100.0))
	# Tavan kütlesi (kemer, sarkıt): düşmanlar ve mermiler içinden geçmesin.
	if RoomLayouts.has_ceiling(layout_id):
		var cpoly := RoomLayouts.ceiling_polyline(layout_id, 16.0)
		cpoly.append(Vector2(width + 4.0, -WALL_THICKNESS))
		cpoly.append(Vector2(-4.0, -WALL_THICKNESS))
		var cc := CollisionPolygon2D.new()
		cc.name = "Ceiling"
		cc.polygon = cpoly
		body.add_child(cc)
	# Tavan
	roof_shape = _add_shape(body, Vector2(width * 0.5, -WALL_THICKNESS * 0.5), Vector2(width + 8.0, WALL_THICKNESS))
	# Katın ilk odasının sol duvarı (diğer odalarda sol sınır, öncekinin kapısıdır)
	if left_wall:
		_add_shape(body, Vector2(-WALL_THICKNESS * 0.5, 360.0), Vector2(WALL_THICKNESS, 1400.0))


func _build_platforms() -> void:
	var body := StaticBody2D.new()
	body.name = "Platforms"
	body.collision_layer = Layers.PLATFORM
	body.collision_mask = 0
	add_child(body)
	for r in RoomLayouts.fixed_platform_rects(layout_id):
		var cs := _add_shape(body, r.position + r.size * 0.5, r.size)
		cs.one_way_collision = true
		cs.add_to_group("platforms")
	# Çöken platformlar (parkur bulmacası): kendi gövdeleri var, üstünde durunca titrer ve düşer.
	var n_crumble := 0
	for r in RoomLayouts.crumble_rects(layout_id):
		var cp := CrumblePlatform.new()
		cp.name = "Crumble%d" % n_crumble
		cp.size = r.size
		cp.color = palette.get("platform", Color(0.4, 0.4, 0.5))
		cp.position = r.position
		add_child(cp)
		n_crumble += 1


func _add_shape(body: StaticBody2D, center: Vector2, size: Vector2) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = size
	cs.shape = rs
	cs.position = center
	body.add_child(cs)
	return cs


func _add_rect(parent: Node, r: Rect2, color: Color) -> ColorRect:
	var cr := ColorRect.new()
	cr.position = r.position
	cr.size = r.size
	cr.color = color
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(cr)
	return cr


# ---------------------------------------------------------------- savaş akışı

## Oyuncu odaya girdi: kapı kilitli, dalgalar `delay` sn sonra başlar. Lobide düşman yok: oda hemen temizlenmiş sayılır.
func begin_encounter(delay: float = 1.0) -> void:
	if kind == FloorPlan.Kind.LOBBY:
		force_clear()
		return
	state = State.ACTIVE
	_wait = delay
	if not door.permanent:
		door.look = Door.Look.LOCKED
	if puzzle != null:
		puzzle.running = true


func is_cleared() -> bool:
	return state == State.CLEARED


## Kameranın bu odada görebileceği dünya dikdörtgeni (zeminin altı da dahil).
func camera_rect() -> Rect2:
	return Rect2(rect.position.x, -extra_top, rect.size.x, RoomLayouts.CAMERA_HEIGHT + extra_top)


## Tavanın çarpışmasını açar/kapar (kapalıyken oyuncu tavandan geçip düşebilir ya da yukarı tırmanabilir).
func set_roof_open(open: bool) -> void:
	if roof_shape != null and is_instance_valid(roof_shape):
		roof_shape.set_deferred("disabled", open)


func is_roof_open() -> bool:
	return roof_shape != null and is_instance_valid(roof_shape) and roof_shape.disabled


func alive_count() -> int:
	return get_tree().get_nodes_in_group("enemies").size()


## Henüz doğmamış (işaret bekleyen) düşman sayısı.
func pending_count() -> int:
	return _pending


func _process(delta: float) -> void:
	if state != State.ACTIVE or TimeStop.active:
		return
	if puzzle != null:
		_tick_puzzle(delta)
		return
	_kill_stragglers()
	if _pending > 0 or alive_count() > 0:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if wave_number < waves.size():
		_start_wave()
	else:
		force_clear()


## Dünyadan düşen düşman odayı kilitli bırakmasın.
func _kill_stragglers() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		var n := e as ActorBase
		if n != null and not n.dead and n.global_position.y > 1500.0:
			n.die()


## `i`. dalganın (0'dan) düşman ayarı.
func tuning_for_wave(i: int) -> EnemyTuning:
	if i >= 0 and i < wave_tunings.size() and wave_tunings[i] is EnemyTuning:
		return wave_tunings[i]
	return tuning


func _start_wave() -> void:
	var wave: Array = waves[wave_number]
	wave_number += 1
	var points := _pick_spawn_points(wave.size())
	var wave_tuning := tuning_for_wave(wave_number - 1)
	for i in wave.size():
		_pending += 1
		var m := SpawnMarker.spawn(self, points[i], wave[i], _enemies_root, SPAWN_DELAY + SPAWN_STAGGER * float(i))
		m.tuning = wave_tuning
		m.meta = spawn_meta
		if kind == FloorPlan.Kind.BOSS:
			m.color = Color(0.7, 0.45, 1.0)
			m.duration = BOSS_SPAWN_DELAY
		m.finished.connect(_on_marker_finished)
	_wait = NEXT_WAVE_DELAY if wave_number < waves.size() else CLEAR_DELAY
	wave_started.emit(wave_number, waves.size())


func _on_marker_finished(_enemy: Node) -> void:
	_pending = maxi(_pending - 1, 0)


## Doğma noktalarını (dünya koordinatı) seçer. Amaç sürü değil dağınıklık:
##  - oyuncudan uzak olanlar tercih edilir (MIN_SPAWN_DISTANCE),
##  - noktalar oda boyunca yayılır: her seçim, öncekilerden en uzak noktayı arar (MIN_SPAWN_GAP'ten yakınlar son çare),
##  - oyuncunun iki yanından da düşman gelir (az düşman doğan yan öne geçer),
##  - hazır noktalar yetmezse (ya da hepsi seçilenlerin dibindeyse) zemine yayılmış yedek noktalar da aday olur (üst üste yığılmaz).
## Seçilen noktalar sırayla doğar; ardışık noktalar birbirinden uzaktır.
func _pick_spawn_points(count: int) -> Array[Vector2]:
	var world: Array[Vector2] = []
	var all := RoomLayouts.spawn_points(layout_id)
	if count <= 0 or all.is_empty():
		return world
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var px := NAN
	var pool: Array[Vector2] = []
	pool.append_array(all)
	if player != null:
		px = to_local(player.global_position).x
		var far: Array[Vector2] = []
		for p in pool:
			if absf(p.x - px) >= MIN_SPAWN_DISTANCE:
				far.append(p)
		if far.size() >= mini(count, 3):
			pool = far
	var out: Array[Vector2] = []
	var left := 0
	var right := 0
	var spares_added := false
	while out.size() < count:
		var best := -1
		var best_score := -INF
		for k in pool.size():
			var score := _spawn_score(pool[k], out, px, left, right)
			if score > best_score:
				best_score = score
				best = k
		# Kalan noktaların hepsi seçilenlerin dibindeyse (ya da hiç nokta kalmadıysa) yedek noktalar da adaydır.
		if (best < 0 or best_score < 0.0) and not spares_added:
			spares_added = true
			pool.append_array(_spare_spawn_points(px))
			continue
		if best < 0:
			break
		var pick := pool[best]
		pool.remove_at(best)
		if not is_nan(px):
			if pick.x < px:
				left += 1
			else:
				right += 1
		out.append(pick)
	# Son çare (hiç yedek nokta çıkmadıysa): noktaları kaydırarak yeniden kullan.
	var n := all.size()
	var extra := 0
	while out.size() < count:
		var lap := 1 + floori(float(extra) / float(n))
		out.append(all[extra % n] + Vector2(MIN_SPAWN_GAP * 0.5 * float(lap), 0.0))
		extra += 1
	for p in out:
		world.append(to_global(p))
	return world


## Bir noktanın puanı (yüksek = daha iyi): önceki seçimlerden uzaklık (en yakınına göre), az düşman doğan yan, küçük bir rastgelelik.
func _spawn_score(p: Vector2, chosen: Array[Vector2], px: float, left: int, right: int) -> float:
	var gap := 700.0
	for o in chosen:
		gap = minf(gap, absf(p.x - o.x) + 0.35 * absf(p.y - o.y))
	var score := gap
	if gap < MIN_SPAWN_GAP:
		score -= 2000.0  # dip dibe doğma: yalnızca başka nokta kalmadıysa
	if not is_nan(px) and left != right and (p.x < px) == (left < right):
		score += SPAWN_SIDE_BONUS
	if _rng != null:
		score += _rng.randf() * 60.0
	return score


## Yedek doğma noktaları: odanın zemininde MIN_SPAWN_GAP/2 aralıklı ızgara (havuz, oda uçları ve — oyuncu varsa — oyuncunun dibi hariç).
## Elle yerleştirilmiş noktalar tükenince ya da hepsi seçilenlerin dibinde kalınca devreye girer; kalabalık dalga da yayılsın.
func _spare_spawn_points(px: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var w := RoomLayouts.width_of(layout_id)
	var pools := RoomLayouts.pools_for_floor(layout_id, floor_no)
	var x := SPARE_MARGIN_LEFT
	while x <= w - SPARE_MARGIN_RIGHT:
		var ok := is_nan(px) or absf(x - px) >= MIN_SPAWN_DISTANCE
		for pl in pools:
			if absf(x - float(pl[0])) < float(pl[1]) * 0.5 + 60.0:
				ok = false
				break
		if ok:
			out.append(Vector2(x, ground_at(x)))
		x += MIN_SPAWN_GAP * 0.5
	return out


## Odayı hemen temizlenmiş sayar: kapı açılır. (Normalde son dalga bitince kendiliğinden olur.)
## Kalan dalgaları iptal eder: bekleyen doğuş işaretlerini siler, sonraki dalga gelmez (geliştirici kısayolu F / F6).
func abort_waves() -> void:
	for c in get_children():
		if c is SpawnMarker:
			c.queue_free()
	_pending = 0
	wave_number = waves.size()


func force_clear() -> void:
	if state == State.CLEARED:
		return
	state = State.CLEARED
	if not key_needed or key_taken:
		door.open()
	if floor_exit != null and not hold_exit:
		floor_exit.open_up()
	get_tree().call_group("projectiles", "queue_free")
	cleared.emit(self)


## Anahtar alındı: kapı (oda temizlenmişse) açılır.
func give_key() -> void:
	key_taken = true
	if state == State.CLEARED:
		door.open()


## Ödül seçildi: tutulan kat geçidi açılır (oda henüz temizlenmediyse temizlenince kendiliğinden açılır).
func release_exit() -> void:
	hold_exit = false
	if state == State.CLEARED and floor_exit != null:
		floor_exit.open_up()
