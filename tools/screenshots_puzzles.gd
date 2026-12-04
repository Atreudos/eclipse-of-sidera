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


func _run() -> void:
	run.player.stats.set_base("max_health", 99.0)
	run.player.health = 99
	await _frames(20)
	for s in SHOTS:
		_goto(FloorPlan.index_of(s[0], s[1]))
		await _frames(90)
		run.player.global_position = Vector2(run.current_room().rect.end.x - 700.0, 600.0)
		await _frames(30)
		var room := run.current_room()
		await _shot("p_kat%d_%s" % [s[0], room.puzzle_kind])
		if s[0] == 2 or s[0] == 12:
			var pz := room.puzzle
			room.puzzle_gate.frac = 0.6
			await _frames(5)
			await _shot("p_kat%d_yarim" % s[0])
			pz.assist()
			room.puzzle_gate.solved = true
			await _frames(110)
			await _shot("p_kat%d_acik" % s[0])
	get_tree().quit()
