extends Node
## Hareket/kamera cilası ekran görüntüleri: dash hayalet izi, zıplama/iniş ezilmesi, W/S bakışı, kalabalıkta açılma, ölüm yaklaşması.
## Çalıştırma (sanal ekranla):
##   xvfb-run -a -s "-screen 0 1280x720x24" env LIBGL_ALWAYS_SOFTWARE=1 \
##     godot --path . --rendering-driver opengl3 --fixed-fps 60 res://tools/screenshots_feel.tscn -- /cikti/klasoru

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
	run.seed_value = 20261023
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
	print("kaydedildi: ", path, " zoom=", run.camera.zoom.x, " cam=", run.camera.center())


func _run() -> void:
	player = run.player
	player.stats.set_base("max_health", 99.0)
	player.health = 99
	await _frames(30)
	# Dash: hayalet izi
	player.intent.move_x = 1.0
	await _frames(12)
	player.intent.dash_pressed = true
	await _frames(4)
	await _shot("f1_dash_izi")
	await _frames(3)
	await _shot("f1b_dash_izi")
	player.intent.move_x = 0.0
	await _frames(40)
	# Zıplama: uzama; iniş: ezilme
	player.intent.jump_pressed = true
	player.intent.jump_held = true
	await _frames(3)
	await _shot("f2_ziplama_uzama")
	player.intent.jump_held = false
	await _frames(70)
	await _shot("f3_havada")
	for i in 60:
		await get_tree().physics_frame
		if player.is_on_floor():
			break
	await _shot("f4_inis_ezilme")
	await _frames(60)
	# W/S bakışı (kamera aşağı / yukarı)
	await _shot("f5_normal")
	player.intent.aim_y = -1.0
	await _frames(60)
	await _shot("f6_yukari_bak")
	player.intent.aim_y = 1.0
	await _frames(80)
	await _shot("f7_asagi_bak")
	player.intent.aim_y = 0.0
	await _frames(60)
	# Ölüm sinematiği
	player.stats.set_base("max_health", 1.0)
	player.health = 1
	player.take_damage(3, null)
	await _frames(10)
	await _shot("f8_olum_basi")
	await _frames(40)
	await _shot("f9_olum_yaklasma")
	await _frames(40)
	await _shot("f10_olum_ekrani")
	get_tree().quit()
