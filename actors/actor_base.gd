class_name ActorBase
extends CharacterBody2D
## Oyuncu, düşmanlar ve (ileride) Umbra için ortak taban: can, hasar, görsel geri bildirim, animasyon.

signal damaged(amount: int, source: Node)
signal died

const FLASH_SHADER := preload("res://fx/flash.gdshader")

@export_enum("player", "enemy") var faction: String = "enemy"

var stats: Stats
var health: int = 1
var dead := false
## Ekstra dokunulmazlık süresi (parry sonrası, hasar sonrası vb.)
var invulnerable_t := 0.0
## `damage_taken` statının kesirli kalıntısı (bkz. `_scale_damage`).
var _damage_carry := 0.0

## Görsel renk (modulate). Alt sınıflar bunu değiştirerek durum gösterir.
var tint := Color.WHITE
## Vuruş flaşı: görsel kısa süre bu renge boyanır ve eski haline söner.
var flash_color := Color.WHITE
var flash_t := 0.0
var flash_total := 0.1

## Animasyonlar. Sprite PNG'leri varsa onlar oynar, yoksa yer tutucu şekiller görünür.
var anim := ActorAnim.new()

var _flash_mat: ShaderMaterial

## Ezilme/uzama (squash & stretch): görselin ölçek çarpanı; ayaklar sabit kalır, yay gibi 1'e döner.
var _sq := Vector2.ONE
var _sq_v := Vector2.ZERO
var _sq_base := Vector2.ZERO
var _sq_bottom := 26.0
const SQ_STIFF := 380.0
const SQ_DAMP := 20.0

@onready var visual: CanvasItem = get_node_or_null("Visual")


func _ready() -> void:
	# Yokuş ve kabartmalı zemin: yokuş aşağı inerken yerden kopmasın, yokuş yukarı hız düşmesin.
	floor_snap_length = 14.0
	floor_constant_speed = true
	_setup_visual()


## Alt sınıflar: sprite klasörü (örn. "res://assets/sprites/sidera") ve animasyon tanımı.
func anim_folder() -> String:
	return ""


func anim_spec() -> Dictionary:
	return {}


## Çizim listesindeki karakter adı ("sidera", "taurus"...): `<ad>_<hareket>.png` dosyaları (örn. sidera_walk.png) `assets/` altında
## nerede durursa durur bulunur. Varsayılan: sprite klasörünün adı.
func art_owner() -> String:
	return anim_folder().get_file()


func _setup_visual() -> void:
	if visual == null:
		return
	anim.setup(visual, anim_folder(), anim_spec(), _body_bottom(), art_owner())
	_sq_bottom = _body_bottom()
	if visual is Node2D:
		_sq_base = (visual as Node2D).position
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = FLASH_SHADER
	_apply_flash_material(visual)


func _apply_flash_material(node: Node) -> void:
	for c in node.get_children():
		# "Glow" (saldırı uyarısı) kendi renginde kalır.
		if c is CanvasItem and c.name != &"Glow":
			(c as CanvasItem).material = _flash_mat
		_apply_flash_material(c)


func _body_bottom() -> float:
	var body := get_node_or_null("Body") as CollisionShape2D
	if body != null and body.shape is RectangleShape2D:
		return body.position.y + (body.shape as RectangleShape2D).size.y * 0.5
	return 26.0


## Ayakların dünya y koordinatı (çarpışma kutusunun altı).
func feet_y() -> float:
	return global_position.y + _body_bottom()


func body_half_width() -> float:
	var body := get_node_or_null("Body") as CollisionShape2D
	if body != null and body.shape is RectangleShape2D:
		return (body.shape as RectangleShape2D).size.x * 0.5
	return 14.0


## Görseli ani bir ölçeğe getirir, sonra yay gibi eski haline döner. x > 1 ve y < 1 = ezilme, x < 1 ve y > 1 = uzama.
func pop(scale_to: Vector2) -> void:
	_sq = Vector2(clampf(scale_to.x, 0.6, 1.5), clampf(scale_to.y, 0.6, 1.5))
	_sq_v = Vector2.ZERO


## Ezilme/uzama yayını ilerletir.
func _tick_squash(delta: float) -> void:
	var d := _sq - Vector2.ONE
	if d.length_squared() < 0.000004 and _sq_v.length_squared() < 0.0004:
		_sq = Vector2.ONE
		_sq_v = Vector2.ZERO
		return
	var dt := minf(delta, 0.033)
	_sq_v += (-SQ_STIFF * d - SQ_DAMP * _sq_v) * dt
	_sq += _sq_v * dt


## Görselin ölçeğini ve konumunu yazar: `face` yatay aynalama (+1/-1), ezilme çarpanı ayaklar sabit kalacak şekilde.
func _apply_visual_scale(face: int) -> void:
	var v := visual as Node2D
	if v == null:
		return
	v.scale = Vector2(float(face) * _sq.x, _sq.y)
	v.position = _sq_base + Vector2(0.0, _sq_bottom * (1.0 - _sq.y))


func _process(delta: float) -> void:
	if visual == null:
		return
	_tick_squash(delta)
	flash_t = maxf(flash_t - delta, 0.0)
	visual.modulate = tint
	if _flash_mat != null:
		# Başta tam parlak kalır, sonra söner.
		var amount := minf(flash_t / maxf(flash_total, 0.001) * 1.6, 1.0) if flash_t > 0.0 else 0.0
		_flash_mat.set_shader_parameter("flash_color", flash_color)
		_flash_mat.set_shader_parameter("flash_amount", amount)


func flash_amount() -> float:
	if _flash_mat == null:
		return 0.0
	return float(_flash_mat.get_shader_parameter("flash_amount"))


func is_invulnerable() -> bool:
	return invulnerable_t > 0.0


## Bir hitbox bu aktörün hurtbox'ına değdi. true = hasar işlendi.
func on_hit_by(hitbox: Hitbox) -> bool:
	if dead or is_invulnerable():
		return false
	take_damage(hitbox.damage, hitbox.source)
	return true


func take_damage(amount: int, source: Node = null) -> void:
	if dead:
		return
	var dealt := _damage_after_defenses(amount, source)
	health = maxi(health - dealt, 0)
	damaged.emit(amount, source)
	EventBus.damage_dealt.emit(self, amount, source)
	_hit_feedback(source)
	if health <= 0:
		_on_health_depleted()


## Savunmalar (hasar azaltma, bağışıklık kalbi, deneme modu...) sonrası canı gerçekten götürecek hasar.
## Alt sınıflar değiştirir; `amount` saldırının ham gücüdür.
func _damage_after_defenses(amount: int, _source: Node) -> int:
	return _scale_damage(amount)


## Alınan hasar çarpanı (`damage_taken` statı; Antika Muhafız Kaskı = 0.85). Hasar tam sayı olduğu için kesir
## birikir: %15 azaltma yaklaşık her 7 hasar puanında bir puanı siler (çarpan 1'den büyükse tersi: puan ekler).
func _scale_damage(amount: int) -> int:
	if stats == null or amount <= 0:
		return amount
	var mult := stats.value("damage_taken", 1.0)
	if is_equal_approx(mult, 1.0):
		_damage_carry = 0.0
		return amount
	_damage_carry += float(amount) * (mult - 1.0)
	var whole := int(_damage_carry)
	_damage_carry -= float(whole)
	return maxi(amount + whole, 0)


## Can sıfıra indi. Alt sınıflar ölümü engelleyebilir (Çatlak El Aynası); varsayılan: öl.
func _on_health_depleted() -> void:
	die()


## Bir vuruşu yapan aktörün geri itme çarpanı (`knockback_mult` statı; yoksa 1.0).
static func knockback_mult_of(source: Node) -> float:
	var a := source as ActorBase
	if a == null or a.stats == null:
		return 1.0
	return a.stats.value("knockback_mult", 1.0)


## Can yeniler (en çok max_health'e kadar). Gerçekten kazanılan can miktarını döndürür.
func heal(amount: int = 1) -> int:
	if dead or stats == null:
		return 0
	var gained := mini(amount, stats.int_value("max_health") - health)
	if gained <= 0:
		return 0
	health += gained
	flash(Color(0.55, 1.0, 0.65), 0.22)
	EventBus.healed.emit(self, gained)
	return gained


## Vuruş geri bildirimi: flaş + kıvılcım. Alt sınıflar _hit_flash'ı değiştirebilir.
func _hit_feedback(source: Node) -> void:
	_hit_flash()
	var to_attacker := Vector2.RIGHT
	if source is Node2D and (source as Node2D).global_position.distance_to(global_position) > 1.0:
		to_attacker = ((source as Node2D).global_position - global_position).normalized()
	HitSpark.spawn(get_parent(), global_position + to_attacker * 12.0, -to_attacker, Color(1.0, 0.95, 0.8), 1.25)


func _hit_flash() -> void:
	flash(Color.WHITE, 0.14)
	pop(Vector2(1.16, 0.86))


func die() -> void:
	if dead:
		return
	dead = true
	died.emit()
	EventBus.actor_died.emit(self)


func flash(color: Color, duration: float = 0.1) -> void:
	flash_color = color
	flash_t = duration
	flash_total = duration
