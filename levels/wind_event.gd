class_name WindEvent
extends Node2D
## Kat sonu olayı: sert rüzgâr. Önce çizgiler yön gösterir (WARN sn), sonra esinti oyuncuyu o yöne iter (`Player.wind`).
## Hasar yoktur; parry/dash ile direnebilirsin. Süre bitince biter, geçit baştan açıktır.
## Oda düğümünün çocuğu olarak eklenir; yerel koordinat = oda koordinatı. Godot'ta henüz koşulmadı.

const DURATION := 18.0
const WARN := 1.1
const BLOW := 2.4
const GAP := 1.2
const PUSH := 300.0
const STREAKS := 26

var room: Room
var running := false
var gusts := 0
## Şu anki esinti yönü (-1 sol, +1 sağ) ve gücü (0..1).
var dir := 1.0
var strength := 0.0

var _t := 0.0
var _phase_t := 0.0
var _phase := "gap"
var _player: Player
var _rng := RandomNumberGenerator.new()
var _streak_seed: Array = []


func start(r: Room) -> void:
	room = r
	z_index = 7
	_rng.randomize()
	for i in STREAKS:
		_streak_seed.append(Vector3(_rng.randf(), _rng.randf(), _rng.randf()))
	_phase = "gap"
	_phase_t = 0.6
	running = true
	Sfx.play("door_open", -8.0, 0.35)


func _exit_tree() -> void:
	_release()


func _release() -> void:
	if _player != null and is_instance_valid(_player):
		_player.wind = 0.0


func _physics_process(delta: float) -> void:
	if not running:
		return
	if room == null or not is_instance_valid(room):
		_release()
		queue_free()
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	_t += delta
	_phase_t -= delta
	if _phase_t <= 0.0:
		_next_phase()
	match _phase:
		"warn":
			strength = 0.0
		"blow":
			var k := 1.0 - _phase_t / BLOW
			strength = clampf(minf(k * 6.0, (1.0 - k) * 6.0), 0.0, 1.0)
		_:
			strength = 0.0
	if _player != null and is_instance_valid(_player) and not _player.dead:
		_player.wind = dir * PUSH * strength
	if _t >= DURATION and _phase == "gap":
		running = false
		_release()
		queue_free()


func _next_phase() -> void:
	if _t >= DURATION:
		_phase = "gap"
		_phase_t = 0.1
		return
	match _phase:
		"gap":
			_phase = "warn"
			_phase_t = WARN
			dir = -1.0 if _rng.randf() < 0.5 else 1.0
			Sfx.play("door_open", -10.0, 0.3 + 0.1 * _rng.randf())
		"warn":
			_phase = "blow"
			_phase_t = BLOW
			gusts += 1
			EventBus.screen_shake.emit(2.5, 0.4)
		_:
			_phase = "gap"
			_phase_t = GAP


func _process(_delta: float) -> void:
	if running:
		queue_redraw()


func _draw() -> void:
	if room == null or not is_instance_valid(room):
		return
	var w := room.rect.size.x
	var fy := RoomLayouts.FLOOR_Y
	var alpha := 0.0
	var speed := 0.0
	if _phase == "warn":
		alpha = 0.18 + 0.25 * (1.0 - _phase_t / WARN)
		speed = 160.0
	elif _phase == "blow":
		alpha = 0.18 + 0.5 * strength
		speed = 900.0
	else:
		return
	# Yön okları (uyarıda ekranın ortasında büyük ok); çizgiler esinti yönünde akar.
	for i in _streak_seed.size():
		var sd: Vector3 = _streak_seed[i]
		var y := 90.0 + sd.y * (fy - 120.0)
		var len := 70.0 + sd.z * 140.0
		var span := w + 400.0
		var x := fposmod(sd.x * span + dir * _t * speed * (0.6 + sd.z * 0.8), span) - 200.0
		draw_line(Vector2(x, y), Vector2(x - dir * len, y + sin(_t * 3.0 + sd.x * 9.0) * 6.0), Color(0.8, 0.88, 0.95, alpha), 2.0)
	if _phase == "warn" and _player != null and is_instance_valid(_player):
		var c := room.to_local(_player.global_position) + Vector2(0.0, -150.0)
		var a := 0.4 + 0.4 * sin(_t * 14.0)
		for j in 3:
			var ox := dir * (float(j) * 34.0 - 34.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(ox + dir * 22.0, 0.0), c + Vector2(ox - dir * 8.0, -16.0), c + Vector2(ox - dir * 8.0, 16.0)]), Color(0.9, 0.95, 1.0, a))
