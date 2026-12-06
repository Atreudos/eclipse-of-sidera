class_name Vase
extends Node2D
## Kırılabilir vazo/küp: oyuncunun kılıcı ya da sapanı değince parçalanır; bazen para (nadiren antika) ya da bir kalp düşer.
## Orijin = ayak noktası. Düşman ve oyuncu gövdesi içinden geçer (yalnız vuruş alanı var). `broken` olunca bir daha çizilmez.

signal broke(vase: Vase)

const CERAMICS := [Color(0.55, 0.3, 0.2), Color(0.2, 0.32, 0.5), Color(0.28, 0.24, 0.3), Color(0.5, 0.42, 0.22), Color(0.3, 0.42, 0.34)]

var kind := 0
var color := Color(0.55, 0.3, 0.2)
var band := Color(0.9, 0.7, 0.3)
var seed_value := 1
var broken := false
## Rastgele içerik: coin sayısı ve rastgele kalp (oda tohumundan, oyun sırasında yeniden çekilmez).
var coins := 1
var heart := false
var antique := false

var _wobble := 0.0
var _hurt: _VaseHurtbox
var _lights: Array = []


func _ready() -> void:
	z_index = -1
	add_to_group("vases")
	_hurt = _VaseHurtbox.new()
	_hurt.faction = "enemy"
	_hurt.name = "Hurtbox"
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(46.0, 80.0)
	cs.shape = rs
	cs.position = Vector2(0.0, -42.0)
	_hurt.add_child(cs)
	add_child(_hurt)


func _process(delta: float) -> void:
	if _wobble > 0.0:
		_wobble = maxf(_wobble - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	if broken:
		return
	if Art.draw(self, "prop_vase", Rect2(-32.0, -96.0, 64.0, 96.0), 0.0):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if _wobble > 0.0:
		draw_set_transform(Vector2.ZERO, sin(_wobble * 50.0) * 0.06 * _wobble * 4.0)
	DecorProps.vase(self, 0.0, 0.0, kind, color, band, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0)


## Vuruş alındı (kılıç/sapan): parçalan.
func shatter() -> void:
	if broken:
		return
	broken = true
	queue_redraw()
	_hurt.set_deferred("monitorable", false)
	_hurt.collision_layer = 0
	var gp := global_position + Vector2(0.0, -40.0)
	BurstFx.spawn(get_parent(), gp, color.lightened(0.15), 14, 300.0)
	BurstFx.spawn(get_parent(), gp, color.darkened(0.2), 8, 200.0)
	Sfx.play("shield_break", -8.0, 1.25)
	var room := get_parent()
	for i in coins:
		var c := Coin.new()
		c.antique = antique and i == 0
		c.value = Coin.ANTIQUE_VALUE if c.antique else Coin.SMALL_VALUE
		c.velocity = Vector2(randf_range(-80.0, 80.0), randf_range(-240.0, -140.0))
		room.add_child(c)
		c.global_position = gp
	if heart:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null and not p.dead and p.health < p.stats.int_value("max_health"):
			p.heal(1)
			EventBus.healed.emit(p, 1)
	broke.emit(self)
	queue_free()


## Vuruş alanı: ActorBase istemeyen özel Hurtbox. Hasar çarpanlarını/hitstop'u tetiklemez (false döner), yalnız vazoyu kırar.
class _VaseHurtbox extends Hurtbox:
	func receive_hit(_hitbox: Hitbox) -> bool:
		var v := get_parent() as Vase
		if v != null:
			v.shatter()
		return false
