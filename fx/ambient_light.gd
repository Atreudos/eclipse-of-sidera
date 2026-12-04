class_name AmbientLight
extends CanvasModulate
## Dünyanın ortam ışığı: odanın temasına göre renk/karanlık, odalar arası yumuşak geçiş. Gerçek ışıklar (FlickerLight) bunun üstüne eklenir.
## HUD ayrı CanvasLayer olduğundan etkilenmez. Tek bir tane Run'da durur.

## Tema indeksine göre (0 mahzen, 1 arşiv, 2 dökümhane, 3 gözlemevi, 4 tutulma) ortam rengi.
const THEME_COLORS := [
	Color(0.58, 0.58, 0.72),
	Color(0.66, 0.56, 0.5),
	Color(0.64, 0.52, 0.48),
	Color(0.46, 0.52, 0.74),
	Color(0.42, 0.38, 0.6),
]
const HOUSE := Color(0.84, 0.76, 0.7)
const FADE_SPEED := 1.6

var target := Color(1, 1, 1)


func _ready() -> void:
	color = target


func fade_to(c: Color, instant: bool = false) -> void:
	target = c
	if instant:
		color = c


static func for_theme(theme_index: int, boss: bool = false) -> Color:
	var c: Color = THEME_COLORS[clampi(theme_index, 0, THEME_COLORS.size() - 1)]
	if boss:
		c = c.darkened(0.12).lerp(Color(0.5, 0.36, 0.7), 0.15)
	return c


func _process(delta: float) -> void:
	if color != target:
		color = color.lerp(target, clampf(delta * FADE_SPEED, 0.0, 1.0))
		if absf(color.r - target.r) + absf(color.g - target.g) + absf(color.b - target.b) < 0.004:
			color = target
