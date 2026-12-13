class_name FloodEvent
extends Node2D
## Kat sonu olayı (kat 4): Gölge odasının tavanı çöker, yağmur dolar, su yükselmeye başlar. Çıkış yukarıda: Doodle Jump gibi
## zikzak giden uzun bir platform kulesi (`FloodTower` planı), aralarda yaylar. En tepede, sağ duvarın dibinde bir ÇUKUR var;
## çukura atlayınca kat geçilir ve bir sonraki katın lobisinde Slime'ın üstüne düşülür.
##
## Su dibe yakınken yavaştır, oyuncu uzaklaşınca yetişmek için hızlanır (en çok MAX_SPEED); tepeden `WATER_BELOW_TOP` px aşağıda durur,
## yani son platformlar ve yürüyüş yolu hep güvenlidir. Sudaysan yavaş yavaş can kaybedersin (ilk girişte 3 sn tolerans).
## Oda düğümünün çocuğu olarak eklenir; yerel koordinat = oda koordinatı. Çizim: yer tutucu.

## Oyuncu tırmanışın bu oranlarına ulaşınca `milestone(i)` gelir (koşu denetleyicisi satır gösterir).
signal milestone(index: int)

const BASE_SPEED := 46.0
const MAX_SPEED := 82.0
## Su ile oyuncu arası mesafe bunun üstündeyse su hızlanır (px başına hız artışı CATCH_GAIN).
const CATCH_FROM := 380.0
const CATCH_GAIN := 0.1
const HURT_EVERY := 1.4
const MILESTONES := [0.12, 0.38, 0.66, 0.92]
## Kamera, yürüyüş yolunun bu kadar üstünü de görebilsin.
const SKY_MARGIN := 440.0

var room: Room
var plan: Dictionary = {}
var water_y := RoomLayouts.FLOOR_Y + 10.0
var water_stop := 0.0
var running := false
var rain := true
## Tırmanışın en yüksek noktası (0..1), oyuncunun şimdiye kadar ulaştığı.
var progress := 0.0

var _t := 0.0
var _hurt := 3.0  # suya ilk girişte can kaybından önce 3 sn tolerans
var _player: Player
var _next_mark := 0


## Kuleyi kurar: platformlar, duvarlar, yaylar, arka plan; tavanı açar, kamerayı yukarı genişletir, çıkışı çukura taşır, suyu başlatır.
func start(r: Room, seed_value: int = 0) -> void:
	room = r
	z_index = 4
	var w := r.rect.size.x
	plan = FloodTower.plan(seed_value if seed_value != 0 else r.index * 7919 + 13, w)
	water_stop = float(plan["water_stop"])
	_build_solids(w)
	_build_visuals(w)
	r.set_roof_open(true)
	r.extra_top = SKY_MARGIN - float(plan["top_y"])
	var cam := get_viewport().get_camera_2d() as ShakeCamera
	if cam != null:
		cam.set_bounds(r.camera_rect(), false)
	if r.floor_exit != null:
		var pit: Rect2 = plan["pit"]
		r.floor_exit.position = Vector2(pit.position.x + pit.size.x * 0.5, pit.position.y)
		r.floor_exit.pit = true
		r.floor_exit.fall_in = true
		r.floor_exit.gap_w = pit.size.x
	running = true
	Sfx.play("door_open", -3.0, 0.6)
	EventBus.screen_shake.emit(14.0, 0.8)


func _add_box(body: StaticBody2D, rect: Rect2, one_way: bool) -> void:
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = rect.size
	cs.shape = rs
	cs.position = rect.get_center()
	if one_way:
		cs.one_way_collision = true
		cs.add_to_group("platforms")
	body.add_child(cs)


func _build_solids(w: float) -> void:
	var top := float(plan["top_y"])
	# Platformlar (tek yönlü): alttan geçilir, üstünde durulur.
	var steps := StaticBody2D.new()
	steps.name = "FloodSteps"
	steps.collision_layer = Layers.PLATFORM
	steps.collision_mask = 0
	add_child(steps)
	for r: Rect2 in (plan["rungs"] as Array):
		_add_box(steps, r, true)
	_add_box(steps, plan["walk"] as Rect2, true)
	# Şaftın yan duvarları: tavan açıkken oyuncu odanın dışına çıkamasın.
	var walls := StaticBody2D.new()
	walls.name = "TowerWalls"
	walls.collision_layer = Layers.WORLD
	walls.collision_mask = 0
	add_child(walls)
	var wall_top := top - 900.0
	var wall_h := RoomLayouts.FLOOR_Y - wall_top
	_add_box(walls, Rect2(-60.0, wall_top, 60.0, wall_h), false)
	_add_box(walls, Rect2(w, wall_top, 60.0, wall_h), false)
	# Çukurun üstü açık, tepe kapalı kalmasın diye en üste bir kapak (gökyüzüne kaçış yok).
	_add_box(walls, Rect2(-60.0, wall_top - 60.0, w + 120.0, 60.0), false)


func _build_visuals(w: float) -> void:
	var back := TowerBack.new()
	back.name = "TowerBack"
	back.width = w
	back.top_y = float(plan["top_y"])
	back.palette = room.palette
	back.z_as_relative = false
	back.z_index = -8
	add_child(back)
	var rungs := Node2D.new()
	rungs.name = "Rungs"
	rungs.z_as_relative = false
	rungs.z_index = -3
	add_child(rungs)
	var col: Color = (room.palette["platform"] as Color).lightened(0.12)
	var edge: Color = room.palette.get("accent", Color(0.4, 0.9, 0.85))
	var all: Array[Rect2] = []
	for r: Rect2 in (plan["rungs"] as Array):
		all.append(r)
	all.append(plan["walk"] as Rect2)
	for r in all:
		var vis := ColorRect.new()
		vis.position = r.position
		vis.size = r.size
		vis.color = col
		vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rungs.add_child(vis)
		var top_line := ColorRect.new()
		top_line.position = r.position
		top_line.size = Vector2(r.size.x, 3.0)
		top_line.color = Color(edge, 0.85)
		top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rungs.add_child(top_line)
		var under := ColorRect.new()
		under.position = r.position + Vector2(10.0, r.size.y)
		under.size = Vector2(r.size.x - 20.0, 10.0)
		under.color = col.darkened(0.45)
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rungs.add_child(under)
	for s: Vector2 in (plan["springs"] as Array):
		var l := Launcher.new()
		l.name = "Spring%d" % int(-s.y)
		l.power = FloodTower.SPRING_POWER
		l.position = s
		add_child(l)


func _physics_process(delta: float) -> void:
	if not running:
		return
	_t += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var feet := to_local(Vector2(_player.global_position.x, _player.feet_y())).y
	# Su: oyuncu uzaklaştıkça yetişmek için hızlanır.
	var gap := water_y - feet
	var speed := clampf(BASE_SPEED + CATCH_GAIN * (gap - CATCH_FROM), BASE_SPEED, MAX_SPEED)
	water_y = maxf(water_y - speed * delta, water_stop)
	# Tırmanış ilerlemesi ve satırlar
	if not _player.dead:
		var k := clampf((RoomLayouts.FLOOR_Y - feet) / maxf(FloodTower.height_of(plan), 1.0), 0.0, 1.0)
		if k > progress:
			progress = k
		while _next_mark < MILESTONES.size() and progress >= float(MILESTONES[_next_mark]):
			milestone.emit(_next_mark)
			_next_mark += 1
	_hurt = maxf(_hurt - delta, 0.0)
	if not _player.dead and feet > water_y + 4.0 and _hurt <= 0.0:
		_hurt = HURT_EVERY
		_player.take_damage(1, null)
		Sfx.play("hit", -8.0, 0.6)


func _process(_delta: float) -> void:
	if running:
		queue_redraw()


func _draw() -> void:
	if room == null:
		return
	var w := room.rect.size.x
	var bottom := RoomLayouts.CAMERA_HEIGHT
	var wave := 4.0 * sin(_t * 2.0)
	draw_rect(Rect2(-60.0, water_y, w + 120.0, bottom - water_y), Color(0.2, 0.5, 0.75, 0.45))
	draw_rect(Rect2(-60.0, water_y + wave, w + 120.0, 4.0), Color(0.7, 0.9, 1.0, 0.7))
	if rain:
		_draw_rain()


## Yağmur çizgileri: kameranın gördüğü alanda, suyun üstünde.
func _draw_rain() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var c := to_local(cam.get_screen_center_position())
	var half := get_viewport_rect().size / (2.0 * cam.zoom)
	for i in 80:
		var a := fposmod(float(i) * 0.61803398875, 1.0)
		var b := fposmod(float(i) * 0.7548776662 + _t * (1.0 + 0.5 * fposmod(float(i) * 0.37, 1.0)), 1.0)
		var p := Vector2(c.x - half.x + a * half.x * 2.0, c.y - half.y + b * half.y * 2.0)
		if p.y > water_y:
			continue
		draw_line(p, p + Vector2(-5.0, 26.0), Color(0.74, 0.88, 1.0, 0.34), 1.6)
