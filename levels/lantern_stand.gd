class_name LanternStand
extends Node2D
## FENER: oyunun amacı. Her katın sonunda (Gölge yenilip ödül seçilince) o katın feneri yakılır; 12. fener oyunun sonunda (ZİRVE).
## Durumlar: DORMANT (karanlık, soğuk) -> READY (köz gibi parlar, "E FENERİ YAK") -> LIGHTING (tören) -> LIT (sabit alev).
## `used` oyuncu E'ye basınca (tören başlar), `lit` alev tam yandığında gelir; koşu denetleyicisi o zaman geçidi açar.
##
## Orijin = kaidenin zemindeki orta noktası. Koddan çizilir (yer tutucu): taş kaide, demir direk, altıgen kafesli fener.
## `lantern_dark` / `lantern_ready` / `lantern_lit` (128x256) ve `fx_lantern_light` çizimleri gelince onlar kullanılır.

signal used(stand: LanternStand)
signal lit(stand: LanternStand)
## `gate` boş olmayan bir yazı döndürürse fener yanmaz, `blocked(neden)` gelir (ZİRVE'de: önce konuşmalar).
signal blocked(reason: String)

enum State { DORMANT, READY, LIGHTING, LIT }

const RANGE_X := 120.0
const RANGE_Y := 170.0
const SIZE := Vector2(128.0, 256.0)
## Törenin süresi: kıvılcım, alevin büyümesi, ışık dalgası.
const LIGHT_TIME := 2.2

var state: State = State.DORMANT
## Kaçıncı fener (1..12); kaidede yazar.
var number := 1
var accent := Color(1.0, 0.76, 0.38)
var in_range := false
## Kaide levhasında altyazı (boşsa "FENER n").
var caption := ""
## İsteğe bağlı kapı: () -> String. Boş yazı = yakılabilir.
var gate: Callable = Callable()

var _t := 0.0
var _light_t := 0.0
var _player: Player
var _glow_light: FlickerLight = null


func _ready() -> void:
	z_index = -2
	add_to_group("lanterns")
	add_to_group(Interact.GROUP)
	_hook_player()
	_glow_light = FlickerLight.make(accent.lerp(Color(1.0, 0.8, 0.45), 0.6), 0.0, 420.0, self, Vector2(0.0, -150.0))
	_glow_light.name = "LanternLight"
	_glow_light.flicker = 0.6


func _exit_tree() -> void:
	if _player != null and is_instance_valid(_player) and _player.interacted.is_connected(_on_interacted):
		_player.interacted.disconnect(_on_interacted)


func is_lit() -> bool:
	return state == State.LIT


func is_ready() -> bool:
	return state == State.READY


## Fener yakılmaya hazır olur (ödül seçildi).
func make_ready() -> void:
	if state == State.DORMANT:
		state = State.READY
		Sfx.play("door_open", -8.0, 1.5)


## Oyuncu yaklaşıp E'ye bastı (testler/bot de çağırabilir): tören başlar. Başladıysa true.
func ignite() -> bool:
	if state != State.READY:
		return false
	if gate.is_valid():
		var why := str(gate.call())
		if why != "":
			blocked.emit(why)
			return false
	state = State.LIGHTING
	_light_t = 0.0
	Sfx.play("parry_gold", -2.0, 0.7)
	used.emit(self)
	return true


## Törensiz hemen yanık (kayıttan dönüş, testler).
func set_lit_now() -> void:
	state = State.LIT
	_light_t = LIGHT_TIME


func can_interact() -> bool:
	return state == State.READY


func _hook_player() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player != null and not _player.interacted.is_connected(_on_interacted):
		_player.interacted.connect(_on_interacted)


func _on_interacted() -> void:
	if in_range and state == State.READY and ItemView.active_menu == null and _player != null and not _player.dead and Interact.is_best(self):
		ignite()


func _process(delta: float) -> void:
	_t += delta
	if state == State.LIGHTING:
		_light_t += delta
		if _light_t >= LIGHT_TIME:
			state = State.LIT
			Sfx.play("level_up", -3.0, 1.0)
			lit.emit(self)
	if _player == null or not is_instance_valid(_player):
		_hook_player()
	in_range = false
	if _player != null and is_instance_valid(_player) and not _player.dead:
		var d := _player.global_position - global_position
		in_range = absf(d.x) <= RANGE_X and absf(d.y) <= RANGE_Y
	if _glow_light != null:
		_glow_light.base_energy = 0.12 + 1.6 * flame_level()
	queue_redraw()


# ---------------------------------------------------------------- çizim

## Alevin gücü 0..1: karanlıkta 0, köz 0.12, tören boyunca yükselir, yanıkken 1.
func flame_level() -> float:
	match state:
		State.DORMANT:
			return 0.0
		State.READY:
			return 0.12 + 0.05 * sin(_t * 2.4)
		State.LIGHTING:
			var k := clampf(_light_t / LIGHT_TIME, 0.0, 1.0)
			return lerpf(0.12, 1.0, k * k)
	return 1.0


func _draw() -> void:
	var rect := Rect2(-SIZE.x * 0.5, -SIZE.y, SIZE.x, SIZE.y)
	var file := "lantern_dark"
	if state == State.READY:
		file = "lantern_ready"
	elif state == State.LIGHTING or state == State.LIT:
		file = "lantern_lit"
	var f := flame_level()
	_draw_halo(f)
	if not Art.draw(self, file, rect, _t):
		_draw_placeholder(f)
	if state == State.LIGHTING:
		_draw_ceremony()
	_draw_plate()
	if in_range and state == State.READY:
		var pulse := 0.7 + 0.3 * sin(_t * 6.0)
		GameFont.draw_runs_centered(self, [["E", GameFont.YELLOW], ["  FENERİ YAK", GameFont.WHITE]], Vector2(0.0, -SIZE.y - 40.0), 24, pulse)


## Fenerin çevresine yayılan sıcak ışık: üst üste silik daireler (alev büyüdükçe genişler).
func _draw_halo(f: float) -> void:
	if f <= 0.01:
		return
	var c := Vector2(0.0, -178.0)
	var flick := 0.5 + 0.5 * sin(_t * 8.0) * sin(_t * 4.7)
	for k in 6:
		var r := (80.0 + 70.0 * float(5 - k)) * (0.35 + 0.65 * f)
		draw_circle(c, r, Color(1.0, 0.72, 0.32, (0.018 + 0.006 * flick) * f * (1.0 + float(k) * 0.35)))


func _draw_plate() -> void:
	var text := caption if caption != "" else "FENER %d" % number
	var col := GameFont.YELLOW if state == State.LIT else Color(0.62, 0.58, 0.7)
	GameFont.draw_centered(self, text, Vector2(0.0, -14.0), 15, col, false)


## Yer tutucu: basamaklı taş kaide, demir direk, altıgen kafes, içinde alev.
func _draw_placeholder(f: float) -> void:
	var stone := Color(0.26, 0.22, 0.26)
	var iron := Color(0.24, 0.22, 0.27).lerp(Color(0.1, 0.09, 0.11), f * 0.6)
	# Kaide
	draw_rect(Rect2(-58.0, -14.0, 116.0, 14.0), stone.darkened(0.3))
	draw_rect(Rect2(-46.0, -32.0, 92.0, 18.0), stone.darkened(0.1))
	draw_rect(Rect2(-32.0, -64.0, 64.0, 32.0), stone)
	draw_rect(Rect2(-40.0, -72.0, 80.0, 8.0), stone.lightened(0.1))
	draw_rect(Rect2(-32.0, -64.0, 64.0, 32.0), Color(accent, 0.18 + 0.4 * f), false, 2.0)
	# Direk ve kıvrım
	draw_rect(Rect2(-5.0, -132.0, 10.0, 62.0), iron)
	draw_arc(Vector2(-18.0, -126.0), 18.0, PI * 0.5, PI * 1.5, 12, iron, 5.0)
	draw_arc(Vector2(18.0, -126.0), 18.0, -PI * 0.5, PI * 0.5, 12, iron, 5.0)
	# Fener gövdesi (altıgen kafes)
	var top := -236.0
	var bot := -130.0
	var cx := 0.0
	var body := PackedVector2Array([Vector2(cx - 30.0, bot), Vector2(cx + 30.0, bot), Vector2(cx + 40.0, bot - 40.0), Vector2(cx + 30.0, top + 24.0), Vector2(cx - 30.0, top + 24.0), Vector2(cx - 40.0, bot - 40.0)])
	var glass := Color(0.17, 0.2, 0.3).lerp(Color(1.0, 0.7, 0.3), f * 0.6)
	draw_colored_polygon(body, Color(glass, 0.9))
	# Alev
	if f > 0.02:
		var flick := 0.5 + 0.5 * sin(_t * 9.0) * sin(_t * 5.3)
		var fh := (18.0 + 40.0 * f) * (0.9 + 0.2 * flick)
		var base := Vector2(0.0, bot - 14.0)
		var flame := PackedVector2Array([base + Vector2(-12.0 * f - 2.0, 0.0), base + Vector2(12.0 * f + 2.0, 0.0), base + Vector2(3.0 * sin(_t * 7.0), -fh)])
		draw_colored_polygon(flame, Color(1.0, 0.7, 0.25, 0.95))
		draw_colored_polygon(PackedVector2Array([base + Vector2(-6.0 * f - 1.0, 0.0), base + Vector2(6.0 * f + 1.0, 0.0), base + Vector2(1.0 * sin(_t * 6.0), -fh * 0.6)]), Color(1.0, 0.95, 0.75))
	# Kafes çizgileri
	for dx in [-22.0, 0.0, 22.0]:
		draw_line(Vector2(cx + dx, bot), Vector2(cx + dx * 1.3, top + 24.0), iron, 3.0)
	draw_polyline(body, iron, 3.0)
	draw_line(Vector2(cx - 30.0, bot), Vector2(cx - 40.0, bot - 40.0), iron, 3.0)
	# Çatı ve halka
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 38.0, top + 26.0), Vector2(cx + 38.0, top + 26.0), Vector2(cx + 8.0, top), Vector2(cx - 8.0, top)]), iron.lightened(0.05))
	draw_arc(Vector2(cx, top - 6.0), 9.0, 0.0, TAU, 14, iron, 3.0)
	draw_rect(Rect2(cx - 34.0, bot, 68.0, 8.0), iron)


## Tören: yükselen kıvılcımlar, genişleyen ışık halkaları ve beyaz parlama.
func _draw_ceremony() -> void:
	var k := clampf(_light_t / LIGHT_TIME, 0.0, 1.0)
	var c := Vector2(0.0, -178.0)
	for i in 3:
		var kk := clampf(k * 1.4 - float(i) * 0.22, 0.0, 1.0)
		if kk > 0.0:
			draw_arc(c, 30.0 + 420.0 * kk, 0.0, TAU, 48, Color(1.0, 0.85, 0.5, (1.0 - kk) * 0.7), 6.0 * (1.0 - kk) + 1.0, true)
	for i in 14:
		var ph := float(i) * 1.618
		var rise := fposmod(k * 1.6 + ph, 1.0)
		var sx := sin(ph * 5.0) * (30.0 + 60.0 * rise)
		draw_circle(c + Vector2(sx, -rise * 200.0), 3.0 * (1.0 - rise) + 1.0, Color(1.0, 0.85, 0.5, 0.9 * (1.0 - rise)))
	var flash := clampf(1.0 - absf(k - 0.82) / 0.18, 0.0, 1.0)
	if flash > 0.0:
		draw_circle(c, 180.0 * flash + 40.0, Color(1.0, 0.97, 0.85, 0.5 * flash))
