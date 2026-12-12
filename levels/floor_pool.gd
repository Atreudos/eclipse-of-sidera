class_name FloorPool
extends Node2D
## Zemin havuzu (zehir, mürekkep, kor, ışık, boşluk): zeminde duran sığ bir sıvı. İçine basan OYUNCU 1 can kaybeder ve yukarı fırlar.
## Üstünden zıpla ya da üstündeki sedirlerden geç. Düşmanlar etkilenmez. Konum = havuzun orta alt (zemin yüzeyi); `width` px geniş.
## Oda düğümünün çocuğudur (`Room._build_pools`). Çizim: yer tutucu (kodla), ışıklı.

const DEPTH := 22.0
const HURT_EVERY := 1.0
const POP_SPEED := -440.0
## Temaya göre sıvı: ad, renk, parıltı rengi.
const KINDS := [
	{"name": "zehir", "color": Color(0.38, 0.78, 0.26), "glow": Color(0.6, 1.0, 0.4)},
	{"name": "murekkep", "color": Color(0.32, 0.2, 0.55), "glow": Color(0.7, 0.55, 1.0)},
	{"name": "kor", "color": Color(0.95, 0.35, 0.1), "glow": Color(1.0, 0.7, 0.25)},
	{"name": "isik", "color": Color(0.3, 0.7, 0.95), "glow": Color(0.75, 0.95, 1.0)},
	{"name": "bosluk", "color": Color(0.35, 0.3, 0.45), "glow": Color(1.0, 0.94, 0.72)},
]

var width := 260.0
var theme_index := 0
## Test/ayar: true ise hasar vermez (yalnız görünüm).
var harmless := false

var _t := 0.0
var _hurt := 0.0
var _player: Player
var _phase: Array[float] = []


func _ready() -> void:
	z_index = 1
	for i in 7:
		_phase.append(randf() * 10.0)
	var k: Dictionary = KINDS[clampi(theme_index, 0, KINDS.size() - 1)]
	FlickerLight.make(k["glow"], 0.55, width * 0.8, self, Vector2(0.0, -DEPTH))


func kind_name() -> String:
	return str(KINDS[clampi(theme_index, 0, KINDS.size() - 1)]["name"])


## Oyuncunun ayakları havuzun içinde mi? (yerel koordinatta; test için ayrı)
func contains_feet(feet_global: Vector2) -> bool:
	var l := to_local(feet_global)
	return absf(l.x) <= width * 0.5 + 4.0 and l.y > -DEPTH + 5.0 and l.y < 60.0


func _physics_process(delta: float) -> void:
	_t += delta
	_hurt = maxf(_hurt - delta, 0.0)
	if harmless:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	if _player.dead or _hurt > 0.0:
		return
	if contains_feet(Vector2(_player.global_position.x, _player.feet_y())):
		_hurt = HURT_EVERY
		var before := _player.health
		_player.take_damage(1, null)
		if _player.health < before:
			_player.velocity.y = POP_SPEED
			Sfx.play("hit", -6.0, 0.7)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var k: Dictionary = KINDS[clampi(theme_index, 0, KINDS.size() - 1)]
	var c: Color = k["color"]
	var g: Color = k["glow"]
	var half := width * 0.5
	# Gövde: yarı saydam sıvı, altı zemine gömülü
	draw_rect(Rect2(-half, -DEPTH, width, DEPTH + 8.0), Color(c.r, c.g, c.b, 0.62))
	draw_rect(Rect2(-half, -DEPTH * 0.45, width, DEPTH * 0.45 + 8.0), Color(c.r * 0.6, c.g * 0.6, c.b * 0.6, 0.55))
	# Dalgalı yüzey
	var pts := PackedVector2Array()
	var n := int(width / 8.0)
	for i in n + 1:
		var x := -half + float(i) * width / float(n)
		pts.append(Vector2(x, -DEPTH + sin(_t * 2.4 + x * 0.06) * 2.4))
	draw_polyline(pts, Color(g.r, g.g, g.b, 0.95), 2.5)
	# Kabarcıklar
	for i in _phase.size():
		var bx := -half + 14.0 + fposmod(_phase[i] * 53.0, width - 28.0)
		var by := -fposmod(_t * 14.0 + _phase[i] * 7.0, DEPTH - 4.0)
		draw_circle(Vector2(bx, by - 2.0), 2.0 + float(i % 3) * 0.6, Color(g.r, g.g, g.b, 0.55))
	# Kenar taşları
	draw_rect(Rect2(-half - 5.0, -DEPTH - 3.0, 6.0, DEPTH + 6.0), Color(0.12, 0.1, 0.13))
	draw_rect(Rect2(half - 1.0, -DEPTH - 3.0, 6.0, DEPTH + 6.0), Color(0.12, 0.1, 0.13))
