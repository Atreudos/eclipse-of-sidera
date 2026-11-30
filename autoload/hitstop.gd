extends Node
## Vuruş anında oyunu çok kısa süre yavaşlatır (hitstop). Parry hissinin en önemli parçası.
##
## Süre GERÇEK zamandır (Engine.time_scale'den etkilenmez).
## Zamanlayıcı yerine her karede duvar saatine bakılır: eskiden zamanlayıcı bir kare "erken"
## bittiğinde zaman ölçeği hiç geri alınmıyor ve oyun yavaş kalıyordu.

const FROZEN_SCALE := 0.05
## Üst üste binen vuruşlar bile bu süreyi (saniye) aşamaz.
const MAX_FREEZE := 0.12

var enabled := true
## Debug ayarı: tüm hitstop sürelerini çarpar (1.0 = normal).
var duration_mult := 1.0

var _end_usec := 0
var _start_usec := 0
## Yavaş çekim (final): bitiş (gerçek zaman, µs; 0 = yok) ve ölçek.
var _slow_end_usec := 0
var _slow_scale := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_frozen() -> bool:
	return _end_usec != 0


func freeze(duration: float) -> void:
	if not enabled:
		return
	var seconds := minf(duration * duration_mult, MAX_FREEZE)
	if seconds <= 0.0:
		return
	var now := Time.get_ticks_usec()
	if _end_usec == 0:
		_start_usec = now
	var end := mini(now + int(seconds * 1000000.0), _start_usec + int(MAX_FREEZE * 1000000.0))
	if end <= _end_usec:
		return
	_end_usec = end
	Engine.time_scale = FROZEN_SCALE


## Yavaş çekim: `seconds` GERÇEK saniye boyunca oyun `scale` hızında akar (boss'un son vuruşu gibi). Başsız (testler) çalışmada yok sayılır.
func slowmo(scale: float, seconds: float) -> void:
	if not enabled or DisplayServer.get_name() == "headless":
		return
	_slow_scale = clampf(scale, 0.05, 1.0)
	_slow_end_usec = Time.get_ticks_usec() + int(seconds * 1000000.0)
	if _end_usec == 0:
		Engine.time_scale = _slow_scale


func is_slowmo() -> bool:
	return _slow_end_usec != 0


## Her şeyi (hitstop ve yavaş çekim) temizler: sahne yeniden yüklenirken vb.
func reset() -> void:
	_slow_end_usec = 0
	_end_usec = 0
	_start_usec = 0
	Engine.time_scale = 1.0


func _freeze_done() -> void:
	_end_usec = 0
	_start_usec = 0
	Engine.time_scale = _slow_scale if _slow_end_usec != 0 else 1.0


func _process(_delta: float) -> void:
	if _slow_end_usec != 0 and Time.get_ticks_usec() >= _slow_end_usec:
		_slow_end_usec = 0
		if _end_usec == 0:
			Engine.time_scale = 1.0
	if _end_usec != 0:
		if Time.get_ticks_usec() >= _end_usec:
			_freeze_done()
	elif _slow_end_usec != 0:
		pass
	elif is_equal_approx(Engine.time_scale, FROZEN_SCALE):
		# Emniyet: bizim ayarladığımız yavaşlıkta kalmış, ama biten bir hitstop yok.
		Engine.time_scale = 1.0
