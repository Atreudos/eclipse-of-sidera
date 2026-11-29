extends Node
## Sınırsız kip ekran görüntüleri: savaş, dalga arası dükkân.
## Çalıştırma (sanal ekranla):
##   xvfb-run -a -s "-screen 0 1280x720x24" env LIBGL_ALWAYS_SOFTWARE=1 \
##     godot --path . --rendering-driver opengl3 --fixed-fps 60 res://tools/screenshots_endless.tscn -- /cikti/klasoru

const ENDLESS := preload("res://levels/endless.tscn")

var out_dir := "user://shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	Hitstop.enabled = false
	var run := ENDLESS.instantiate() as EndlessRun
	run.seed_value = 4242
	(run.get_node("Player") as Player).scripted = true
	add_child(run)
	_go(run)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/%s.png" % [out_dir, shot_name]))
	print("kaydedildi: ", shot_name)


func _go(run: EndlessRun) -> void:
	var p := run.get_node("Player") as Player
	p.stats.set_base("max_health", 20.0)
	p.health = 20
	await _frames(240)
	await _shot("n1_dalga1_savas")
	run.wave = 5
	run._on_room_cleared(run.arena)
	p.global_position = Vector2(run.arena.shop.global_position.x - 120.0, 600.0)
	await _frames(90)
	await _shot("n2_dalga_arasi_dukkan")
	get_tree().quit()
