class_name RoomLayouts
extends RefCounted
## Oda yerleşimleri. Odalar kodla kurulur; burada sadece yerleşim verisi durur.
## Koordinatlar oda SOLUNA göre: x sağa doğru, y ekran yüksekliği (zemin yüzeyi y = 640).
##   platforms: [x, yüzey_y, genişlik]   tek yönlü platform (20 px kalın); 4. eleman "c" ise ÇÖKEN platform (üstünde durunca düşer)
##   spawns:    [x, ayak_y]              düşmanın duracağı yüzey (zemin 640 ya da bir platformun üstü)
##   hop_gap:   (isteğe bağlı)           iki platform arası en çok yatay boşluk (varsayılan 230; parkurlar daha geniş)
##   relief:    [[x, h], ...]            (isteğe bağlı) zemin kabartması: x'te zemin h px YUKARIDA (negatif = çukur), aralar kosinüsle yumuşar
##              (`linear: true` ise düz rampa). İlk nokta x=0, son nokta x=genişlik, uçlarda h=0 ve FLAT_END kadar düz kalmalı (kapılar).
##              Eğim MAX_SLOPE'u geçemez. Doğma noktası `[x]` (tek eleman) = o x'teki zeminin üstü.
##   ceiling:   [[x, d], ...]            (isteğe bağlı) tavan kütlesi: x'te tavan d px AŞAĞIDA (0 = normal tavan); relief gibi yumuşar.
##              Uçlar düz (0) kalır. Zemin ile tavan arası en az MIN_CLEAR, platform ile tavan arası en az MIN_HEAD olmalı.
##   pools:     [[x, genişlik, min_kat], ...] (isteğe bağlı) zemin havuzu (`FloorPool`): düz zeminde sığ sıvı, oyuncuya hasar verir.
##              min_kat verilmezse 4. katta başlar. Doğma noktası havuzun içinde olamaz.
##   min_floor: (isteğe bağlı)           bu yerleşim en erken bu katta çıkar (varsayılan 1)
## Yeni yerleşim eklemek için LAYOUTS'a bir satır eklemen yeter.
##
## Erişilebilirlik kuralı (testle de denetlenir): zeminden MAX_RISE içinde çıkılan platformlardan başlayıp, her platforma
## komşu platformlar üzerinden gidilebilmeli (en çok `hop_gap` yatay boşluk, en çok MAX_RISE yukarı; aşağı inmek serbest).
## Oyuncu çift zıplamayla ~210 px çıkar, ama rahat çıkması için 150.

const FLOOR_Y := 640.0
const HEIGHT := 720.0
## Kameranın görebileceği yükseklik: zeminin ALTINDA da yer var, böylece kamera yukarı/aşağı azıcık oynayabilir.
const CAMERA_HEIGHT := 900.0
const PLATFORM_H := 20.0
const MAX_RISE := 150.0
## Zemin eğimi (dy/dx) en çok bu kadar olabilir (35 derece; CharacterBody2D 45 dereceye kadar yürür).
const MAX_SLOPE := 0.7
## Kabartmalı odalarda baş ve son bu kadar px düz kalır (kapılar, kat geçidi, giriş).
const FLAT_END := 300.0
## Çukurun en çok derinliği (kamera zeminin altında bu kadar yer bırakır).
const MAX_DEPTH := 110.0
## Tavan kütlesinin en çok inişi, zemin-tavan arası en az açıklık, platform yüzeyi-tavan arası en az boşluk.
const MAX_CEIL := 130.0
const MIN_CLEAR := 330.0
const MIN_HEAD := 150.0

## Lobinin ve Gölge arenasının yerleşim adları. `ids()` (savaş odası seçimi) bunları DÖNDÜRMEZ.
const LOBBY_ID := "lobi"
const BOSS_ID := "golge"
## Sınırsız kipin geniş arenası. `ids()` bunu da DÖNDÜRMEZ.
const ARENA_ID := "arena"
## Bulmaca odası yerleşimlerinin ad öneki. `ids()` bunları döndürmez.
const PUZZLE_PREFIX := "bulmaca"

const LAYOUTS := {
	# Gölge arenası: her katın 6. odası. Düz zemin, iki yanda duvar (Gölge'nin duvar tırmanışı için), ortada iki küçük platform.
	# Gölge ortadan sağa doğar (spawns[0]).
	"golge": {
		"width": 1600,
		"platforms": [[300, 500, 220], [980, 500, 200]],
		"spawns": [[1100, 640]],
		"lantern_x": 1290,
	},
	# Sınırsız kip arenası: çok geniş, simetrik. Zeminde ve 7 platformda doğma noktası var; dükkân ortada (shop_x), sağ uçta dalga kapısı.
	"arena": {
		"width": 3000,
		"platforms": [[300, 520, 220], [640, 420, 240], [1100, 520, 220], [1300, 410, 400], [1680, 520, 220], [2120, 420, 240], [2480, 520, 220]],
		"spawns": [
			[450, 640], [800, 640], [1200, 640], [1500, 640], [1800, 640], [2200, 640], [2550, 640], [2800, 640],
			[410, 520], [760, 420], [1210, 520], [1500, 410], [1790, 520], [2240, 420], [2590, 520],
		],
		"shop_x": 1500,
	},
	# Bulmaca odaları (yolun içinde, bazı odaların kendisi bulmacadır; düşman yok). `ids()` bunları DÖNDÜRMEZ.
	# Düz geniş oda: parry şeritleri ve yıldız sıraları ortada kurulur.
	"bulmaca_duz": {
		"width": 2000,
		"platforms": [],
		"spawns": [],
	},
	# Parkur: altı küçük platform, her birinin ortasında basınç plakası. YALNIZ ilk platforma yerden çıkılır (100 px);
	# gerisi 90-110 px yükselip alçalan, 220-240 px aralıklı sekilerdir: çift zıplama + koşu şart. Yere değmek plakaları söndürür
	# (`PuzzleLogic`), yani yerden zıplayarak plakalara ulaşılamaz.
	"bulmaca_parkur": {
		"width": 2600,
		"hop_gap": 260,
		"platforms": [[260, 540, 170], [550, 420, 140], [940, 340, 130], [1290, 410, 130], [1660, 320, 120], [2000, 400, 140]],
		"spawns": [],
	},
	# Zor parkur (kat 9+): yedi platform, ÜÇÜ ÇÖKER ("c": üstünde 0.55 sn durursan düşer); plakalar SIRAYLA basılır.
	"bulmaca_parkur_kule": {
		"width": 2900,
		"hop_gap": 270,
		"platforms": [[260, 540, 160], [550, 420, 120, "c"], [900, 330, 120, "c"], [1270, 410, 110], [1620, 310, 110, "c"], [1980, 390, 110], [2350, 300, 130]],
		"spawns": [],
	},
	# Lobi: her katın ilk odası. Düz zemin, platform ve doğma noktası yok; dükkân `shop_x` konumunda durur.
	"lobi": {
		"width": 2100,
		"platforms": [],
		"spawns": [],
		"shop_x": 1000,
	},
	# Düz zemin: sadece parry/dash hissi.
	"duz": {
		"width": 1500,
		"platforms": [],
		"spawns": [[820, 640], [1000, 640], [1180, 640], [1360, 640], [920, 640]],
	},
	# İki yan platform (test arenasındaki gibi): Sagitta'lar yukarıdan sıkıştırır.
	"iki_kule": {
		"width": 1600,
		"platforms": [[260, 490, 240], [1120, 490, 240]],
		"spawns": [[880, 640], [1050, 640], [1480, 640], [380, 490], [1240, 490], [700, 640]],
	},
	# Ortada yüksek bir sahne, iki yanında basamak platformlar.
	"orta_kule": {
		"width": 1700,
		"platforms": [[180, 510, 250], [1270, 510, 250], [640, 400, 420]],
		"spawns": [[900, 640], [1100, 640], [1580, 640], [850, 400], [1390, 510], [700, 640]],
	},
	# Piramit: çıkıp inen basamaklar.
	"basamak": {
		"width": 1700,
		"platforms": [[300, 560, 200], [560, 480, 200], [820, 400, 200], [1080, 480, 200], [1340, 560, 200]],
		"spawns": [[920, 400], [1180, 480], [1440, 560], [1000, 640], [700, 640], [620, 480]],
	},
	# Balkon: sağda uzun taş balkon, soldan iki basamakla çıkılır.
	"balkon": {
		"width": 1900,
		"platforms": [[200, 560, 180], [450, 470, 220], [820, 550, 160], [1050, 470, 700]],
		"spawns": [[700, 640], [1000, 640], [1300, 640], [1600, 640], [900, 640], [540, 470], [1150, 470], [1400, 470], [1650, 470]],
	},
	# Çift balkon: iki yanda karşılıklı balkon, ortada yüksek sahne; basamaklarla çıkılır.
	"cift_balkon": {
		"width": 2000,
		"platforms": [[160, 520, 300], [560, 540, 140], [820, 420, 360], [1300, 540, 140], [1540, 520, 300]],
		"spawns": [[700, 640], [1000, 640], [1300, 640], [1650, 640], [450, 640], [300, 520], [1700, 520], [1000, 420]],
	},
	# Sarnıç: ortada alçak kürsü, iki yanda basamaklı yüksek sedirler.
	"sarnic": {
		"width": 1800,
		"platforms": [[120, 550, 160], [300, 450, 220], [760, 560, 280], [1300, 450, 220], [1520, 550, 160]],
		"spawns": [[600, 640], [1100, 640], [900, 640], [1250, 640], [500, 640], [850, 560], [1000, 560], [380, 450], [1380, 450]],
	},
	# Uzun geçit: geniş, kemerli bir koridor; yer yer yükselen taş sekiler.
	"uzun_gecit": {
		"width": 2400,
		"platforms": [[360, 530, 260], [900, 430, 400], [1500, 530, 260], [1950, 440, 200]],
		"spawns": [[700, 640], [1100, 640], [1400, 640], [1800, 640], [2100, 640], [450, 530], [1050, 430], [1250, 430], [1600, 530], [2040, 440]],
	},
	# İç avlu: iki alçak sedir ve üstlerinde ortada tek yüksek köprü.
	"ic_avlu": {
		"width": 1800,
		"platforms": [[500, 520, 200], [1100, 520, 200], [800, 400, 200]],
		"spawns": [[700, 640], [900, 640], [1300, 640], [1600, 640], [1000, 640], [600, 520], [1200, 520], [900, 400]],
	},
	# Uzun köprü: üstte uzun bir geçit, uçlarda basamaklar.
	"kopru": {
		"width": 1800,
		"platforms": [[220, 560, 180], [460, 470, 880], [1400, 560, 180]],
		"spawns": [[700, 470], [1100, 470], [1500, 560], [900, 640], [1250, 640], [1650, 640]],
	},
	# ---- Kabartmalı zeminli odalar (kat 2+): tepe, çukur, basamak, rampa. Kat 1 öğretici düz kalır.
	# Tepeler: iki yuvarlak tümsek, her birinin üstünde bir sedir.
	"tepeler": {
		"width": 2300, "min_floor": 2,
		"relief": [[0, 0], [320, 0], [560, 80], [800, 80], [1000, 0], [1260, 0], [1520, 90], [1780, 90], [2000, 0], [2300, 0]],
		"platforms": [[590, 440, 180], [1550, 430, 180]],
		"spawns": [[660], [740], [1080], [1180], [1600], [1700], [2100], [2220], [670, 440], [1640, 430]],
	},
	# Çukur: ortada çöken bir havuz; içinde iki basamaklı sedir.
	"cukur": {
		"width": 2000, "min_floor": 2,
		"relief": [[0, 0], [330, 0], [620, -90], [1380, -90], [1670, 0], [2000, 0]],
		"platforms": [[820, 580, 170], [1130, 490, 170]],
		"pools": [[1190, 260, 4]],
		"spawns": [[760], [900], [1350], [1780], [1880], [900, 580], [1210, 490]],
	},
	# Dalga: sürekli inip çıkan yumuşak zemin.
	"dalga": {
		"width": 2300, "min_floor": 2,
		"relief": [[0, 0], [320, 0], [520, 60], [720, 0], [920, 60], [1120, 0], [1320, 60], [1520, 0], [1720, 60], [1920, 0], [2300, 0]],
		"platforms": [[1000, 460, 200], [1560, 440, 180]],
		"spawns": [[520], [720], [920], [1120], [1320], [1520], [1720], [2100], [1100, 460], [1650, 440]],
	},
	# Basamaklı tepe: ortaya doğru üç kademe yükselir, tepede geniş bir kemer sedir.
	"ziggurat": {
		"width": 2300, "min_floor": 3,
		"relief": [[0, 0], [320, 0], [560, 70], [800, 70], [1040, 140], [1280, 140], [1520, 70], [1760, 70], [2000, 0], [2300, 0]],
		"platforms": [[980, 380, 360]],
		"spawns": [[640], [720], [1100], [1200], [1600], [1680], [2100], [2200], [1100, 380], [1250, 380]],
	},
	# Yamaç: yavaşça yükselen uzun bir yokuş, tepede düzlük, sonra sert iniş.
	"yamac": {
		"width": 2400, "min_floor": 3,
		"relief": [[0, 0], [320, 0], [700, 110], [1000, 110], [1300, 170], [1600, 170], [2020, 0], [2400, 0]],
		"platforms": [[760, 440, 200], [1380, 380, 220], [1720, 420, 160]],
		"spawns": [[800], [900], [1400], [1500], [2150], [2250], [860, 440], [1480, 380]],
	},
	# Vadi: iki sırt arasında derin bir vadi; üstünde dar bir köprü.
	"vadi": {
		"width": 2400, "min_floor": 4,
		"relief": [[0, 0], [320, 0], [560, 100], [760, 100], [1100, -40], [1260, -40], [1600, 100], [1800, 100], [2040, 0], [2400, 0]],
		"platforms": [[1000, 520, 360]],
		"pools": [[1180, 160, 5]],
		"spawns": [[620], [700], [1650], [1750], [2150], [2250], [1100, 520], [1260, 520]],
	},
	# Tonoz: düz zemin, tavan iki yerde kemer gibi alçalır (kat 3+).
	"tonoz": {
		"width": 2200, "min_floor": 3,
		"ceiling": [[0, 0], [300, 0], [560, 100], [860, 100], [1120, 0], [1240, 0], [1500, 100], [1640, 100], [1900, 0], [2200, 0]],
		"platforms": [[1000, 500, 200]],
		"spawns": [[700], [820], [1050], [1180], [1560], [1700], [2050], [2150], [1100, 500]],
	},
	# Mağara: inip çıkan taban ve sarkıtlı tavan birlikte (kat 4+).
	"magara": {
		"width": 2400, "min_floor": 4,
		"relief": [[0, 0], [320, 0], [600, 70], [840, 70], [1140, -50], [1380, -50], [1660, 60], [1880, 60], [2060, 0], [2400, 0]],
		"ceiling": [[0, 0], [300, 0], [500, 60], [760, 100], [1040, 40], [1300, 110], [1560, 50], [1800, 100], [2100, 0], [2400, 0]],
		"platforms": [[1100, 560, 200]],
		"spawns": [[700], [780], [1200], [1300], [1740], [1820], [2200], [2300], [1180, 560]],
	},
	# Kemer salonu: düz zemin, tavan kemer kemer alçalıp yükselir; iki yüksek sekisi var (kat 5+).
	"kemer_salonu": {
		"width": 2600, "min_floor": 5,
		"ceiling": [[0, 0], [300, 0], [520, 90], [640, 90], [860, 0], [1020, 0], [1240, 90], [1360, 90], [1580, 0], [1740, 0], [1960, 90], [2080, 90], [2300, 0], [2600, 0]],
		"platforms": [[880, 500, 140], [1590, 500, 140]],
		"spawns": [[700], [780], [1100], [1180], [1460], [1800], [2000], [2350], [2450], [950, 500], [1660, 500]],
	},
	# Amfi: basamak basamak inen çukur arena; ortada iki sedir.
	"amfi": {
		"width": 2400, "min_floor": 4,
		"relief": [[0, 0], [320, 0], [520, -50], [740, -50], [940, -100], [1460, -100], [1660, -50], [1880, -50], [2080, 0], [2400, 0]],
		"platforms": [[1100, 600, 260], [1320, 500, 170]],
		"pools": [[1200, 300, 4]],
		"spawns": [[600], [1000], [1400], [1780], [2200], [1200, 600], [1400, 500]],
	},
}


## Savaş odası yerleşimleri (lobi hariç).
static func ids() -> Array:
	var out: Array = []
	for k in LAYOUTS.keys():
		if k != LOBBY_ID and k != BOSS_ID and k != ARENA_ID and not str(k).begins_with(PUZZLE_PREFIX):
			out.append(k)
	return out


## Lobi ve Gölge arenası dahil bütün yerleşimler (doğrulama testleri için).
static func all_ids() -> Array:
	return LAYOUTS.keys()


## Lobideki dükkânın oda-yerel x konumu.
static func shop_x(id: String) -> float:
	return float(get_layout(id).get("shop_x", 900.0))


static func get_layout(id: String) -> Dictionary:
	return LAYOUTS[id] if LAYOUTS.has(id) else LAYOUTS["duz"]


static func width_of(id: String) -> float:
	return float(get_layout(id)["width"])


## Rastgele bir yerleşim seçer; bir öncekiyle aynı olmaz.
static func pick(rng: RandomNumberGenerator, avoid_id: String = "", floor_no: int = 99) -> String:
	var all: Array = []
	for k in ids():
		if int(get_layout(k).get("min_floor", 1)) <= floor_no:
			all.append(k)
	var options: Array = []
	for k in all:
		if k != avoid_id:
			options.append(k)
	if options.is_empty():
		options = all
	return options[rng.randi_range(0, options.size() - 1)]


## Yerleşimin zemin kabartması var mı?
static func has_relief(id: String) -> bool:
	return get_layout(id).has("relief")


## [x, değer] noktalarından kosinüsle yumuşatılmış (ya da `linear`) ara değer. Anahtar yoksa 0.
static func _curve(lay: Dictionary, key: String, x: float) -> float:
	if not lay.has(key):
		return 0.0
	var pts: Array = lay[key]
	if x <= float(pts[0][0]):
		return float(pts[0][1])
	var linear := bool(lay.get("linear", false))
	for i in range(1, pts.size()):
		var x1 := float(pts[i][0])
		if x <= x1:
			var x0 := float(pts[i - 1][0])
			var t := (x - x0) / maxf(x1 - x0, 0.001)
			if not linear:
				t = (1.0 - cos(PI * t)) * 0.5
			return lerpf(float(pts[i - 1][1]), float(pts[i][1]), t)
	return float(pts[pts.size() - 1][1])


## Zemin yüzeyinin y'si (oda-yerel x). Kabartması olmayan yerleşimde her yerde FLOOR_Y.
static func ground_y(id: String, x: float) -> float:
	return FLOOR_Y - _curve(get_layout(id), "relief", x)


## Yerleşimin tavan kütlesi var mı?
static func has_ceiling(id: String) -> bool:
	return get_layout(id).has("ceiling")


## Tavanın y'si (oda-yerel x): 0 = normal tavan, d = tavan d px aşağıda.
static func ceiling_y(id: String, x: float) -> float:
	return _curve(get_layout(id), "ceiling", x)


## Tavan alt yüzeyinin çizgisi, x = -4 .. genişlik+4 arası.
static func ceiling_polyline(id: String, step: float = 16.0) -> PackedVector2Array:
	var w := width_of(id)
	var out := PackedVector2Array()
	var x := -4.0
	while x < w + 4.0:
		out.append(Vector2(x, ceiling_y(id, x)))
		x += step
	out.append(Vector2(w + 4.0, ceiling_y(id, w + 4.0)))
	return out


## Zemin eğimi (mutlak dy/dx) x civarında.
static func slope_at(id: String, x: float) -> float:
	if not has_relief(id):
		return 0.0
	return absf(ground_y(id, x + 4.0) - ground_y(id, x - 4.0)) / 8.0


## (en alçak h, en yüksek h) px, yukarı +. Kabartmasız yerleşimde (0, 0).
static func relief_range(id: String) -> Vector2:
	var lo := 0.0
	var hi := 0.0
	if has_relief(id):
		for p in get_layout(id)["relief"]:
			lo = minf(lo, float(p[1]))
			hi = maxf(hi, float(p[1]))
	return Vector2(lo, hi)


## Zemin yüzeyinin çizgisi, x = -4 .. genişlik+4 arası `step` aralıkla (çarpışma ve çizim için).
static func ground_polyline(id: String, step: float = 16.0) -> PackedVector2Array:
	var w := width_of(id)
	var out := PackedVector2Array()
	var x := -4.0
	while x < w + 4.0:
		out.append(Vector2(x, ground_y(id, x)))
		x += step
	out.append(Vector2(w + 4.0, ground_y(id, w + 4.0)))
	return out


## [x0, x1] aralığındaki en YÜKSEK zemin noktasının y'si (en küçük y): platformun altındaki zeminden en çok ne kadar yükseldiğini ölçer.
static func ground_top_over(id: String, x0: float, x1: float) -> float:
	var best := minf(ground_y(id, x0), ground_y(id, x1))
	var x := x0
	while x < x1:
		best = minf(best, ground_y(id, x))
		x += 10.0
	return best


## Platformların oda-yerel dikdörtgenleri (yüzey y'si üstte).
static func platform_rects(id: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for p in get_layout(id)["platforms"]:
		out.append(Rect2(float(p[0]), float(p[1]), float(p[2]), PLATFORM_H))
	return out


## Platform çöken türden mi ("c" işaretli)? `platform_rects` ile aynı sırada.
static func crumble_flags(id: String) -> Array[bool]:
	var out: Array[bool] = []
	for p in get_layout(id)["platforms"]:
		out.append((p as Array).size() > 3 and str(p[3]) == "c")
	return out


## Sabit (çökmeyen) platformlar: çarpışma, dekor yapısı (bacaklar, kemerler) ve doğma noktaları bunlara göre.
static func fixed_platform_rects(id: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var all := platform_rects(id)
	var flags := crumble_flags(id)
	for i in all.size():
		if not flags[i]:
			out.append(all[i])
	return out


## Çöken platformlar (üstünde durunca düşer, biraz sonra geri gelir).
static func crumble_rects(id: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var all := platform_rects(id)
	var flags := crumble_flags(id)
	for i in all.size():
		if flags[i]:
			out.append(all[i])
	return out


## Düşman doğma noktaları (oda-yerel, ayak konumu).
static func spawn_points(id: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for s in get_layout(id)["spawns"]:
		var sx := float(s[0])
		out.append(Vector2(sx, float(s[1]) if (s as Array).size() > 1 else ground_y(id, sx)))
	return out


## Yerleşim kurallara uyuyor mu? Hata varsa açıklamalarını döndürür (boşsa sorun yok).
static func problems(id: String) -> Array[String]:
	var out: Array[String] = []
	var w := width_of(id)
	var plats := platform_rects(id)
	for r in plats:
		if r.position.x < 40.0 or r.end.x > w - 40.0:
			out.append("%s: platform oda dışına taşıyor %s" % [id, r])
		if r.position.y < 300.0 or r.position.y > ground_top_over(id, r.position.x, r.end.x) - 60.0:
			out.append("%s: platform yüksekliği uygunsuz %s" % [id, r])
	# Erişilebilirlik: zeminden MAX_RISE içinde çıkılanlardan başlayıp komşu platformlara geçilerek bütün platformlara varılmalı.
	# Geçiş: yatay boşluk <= hop_gap ve hedef kaynaktan en çok MAX_RISE yukarıda (aşağı inmek serbest).
	var hop := float(get_layout(id).get("hop_gap", 230.0))
	var reach: Array[bool] = []
	reach.resize(plats.size())
	var queue: Array[int] = []
	for i in plats.size():
		reach[i] = ground_top_over(id, plats[i].position.x, plats[i].end.x) - plats[i].position.y <= MAX_RISE
		if reach[i]:
			queue.append(i)
	while not queue.is_empty():
		var a: int = queue.pop_back()
		for j in plats.size():
			if reach[j]:
				continue
			var gap := maxf(maxf(plats[j].position.x - plats[a].end.x, plats[a].position.x - plats[j].end.x), 0.0)
			if gap <= hop and plats[j].position.y >= plats[a].position.y - MAX_RISE:
				reach[j] = true
				queue.append(j)
	for i in plats.size():
		if not reach[i]:
			out.append("%s: platforma çıkılamıyor %s" % [id, plats[i]])
	if has_relief(id):
		out.append_array(_relief_problems(id, w))
	if has_ceiling(id):
		out.append_array(_ceiling_problems(id, w, plats))
	out.append_array(_pool_problems(id, w))
	# Doğma noktaları bir yüzeyin üstünde olmalı.
	for s in spawn_points(id):
		if s.x < 40.0 or s.x > w - 40.0:
			out.append("%s: doğma noktası oda dışında %s" % [id, s])
		var on_surface := absf(s.y - ground_y(id, s.x)) < 1.5
		for r in plats:
			if is_equal_approx(s.y, r.position.y) and s.x >= r.position.x + 20.0 and s.x <= r.end.x - 20.0:
				on_surface = true
		if not on_surface:
			out.append("%s: doğma noktası havada %s" % [id, s])
	return out


## Kabartma kuralları: x sıralı, uçlarda h=0 ve düz, eğim MAX_SLOPE'u geçmez, çukur MAX_DEPTH'ten derin değil.
static func _relief_problems(id: String, w: float) -> Array[String]:
	var out: Array[String] = []
	var pts: Array = get_layout(id)["relief"]
	if pts.size() < 3 or not is_zero_approx(float(pts[0][0])) or not is_equal_approx(float(pts[pts.size() - 1][0]), w):
		out.append("%s: kabartma x=0'dan genişliğe kadar olmalı" % id)
		return out
	for i in range(1, pts.size()):
		if float(pts[i][0]) <= float(pts[i - 1][0]):
			out.append("%s: kabartma x'e göre artmalı" % id)
			return out
	var span := relief_range(id)
	if span.x < -MAX_DEPTH:
		out.append("%s: çukur çok derin %s" % [id, span.x])
	var x := 0.0
	while x <= w:
		if (x <= FLAT_END or x >= w - FLAT_END) and not is_equal_approx(ground_y(id, x), FLOOR_Y):
			out.append("%s: uçlar düz olmalı (x=%d)" % [id, int(x)])
			break
		if slope_at(id, x) > MAX_SLOPE:
			out.append("%s: eğim çok dik (x=%d, %.2f)" % [id, int(x), slope_at(id, x)])
			break
		x += 8.0
	return out


## Tavan kuralları: uçlar düz (0), MAX_CEIL'den derin değil, zemin-tavan açıklığı MIN_CLEAR, platform üstü-tavan boşluğu MIN_HEAD.
static func _ceiling_problems(id: String, w: float, plats: Array[Rect2]) -> Array[String]:
	var out: Array[String] = []
	var pts: Array = get_layout(id)["ceiling"]
	if pts.size() < 3 or not is_zero_approx(float(pts[0][0])) or not is_equal_approx(float(pts[pts.size() - 1][0]), w):
		out.append("%s: tavan x=0'dan genişliğe kadar olmalı" % id)
		return out
	var x := 0.0
	while x <= w:
		var d := ceiling_y(id, x)
		if (x <= FLAT_END or x >= w - FLAT_END) and not is_zero_approx(d):
			out.append("%s: tavan uçları düz olmalı (x=%d)" % [id, int(x)])
			break
		if d < -0.01 or d > MAX_CEIL:
			out.append("%s: tavan inişi uygunsuz (x=%d, %.0f)" % [id, int(x), d])
			break
		if ground_y(id, x) - d < MIN_CLEAR:
			out.append("%s: zemin-tavan arası dar (x=%d)" % [id, int(x)])
			break
		x += 8.0
	for r in plats:
		var worst := 0.0
		var px := r.position.x
		while px <= r.end.x:
			worst = maxf(worst, ceiling_y(id, px))
			px += 10.0
		if r.position.y - worst < MIN_HEAD:
			out.append("%s: platform tavana çok yakın %s" % [id, r])
	return out


## Havuzlar: [x, genişlik, min_kat?]. Düz zeminde durmalı, oda içinde olmalı, doğma noktası içine düşmemeli.
static func pools(id: String) -> Array:
	return get_layout(id).get("pools", [])


## Bu katta etkin havuzlar ([x, genişlik] çiftleri).
static func pools_for_floor(id: String, floor_no: int) -> Array:
	var out: Array = []
	for p in pools(id):
		var pa := p as Array
		var min_kat := int(pa[2]) if pa.size() > 2 else 4
		if min_kat <= floor_no:
			out.append([float(pa[0]), float(pa[1])])
	return out


static func _pool_problems(id: String, w: float) -> Array[String]:
	var out: Array[String] = []
	for p in pools(id):
		var pa := p as Array
		var x0 := float(pa[0]) - float(pa[1]) * 0.5
		var x1 := float(pa[0]) + float(pa[1]) * 0.5
		if x0 < FLAT_END * 0.5 or x1 > w - FLAT_END * 0.5 or float(pa[1]) < 80.0:
			out.append("%s: havuz uygunsuz yerde/boyda %s" % [id, str(pa)])
			continue
		var x := x0
		while x <= x1:
			if slope_at(id, x) > 0.05 or absf(ground_y(id, x) - ground_y(id, float(pa[0]))) > 1.0:
				out.append("%s: havuz düz zeminde değil (x=%d)" % [id, int(x)])
				break
			x += 10.0
		for s in spawn_points(id):
			if s.x > x0 - 20.0 and s.x < x1 + 20.0 and absf(s.y - ground_y(id, s.x)) < 1.5:
				out.append("%s: doğma noktası havuzun içinde %s" % [id, s])
	return out
