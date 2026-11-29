extends Node
## Lobi olayları ve kat sonu olayları ekran görüntüleri (konuşma kutusu, taş yağışı, ışıkların sönmesi, altın yağmuru, su baskını, slime).
## Çalıştırma (sanal ekranla):
##   xvfb-run -a -s "-screen 0 1280x720x24" env LIBGL_ALWAYS_SOFTWARE=1 \
##     godot --path . --rendering-driver opengl3 --fixed-fps 60 res://tools/screenshots_events.tscn -- /cikti/klasoru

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
	run.seed_value = 20261129
	(run.get_node("Player") as Player).scripted = true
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


func _goto_floor(f: int) -> void:
	run.current = FloorPlan.index_of(f - 1, 5)
	run.dev_next_floor()
	await _frames(70)
	player.health = 99


func _lobby_event(f: int) -> void:
	await _goto_floor(f)
	var room := run.current_room()
	var npc: Npc = null
	for c in room.get_children():
		if c is Npc and (c as Npc).has_meta("event"):
			npc = c
	if npc == null:
		print("olay yok: kat ", f)
		await _shot("e_kat%d_olaysiz" % f)
		return
	player.global_position = npc.global_position + Vector2(-70.0, -10.0)
	await _frames(40)
	await _shot("e_kat%d_lobi_%s" % [f, str(npc.get_meta("event"))])
	player.interacted.emit()
	await _frames(40)
	await _shot("e_kat%d_konusma" % f)
	run.hud.dialogue_menu.close()
	await _frames(4)


func _end_event(f: int, shot_name: String, wait_frames: int) -> void:
	await _goto_floor(f)
	var room := run.current_room()
	player.global_position = Vector2(room.rect.position.x + 600.0, 600.0)
	if not run.start_end_event(room):
		print("olay baslamadi: kat ", f)
	await _frames(wait_frames)
	await _shot(shot_name)
	await _frames(wait_frames)
	await _shot(shot_name + "_b")


func _run() -> void:
	player = run.player
	player.stats.set_base("max_health", 99.0)
	player.health = 99
	await _frames(30)
	for f in [3, 9, 12, 13, 15]:
		await _lobby_event(f)
	await _goto_floor(5)
	await _shot("e_kat5_slime")
	await _end_event(4, "e_su_baskini", 90)
	await _end_event(7, "e_altin_yagmuru", 90)
	await _end_event(10, "e_tas_yagisi", 120)
	await _end_event(11, "e_isiklar_sondu", 120)
	await _end_event(14, "e_ruzgar", 80)
	get_tree().quit()
