extends Node
## Açılış ekranı ve ana menü görüntüleri.
var out_dir := "user://shots"


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/%s.png" % [out_dir, n]))
	print("kaydedildi: ", n)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var sp := load("res://ui/menu/splash.tscn").instantiate() as Splash
	add_child(sp)
	for t in [1.8, 4.2, 5.8]:
		sp._t = t
		await get_tree().process_frame
		await get_tree().process_frame
		await _shot("m_splash_%d" % int(t * 10))
	sp.queue_free()
	var mm := load("res://ui/menu/main_menu.tscn").instantiate() as MainMenu
	add_child(mm)
	for i in 40:
		await get_tree().process_frame
	await _shot("m_title")
	mm.press("down")
	for i in 20:
		await get_tree().process_frame
	await _shot("m_title2")
	mm.press("up")
	mm.press("accept")
	for i in 40:
		await get_tree().process_frame
	await _shot("m_slots")
	get_tree().quit()
