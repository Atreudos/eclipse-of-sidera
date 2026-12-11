class_name PuzzleLogic
extends Node2D
## Bir bulmaca odasının mantığı. Oda içinde (oda-yerel koordinat) kurulur; çözülünce `solved` gelir.
## Türler (`spec_for(kat, tür)`):
##   parry    Kule altın mermi atar; PARRY'le, mermi kuleye döner, aradaki kristali yakar (kristal `hits` vuruş ister).
##   stars    Yıldızların sırası parlayarak gösterilir; aynı sırayla kılıçla vur. Yanlış vuruş sıfırlar. 10 sn'de bir ipucu tekrar eder.
##   simon    Yıldız sırası TEK TEK büyür (1, 2, 3 ... adım): gösterileni tekrarla; yanlışta turu baştan dener.
##   balance  İki kule iki yandan atar; iki kristal AYNI ANDA yanık olmalı (kristal `window` sn sonra söner).
##   parkur   Platformlardaki basınç plakalarının hepsine `plate_time` sn içinde bas (ilk plakadan itibaren sayar). Süre dolarsa plakalar söner.
##   mix      Sol şerit (parry) + yıldız sırası birlikte.
##   lights   IŞIK ZİNCİRİ: bir yıldıza vurmak onu ve iki KOMŞUSUNU çevirir (yanıksa söner, sönükse yanar). Hepsini yak.
##   rhythm   RİTİM: yıldızlardan biri sırayla parlar (hızla yer değiştirir); yalnız PARLAYAN yıldıza vurunca yanar. Yanmayana vurursan hepsi söner.
##   sum      TOPLAM: yıldızlarda sayılar var; yakılanların toplamı HEDEF sayıya eşit olmalı. Aşarsan hepsi söner.

signal solved
signal progress(text: String)
signal failed

const FLOOR_Y := 640.0
const MID_Y := FLOOR_Y - 55.0
const STAR_Y := FLOOR_Y - 70.0
const SHOW_STEP := 0.7
const SHOW_EVERY := 10.0
const PLATE_RADIUS := 44.0
## `_show_t` durumları: IDLE (ipucu yok), IDLE'dan büyük negatif (gösterimden önce duraklama), 0 ve üstü (gösteriliyor).
const IDLE := -10.0

## Bu kattan sonra parkur plakaları sırayla basılır (1, 2, 3...) ve zincir yedi platformdur.
const ORDERED_FROM_FLOOR := 9

const KINDS := ["parry", "stars", "simon", "balance", "parkur", "mix", "lights", "sum", "rhythm", "memory"]
const KIND_TITLES := {
	"parry": "PARRY ANAHTARI", "stars": "YILDIZ SIRASI", "simon": "YILDIZ YANKISI",
	"balance": "DENGE", "parkur": "BASINÇ PARKURU", "mix": "ÇİFT KİLİT", "lights": "IŞIK ZİNCİRİ", "sum": "TOPLAM", "rhythm": "RİTİM", "memory": "HAFIZA",
}

var spec: Dictionary = {}
var width := 2000.0
var towers: Array[PuzzleTower] = []
var crystals: Array[PuzzleTarget] = []
var stars: Array[PuzzleTarget] = []
var plates: Array[Vector2] = []
var plate_lit: Array[bool] = []
var seq: Array[int] = []
var is_solved := false
## false iken kuleler ateş etmez, sayaçlar işlemez (oda henüz başlamadı).
var running := true

var _hits: Array[int] = []
var _lit_left: Array[float] = []
var _progress := 0
var _round := 1
var _stars_done := false
var _show_t := IDLE
var _show_n := 0
var _idle_t := 0.0
var _plate_clock := -1.0
var _t := 0.0
var _player: Player
## "sum": her yıldızın sayısı ve hedef toplam. "lights": başlangıç düzeninin çözümü (hangi yıldızlara vurulmalı).
var values: Array[int] = []
var target_sum := 0
var lights_solution: Array[int] = []
## "rhythm": şu an parlayan yıldız, son parlayan (kısa tolerans), adım sayacı.
var rhythm_active := -1
var _rh_prev := -1
var _rh_prev_t := 0.0
var _rh_t := 0.0
var _rh_rng := RandomNumberGenerator.new()


## Bu kat için uygun bulmaca türleri (perdeye göre).
static func kinds_for(floor_no: int) -> Array:
	match NpcTalk.act_of(floor_no):
		0:
			return ["parry", "parkur"]
		1:
			return ["stars", "simon", "parkur", "sum"]
		2:
			return ["balance", "simon", "parry", "lights", "memory"]
		3:
			return ["stars", "simon", "parkur", "balance", "lights", "sum", "rhythm", "memory"]
	return ["mix", "simon", "parkur", "lights", "sum", "rhythm", "memory"]


static func pick_kind(floor_no: int, rng: RandomNumberGenerator) -> String:
	var pool := kinds_for(floor_no)
	return str(pool[rng.randi_range(0, pool.size() - 1)])


## Türün oda yerleşimi: parkur platform zinciri ister, diğerleri düz geniş oda.
static func layout_for_kind(kind_name: String, floor_no: int = 1) -> String:
	if kind_name != "parkur":
		return "bulmaca_duz"
	return "bulmaca_parkur_kule" if floor_no >= ORDERED_FROM_FLOOR else "bulmaca_parkur"


## Tür ve kata göre tarif: {"kind", "lanes": ["L"/"R"], "hits", "balance", "window", "interval", "stars", "grow", "plates", "plate_time"}
static func spec_for(floor_no: int, kind_name: String) -> Dictionary:
	var f := clampi(floor_no, 1, 18)
	var interval := clampf(3.0 - 0.07 * float(f), 1.9, 2.9)
	var s := {"kind": kind_name, "lanes": [], "hits": 1, "balance": false, "window": 0.0, "interval": interval, "stars": 0, "grow": false, "plates": 0, "plate_time": 0.0}
	# Zorluk: bir kademe sıkı. Sıralı bulmacalarda yıldız sayısı 5-8, gösterim hızlı, ipucu seyrek; parry'de iki kule ve çok vuruş.
	match kind_name:
		"parry":
			# Kat 2: tek kule, 2 vuruş. Kat 3+: İKİ kule (sağ + sol), ikisi de yanmalı; kat arttıkça vuruş ve mermi hızı artar.
			s["lanes"] = ["R"] if f < 3 else ["R", "L"]
			s["hits"] = 2 if f < 6 else (3 if f < 10 else 4)
			s["speed"] = clampf(340.0 + 10.0 * float(f), 340.0, 480.0)
		"stars":
			s["stars"] = clampi(5 + (f - 1) / 3, 5, 8)
			s["hint_every"] = 14.0 if f < 4 else 30.0
			s["show_step"] = clampf(0.72 - 0.02 * float(f), 0.46, 0.7)
		"simon":
			s["stars"] = clampi(5 + (f - 1) / 4, 5, 8)
			s["grow"] = true
			s["reverse"] = f >= 3  # TERSTEN: gösterilen sıranın tersini tekrarla
			s["hint_every"] = 14.0 if f < 4 else 28.0
			s["show_step"] = clampf(0.72 - 0.02 * float(f), 0.46, 0.7)
		"balance":
			s["lanes"] = ["L", "R"]
			s["balance"] = true
			s["hits"] = 1 if f < 6 else 2  # kat 6+: her kristal İKİ parry ister, sonra pencere başlar
			s["window"] = clampf(5.4 - 0.25 * float(f), 2.4, 5.0)
			s["speed"] = clampf(350.0 + 10.0 * float(f), 350.0, 480.0)
		"parkur":
			s["plates"] = 6 if f < ORDERED_FROM_FLOOR else 7
			s["ordered"] = f >= ORDERED_FROM_FLOOR
			s["plate_time"] = clampf(12.5 - 0.3 * float(f), 9.0, 12.5) + (3.0 if f >= ORDERED_FROM_FLOOR else 0.0)
		"lights":
			s["stars"] = 6 if f < 5 else (7 if f < 9 else 8)
			s["lights"] = true
			s["reach"] = 1 if f < 8 else 2  # kat 8+: bir vuruş iki yana İKİ komşuyu çevirir
			s["picks"] = 4 if f < 5 else 5
		"sum":
			s["stars"] = 7 if f < 8 else 8
			s["sum"] = true
			s["sum_max"] = 12 if f < 6 else 18
			s["sum_k"] = 3 if f < 6 else (4 if f < 10 else 5)
		"rhythm":
			s["stars"] = 7
			s["rhythm"] = true
			s["rhythm_step"] = clampf(1.2 - 0.04 * float(f), 0.6, 1.2)
		"memory":
			s["stars"] = clampi(5 + f / 3, 6, 8)
			s["memory"] = true
			s["memory_show"] = clampf(3.4 - 0.15 * float(f), 1.4, 3.2)
		"mix":
			s["lanes"] = ["L"]
			s["hits"] = 4
			s["stars"] = 6 if f < 12 else 7
			s["speed"] = clampf(340.0 + 10.0 * float(f), 340.0, 480.0)
	return s


## Ödül sandığının oda-yerel x konumu: çıkış kapısının yakını.
static func chest_x(room_width: float) -> float:
	return room_width - 260.0


func build(spec_dict: Dictionary, rng: RandomNumberGenerator, room_width: float = 2000.0, layout_id: String = "") -> void:
	spec = spec_dict
	width = room_width
	name = "Puzzle"
	z_index = -1
	var c := width * 0.5
	var lanes: Array = spec.get("lanes", [])
	var n_lane := 0
	for side in lanes:
		var sgn := -1.0 if side == "L" else 1.0
		var tower := PuzzleTower.new()
		tower.name = "Tower" + str(side)
		tower.dir = 1 if side == "L" else -1
		tower.interval = float(spec.get("interval", 3.0))
		tower.speed = float(spec.get("speed", PuzzleTower.SPEED))
		tower.phase = 1.3 * float(n_lane)
		tower.position = Vector2(c + sgn * 420.0, MID_Y)
		add_child(tower)
		towers.append(tower)
		var cr := PuzzleTarget.new()
		cr.name = "Crystal" + str(side)
		cr.kind = "crystal"
		cr.index = n_lane
		cr.position = Vector2(c + sgn * 240.0, MID_Y)
		add_child(cr)
		cr.struck.connect(_on_crystal_struck)
		crystals.append(cr)
		_hits.append(0)
		_lit_left.append(0.0)
		n_lane += 1
	var n_star := int(spec.get("stars", 0))
	if n_star > 0:
		var half := 330.0 + 30.0 * float(maxi(n_star - 6, 0))  # 7-8 yıldızda sıra biraz genişler
		var x0 := c - half if lanes.is_empty() else c - 90.0
		var x1 := c + half if lanes.is_empty() else c + 420.0
		for i in n_star:
			var st := PuzzleTarget.new()
			st.name = "Star%d" % i
			st.kind = "star"
			st.index = i
			st.show_number = true
			st.position = Vector2(x0 + (x1 - x0) * float(i) / float(maxi(n_star - 1, 1)), STAR_Y)
			add_child(st)
			st.struck.connect(_on_star_struck)
			stars.append(st)
		seq = _shuffled(n_star, rng)
		if bool(spec.get("lights", false)):
			_lights_setup(rng)
		elif bool(spec.get("sum", false)):
			_sum_setup(rng)
		elif bool(spec.get("rhythm", false)):
			_rh_rng.seed = rng.randi()
			_rh_next()
		elif bool(spec.get("memory", false)):
			_memory_setup(rng)
		_round = 1 if bool(spec.get("grow", false)) else n_star
		_show_n = _round
		_show_t = -1.0
	else:
		_stars_done = true
	var n_plate := int(spec.get("plates", 0))
	if n_plate > 0:
		var plats := RoomLayouts.platform_rects(layout_id)
		for r in plats:
			if plates.size() >= n_plate:
				break
			plates.append(Vector2(r.position.x + r.size.x * 0.5, r.position.y))
			plate_lit.append(false)


## Işık zinciri: çözülmüş (hepsi yanık) düzenden birkaç rastgele "vuruş" geri alınır; böylece her düzen çözülebilir.
func _lights_setup(rng: RandomNumberGenerator) -> void:
	var n := stars.size()
	for attempt in 20:
		var state: Array[bool] = []
		for i in n:
			state.append(true)
		var picks := _shuffled(n, rng).slice(0, int(spec.get("picks", 3)))
		for i: int in picks:
			for j in _lights_reach(i):
				if j >= 0 and j < n:
					state[j] = not state[j]
		if state.count(true) < n - 1:
			lights_solution = picks
			lights_solution.sort()
			for i in n:
				stars[i].set_lit(state[i])
			return
	for i in n:  # nadir yedek: tek vuruşluk düzen
		stars[i].set_lit(i >= 2)
	lights_solution = [0]


## Toplam: sayılar 1-9, hedef rastgele 2-3 yıldızın toplamı.
func _sum_setup(rng: RandomNumberGenerator) -> void:
	var n := stars.size()
	values.clear()
	for i in n:
		values.append(rng.randi_range(1, int(spec.get("sum_max", 9))))
		stars[i].label_text = str(values[i])
	var k := int(spec.get("sum_k", 2 if n < 6 else 3))
	var picks := _shuffled(n, rng).slice(0, k)
	target_sum = 0
	for i: int in picks:
		target_sum += values[i]


## Ritim: yanmamış yıldızlardan (öncekinden farklı) rastgele birini parlat.
func _rh_next() -> void:
	var cands: Array[int] = []
	for i in stars.size():
		if not stars[i].lit and i != rhythm_active:
			cands.append(i)
	if cands.is_empty():
		for i in stars.size():
			if not stars[i].lit:
				cands.append(i)
	_rh_prev = rhythm_active
	_rh_prev_t = 0.25
	rhythm_active = -1 if cands.is_empty() else cands[_rh_rng.randi_range(0, cands.size() - 1)]
	_rh_t = 0.0


func _rhythm_struck(target: PuzzleTarget) -> void:
	if target.lit:
		return
	if target.index == rhythm_active or (target.index == _rh_prev and _rh_prev_t > 0.0):
		target.set_lit(true)
		Sfx.play("tell_gold", -8.0, 1.0 + 0.1 * float(lit_count()))
		if lit_count() >= stars.size():
			_stars_done = true
			progress.emit("RİTİM TAMAM")
			_check_solved()
		elif target.index == rhythm_active:
			_rh_next()
	else:
		_unlight_stars()
		failed.emit()
		progress.emit("KAÇIRDIN")
		Sfx.play("ui_deny", -4.0)
		_rh_next()


func lit_count() -> int:
	var n := 0
	for st in stars:
		if st.lit:
			n += 1
	return n


func _tick_rhythm(delta: float) -> void:
	_rh_t += delta
	_rh_prev_t = maxf(_rh_prev_t - delta, 0.0)
	if rhythm_active >= 0:
		stars[rhythm_active].hint_t = 0.2
	if _rh_t >= float(spec.get("rhythm_step", 1.5)):
		_rh_next()


func lit_sum() -> int:
	var t := 0
	for i in stars.size():
		if stars[i].lit:
			t += values[i]
	return t


func lights_all_lit() -> bool:
	for st in stars:
		if not st.lit:
			return false
	return true


static func _shuffled(n: int, rng: RandomNumberGenerator) -> Array[int]:
	var a: Array[int] = []
	for i in n:
		a.append(i)
	for i in range(n - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := a[i]
		a[i] = a[j]
		a[j] = t
	return a


## Bulmacanın ilerlemesi 0..1 (mühürlü kapıdaki rün yuvaları bunu gösterir). Çözülünce 1.
func fraction() -> float:
	if is_solved:
		return 1.0
	var parts: Array[float] = []
	if not crystals.is_empty():
		var n := 0.0
		for i in crystals.size():
			if crystals[i].lit:
				n += 1.0
			elif int(spec.get("hits", 1)) > 1:
				n += float(_hits[i]) / float(int(spec.get("hits", 1)))
		parts.append(n / float(crystals.size()))
	if not stars.is_empty():
		if _stars_done:
			parts.append(1.0)
		elif bool(spec.get("sum", false)):
			parts.append(clampf(float(lit_sum()) / float(maxi(target_sum, 1)), 0.0, 0.99))
		elif bool(spec.get("lights", false)) or bool(spec.get("rhythm", false)):
			parts.append(float(lit_count()) / float(stars.size()))
		elif bool(spec.get("grow", false)):
			parts.append((float(_round - 1) + float(_progress) / float(maxi(_round, 1))) / float(stars.size()))
		else:
			parts.append(float(_progress) / float(stars.size()))
	if not plates.is_empty():
		parts.append(float(plate_lit.count(true)) / float(plates.size()))
	if parts.is_empty():
		return 0.0
	var sum := 0.0
	for p in parts:
		sum += p
	return clampf(sum / float(parts.size()), 0.0, 0.99)


func lanes_done() -> bool:
	for cr in crystals:
		if not cr.lit:
			return false
	return true


func plates_done() -> bool:
	for l in plate_lit:
		if not l:
			return false
	return true


func _on_crystal_struck(target: PuzzleTarget) -> void:
	if is_solved:
		return
	var i := crystals.find(target)
	if i < 0:
		return
	_hits[i] += 1
	if _hits[i] >= int(spec.get("hits", 1)):
		target.set_lit(true)
		_lit_left[i] = float(spec.get("window", 0.0))
		progress.emit("KRİSTAL YANDI")
		_check_solved()
	else:
		progress.emit("KRİSTAL  %d/%d" % [_hits[i], int(spec.get("hits", 1))])


func _on_star_struck(target: PuzzleTarget) -> void:
	if is_solved or _stars_done:
		return
	if bool(spec.get("lights", false)):
		_lights_struck(target)
		return
	if bool(spec.get("sum", false)):
		_sum_struck(target)
		return
	if bool(spec.get("rhythm", false)):
		_rhythm_struck(target)
		return
	if bool(spec.get("memory", false)):
		_memory_struck(target)
		return
	_show_t = IDLE  # vururken ipucu animasyonu kesilir
	_idle_t = 0.0
	if seq[_expect_idx()] == target.index:
		target.set_lit(true)
		_progress += 1
		if _progress >= _round:
			if _round >= seq.size():
				_stars_done = true
				progress.emit("SIRA TAMAM")
				_check_solved()
			else:
				_round += 1
				_progress = 0
				_unlight_stars()
				_show_n = _round
				_show_t = -0.6  # kısa duraklama, sonra yeni tur gösterilir
				progress.emit("TUR  %d/%d" % [_round - 1, seq.size()])
				Sfx.play("tell_gold", -6.0, 1.2)
		else:
			progress.emit("YILDIZ  %d/%d" % [_progress, _round])
	else:
		_progress = 0
		_unlight_stars()
		failed.emit()
		progress.emit("YANLIŞ SIRA")
		Sfx.play("ui_deny", -4.0)
		_show_n = _round
		_show_t = -0.9


## Işık zincirinde bir vuruşun çevirdiği yıldızlar (kendisi + yanlardaki `reach` komşu).
func _lights_reach(i: int) -> Array[int]:
	var out: Array[int] = []
	for d in range(-int(spec.get("reach", 1)), int(spec.get("reach", 1)) + 1):
		out.append(i + d)
	return out


func _lights_struck(target: PuzzleTarget) -> void:
	for j in _lights_reach(target.index):
		if j >= 0 and j < stars.size():
			stars[j].set_lit(not stars[j].lit)
	if lights_all_lit():
		_stars_done = true
		progress.emit("HEPSİ YANIK")
		_check_solved()
	else:
		Sfx.play("tell_gold", -8.0, 0.9 + 0.05 * float(target.index))


func _sum_struck(target: PuzzleTarget) -> void:
	if target.lit:
		return
	target.set_lit(true)
	var total := lit_sum()
	if total == target_sum:
		_stars_done = true
		progress.emit("TOPLAM TAMAM")
		_check_solved()
	elif total > target_sum:
		_unlight_stars()
		failed.emit()
		progress.emit("FAZLA KAÇTI: %d" % total)
		Sfx.play("ui_deny", -4.0)
	else:
		progress.emit("TOPLAM  %d/%d" % [total, target_sum])
		Sfx.play("tell_gold", -8.0, 1.0 + 0.04 * float(total))


## Beklenen sıradaki yıldızın `seq` indeksi (TERSTEN turlarda son gösterilenden başa doğru).
func _expect_idx() -> int:
	if bool(spec.get("reverse", false)):
		return _round - 1 - _progress
	return _progress


## HAFIZA: yıldızlarda 1..n sayıları kısa süre görünür, sonra silinir; küçükten büyüğe vur. Yanlışta sayılar bir an görünür, baştan.
var _mem_t := 0.0
var memory_hidden := false


func _memory_setup(rng: RandomNumberGenerator) -> void:
	var order := _shuffled(stars.size(), rng)
	values.clear()
	for i in stars.size():
		values.append(order[i] + 1)
	_memory_show(float(spec.get("memory_show", 3.0)))


func _memory_show(seconds: float) -> void:
	_mem_t = seconds
	memory_hidden = false
	for i in stars.size():
		stars[i].label_text = str(values[i])


func _tick_memory(delta: float) -> void:
	if _mem_t > 0.0:
		_mem_t -= delta
		if _mem_t <= 0.0:
			memory_hidden = true
			for i in stars.size():
				if not stars[i].lit:
					stars[i].label_text = ""


func _memory_struck(target: PuzzleTarget) -> void:
	if not memory_hidden or target.lit:
		return
	if values[target.index] == _progress + 1:
		target.set_lit(true)
		target.label_text = str(values[target.index])
		_progress += 1
		if _progress >= stars.size():
			_stars_done = true
			progress.emit("HAFIZA TAMAM")
			_check_solved()
		else:
			Sfx.play("tell_gold", -8.0, 1.0 + 0.05 * float(_progress))
	else:
		_progress = 0
		_unlight_stars()
		failed.emit()
		progress.emit("YANLIŞ SAYI")
		Sfx.play("ui_deny", -4.0)
		_memory_show(1.6)


func _unlight_stars() -> void:
	for s in stars:
		s.set_lit(false)


func _check_solved() -> void:
	if is_solved or not _stars_done or not lanes_done() or not plates_done():
		return
	is_solved = true
	for t in towers:
		t.active = false
	get_tree().call_group("projectiles", "queue_free")
	Sfx.play("room_clear", -2.0)
	solved.emit()


## Çözülmüş sayar (zor takılırsa oda yardımı; ödül verilmez, çağıran karar verir).
func assist() -> void:
	is_solved = true
	for t in towers:
		t.active = false
	get_tree().call_group("projectiles", "queue_free")


func _process(delta: float) -> void:
	_t += delta
	if is_solved or not running:
		for t in towers:
			t.active = false
		queue_redraw()
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	var near := _player != null and is_instance_valid(_player) and not _player.dead
	for t in towers:
		t.active = near and absf(_player.global_position.x - t.global_position.x) <= PuzzleTower.RANGE_X
	if bool(spec.get("balance", false)):
		for i in crystals.size():
			if crystals[i].lit and not lanes_done():
				_lit_left[i] -= delta
				if _lit_left[i] <= 0.0:
					crystals[i].set_lit(false)
					_hits[i] = 0
	if bool(spec.get("rhythm", false)):
		if not _stars_done and not stars.is_empty():
			_tick_rhythm(delta)
	elif bool(spec.get("memory", false)):
		if not _stars_done and not stars.is_empty():
			_tick_memory(delta)
	elif not _stars_done and not stars.is_empty() and not bool(spec.get("lights", false)) and not bool(spec.get("sum", false)):
		_tick_stars(delta)
	if not plates.is_empty() and near:
		_tick_plates(delta)
	queue_redraw()


func _tick_stars(delta: float) -> void:
	if _show_t > IDLE and _show_t < 0.0:
		_show_t += delta  # duraklama
		if _show_t >= 0.0:
			_show_t = 0.0
		return
	if _show_t >= 0.0:
		_show_t += delta
		var ss := float(spec.get("show_step", SHOW_STEP))  # kata göre hızlanan gösterim
		var step := int(_show_t / ss)
		if step < _show_n:
			stars[seq[step]].hint_t = ss * 0.9
		elif _show_t > float(_show_n) * ss + 0.5:
			_show_t = IDLE
			_idle_t = 0.0
	else:
		_idle_t += delta
		if _idle_t >= float(spec.get("hint_every", SHOW_EVERY)):
			_show_t = 0.0
			_idle_t = 0.0


## Parkurda zemin YASAK: süre işlerken yere değersen plakalar söner (yerden zıplayarak plakalara ulaşılamaz).
const FLOOR_TOUCH := 8.0


func _reset_plates(text: String) -> void:
	_plate_clock = -1.0
	for i in plate_lit.size():
		plate_lit[i] = false
	failed.emit()
	progress.emit(text)
	Sfx.play("ui_deny", -4.0)


func _tick_plates(delta: float) -> void:
	if not plates_done():
		var feet := _player.feet_y()
		if _plate_clock >= 0.0 and not _player.dead and _player.is_on_floor() and feet > FLOOR_Y - FLOOR_TOUCH:
			_reset_plates("DÜŞTÜN")
			return
		for i in plates.size():
			if plate_lit[i]:
				continue
			if bool(spec.get("ordered", false)) and i > 0 and not plate_lit[i - 1]:
				continue  # sıralı parkurda yalnız sıradaki plaka yanar
			var world := to_global(plates[i])
			if absf(_player.global_position.x - world.x) < PLATE_RADIUS and absf(feet - world.y) < 18.0 and _player.is_on_floor():
				plate_lit[i] = true
				Sfx.play("tell_gold", -4.0, 1.0 + 0.08 * float(plate_lit.count(true)))
				if _plate_clock < 0.0:
					_plate_clock = float(spec.get("plate_time", 15.0))
					progress.emit("SÜRE BAŞLADI")
				else:
					progress.emit("PLAKA  %d/%d" % [plate_lit.count(true), plates.size()])
		if plates_done():
			_plate_clock = -1.0
			_check_solved()
			return
	if _plate_clock >= 0.0:
		_plate_clock -= delta
		if _plate_clock <= 0.0:
			_reset_plates("SÜRE DOLDU")


func _draw() -> void:
	for i in plates.size():
		var lit := plate_lit[i]
		var base := Color(1.0, 0.82, 0.3)
		var col := base if lit else base.darkened(0.65)
		if not Art.draw(self, "puzzle_plate", Rect2(plates[i].x - 48.0, plates[i].y - 24.0, 96.0, 24.0), _t):
			draw_rect(Rect2(plates[i].x - PLATE_RADIUS, plates[i].y - 6.0, PLATE_RADIUS * 2.0, 8.0), col)
			draw_rect(Rect2(plates[i].x - PLATE_RADIUS, plates[i].y - 6.0, PLATE_RADIUS * 2.0, 8.0), base.lightened(0.2), false, 2.0)
			if lit:
				draw_circle(Vector2(plates[i].x, plates[i].y - 10.0), 26.0, Color(base, 0.18))
		if bool(spec.get("ordered", false)):
			var next_up := not lit and (i == 0 or plate_lit[i - 1])
			GameFont.draw_centered(self, str(i + 1), plates[i] + Vector2(0.0, -34.0), 26, Color(1.0, 0.82, 0.3, 1.0 if (lit or next_up) else 0.45))
	if not is_solved and bool(spec.get("reverse", false)) and not _stars_done:
		_plaque("TERSTEN: gösterilen sırayı sondan başa doğru vur.", Vector2(width * 0.5, 130.0), 22)
	elif not is_solved and bool(spec.get("lights", false)):
		var reach := int(spec.get("reach", 1))
		_plaque("Bir yıldıza vur: o ve her yandaki %d komşu döner. Hepsini yak." % reach, Vector2(width * 0.5, 130.0), 22)
	elif not is_solved and bool(spec.get("memory", false)):
		_plaque("Sayılar silinmeden ezberle. Küçükten büyüğe vur.", Vector2(width * 0.5, 130.0), 22)
	elif not is_solved and bool(spec.get("rhythm", false)):
		_plaque("Yalnız PARLAYAN yıldıza vur. Yanmayana vurursan baştan.", Vector2(width * 0.5, 130.0), 22)
	elif not is_solved and bool(spec.get("sum", false)):
		_plaque("HEDEF %d" % target_sum, Vector2(width * 0.5, 120.0), 52, Color(1.0, 0.82, 0.3, 0.95))
		_plaque("Yakılanların toplamı: %d. Aşarsan hepsi söner." % lit_sum(), Vector2(width * 0.5, 172.0), 22)
	if not plates.is_empty() and not is_solved:
		# Zemin yasak: kırmızı uyarı şeridi (süre işlerken parlar) + kural levhası (ilk platformun üstünde).
		var danger := _plate_clock >= 0.0
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		draw_rect(Rect2(0.0, FLOOR_Y - 6.0, width, 6.0), Color(1.0, 0.25, 0.2, (0.34 if danger else 0.16) + 0.1 * pulse))
		draw_rect(Rect2(0.0, FLOOR_Y - 30.0, width, 24.0), Color(1.0, 0.25, 0.2, 0.04 + (0.06 if danger else 0.0)))
		if not danger and not plate_lit.has(true):
			_plaque("YERE DEĞME: plakalar söner. Çift zıpla, dash at.", Vector2(plates[0].x + 150.0, 215.0), 22)
	if _plate_clock >= 0.0:
		# Süre sayacı oyuncunun üstünde gezer (oda geniş; ortadaki levha çoğu zaman ekranda olmazdı).
		var cx := width * 0.5
		if _player != null and is_instance_valid(_player):
			cx = clampf(to_local(_player.global_position).x, 180.0, width - 180.0)
		_plaque("%.1f" % _plate_clock, Vector2(cx, 120.0), 56, Color(1.0, 0.82, 0.3, 0.9))


## Duvara gömülü oyma taş levha üstünde yazı (ipuçları ve hedef sayısı).
func _plaque(text: String, center: Vector2, size: int, color: Color = Color(0.92, 0.9, 0.84, 0.9)) -> void:
	var w := GameFont.width(text, size) + 44.0
	var h := float(size) + 22.0
	var r := Rect2(center.x - w * 0.5, center.y - h * 0.5, w, h)
	draw_rect(r.grow(5.0), Color(0.07, 0.06, 0.09, 0.55))
	draw_rect(r, Color(0.13, 0.12, 0.17, 0.92))
	draw_rect(r, Color(0.36, 0.34, 0.41), false, 2.0)
	draw_rect(r.grow(-6.0), Color(0.05, 0.05, 0.08, 0.6), false, 1.0)
	for c in [r.position + Vector2(8.0, 8.0), r.position + Vector2(r.size.x - 8.0, 8.0), r.position + Vector2(8.0, r.size.y - 8.0), r.end - Vector2(8.0, 8.0)]:
		draw_circle(c, 2.0, Color(0.45, 0.43, 0.5))
	GameFont.draw_centered(self, text, center, size, color)
