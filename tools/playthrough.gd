extends Node
## Tam koşu botu: 12 katı da sırayla geçer (odaları atlar, kapılardan yürür, Gölge ödülünü alır, kat geçidinden iner).
## Takılma ve motor hatalarını görmek içindir. Çalıştırma:
##   xvfb-run -a -s "-screen 0 1280x720x24" env LIBGL_ALWAYS_SOFTWARE=1 \
##     godot --path . --rendering-driver opengl3 --fixed-fps 60 res://tools/playthrough.tscn -- <tohum> 2>&1 | grep -v ObjectDB

const RUN := preload("res://levels/run.tscn")

var run: RunController
var stuck := 0


func _ready() -> void:
	Hitstop.enabled = false
	run = RUN.instantiate() as RunController
	var args := OS.get_cmdline_user_args()
	run.seed_value = int(args[0]) if args.size() > 0 else 777
	run.floors_enabled = true
	(run.get_node("Player") as Player).scripted = true
	add_child(run)
	_go()


## Açık bir konuşma/menü oyunu durdurur; gerçek oyuncu E/Esc'e basar, bot kapatır.
func _dismiss() -> void:
	if ItemView.active_menu != null:
		ItemView.active_menu.close()


func _frames(n: int) -> void:
	for i in n:
		_dismiss()
		await get_tree().physics_frame


func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		_dismiss()
		await get_tree().physics_frame
	return cond.call()


func _go() -> void:
	var p := run.player
	p.stats.set_base("max_health", 99.0)
	p.health = 99
	await _frames(10)
	for floor_no in range(1, StoryFloors.FLOOR_TITLES.size() + 1):
		var t0 := Time.get_ticks_msec()
		for slot in 6:
			var room := run.current_room()
			if room == null:
				break
			p.health = 99
			if slot > 0 and slot < 5:
				await _until(func() -> bool: return room.pending_count() == 0 and room.alive_count() > 0, 400)
			if slot > 0:
				run.skip_room()
				if room.key_needed and not room.key_taken:
					room.give_key()
				await _frames(3)
			if slot == 5:
				break
			var from := run.current
			p.global_position = Vector2(room.rect.end.x - 150.0, 612.0)
			p.facing = 1
			p.intent.move_x = 1.0
			var ok := await _until(func() -> bool: return run.current == from + 1, 240)
			p.intent.move_x = 0.0
			if not ok:
				stuck += 1
				print("TAKILDI: kat %d oda %d" % [floor_no, slot])
				break
		var boss := run.current_room()
		if boss != null and boss.kind == FloorPlan.Kind.BOSS:
			await _until(func() -> bool: return boss.pending_count() == 0 and boss.alive_count() > 0, 600)
			run.skip_room()
			await _until(func() -> bool: return run.reward_choice != null, 300)
			if run.reward_choice != null:
				run.take_reward(0)
			await _frames(20)
			if boss.lantern != null:
				await _until(func() -> bool: return boss.lantern.is_ready(), 120)
				run.dev_light_lantern()
				await _until(func() -> bool: return boss.floor_exit != null and boss.floor_exit.is_open(), 400)
			if boss.floor_exit == null:
				# Son kat: geçit yok; ZİRVE kapısı açılır, finali bitirince zafer ekranı gelir.
				run.dev_finale("birlikte")
				var won := await _until(func() -> bool: return run.victory_shown, 1500)
				print("SON KAT: zafer ekranı=%s" % str(won))
				break
			p.global_position = boss.floor_exit.global_position + Vector2(0.0, -12.0)
			var before := run.current_floor()
			var started := run.descend()
			await _until(func() -> bool: return run.current_floor() != before or floor_no == StoryFloors.FLOOR_TITLES.size(), 400)
			print("kat %d bitti (%.1f sn) descend=%s -> kat %d" % [floor_no, float(Time.get_ticks_msec() - t0) / 1000.0, str(started), run.current_floor()])
		else:
			stuck += 1
			print("TAKILDI: kat %d patron odasına varılamadı" % floor_no)
			break
	print("BİTTİ takılma=%d" % stuck)
	get_tree().quit()
