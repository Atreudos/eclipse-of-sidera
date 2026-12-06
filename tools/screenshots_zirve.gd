extends Node
## Bulmaca odaları ekran görüntüleri: her bulmaca türü için bir kat. Çalıştırma: screenshots_floors ile aynı, çıktı klasörü argümanı.

const RUN := preload("res://levels/run.tscn")
const SHOTS := [[2, 3], [3, 2], [5, 2], [5, 4], [6, 3], [7, 2], [9, 3], [12, 3]]

var out_dir := "user://shots"
var run: RunController


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	Hitstop.enabled = false
	run = RUN.instantiate() as RunController
	run.seed_value = 20261107
	(run.get_node("Player") as Player).scripted = true
	add_child(run)
	_run()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("%s/%s.png" % [out_dir, shot_name]))
	print("kaydedildi: ", shot_name)


func _goto(index: int) -> void:
	for k in run.rooms.keys():
		var old: Room = run.rooms[k]
		if is_instance_valid(old):
			old.queue_free()
	run.rooms.clear()
	get_tree().call_group("projectiles", "queue_free")
	var room := run._build_room(index)
	run.player.global_position = Vector2(room.rect.position.x + 220.0, 600.0)
	run.player.velocity = Vector2.ZERO
	run._enter_room(index, true, false)


func _side(kind: String, floor_n: int, npc_id: String, x_left: float) -> SideRoom:
	var sr := SideRoom.new()
	run.add_child(sr)
	sr.build(x_left, floor_n, npc_id, RandomNumberGenerator.new(), kind)
	run.camera.set_bounds(sr.camera_rect(), true)
	run.ambient.fade_to(AmbientLight.HOUSE if kind == "finale" else AmbientLight.for_theme(FloorPlan.theme_index(floor_n)).lightened(0.1), true)
	return sr


func _run() -> void:
	run.player.stats.set_base("max_health", 99.0)
	run.player.health = 99
	await _frames(20)
	_goto(FloorPlan.index_of(3, 1))
	var cfg := [["npc", 3, "keman", -9000.0, 0.0], ["treasure", 6, "", -9000.0, 0.0], ["key", 9, "", -9000.0, 800.0], ["finale", 12, "", -9000.0, 600.0], ["finale", 12, "", -9000.0, 1700.0], ["finale", 12, "", -9000.0, 3000.0]]
	var cur: SideRoom = null
	var n := 0
	for c in cfg:
		if cur == null or cur.kind != c[0]:
			if cur != null:
				cur.queue_free()
			cur = _side(c[0], c[1], c[2], c[3])
		run.player.global_position = Vector2(cur.rect.position.x + 300.0 + c[4], 600.0)
		run.player.velocity = Vector2.ZERO
		await _frames(50)
		await _shot("y_%s_%d" % [c[0], n])
		n += 1
	get_tree().quit()
