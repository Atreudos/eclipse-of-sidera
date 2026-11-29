extends Node2D
## Başak / Oğlak / Balık'ın önemli anları: kalkan + büyü bağı, çömelme, şok dalgası, Balık'ın dalışı.
## Çalıştırma: xvfb-run -a -s "-screen 0 1280x720x24" env LIBGL_ALWAYS_SOFTWARE=1 godot --path . --rendering-driver opengl3 --fixed-fps 60 res://tools/screenshots_enemies.tscn -- /cikti/klasoru

var out_dir := "user://shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.09, 0.14)
	bg.size = Vector2(1280, 720)
	bg.z_index = -10
	add_child(bg)
	var ground := StaticBody2D.new()
	ground.collision_layer = 1
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(3000, 100)
	cs.shape = rs
	cs.position = Vector2(640, 690)
	ground.add_child(cs)
	add_child(ground)
	var gl := ColorRect.new()
	gl.color = Color(0.25, 0.22, 0.32)
	gl.position = Vector2(0, 640)
	gl.size = Vector2(1280, 80)
	gl.z_index = -5
	add_child(gl)
	var p := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
	p.scripted = true
	add_child(p)
	p.global_position = Vector2(200, 612)
	# Sahne 1: Başak büyü yapıyor, Boğa'da kalkan var
	var ally := (load("res://actors/enemies/taurus.tscn") as PackedScene).instantiate() as EnemyBase
	ally.set_physics_process(false)
	add_child(ally)
	ally.global_position = Vector2(760, 612)
	var ally2 := (load("res://actors/enemies/taurus.tscn") as PackedScene).instantiate() as EnemyBase
	ally2.set_physics_process(false)
	add_child(ally2)
	ally2.global_position = Vector2(640, 612)
	ally2.give_ward()
	var v := (load("res://actors/enemies/virgo.tscn") as PackedScene).instantiate() as Virgo
	add_child(v)
	v.global_position = Vector2(900, 612)
	v._ward_cd = 0.0
	var pis := (load("res://actors/enemies/pisces.tscn") as PackedScene).instantiate() as Pisces
	add_child(pis)
	pis.global_position = Vector2(400, 480)
	pis._cooldown = 99.0
	await _wait(0.5)
	await _shot("virgo_cast")
	pis._cooldown = 0.0
	for i in 200:
		await get_tree().physics_frame
		if pis._phase == Pisces.Phase.TELEGRAPH:
			break
	await _shot("pisces_telegraph")
	for i in 200:
		await get_tree().physics_frame
		if pis._phase == Pisces.Phase.DIVE:
			break
	await _wait(0.1)
	await _shot("pisces_dive")
	v.queue_free()
	ally.queue_free()
	ally2.queue_free()
	pis.queue_free()
	var c := (load("res://actors/enemies/capricorn.tscn") as PackedScene).instantiate() as Capricorn
	add_child(c)
	c.global_position = Vector2(700, 612)
	c._cooldown = 0.0
	for i in 200:
		await get_tree().physics_frame
		if c._phase == Capricorn.Phase.CROUCH:
			break
	await _shot("capricorn_crouch")
	for i in 200:
		await get_tree().physics_frame
		if c._phase == Capricorn.Phase.RECOVER:
			break
	await _wait(0.25)
	await _shot("capricorn_slam")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out_dir + "/" + name + ".png"))
