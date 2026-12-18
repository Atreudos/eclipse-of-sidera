extends Node
## Hikâye sahnelerinin (açılış + final) beat'lerini tek tek görüntüler: her beat'in son hâli (tüm satırlar yazılmış).
## Çalıştırma (sanal ekranla):
##   xvfb-run -a -s "-screen 0 1280x720x24" env LIBGL_ALWAYS_SOFTWARE=1 \
##     godot --path . --rendering-driver opengl3 --fixed-fps 60 res://tools/screenshots_story.tscn -- /cikti/klasoru

var out_dir := "user://shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	_run()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [out_dir, shot_name]
	img.save_png(ProjectSettings.globalize_path(path))
	print("kaydedildi: ", path)


func _snap(prefix: String, beats: Array) -> void:
	for i in beats.size():
		var sc := StoryScene.new()
		sc.beats = [beats[i]]
		sc.play_sounds = false
		add_child(sc)
		var guard := 0
		while sc._state != StoryScene.State.PLAY and guard < 200:
			await _frames(1)
			guard += 1
		var b: Dictionary = sc.beats[0]
		var span := float((b["args"] as Dictionary).get("span", 4.0))
		sc._beat_t = span * 0.85
		var last := sc._entries.size() - 1
		sc._line = last
		sc._chars = float(((sc._entries[last] as Dictionary)["t"] as String).length())
		await _frames(4)
		await _shot("%s_%02d" % [prefix, i])
		sc.queue_free()
		await _frames(2)


func _run() -> void:
	await _snap("intro", StoryScripts.intro())
	await _snap("final", StoryScripts.final_boss(true))
	get_tree().quit()
