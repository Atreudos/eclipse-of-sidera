class_name PuzzleTarget
extends ActorBase
## Bulmaca hedefi. İki tür:
##   "crystal": yalnız PARRY'lenmiş (geri dönen) mermi yakar. Kılıç vuruşu işe yaramaz.
##   "star":    yalnız kılıç / yumruk vuruşu yakar (mermi geçer). Sıra bulmacasında kullanılır.
## Yanınca `lit` olur; bulmaca mantığı (`PuzzleLogic`) `struck` sinyalini dinler. Çarpışma kutusu yoktur (oyuncuyu engellemez).
## Çizim: `puzzle_crystal` / `puzzle_star` (yoksa yer tutucu).

signal struck(target: PuzzleTarget)

const RADIUS := 26.0

var kind := "crystal"
var index := 0
var lit := false
## Sıra ipucu: 0'dan büyükse parlar (sn); numara gösterilir.
var hint_t := 0.0
var show_number := false
## Doluysa yıldızın üstünde HEP bu yazı görünür (Toplam bulmacasının sayıları).
var label_text := ""
var _t := 0.0
var _deny_t := 0.0
var _hit_t := 0.0


var _light: FlickerLight = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	super._ready()
	var hb := Hurtbox.new()
	hb.name = "Hurtbox"
	hb.faction = "enemy"
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = RADIUS
	cs.shape = shape
	hb.add_child(cs)
	add_child(hb)


func on_hit_by(hitbox: Hitbox) -> bool:
	var proj := hitbox is Projectile
	if (kind == "crystal") != proj:
		_deny_t = 0.25
		Sfx.play("hit", -12.0)
		return false
	_hit_t = 0.3
	Sfx.play("tell_gold" if kind == "crystal" else "slash", -4.0, 1.3)
	struck.emit(self)
	return true


func set_lit(value: bool) -> void:
	lit = value


func _process(delta: float) -> void:
	super._process(delta)
	_t += delta
	if _light == null:
		_light = FlickerLight.make(Color(0.5, 0.9, 1.0) if kind == "crystal" else Color(1.0, 0.82, 0.35), 0.0, 230.0, self)
		_light.pulse = 0.2
	_light.base_energy = 1.2 if lit else (0.7 if hint_t > 0.0 else 0.0)
	hint_t = maxf(hint_t - delta, 0.0)
	_deny_t = maxf(_deny_t - delta, 0.0)
	_hit_t = maxf(_hit_t - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var art_name := "puzzle_crystal" if kind == "crystal" else "puzzle_star"
	var glow := 1.0 if lit else (0.8 if hint_t > 0.0 else 0.0)
	if not Art.draw(self, art_name, Rect2(-48.0, -48.0, 96.0, 96.0), _t):
		_draw_pedestal()
		if kind == "crystal":
			_draw_crystal(glow)
		else:
			_draw_tablet(glow)
	if label_text != "":
		_draw_plaque(label_text, Vector2(0.0, -RADIUS * 2.0), 26)
	elif show_number and (hint_t > 0.0 or lit):
		_draw_plaque(str(index + 1), Vector2(0.0, -RADIUS * 2.0), 22)


const STONE := Color(0.25, 0.23, 0.29)
const STONE_HI := Color(0.4, 0.38, 0.45)
const STONE_LO := Color(0.12, 0.11, 0.15)


## Zemine inen taş sütun (hedef zeminden yüksekte durur): başlık, gövde, kaide.
func _draw_pedestal() -> void:
	var drop := maxf(RoomLayouts.FLOOR_Y - position.y, 20.0)
	var top := RADIUS + 6.0
	var w := 26.0 if kind == "star" else 20.0
	draw_rect(Rect2(-w * 0.5, top, w, drop - top), STONE)
	draw_line(Vector2(-w * 0.5 + 3.0, top), Vector2(-w * 0.5 + 3.0, drop), STONE_HI, 1.5)
	draw_line(Vector2(w * 0.5 - 3.0, top), Vector2(w * 0.5 - 3.0, drop), STONE_LO, 2.0)
	for yy in range(int(top) + 14, int(drop) - 6, 16):
		draw_line(Vector2(-w * 0.5, float(yy)), Vector2(w * 0.5, float(yy)), STONE_LO, 1.0)
	draw_rect(Rect2(-w * 0.5 - 8.0, top - 4.0, w + 16.0, 8.0), STONE_HI.darkened(0.15))
	draw_rect(Rect2(-w * 0.5 - 12.0, drop - 8.0, w + 24.0, 8.0), STONE.darkened(0.1))
	draw_rect(Rect2(-w * 0.5 - 12.0, drop - 8.0, w + 24.0, 8.0), STONE_HI.darkened(0.3), false, 1.0)


## Yıldız: oyma rün tableti. Sönükken yalnız oyuk çizgiler; yanınca altın dolgu ve ışık.
func _draw_tablet(glow: float) -> void:
	var base := Color(1.0, 0.82, 0.3)
	var pulse := 1.0 + 0.04 * sin(_t * 3.0) + _hit_t
	var hw := 29.0
	var plate := PackedVector2Array([Vector2(-hw, 28.0), Vector2(-hw, -12.0), Vector2(-hw * 0.6, -28.0), Vector2(0.0, -34.0), Vector2(hw * 0.6, -28.0), Vector2(hw, -12.0), Vector2(hw, 28.0)])
	if glow > 0.0:
		draw_circle(Vector2.ZERO, RADIUS * 2.1, Color(base, 0.1 * glow))
		draw_circle(Vector2.ZERO, RADIUS * 1.4, Color(base, 0.1 * glow))
	draw_colored_polygon(plate, STONE)
	draw_polyline(plate + PackedVector2Array([plate[0]]), STONE_HI, 2.5)
	var inset := PackedVector2Array()
	for pt in plate:
		inset.append(pt * 0.82)
	draw_colored_polygon(inset, STONE_LO.lerp(base.darkened(0.7), glow * 0.55))
	draw_polyline(inset + PackedVector2Array([inset[0]]), STONE_LO.darkened(0.3), 1.5)
	var star := PackedVector2Array()
	for i in 10:
		var r := RADIUS * 0.72 * pulse if i % 2 == 0 else RADIUS * 0.32 * pulse
		var a := -PI * 0.5 + float(i) * PI / 5.0
		star.append(Vector2(cos(a), sin(a)) * r + Vector2(0.0, 2.0))
	var col := Color(0.2, 0.19, 0.24).lerp(base, glow)
	if _deny_t > 0.0:
		col = Color(1.0, 0.3, 0.3)
	draw_colored_polygon(star, col)
	draw_polyline(star + PackedVector2Array([star[0]]), base.lerp(STONE_HI, 1.0 - maxf(glow, 0.25)), 1.8)


## Kristal: demir kafes/yuva içinde yüzen elmas. Yanınca iç ışık ve halka.
func _draw_crystal(glow: float) -> void:
	var base := Color(0.5, 0.9, 1.0)
	var pulse := 1.0 + 0.05 * sin(_t * 3.0) + _hit_t
	var bob := 3.0 * sin(_t * 1.6)
	# demir yuva: iki kıvrık çubuk + alt halka
	var iron := Color(0.17, 0.16, 0.21)
	var iron_hi := Color(0.35, 0.34, 0.4)
	for sgn in [-1.0, 1.0]:
		var prong := PackedVector2Array([Vector2(sgn * 8.0, RADIUS + 6.0), Vector2(sgn * 22.0, RADIUS - 6.0), Vector2(sgn * 26.0, 4.0), Vector2(sgn * 20.0, -RADIUS * 0.7)])
		draw_polyline(prong, iron, 4.0)
		draw_polyline(prong, iron_hi, 1.2)
	draw_rect(Rect2(-14.0, RADIUS + 3.0, 28.0, 6.0), iron)
	var dim := Color(0.22, 0.3, 0.38)
	var col := dim.lerp(base, glow)
	if _deny_t > 0.0:
		col = Color(1.0, 0.3, 0.3)
	var c := Vector2(0.0, bob)
	var top := c + Vector2(0.0, -RADIUS * 1.3 * pulse)
	var bot := c + Vector2(0.0, RADIUS * 1.3 * pulse)
	var lft := c + Vector2(-RADIUS * 0.8 * pulse, 0.0)
	var rgt := c + Vector2(RADIUS * 0.8 * pulse, 0.0)
	if glow > 0.0:
		draw_circle(c, RADIUS * 2.2, Color(base, 0.1 * glow))
		draw_circle(c, RADIUS * 1.5, Color(base, 0.1 * glow))
	draw_colored_polygon(PackedVector2Array([top, c, lft]), col.lightened(0.18))
	draw_colored_polygon(PackedVector2Array([top, rgt, c]), col)
	draw_colored_polygon(PackedVector2Array([lft, c, bot]), col.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([c, rgt, bot]), col.darkened(0.38))
	draw_polyline(PackedVector2Array([top, rgt, bot, lft, top]), base.lerp(STONE_HI, 0.5 * (1.0 - glow)), 2.0)
	draw_line(top, bot, Color(1, 1, 1, 0.25 + 0.4 * glow), 1.0)
	if glow > 0.0:
		for k in 3:
			var a := _t * 1.4 + float(k) * TAU / 3.0
			draw_circle(c + Vector2(cos(a), sin(a) * 0.5) * RADIUS * 1.5, 2.0, Color(1, 1, 1, 0.8 * glow))


## Sayı/numara: oyma taş levha.
func _draw_plaque(text: String, center: Vector2, size: int) -> void:
	var w := 22.0 + float(text.length()) * 14.0
	var r := Rect2(center.x - w * 0.5, center.y - 17.0, w, 34.0)
	draw_rect(r, Color(0.1, 0.09, 0.13, 0.9))
	draw_rect(r, STONE_HI, false, 2.0)
	GameFont.draw_centered(self, text, center, size, Color(1, 1, 1, 0.95))
