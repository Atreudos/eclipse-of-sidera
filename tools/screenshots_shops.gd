extends Node
## Ödül ve dükkân menüleri ekran görüntüleri (yerleşimi gözle kontrol etmek için; boss savaşını oynatmaz, menüleri doğrudan açar).
## Çalıştırma (sanal ekranla):
##   xvfb-run -a -s "-screen 0 1280x720x24" env LIBGL_ALWAYS_SOFTWARE=1 \
##     godot --path . --rendering-driver opengl3 --fixed-fps 60 res://tools/screenshots_shops.tscn -- /cikti/klasoru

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
	run.seed_value = 20261027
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


func _run() -> void:
	player = run.player
	player.stats.set_base("max_health", 5.0)
	player.health = 5
	player.gold = 137
	await _frames(20)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Ödül: iki seçenek
	var rm := run.hud.reward_menu
	var c := RewardChoice.generate(rng, 2, player.inventory.owned_ids(), GameState.umbra_ids())
	rm.open_reward(player, c)
	await _frames(4)
	await _shot("s0_odul_acilis")
	await _frames(40)
	await _shot("s1_odul")
	rm.focus(1)
	await _frames(30)
	await _shot("s2_odul_ikinci")
	rm.close()
	# Ödül: üç seçenek (en dar durum)
	var c3 := RewardChoice.generate(rng, 3, player.inventory.owned_ids(), GameState.umbra_ids())
	rm.open_reward(player, c3)
	await _frames(40)
	await _shot("s3_odul_uc")
	rm.close()
	await _frames(4)
	# Dükkân
	var stock := ShopStock.generate(rng, 5, player.inventory.owned_ids(), GameState.umbra_ids(), player.loadout)
	stock.add_weapon_offers(player.loadout, 5)
	var sm := run.hud.shop_menu
	sm.open_shop(player, stock)
	await _frames(40)
	await _shot("s4_dukkan")
	sm.focus(stock.size() - 1)
	await _frames(10)
	await _shot("s5_dukkan_silah")
	sm.focus(0)
	sm.buy_cursor()
	await _frames(10)
	await _shot("s6_dukkan_satin_alindi")
	sm.close()
	get_tree().quit()
