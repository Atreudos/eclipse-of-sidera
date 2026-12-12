extends Node
## Dayanıklılık botu: GERÇEK dövüş. Ölümsüz oyuncu her odada düşmana/patrona koşar, vurur, parry/dash/zıplama basar.
## Amaç: düşman ve patron kodunu her katta uzun süre çalıştırıp motor hatası (SCRIPT ERROR) yakalamak. Çalıştırma:
##   godot --headless --fixed-fps 60 res://tools/soak.tscn -- <tohum> <kat_baslangic> <kat_bitis> 2>&1 | grep -v ObjectDB
## Çıktıda "SCRIPT ERROR" yoksa temizdir.

const RUN := preload("res://levels/run.tscn")
const FIGHT_FRAMES := 600
const BOSS_FRAMES := 1500

var run: RunController
var player: Player
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var seed_v := int(args[0]) if args.size() > 0 else 11
	var f0 := int(args[1]) if args.size() > 1 else 1
	var f1 := int(args[2]) if args.size() > 2 else 18
	rng.seed = seed_v
	Hitstop.enabled = false
	GameState.god_mode = true
	run = RUN.instantiate() as RunController
	run.seed_value = seed_v
	# İsteğe bağlı 4. argüman: virgüllü yerleşim listesi → kat f0..f1'deki bulmacasız savaş odalarına sırayla zorlanır (örn. tepeler,cukur,magara).
	var forced: PackedStringArray = args[3].split(",") if args.size() > 3 else PackedStringArray()
	run.floors_enabled = true
	(run.get_node("Player") as Player).scripted = true
	add_child(run)
	if not forced.is_empty():
		var k := 0
		for f in range(f0, f1 + 1):
			for sl in range(2, 6):
				var idx := FloorPlan.index_of(f, sl)
				if int(run.loc_of(idx)["kind"]) == FloorPlan.Kind.COMBAT and run.puzzle_kind_of(idx) == "":
					run.dev_layouts[idx] = forced[k % forced.size()]
					k += 1
	_go(f0, f1)


func _dismiss() -> void:
	if ItemView.active_menu != null:
		ItemView.active_menu.close()


func _nearest_enemy() -> Node2D:
	var best: Node2D = null
	var bd := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		var n := e as Node2D
		if n == null or not is_instance_valid(n) or ("dead" in n and bool(n.get("dead"))):
			continue
		var d := n.global_position.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = n
	return best


func _fight(frames: int, room: Room) -> void:
	for i in frames:
		_dismiss()
		player.health = player.stats.value("max_health") as int
		var it := player.intent
		var tgt := _nearest_enemy()
		it.move_x = 0.0
		if tgt != null:
			var dx := tgt.global_position.x - player.global_position.x
			it.move_x = clampf(dx / 60.0, -1.0, 1.0) if absf(dx) > 70.0 else 0.0
			player.facing = 1 if dx >= 0.0 else -1
			if absf(dx) < 130.0 and i % 7 == 0:
				it.attack_pressed = true
			if i % 11 == 0 and rng.randf() < 0.5:
				it.attack2_pressed = true
		if i % 37 == 0 and rng.randf() < 0.6:
			it.jump_pressed = true
			it.jump_held = true
		elif i % 37 == 12:
			it.jump_held = false
		if i % 90 == 45:
			it.dash_pressed = true
		if i % 53 == 20:
			it.parry_pressed = true
		await get_tree().physics_frame
		if room.is_cleared() and tgt == null and i > 60:
			break
	it_reset()


func it_reset() -> void:
	player.intent.move_x = 0.0
	player.intent.jump_held = false


func _go(f0: int, f1: int) -> void:
	player = run.player
	player.stats.set_base("max_health", 99.0)
	player.health = 99
	await get_tree().physics_frame
	for floor_no in range(f0, f1 + 1):
		if floor_no > 1 or f0 > 1:
			run.current = FloorPlan.index_of(floor_no - 1, 5)
			run.dev_next_floor()
			for k in 10:
				await get_tree().physics_frame
		for slot in range(1, 6):
			var room := run.current_room()
			if room == null:
				break
			var target_slot := slot
			# Önceki odadan kapıdan geç.
			if slot > 1 or true:
				var from := run.current
				var prev := run.rooms[from] as Room
				if prev.kind != FloorPlan.Kind.LOBBY or slot == 1:
					pass
			var cur := run.current_room()
			if cur.kind == FloorPlan.Kind.LOBBY or slot == 1:
				# Lobiden savaş odasına yürü.
				var from := run.current
				var lobby := run.rooms[from] as Room
				player.global_position = Vector2(lobby.rect.end.x - 150.0, 612.0)
				player.facing = 1
				player.intent.move_x = 1.0
				for i in 240:
					_dismiss()
					await get_tree().physics_frame
					if run.current != from:
						break
				player.intent.move_x = 0.0
			var r2 := run.current_room()
			var boss := r2.kind == FloorPlan.Kind.BOSS
			for i in 30:
				await get_tree().physics_frame
			await _fight(BOSS_FRAMES if boss else FIGHT_FRAMES, r2)
			print("  oda %d (%s) kat %d: %s, yaşayan düşman %d" % [r2.index, r2.layout_id, floor_no, "temizlendi" if r2.is_cleared() else "TEMİZLENMEDİ", get_tree().get_nodes_in_group("enemies").size()])
			run.skip_room()
			if r2.key_needed and not r2.key_taken:
				r2.give_key()
			for i in 10:
				_dismiss()
				await get_tree().physics_frame
			if boss:
				break
			# Sonraki odaya geç.
			var from2 := run.current
			player.global_position = Vector2(r2.rect.end.x - 150.0, 612.0)
			player.facing = 1
			player.intent.move_x = 1.0
			for i in 240:
				_dismiss()
				await get_tree().physics_frame
				if run.current != from2:
					break
			player.intent.move_x = 0.0
		print("kat %d tamam" % floor_no)
	print("SOAK BİTTİ")
	get_tree().quit()
