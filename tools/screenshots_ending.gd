extends Node2D
## Oyun sonu: kapanış kartları, son başlığı ve özet ekranı. Çalıştırma:
## xvfb-run -a -s "-screen 0 1280x720x24" env LIBGL_ALWAYS_SOFTWARE=1 godot --path . --rendering-driver opengl3 --fixed-fps 60 res://tools/screenshots_ending.tscn -- /cikti/klasoru

var out_dir := "user://shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var layer := CanvasLayer.new()
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.1, 0.2)
	bg.size = Vector2(1280, 720)
	layer.add_child(bg)
	var ov := RunOverlay.new()
	ov.size = Vector2(1280, 720)
	ov.victory = true
	ov.ending = "birlikte"
	ov.shards = 11
	ov.summary = {"kills": 212, "rooms_cleared": 98, "best_combo": 31, "time": 3710.0, "floor": 18, "room": 6}
	layer.add_child(ov)
	await get_tree().process_frame
	for ending in ["birlikte", "yen", "tutulma"]:
		ov.ending = ending
		for spec in [["card1", 1.8], ["card5", 4.0 * RunOverlay.CARD_T + 2.0]]:
			ov._victory_t = float(spec[1])
			await get_tree().process_frame
			await _shot("%s_%s" % [ending, spec[0]])
	ov.ending = "birlikte"
	ov._victory_t = 5.0 * RunOverlay.CARD_T + 0.6
	await get_tree().process_frame
	await _shot("title")
	ov._victory_t = ov.epilogue_time() + 3.0
	await get_tree().process_frame
	await _shot("summary")
	get_tree().quit()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out_dir + "/" + name + ".png"))
