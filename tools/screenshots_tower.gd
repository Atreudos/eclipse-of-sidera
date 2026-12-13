extends Node
## Su baskını kulesi ve Slime'a düşüş ekran görüntüleri: kule dibi, orta, tepe + çukur, düşüş anları.
## Çalıştırma (sanal ekranla):
##   xvfb-run -a -s "-screen 0 1280x720x24" env LIBGL_ALWAYS_SOFTWARE=1 \
##     godot --path . --rendering-driver opengl3 --fixed-fps 60 res://tools/screenshots_tower.tscn -- /cikti/klasoru

const RUN := preload("res://levels/run.tscn")

var out_dir := "user://shots"
var run: RunController
var player: Player


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	Hitstop.enabled = false
	run = RUN.instantiate() as RunController
	run.seed_value = 20261213
	(run.get_node("Player") as Player).scripted = true
	run.story_enabled = false
	add_child(run)
	_run()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [out_dir, shot_name]
	img.save_png(ProjectSettings.globalize_path(path))
	print("kaydedildi: ", path)


func _run() -> void:
	player = run.player
	player.stats.set_base("max_health", 99.0)
	player.health = 99
	await _frames(30)
	# Kat 4'ün Gölge odasına git (dövüşsüz): kule olayını başlat
	run.current = FloorPlan.index_of(3, 5)
	run.dev_next_floor()
	await _frames(40)
	var idx := FloorPlan.index_of(4, FloorPlan.ROOMS_PER_FLOOR - 1)
	run.current = idx - 1
	var boss := run._build_room(idx)
	run._enter_room(idx, true, false)
	await _frames(10)
	run.get_tree().call_group("enemies", "queue_free")
	boss.abort_waves()
	boss.hold_exit = false
	boss.force_clear()
	player.global_position = boss.global_position + Vector2(800.0, 600.0)
	run.start_end_event(boss)
	var fl := boss.get_node("Flood") as FloodEvent
	await _frames(90)
	await _shot("t1_dip")
	var pl: Dictionary = fl.plan
	var rungs: Array = pl["rungs"]
	for k in [10, 22, 30]:
		var r: Rect2 = rungs[k]
		player.global_position = boss.global_position + Vector2(r.get_center().x, r.position.y - 30.0)
		player.velocity = Vector2.ZERO
		await _frames(110)
		await _shot("t2_orta_%d" % k)
	var walk: Rect2 = pl["walk"]
	player.global_position = boss.global_position + Vector2(walk.end.x - 220.0, walk.position.y - 30.0)
	player.velocity = Vector2.ZERO
	await _frames(110)
	await _shot("t3_tepe")
	var pit: Rect2 = pl["pit"]
	player.global_position = boss.global_position + Vector2(walk.end.x - 40.0, walk.position.y - 30.0)
	player.velocity = Vector2.ZERO
	await _frames(14)
	await _shot("t4_cukur_kenar")
	# Çukura düş (oyuncu scripted: girdi yok, elle yerleştir)
	player.global_position = boss.global_position + Vector2(pit.get_center().x, walk.position.y - 40.0)
	player.velocity = Vector2.ZERO
	# Düşüş: geçişi bekle, Slime'a iniş anlarını çek
	for i in 400:
		await _frames(1)
		if run._drop_active:
			break
	await _frames(20)
	await _shot("t5_dusus_1")
	await _frames(14)
	await _shot("t5_dusus_2")
	await _frames(14)
	await _shot("t5_dusus_3")
	await _frames(10)
	await _shot("t5_dusus_4")
	await _frames(60)
	await _shot("t5_dusus_5")
	get_tree().quit()
