class_name StoryScripts
extends RefCounted
## Hikâyenin sahneli anları (`StoryScene` beat dizileri): oyunun başındaki açılış ve son Gölge'nin karşısındaki ilk söz.
## Metinler burada toplu durur; sahnenin çizimi `StoryArt`, oynatıcısı `StoryScene`.

const UMBRA := Color(0.82, 0.62, 1.0)
const MIRA := Color(1.0, 0.84, 0.5)
const RED := Color(1.0, 0.5, 0.55)


static func _u(text: String, wait: bool = false, col: Color = UMBRA) -> Dictionary:
	return {"t": text, "c": col, "wait": wait}


## Yeni profilde bir kez: kısa, gizemli. Seslenen kişi (Mira) sonradan ortaya çıkar; "hemen dönerim" sözü oyun boyunca geri gelir.
static func intro() -> Array:
	return [
		{"art": "flame", "args": {"k": 0.18}, "lines": [{"t": "Beni duyabiliyor musun?", "wait": true}]},
		{"art": "flame", "args": {"k_from": 0.18, "k_to": 1.0, "span": 3.5}, "lines": [
			"...Duydun.",
			"Uzun zamandır soruyorum. Cevap veren olmamıştı.",
		]},
		{"art": "sky", "args": {"lit": 12}, "lines": [
			"Eskiden gökyüzü kendi kendine durmazdı.",
			"Onu on iki fener tutardı: kulenin tepesinde, her biri bir burcun adına yanan.",
		]},
		{"art": "sky", "args": {"lit_from": 12, "lit_to": 0, "span": 6.5}, "lines": [
			"Bir gece fenerler birer birer söndü.",
			"Her sönen fenerle gök, biraz daha aşağı indi.",
		]},
		{"art": "rain_door", "args": {"phase_from": 0.0, "phase_to": 1.0, "span": 9.0}, "lines": [
			"O gece yağmur vardı.",
			"Biri fenerleri yakmak için kuleye çıktı. Biri kapıda kaldı.",
		]},
		{"art": "hand", "args": {"close_from": 0.0, "close_to": 1.0, "span": 7.0}, "lines": [
			"Çıkan, arkasına bakmadan bir söz verdi: 'Hemen dönerim.'",
			"Kule sözleri saklar. Hepsini.",
		]},
		{"art": "flame", "args": {"k": 1.0}, "lines": [
			"Şimdi sen buradasın.",
			"Hangisi olduğunu hâlâ bilmiyorsun. Sorun değil.",
			"Işığı yak. Gerisini yolda anlatırım.",
		]},
	]


## Son katın Gölge'sinin karşısında, dövüşten hemen önce. İlk gelişte uzun (söz, tutulma), sonrakilerde kısa.
static func final_boss(first: bool) -> Array:
	if not first:
		return [
			{"art": "eclipse", "args": {"k_from": 0.0, "k_to": 1.0, "span": 5.0}, "lines": [
				_u("Yine buradayız."),
				_u("Bu kez götüreceğim.", true, RED),
			]},
		]
	return [
		{"art": "eclipse", "args": {"k_from": 0.0, "k_to": 0.18, "span": 6.0}, "lines": [
			_u("Sonunda buradasın."),
			_u("On iki kat. Her birinde bir şey bıraktın. Hepsi bende."),
		]},
		{"art": "eclipse", "args": {"k_from": 0.18, "k_to": 0.68, "span": 8.0}, "lines": [
			_u("Kapıda bir söz vermiştin: 'Hemen dönerim.'"),
			_u("Ben o sözün gölgesiyim, Sidera. Düştüğün her seferde seni ona geri götürdüm."),
		]},
		{"art": "eclipse", "args": {"k_from": 0.68, "k_to": 1.0, "span": 6.0}, "lines": [
			_u("Bu kez de götüreceğim."),
			_u("Söz ya tutulur ya da seni tutar."),
			_u("Hadi. Bitirelim.", true, RED),
		]},
	]
