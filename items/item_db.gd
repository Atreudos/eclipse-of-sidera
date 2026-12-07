class_name ItemDB
extends RefCounted
## Tüm eşyaların listesi ve ödül seçimi. Yeni eşya = `_build()` içine bir `_add({...})` bloğu
## (+ gerekirse items/effects/ altına davranış betiği).
##
## Etiketler: PARRY, DASH, MERMI, ALEV, BUZ, ZEHIR, CAN, RITIM, KARMA, ZAMAN, ALTIN, HAREKET, SAVUNMA.
## Sayılar (hasar, süre, fiyat) tasarımcının listesinden gelir; denge ayarı için burası ve items/effects/ yeterli.

const R := ItemData.Rarity
const S := ItemData.Slot

## Aynı etiketten 3 eşya olunca verilen küçük bonus: etiket -> [[stat, ekleme, çarpım], ...]
const SYNERGIES := {
	"PARRY": [["parry_window", 0.02, 1.0], ["parry_zone_radius", 6.0, 1.0]],
	"DASH": [["dash_recharge", 0.0, 0.85]],
	"RITIM": [["rhythm_gain", 0.0, 1.15]],
	"CAN": [["max_health", 1.0, 1.0]],
	"ALEV": [["attack_damage", 0.0, 1.15]],
	"BUZ": [["parry_window", 0.015, 1.0]],
}
## Sinerjilerin ekranda görünen açıklaması.
const SYNERGY_TEXT := {
	"PARRY": "Parry penceresi +0.02 sn, parry alanı +6 px",
	"DASH": "Dash şarjı %15 daha hızlı dolar",
	"RITIM": "Ritim %15 daha hızlı dolar",
	"CAN": "En çok can +1",
	"ALEV": "Hasar %15 artar",
	"BUZ": "Parry penceresi +0.015 sn",
}

## Seçim ağırlıkları (yaygın daha sık, lanetli nadir).
const RARITY_WEIGHT := [60.0, 30.0, 8.0, 14.0]
## Gölge ödülünde Efsanevi eşyanın erken katlardaki şans çarpanı: 1. katta bu kadar, REWARD_FULL_FLOOR. katta ve sonrasında 1.0.
## (Efsanevi eşya dükkâna hiç düşmez; yalnız buradan ve sonraki Gölge ödüllerinden gelir.)
const REWARD_EPIC_EARLY := 0.4
const REWARD_FULL_FLOOR := 9

static var _all: Array[ItemData] = []
static var _by_id: Dictionary = {}


static func all() -> Array[ItemData]:
	if _all.is_empty():
		_build()
	return _all


static func get_item(item_id: String) -> ItemData:
	all()
	return _by_id.get(item_id) as ItemData


static func ids() -> Array[String]:
	var out: Array[String] = []
	for it in all():
		out.append(it.id)
	return out


## Sadece takılabilir eşyalar (ödül havuzu): yemekler hariç.
static func equipment() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for it in all():
		if it.is_equippable():
			out.append(it)
	return out


## `spec` anahtarları: id, name, slot, desc, shadow, tags, rarity, price, mods, fx (betik dosya adı), umbra, heal, heal_all.
static func _add(spec: Dictionary) -> void:
	var it := ItemData.new()
	it.id = spec["id"]
	it.display_name = spec["name"]
	it.slot = spec["slot"]
	it.description = spec["desc"]
	it.shadow_text = spec.get("shadow", "")
	var tag_list: Array[String] = []
	for t in spec.get("tags", []):
		tag_list.append(t)
	it.tags = tag_list
	it.rarity = spec.get("rarity", R.COMMON)
	it.price = spec.get("price", 0)
	it.mods = spec.get("mods", [])
	it.umbra_allowed = spec.get("umbra", true)
	it.heal = spec.get("heal", 0)
	it.heal_all = spec.get("heal_all", false)
	var fx: String = spec.get("fx", "")
	if fx != "":
		it.effect_script = load("res://items/effects/" + fx) as Script
	_all.append(it)
	_by_id[it.id] = it


static func _build() -> void:
	# ------------------------------------------------------------ AYAK (1 slot)
	_add({
		"id": "mirror_boots", "name": "Ayna Tabanlı Çizmeler", "slot": S.FEET, "tags": ["DASH"], "rarity": R.RARE, "price": 55,
		"desc": "+1 ekstra dash hakkı verir.",
		"shadow": "Gölge de son savaşta sana karşı fazladan 1 dash atabilir. Kimse uçup kaçmıyor, eşitlik var.",
		"mods": [["dash_charges", 1.0, 1.0]], "fx": "extra_dash.gd",
	})
	_add({
		"id": "feather_boots", "name": "Hafif Tüy Botlar", "slot": S.FEET, "tags": ["HAREKET"], "rarity": R.COMMON, "price": 30,
		"desc": "Yürüme hızın %20 artar.",
		"shadow": "Gölge de seninle birebir aynı hızda yürür. Kim hızlıysa o vurur.",
		"mods": [["move_speed", 0.0, 1.2]],
	})
	# ------------------------------------------------------------ CHARM / KOLYE (3 slot)
	_add({
		"id": "viper_fang", "name": "Engerek Dişi Kolyesi", "slot": S.CHARM, "tags": ["PARRY", "ZEHIR"], "rarity": R.RARE, "price": 50,
		"desc": "Parry'lediğin düşmana zehir verir (saniyede 2 hasar).",
		"shadow": "O da seni parrylerse saniyede 2 hasar veren zehir bırakır. Güç birebir aynı.",
		"fx": "viper_fang.gd",
	})
	_add({
		"id": "stardust_brooch", "name": "Yıldız Tozu Broşu", "slot": S.CHARM, "tags": ["KARMA"], "rarity": R.COMMON, "price": 30,
		"desc": "Saldırıların düşmanı geri iter (geri itme 2 kat).",
		"shadow": "Gölge de sana vurduğunda seni aynı mesafede geriye iter.",
		"mods": [["knockback_mult", 0.0, 2.0]],
	})
	_add({
		"id": "vampire_relic", "name": "Vampir Yadigarı", "slot": S.CHARM, "tags": ["PARRY", "CAN"], "rarity": R.EPIC, "price": 95,
		"desc": "Başarılı her parry sana +3 can yeniler.",
		"shadow": "Gölge de seni parrylemeyi başarırsa kendine +1 can çeker. Yani parry atan kazanır.",
		"fx": "vampire_relic.gd",
	})
	# ------------------------------------------------------------ KAFA (2 slot)
	_add({
		"id": "guardian_helm", "name": "Antika Muhafız Kaskı", "slot": S.HEAD, "tags": ["SAVUNMA"], "rarity": R.COMMON, "price": 35,
		"desc": "Aldığın hasarları %15 azaltır.",
		"shadow": "Gölge de senden %15 daha az hasar alır. Dövüş biraz daha uzar ama tek yemezsin.",
		"mods": [["damage_taken", 0.0, 0.85]],
	})
	_add({
		"id": "watcher_band", "name": "Gözcü Bandı", "slot": S.HEAD, "tags": ["PARRY"], "rarity": R.COMMON, "price": 35,
		"desc": "Parry pencereni 0.1 saniye genişletir; parry atmak kolaylaşır.",
		"shadow": "Gölgenin de parry yapma penceresi 0.1 saniye genişler. İki taraf da usta birer parryci olur.",
		"mods": [["parry_window", 0.1, 1.0]],
	})
	_add({
		"id": "super_scope", "name": "Süperteknolojik Nişangâh", "slot": S.HEAD, "tags": ["MERMI"], "rarity": R.RARE, "price": 70,
		"desc": "Sapan taşların menzildeki en yakın düşmana kendiliğinden yönelir (hareketini de hesaba katar). Yukarı ya da aşağı tuşuna basarsan nişanı sen yönetirsin.",
		"shadow": "Gölge'nin fırlattığı bıçaklar sana doğru hafifçe yön değiştirir; atışlarını kaçırmaz.",
		"mods": [["auto_aim", 1.0, 1.0]],
	})
	# ------------------------------------------------------------ CEP (1 slot)
	_add({
		"id": "cracked_mirror", "name": "Çatlak El Aynası", "slot": S.POCKET, "tags": ["SAVUNMA", "CAN"], "rarity": R.RARE, "price": 60,
		"desc": "Canın sıfıra indiğinde ölümcül darbeyi engeller, seni 1 canla kurtarıp 2 saniye ölümsüz yapar. Tek kullanımlıktır, kırılır.",
		"shadow": "Gölge son savaşta canı sıfırlanınca 2. evresine geçer, tam canla dirilir!",
		"fx": "cracked_mirror.gd",
	})
	_add({
		"id": "saturn_hourglass", "name": "Satürn'ün Kum Saati", "slot": S.POCKET, "tags": ["PARRY", "ZAMAN"], "rarity": R.EPIC, "price": 120,
		"desc": "İki saldırıyı aynı anda parry'lersen zaman 1.5 saniye durur; sadece sen hareket edersin.",
		"fx": "saturn_hourglass.gd",
	})
	# ------------------------------------------------------------ BİLEK (1 slot)
	_add({
		"id": "thief_chain", "name": "Hırsızın Zinciri", "slot": S.WRIST, "tags": ["PARRY", "ALTIN"], "rarity": R.RARE, "price": 50,
		"desc": "Parry yaptığın düşmanlar yere fazladan antika para (altın) düşürür.",
		"fx": "thief_chain.gd",
	})
	_add({
		"id": "resin_gloves", "name": "Reçineli Eldivenler", "slot": S.WRIST, "tags": ["HAREKET"], "rarity": R.RARE, "price": 55,
		"desc": "Havada duvara yaslanırsan tutunup yavaş kayarsın; zıplarsan duvardan karşı yöne sekersin.",
		"shadow": "Gölge de duvarlardan sekebilir. Onu köşeye sıkıştırıp kurtulamazsın.",
		"mods": [["wall_jump", 1.0, 1.0]],
	})
	# ------------------------------------------------------------ YEMEK (çantada durur, yenir)
	# Fazla iyileşme bağışıklık kalbine (mavi) dönüşür; bağışıklık kalbi varken yemek yenmez (bkz. Player.try_eat).
	_add({
		"id": "tower_bread", "name": "Kule Ekmeği", "slot": S.FOOD, "rarity": R.COMMON, "price": 6, "umbra": false, "heal": 1,
		"desc": "+1 kalp iyileştirir.",
	})
	_add({
		"id": "baked_sweet_potato", "name": "Fırınlanmış Tatlı Patates", "slot": S.FOOD, "rarity": R.COMMON, "price": 12, "umbra": false, "heal": 2,
		"desc": "+2 kalp iyileştirir. Canına sığmayan kısım bağışıklık kalbi olur.",
	})
	_add({
		"id": "cosmic_star_soup", "name": "Kozmik Yıldız Çorbası", "slot": S.FOOD, "rarity": R.RARE, "price": 24, "umbra": false, "heal_all": true,
		"desc": "Canı tamamen doldurur. Canına sığmayan kısım bağışıklık kalbi olur.",
	})
	# ------------------------------------------------------------ YENİ EŞYALAR (yalnız sayısal etki)
	_add({
		"id": "spring_sandals", "name": "Yaylı Sandaletler", "slot": S.FEET, "tags": ["HAREKET"], "rarity": R.COMMON, "price": 30,
		"desc": "Zıplaman %12 daha yüksek.",
		"mods": [["jump_velocity", 0.0, 1.12]],
	})
	_add({
		"id": "dancer_shoes", "name": "Dansçı Pabuçları", "slot": S.FEET, "tags": ["DASH", "RITIM"], "rarity": R.RARE, "price": 55,
		"desc": "Dash şarjın %25 daha hızlı dolar.",
		"mods": [["dash_recharge", 0.0, 0.75]],
	})
	_add({
		"id": "cloud_slippers", "name": "Bulut Terlikler", "slot": S.FEET, "tags": ["HAREKET"], "rarity": R.EPIC, "price": 100,
		"desc": "Havada bir kez daha zıplayabilirsin.",
		"mods": [["air_jumps", 1.0, 1.0]],
	})
	_add({
		"id": "lucky_knucklebone", "name": "Şans Kemiği", "slot": S.CHARM, "tags": ["SAVUNMA"], "rarity": R.COMMON, "price": 30,
		"desc": "Hasar yedikten sonra %30 daha uzun dokunulmaz kalırsın.",
		"mods": [["hurt_iframes", 0.0, 1.3]],
	})
	_add({
		"id": "ember_pendant", "name": "Köz Kolye", "slot": S.CHARM, "tags": ["ALEV"], "rarity": R.RARE, "price": 55,
		"desc": "Verdiğin hasar %20 artar.",
		"mods": [["attack_damage", 0.0, 1.2]],
	})
	_add({
		"id": "frost_charm", "name": "Don Tılsımı", "slot": S.CHARM, "tags": ["BUZ", "PARRY"], "rarity": R.COMMON, "price": 32,
		"desc": "Parry pencereni 0.04 saniye genişletir.",
		"mods": [["parry_window", 0.04, 1.0]],
	})
	_add({
		"id": "heart_locket", "name": "Kalp Madalyonu", "slot": S.CHARM, "tags": ["CAN"], "rarity": R.RARE, "price": 60,
		"desc": "En çok canın +1.",
		"mods": [["max_health", 1.0, 1.0]],
	})
	_add({
		"id": "metronome_charm", "name": "Metronom Tılsımı", "slot": S.CHARM, "tags": ["RITIM"], "rarity": R.RARE, "price": 50,
		"desc": "Ritim %20 daha hızlı dolar.",
		"mods": [["rhythm_gain", 0.0, 1.2]],
	})
	_add({
		"id": "reflex_bead", "name": "Refleks Boncuğu", "slot": S.CHARM, "tags": ["PARRY"], "rarity": R.RARE, "price": 55,
		"desc": "Refleksin %25 artar: parry penceren genişler.",
		"mods": [["reflex", 0.0, 1.25]],
	})
	_add({
		"id": "cursed_idol", "name": "Lanetli Put", "slot": S.CHARM, "tags": ["KARMA"], "rarity": R.CURSED, "price": 45,
		"desc": "Hasarın %50 artar ama aldığın hasar %25 artar.",
		"mods": [["attack_damage", 0.0, 1.5], ["damage_taken", 0.0, 1.25]],
	})
	_add({
		"id": "glass_fang", "name": "Cam Diş", "slot": S.CHARM, "tags": ["KARMA", "ALEV"], "rarity": R.CURSED, "price": 40,
		"desc": "Hasarın %35 artar ama en çok canın 1 azalır.",
		"mods": [["attack_damage", 0.0, 1.35], ["max_health", -1.0, 1.0]],
	})
	_add({
		"id": "scholar_cap", "name": "Âlim Kep", "slot": S.HEAD, "tags": ["PARRY"], "rarity": R.COMMON, "price": 35,
		"desc": "Parry sonrası güçlü vuruş süren 0.5 saniye uzar.",
		"mods": [["empower_time", 0.5, 1.0]],
	})
	_add({
		"id": "crown_of_embers", "name": "Köz Tacı", "slot": S.HEAD, "tags": ["ALEV", "PARRY"], "rarity": R.EPIC, "price": 110,
		"desc": "Hasarın %25, parry sonrası güçlü vuruşun %25 artar.",
		"mods": [["attack_damage", 0.0, 1.25], ["empower_mult", 0.0, 1.25]],
	})
	_add({
		"id": "eagle_visor", "name": "Kartal Siperliği", "slot": S.HEAD, "tags": ["PARRY"], "rarity": R.RARE, "price": 55,
		"desc": "Parry alanın 14 piksel genişler.",
		"mods": [["parry_zone_radius", 14.0, 1.0]],
	})
	_add({
		"id": "leather_vest", "name": "Deri Yelek", "slot": S.ARMOR, "tags": ["SAVUNMA"], "rarity": R.COMMON, "price": 35,
		"desc": "Aldığın hasarı %10 azaltır.",
		"mods": [["damage_taken", 0.0, 0.9]],
	})
	_add({
		"id": "tower_plate", "name": "Kule Zırhı", "slot": S.ARMOR, "tags": ["SAVUNMA", "CAN"], "rarity": R.RARE, "price": 70,
		"desc": "En çok canın +1 ama %8 yavaşsın.",
		"mods": [["max_health", 1.0, 1.0], ["move_speed", 0.0, 0.92]],
	})
	_add({
		"id": "shadow_cloak", "name": "Gölge Pelerini", "slot": S.ARMOR, "tags": ["DASH", "SAVUNMA"], "rarity": R.EPIC, "price": 105,
		"desc": "Hasar sonrası dokunulmazlığın %50 uzar, dash'in biraz daha uzun korur.",
		"mods": [["hurt_iframes", 0.0, 1.5], ["dash_iframes", 0.05, 1.0]],
	})
	_add({
		"id": "pocket_clock", "name": "Cep Saati", "slot": S.POCKET, "tags": ["ZAMAN", "DASH"], "rarity": R.RARE, "price": 60,
		"desc": "Dash şarjın %20 daha hızlı dolar.",
		"mods": [["dash_recharge", 0.0, 0.8]],
	})
	_add({
		"id": "bottled_wind", "name": "Şişedeki Rüzgâr", "slot": S.POCKET, "tags": ["HAREKET"], "rarity": R.COMMON, "price": 32,
		"desc": "Havada daha çevik dönersin.",
		"mods": [["air_accel", 0.0, 1.35]],
	})
	_add({
		"id": "spiked_bracer", "name": "Dikenli Bileklik", "slot": S.WRIST, "tags": ["KARMA"], "rarity": R.COMMON, "price": 30,
		"desc": "Saldırıların düşmanı %50 daha uzağa iter.",
		"mods": [["knockback_mult", 0.0, 1.5]],
	})
	_add({
		"id": "quick_cuff", "name": "Çevik Manşet", "slot": S.WRIST, "tags": ["RITIM"], "rarity": R.RARE, "price": 52,
		"desc": "Kombo süren %30 uzar.",
		"mods": [["combo_window", 0.0, 1.3]],
	})
	_add({
		"id": "iron_wristband", "name": "Demir Bileklik", "slot": S.WRIST, "tags": ["ALEV"], "rarity": R.COMMON, "price": 34,
		"desc": "Verdiğin hasar %10 artar.",
		"mods": [["attack_damage", 0.0, 1.1]],
	})
	# ------------------------------------------------------------ BEDELLİ / DAVRANIŞLI EŞYALAR (oynanışı değiştirir)
	_add({
		"id": "dash_shock", "name": "Kıvılcım Çizmeler", "slot": S.FEET, "tags": ["DASH", "ALEV"], "rarity": R.RARE, "price": 60,
		"desc": "Dash attığın anda çevrendeki düşmanlara 1 hasar çarpar. Bedel: dash şarjı %25 geç dolar.",
		"mods": [["dash_recharge", 0.0, 1.25]], "fx": "dash_shock.gd",
	})
	_add({
		"id": "titan_greaves", "name": "Titan Tabanlıklar", "slot": S.FEET, "tags": ["HAREKET", "SAVUNMA"], "rarity": R.RARE, "price": 65,
		"desc": "Yüksekten sert inişin şok dalgası yapar (3 hasar). Bedel: %10 yavaş, zıplaman %5 kısa.",
		"mods": [["move_speed", 0.0, 0.9], ["jump_velocity", 0.0, 0.95]], "fx": "titan_greaves.gd",
	})
	_add({
		"id": "bloodlust", "name": "Kan Tutkusu", "slot": S.CHARM, "tags": ["CAN", "ALEV"], "rarity": R.EPIC, "price": 100,
		"desc": "Her öldürme 4 sn hasarını %12, hızını %10 artırır. Bedel: en çok can -1.",
		"mods": [["max_health", -1.0, 1.0]], "fx": "bloodlust.gd",
	})
	_add({
		"id": "stolen_minute", "name": "Çalıntı Dakika", "slot": S.CHARM, "tags": ["CAN", "ZAMAN"], "rarity": R.EPIC, "price": 105,
		"desc": "Odayı temizlemek 1 can yeniler. Bedel: hasar yedikten sonra 3 sn %30 yavaşsın.",
		"mods": [], "fx": "stolen_minute.gd",
	})
	_add({
		"id": "hungry_ring", "name": "Aç Yüzük", "slot": S.CHARM, "tags": ["CAN"], "rarity": R.CURSED, "price": 45,
		"desc": "Her 6 öldürmede 1 can yeniler. Bedel: parry pencerenin %20'sini yer.",
		"mods": [["parry_window", 0.0, 0.8]], "fx": "hungry_ring.gd",
	})
	_add({
		"id": "greed_purse", "name": "Açgözlü Kese", "slot": S.POCKET, "tags": ["ALTIN"], "rarity": R.RARE, "price": 55,
		"desc": "Her düşman fazladan bir antika para düşürür. Bedel: hasar yedikçe altınının %10'u dökülür.",
		"mods": [], "fx": "greed_purse.gd",
	})
	_add({
		"id": "gamblers_die", "name": "Kumarbaz Zarı", "slot": S.POCKET, "tags": ["KARMA"], "rarity": R.RARE, "price": 50,
		"desc": "Her odaya girişte zar atılır: o oda boyunca rastgele bir güç ya da bela gelir.",
		"mods": [], "fx": "gamblers_die.gd",
	})
	_add({
		"id": "adrenaline_vial", "name": "Adrenalin Şişesi", "slot": S.POCKET, "tags": ["HAREKET", "DASH"], "rarity": R.RARE, "price": 58,
		"desc": "Hasar yiyince 4 sn %40 hız ve dolu dash şarjı. Bedel: hasar sonrası dokunulmazlık %30 kısa.",
		"mods": [["hurt_iframes", 0.0, 0.7]], "fx": "adrenaline.gd",
	})
	_add({
		"id": "glass_cannon_core", "name": "Cam Top Çekirdeği", "slot": S.POCKET, "tags": ["KARMA", "ALEV"], "rarity": R.EPIC, "price": 90,
		"desc": "Hasarın iki katı. Bedel: aldığın hasar da iki katı.",
		"mods": [["attack_damage", 0.0, 2.0], ["damage_taken", 0.0, 2.0]],
	})
	_add({
		"id": "ritual_dagger", "name": "Kurban Hançeri", "slot": S.WRIST, "tags": ["CAN", "ALEV"], "rarity": R.CURSED, "price": 55,
		"desc": "Her odaya girişte 1 can feda eder (en az 3 canın varsa), o oda hasarın %50 artar.",
		"mods": [], "fx": "ritual_dagger.gd",
	})
	_add({
		"id": "berserk_band", "name": "Kudurma Bandı", "slot": S.WRIST, "tags": ["ALEV", "CAN"], "rarity": R.RARE, "price": 60,
		"desc": "Canın yarının altındayken hasarın %60, hızın %10 artar. Bedel: en çok can -1.",
		"mods": [["max_health", -1.0, 1.0]], "fx": "berserk_band.gd",
	})
	_add({
		"id": "miner_belt", "name": "Madenci Kemeri", "slot": S.WRIST, "tags": ["ALTIN"], "rarity": R.RARE, "price": 55,
		"desc": "Her 25 altın hasarını %2 artırır (en çok %30). Bedel: %5 yavaş.",
		"mods": [["move_speed", 0.0, 0.95]], "fx": "miner_belt.gd",
	})
	_add({
		"id": "mace_gauntlet", "name": "Ağır Gürz Eldiveni", "slot": S.WRIST, "tags": ["KARMA"], "rarity": R.RARE, "price": 58,
		"desc": "Hasar %35, geri itme 2 kat. Bedel: ağır olduğundan dash %20 geç dolar, kombo süresi kısalır.",
		"mods": [["attack_damage", 0.0, 1.35], ["knockback_mult", 0.0, 2.0], ["dash_recharge", 0.0, 1.2], ["combo_window", 0.0, 0.8]],
	})
	_add({
		"id": "nimble_gloves", "name": "Çevik Parmaklar", "slot": S.WRIST, "tags": ["RITIM"], "rarity": R.COMMON, "price": 34,
		"desc": "Kombo süren %50 uzar. Bedel: hasarın %15 azalır.",
		"mods": [["combo_window", 0.0, 1.5], ["attack_damage", 0.0, 0.85]],
	})
	_add({
		"id": "thorn_guard", "name": "Diken Kalkan", "slot": S.ARMOR, "tags": ["PARRY", "SAVUNMA"], "rarity": R.RARE, "price": 75,
		"desc": "Başarılı her parry çevredeki düşmanlara 2 hasar çarpar. Bedel: aldığın hasar %15 artar.",
		"mods": [["damage_taken", 0.0, 1.15]], "fx": "thorn_guard.gd",
	})
	_add({
		"id": "heavy_plate", "name": "Çelik Zırh", "slot": S.ARMOR, "tags": ["SAVUNMA"], "rarity": R.EPIC, "price": 110,
		"desc": "Aldığın hasar %40 azalır. Güçlü zırh ağırdır: %20 yavaş, 1 dash şarjı eksik.",
		"mods": [["damage_taken", 0.0, 0.6], ["move_speed", 0.0, 0.8], ["dash_charges", -1.0, 1.0]],
	})
	_add({
		"id": "wind_tunic", "name": "Rüzgâr Gömleği", "slot": S.ARMOR, "tags": ["HAREKET", "DASH"], "rarity": R.COMMON, "price": 36,
		"desc": "%15 hızlı, dash %15 hızlı dolar. Bedel: aldığın hasar %20 artar.",
		"mods": [["move_speed", 0.0, 1.15], ["dash_recharge", 0.0, 0.85], ["damage_taken", 0.0, 1.2]],
	})
	_add({
		"id": "steel_helm", "name": "Çelik Miğfer", "slot": S.HEAD, "tags": ["SAVUNMA"], "rarity": R.RARE, "price": 60,
		"desc": "Aldığın hasar %20 azalır. Bedel: %5 yavaş, parry alanı 8 px küçük.",
		"mods": [["damage_taken", 0.0, 0.8], ["move_speed", 0.0, 0.95], ["parry_zone_radius", -8.0, 1.0]],
	})
	_add({
		"id": "titan_heart", "name": "Titan Yüreği", "slot": S.CHARM, "tags": ["CAN", "SAVUNMA"], "rarity": R.EPIC, "price": 115,
		"desc": "En çok can +3. Bedel: %15 yavaş, dash %30 geç dolar.",
		"mods": [["max_health", 3.0, 1.0], ["move_speed", 0.0, 0.85], ["dash_recharge", 0.0, 1.3]],
	})
	_add({
		"id": "dried_figs", "name": "Kuru İncir", "slot": S.FOOD, "rarity": R.COMMON, "price": 7, "umbra": false, "heal": 1,
		"desc": "+1 kalp iyileştirir.",
	})
	_add({
		"id": "honey_jar", "name": "Bal Kavanozu", "slot": S.FOOD, "rarity": R.RARE, "price": 18, "umbra": false, "heal": 3,
		"desc": "+3 kalp iyileştirir. Canına sığmayan kısım bağışıklık kalbi olur.",
	})


## Gölge ödülü için iki farklı eşya seçer (yemekler çıkmaz). Sahip olunan ve Umbra'ya gitmiş eşyalar havuzdan çıkar;
## havuz iki eşyadan azsa sahip olunanlar da dahil edilir. `rng` verilirse sonuç tekrarlanabilir.
## `floor_no` > 0 ise Efsanevi eşya erken katlarda seyrek çıkar (`reward_weight`); 0 = kata bakmaz.
static func roll_pair(rng: RandomNumberGenerator, owned_ids: Array = [], umbra_ids: Array = [], floor_no: int = 0) -> Array[ItemData]:
	var pool: Array[ItemData] = []
	for it in equipment():
		if not (it.id in owned_ids) and not (it.id in umbra_ids):
			pool.append(it)
	if pool.size() < 2:
		pool.clear()
		for it in equipment():
			if not (it.id in umbra_ids):
				pool.append(it)
	if pool.size() < 2:
		pool = equipment()
	var out: Array[ItemData] = []
	while out.size() < 2 and not pool.is_empty():
		var picked := _weighted_pick(rng, pool, floor_no)
		out.append(picked)
		pool.erase(picked)
	return out


## Ödül çiftinde bir eşyanın seçilme ağırlığı: nadirlik ağırlığı; `floor_no` > 0 iken Efsanevi, erken katlarda `REWARD_EPIC_EARLY` ile çarpılır.
static func reward_weight(item: ItemData, floor_no: int = 0) -> float:
	var w: float = RARITY_WEIGHT[item.rarity]
	if floor_no > 0 and item.rarity == ItemData.Rarity.EPIC:
		var t := clampf(float(floor_no - 1) / float(REWARD_FULL_FLOOR - 1), 0.0, 1.0)
		w *= lerpf(REWARD_EPIC_EARLY, 1.0, t)
	return w


static func _weighted_pick(rng: RandomNumberGenerator, pool: Array[ItemData], floor_no: int = 0) -> ItemData:
	var total := 0.0
	for it in pool:
		total += reward_weight(it, floor_no)
	var roll := rng.randf() * total
	for it in pool:
		roll -= reward_weight(it, floor_no)
		if roll <= 0.0:
			return it
	return pool[pool.size() - 1]
