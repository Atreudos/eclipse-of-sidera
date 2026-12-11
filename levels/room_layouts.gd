class_name RoomLayouts
extends RefCounted
## Oda yerleşimleri. Odalar kodla kurulur; burada sadece yerleşim verisi durur.
## Koordinatlar oda SOLUNA göre: x sağa doğru, y ekran yüksekliği (zemin yüzeyi y = 640).
##   platforms: [x, yüzey_y, genişlik]   tek yönlü platform (20 px kalın); 4. eleman "c" ise ÇÖKEN platform (üstünde durunca düşer)
##   spawns:    [x, ayak_y]              düşmanın duracağı yüzey (zemin 640 ya da bir platformun üstü)
##   hop_gap:   (isteğe bağlı)           iki platform arası en çok yatay boşluk (varsayılan 230; parkurlar daha geniş)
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
static func pick(rng: RandomNumberGenerator, avoid_id: String = "") -> String:
	var all := ids()
	var options: Array = []
	for k in all:
		if k != avoid_id:
			options.append(k)
	if options.is_empty():
		options = all
	return options[rng.randi_range(0, options.size() - 1)]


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
		out.append(Vector2(float(s[0]), float(s[1])))
	return out


## Yerleşim kurallara uyuyor mu? Hata varsa açıklamalarını döndürür (boşsa sorun yok).
static func problems(id: String) -> Array[String]:
	var out: Array[String] = []
	var w := width_of(id)
	var plats := platform_rects(id)
	for r in plats:
		if r.position.x < 40.0 or r.end.x > w - 40.0:
			out.append("%s: platform oda dışına taşıyor %s" % [id, r])
		if r.position.y < 300.0 or r.position.y > FLOOR_Y - 60.0:
			out.append("%s: platform yüksekliği uygunsuz %s" % [id, r])
	# Erişilebilirlik: zeminden MAX_RISE içinde çıkılanlardan başlayıp komşu platformlara geçilerek bütün platformlara varılmalı.
	# Geçiş: yatay boşluk <= hop_gap ve hedef kaynaktan en çok MAX_RISE yukarıda (aşağı inmek serbest).
	var hop := float(get_layout(id).get("hop_gap", 230.0))
	var reach: Array[bool] = []
	reach.resize(plats.size())
	var queue: Array[int] = []
	for i in plats.size():
		reach[i] = FLOOR_Y - plats[i].position.y <= MAX_RISE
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
	# Doğma noktaları bir yüzeyin üstünde olmalı.
	for s in spawn_points(id):
		if s.x < 40.0 or s.x > w - 40.0:
			out.append("%s: doğma noktası oda dışında %s" % [id, s])
		var on_surface := is_equal_approx(s.y, FLOOR_Y)
		for r in plats:
			if is_equal_approx(s.y, r.position.y) and s.x >= r.position.x + 20.0 and s.x <= r.end.x - 20.0:
				on_surface = true
		if not on_surface:
			out.append("%s: doğma noktası havada %s" % [id, s])
	return out
