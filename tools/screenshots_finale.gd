extends Node
## Gerçek koşuda final sahnesi (12. kat Gölge odası), ikinci evre çığlığı ve ölüm ekranı fısıltısı. Çalıştırma:
## xvfb-run -a -s "-screen 0 1280x720x24" env LIBGL_ALWAYS_SOFTWARE=1 godot --path . --rendering-driver opengl3 --fixed-fps 60 res://tools/screenshots_finale.tscn -- /cikti/klasoru

const RUN := preload("res://levels/run.tscn")

var out_dir := "user://shots"
var run: RunController


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	Hitstop.enabled = false
	Story.reset_fallback()
	run = RUN.instantiate() as RunController
	run.seed_value = 20261218
	(run.get_node("Player") as Player).scripted = true
	add_child(run)
	_run()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/%s.png" % [out_dir, shot_name]))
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
	await _frames(20)
	run.story_enabled = true
	run.player.stats.set_base("max_health", 99.0)
	run.player.health = 99
	_goto(FloorPlan.index_of(FloorPlan.FLOOR_COUNT, 5))
	await _frames(10)
	print("sahne oynuyor: ", run.final_cut != null, " duraklatıldı: ", get_tree().paused)
	await _wait(3.4)
	await _shot("cut_a")
	if run.final_cut != null:
		run.final_cut.skip()
	await _wait(1.6)
	await _shot("cut_after")
	await _wait(3.0)
	var boss: Node = null
	for e in get_tree().get_nodes_in_group("boss"):
		boss = e
	EventBus.boss_phase.emit(boss if boss != null else run, 2)
	await _wait(0.6)
	await _shot("phase2")
	# Ölüm ekranı fısıltısı
	var layer := CanvasLayer.new()
	layer.layer = 130
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.06, 0.12)
	bg.size = Vector2(1280, 720)
	layer.add_child(bg)
	var ov := RunOverlay.new()
	ov.size = Vector2(1280, 720)
	ov.dead = true
	ov.whisper = NpcTalk.death_whisper(3)
	ov.summary = {"kills": 112, "rooms_cleared": 18, "best_combo": 14, "time": 1710.0, "floor": 4, "room": 6}
	layer.add_child(ov)
	await _frames(2)
	ov._dead_t = 3.2
	await _frames(2)
	await _shot("death")
	get_tree().quit()
