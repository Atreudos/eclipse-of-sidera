class_name GameSettings
extends RefCounted
## Oyuncu ayarları (ses, ekran sarsıntısı, tam ekran). `user://settings.cfg` dosyasında saklanır.

const PATH := "user://settings.cfg"
const SHAKE_NAMES := ["KAPALI", "AZ", "NORMAL"]
const SHAKE_MULT := [0.0, 0.45, 1.0]

## Ses seviyesi 0..10.
static var volume := 8
## 0 kapalı, 1 az, 2 normal.
static var shake := 2
static var fullscreen := false
static var path := PATH


static func shake_mult() -> float:
	return SHAKE_MULT[clampi(shake, 0, 2)]


static func volume_db() -> float:
	if volume <= 0:
		return -80.0
	return linear_to_db(float(volume) / 10.0)


static func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	volume = clampi(int(cfg.get_value("ayar", "ses", volume)), 0, 10)
	shake = clampi(int(cfg.get_value("ayar", "sarsinti", shake)), 0, 2)
	fullscreen = bool(cfg.get_value("ayar", "tam_ekran", fullscreen))


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ayar", "ses", volume)
	cfg.set_value("ayar", "sarsinti", shake)
	cfg.set_value("ayar", "tam_ekran", fullscreen)
	cfg.save(path)


## Ses ve pencere ayarını uygular (ekransız çalışmada pencereye dokunmaz).
static func apply() -> void:
	AudioServer.set_bus_volume_db(0, volume_db())
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


static func load_and_apply() -> void:
	load_settings()
	apply()
