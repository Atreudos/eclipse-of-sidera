extends Node
## Oda galerisi: her yerleşimi ve katı tek karede, odanın tamamı görünecek şekilde çeker (şekil/tema karşılaştırması için).
## Çalıştırma (sanal ekranla):
##   xvfb-run -a -s "-screen 0 1280x720x24" env LIBGL_ALWAYS_SOFTWARE=1 \
##     godot --path . --rendering-driver opengl3 res://tools/screenshots_rooms.tscn -- /cikti/klasoru [yerleşim:kat ...]
## Argümanlarda `yerleşim:kat` çiftleri verilirse yalnız onlar çekilir; verilmezse DEFAULT listesi.

const DEFAULT := ["iki_kule:1", "orta_kule:4", "basamak:7", "balkon:10", "sarnic:12", "kopru:2"]

var out_dir := "user://shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var list: Array = []
	for a in args:
		if a.contains(":"):
			list.append(a)
		else:
			out_dir = a
	if list.is_empty():
		list = DEFAULT
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	Hitstop.enabled = false
	_run(list)


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [out_dir, shot_name]
	img.save_png(ProjectSettings.globalize_path(path))
	print("kaydedildi: ", path)


func _run(list: Array) -> void:
	for entry in list:
		var parts: PackedStringArray = str(entry).split(":")
		var layout := parts[0]
		var f := int(parts[1])
		var world := Node2D.new()
		add_child(world)
		var enemies := Node2D.new()
		world.add_child(enemies)
		var rng := RandomNumberGenerator.new()
		rng.seed = 1234 + f
		var room := Room.new()
		world.add_child(room)
		var kind := FloorPlan.Kind.COMBAT
		var opts := {"kind": kind, "floor": f, "slot": 2, "theme": FloorPlan.theme_of(f), "palette": Room.palette_for_floor(f), "left_wall": true}
		if layout.begins_with("bulmaca_"):
			opts["puzzle"] = "parkur" if layout.begins_with("bulmaca_parkur") else "parry"
		room.build(2 + f * 6, 0.0, layout, enemies, rng, [], opts)
		var w := RoomLayouts.width_of(layout)
		var cam := Camera2D.new()
		var z := minf(1280.0 / (w + 60.0), 720.0 / 800.0)
		cam.zoom = Vector2(z, z)
		cam.position = Vector2(w * 0.5, 330.0)
		world.add_child(cam)
		cam.make_current()
		for i in 6:
			await get_tree().process_frame
		await _shot("%s_kat%d" % [layout, f])
		world.queue_free()
		await get_tree().process_frame
	get_tree().quit()
