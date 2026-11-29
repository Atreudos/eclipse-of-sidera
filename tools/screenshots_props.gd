extends Node2D
## Esprili eşyaların (Prop) yer tutucu çizimleri yan yana: tek ekran görüntüsü.
## Çalıştırma: xvfb-run -a -s "-screen 0 1280x720x24" env LIBGL_ALWAYS_SOFTWARE=1 godot --path . --rendering-driver opengl3 res://tools/screenshots_props.tscn -- /cikti/klasoru


func _ready() -> void:
	var out_dir := "user://shots"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.09, 0.14)
	bg.size = Vector2(1280, 720)
	bg.z_index = -10
	add_child(bg)
	var x := 90.0
	for k in Prop.KINDS:
		var p := Prop.new()
		p.kind = str(k)
		p.tint = Color(0.62, 0.56, 0.74)
		p.position = Vector2(x, 400.0)
		add_child(p)
		var l := Label.new()
		l.text = str(k)
		l.position = Vector2(x - 30.0, 415.0)
		add_child(l)
		x += 95.0
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out_dir + "/props.png"))
	get_tree().quit()
