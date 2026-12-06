class_name EnemyRoster
extends RefCounted
## Düşman kadrosu: hangi kattan itibaren hangi "burç" düşmanları dalgalara karışır.
## Taurus ve Sagitta hep vardır; Scorpius kendi kuralıyla gelir (RunController.scorpius_in_wave); bu sınıf YENİ düşmanları ekler.
##
##   kat 4+   Aries (zırhlı koç) + Cancer (kalkanlı yengeç)
##   kat 7+   Gemini (ikizler)   + Leo (aslan, kükreme)
##   kat 10+  Libra (terazi)     + Aquarius (kova, su)
## Tek başına açılanlar (her biri BAŞKA bir mekanik): kat 6 Capricorn (zıplayıp şok dalgası), kat 9 Pisces (uçan dalıcı),
## kat 13 Virgo (dostlarına koruma kalkanı veren destek). Burç dışı: kat 8 Comet (bombacı: bombayı geri vur).
##
## Bir katta ilk kez açılan çift, o katın ilk dalgasında garanti çıkar (oyuncu yeni düşmanı hemen tanısın).

const ARIES := preload("res://actors/enemies/aries.tscn")
const CANCER := preload("res://actors/enemies/cancer.tscn")
const GEMINI := preload("res://actors/enemies/gemini.tscn")
const LEO := preload("res://actors/enemies/leo.tscn")
const LIBRA := preload("res://actors/enemies/libra.tscn")
const AQUARIUS := preload("res://actors/enemies/aquarius.tscn")
const CAPRICORN := preload("res://actors/enemies/capricorn.tscn")
const PISCES := preload("res://actors/enemies/pisces.tscn")
const COMET := preload("res://actors/enemies/comet.tscn")
const VIRGO := preload("res://actors/enemies/virgo.tscn")
const SCORPIUS_PATH := "res://actors/enemies/scorpius.tscn"

const TAURUS := preload("res://actors/enemies/taurus.tscn")
const SAGITTA := preload("res://actors/enemies/sagitta.tscn")
const SCORPIUS := preload("res://actors/enemies/scorpius.tscn")

## FENER SIRASI: k. katın sonunda yanan fener bu listenin k. burcunun feneridir. Fener yanan burç, bir SONRAKİ kattan itibaren
## dalgalara girer ve her iki katta bir çoğalır. Henüz feneri yanmamış burç gelmez (Boğa fenersiz temel düşmandır, hep vardır).
## 12. fener (ZİRVE, oyunun sonu) GÖLGE'nindir.
const LIT_ORDER := [SAGITTA, SCORPIUS, ARIES, CANCER, GEMINI, LEO, VIRGO, LIBRA, CAPRICORN, AQUARIUS, PISCES]
const LIT_NAMES := ["YAY", "AKREP", "KOÇ", "YENGEÇ", "İKİZLER", "ASLAN", "BAŞAK", "TERAZİ", "OĞLAK", "KOVA", "BALIK", "GÖLGE"]
## En çok bir burç dalgada bu kadar yuva tutar.
const LIT_MAX_EACH := 3


## Gerçek kat `floor_no` (1..12) sonunda yanan fenerin adı ("" = yok).
static func lit_name(floor_no: int) -> String:
	if floor_no < 1 or floor_no > LIT_NAMES.size():
		return ""
	return LIT_NAMES[floor_no - 1]


## `floor_no` katına GİRERKEN feneri yanmış burçlar (önceki katların fenerleri).
static func lit_before(floor_no: int) -> Array:
	var out: Array = []
	for i in clampi(floor_no - 1, 0, LIT_ORDER.size()):
		out.append(LIT_ORDER[i])
	return out


## Bir yanık burcun `floor_no` katında dalgada tuttuğu yuva sayısı: yandıktan sonraki ilk katta 1 (Yay: 2, eskiden temel düşmandı),
## sonra her 2 katta +1. İkizler hep çift gelir.
static func lit_copies(index: int, floor_no: int) -> int:
	var since := floor_no - 2 - index
	var base := 1 + since / 2 + (1 if index == 0 else 0)
	return clampi(base, 1, LIT_MAX_EACH)


## Kat `floor_no` (gerçek, 1..12) için dalgayı fener kuralına sokar (yerinde): yalnız Boğa ve feneri yanmış burçlar kalır,
## yanık burçlar kendi paylarını alır. Kat 1 (öğretici) ve 3'ten küçük dalgalar etkilenmez.
static func apply_lit(wave: Array, floor_no: int, rng: RandomNumberGenerator) -> void:
	if floor_no < 2 or wave.size() < 3:
		return
	var lit := lit_before(floor_no)
	for i in wave.size():
		var sc := wave[i] as PackedScene
		if sc != TAURUS and not lit.has(sc):
			wave[i] = TAURUS
	var budget := wave.size() * 2 / 3
	# Yeni yanan burç önce yer bulsun.
	for idx in range(lit.size() - 1, -1, -1):
		var scene: PackedScene = lit[idx]
		var want := lit_copies(idx, floor_no)
		if scene == GEMINI:
			want = maxi(want, 2)
		var have := 0
		for sc in wave:
			if sc == scene:
				have += 1
		var guard := 0
		while have < want and guard < 60:
			guard += 1
			if scene == GEMINI and budget < 2 and have == 0:
				break
			if budget <= 0:
				break
			var i := rng.randi_range(0, wave.size() - 1)
			if wave[i] != TAURUS:
				continue
			wave[i] = scene
			have += 1
			budget -= 1


## [açıldığı kat, [sahneler]]
const UNLOCKS := [
	[4, [ARIES, CANCER]],
	[6, [CAPRICORN]],
	[7, [GEMINI, LEO]],
	[8, [COMET]],
	[9, [PISCES]],
	[10, [LIBRA, AQUARIUS]],
	[13, [VIRGO]],
]


## `floor_no`'da açık olan yeni düşman sahneleri.
static func pool(floor_no: int) -> Array:
	var out: Array = []
	for u: Array in UNLOCKS:
		if floor_no >= int(u[0]):
			out.append_array(u[1])
	return out


## `floor_no` tam bu katta açılan çift (yoksa boş).
static func newest(floor_no: int) -> Array:
	for u: Array in UNLOCKS:
		if floor_no == int(u[0]):
			return (u[1] as Array).duplicate()
	return []


## Bir dalgadaki yeni düşman sayısı: 4. katta 1, her 3 katta +1; dalganın en çok üçte biri.
static func count_in_wave(floor_no: int, enemy_count: int) -> int:
	if floor_no < int(UNLOCKS[0][0]) or enemy_count < 3:
		return 0
	return clampi(1 + (floor_no - int(UNLOCKS[0][0])) / 3, 1, enemy_count / 3)


## `wave` (sahne dizisi) içindeki Scorpius olmayan yuvaların bir kısmını yeni düşmanlarla değiştirir (yerinde).
## Gemini iki yuva tutar (ikiz çift). `first_wave`: katın ilk dalgası mı (yeni çift garanti çıkar).
static func apply(wave: Array, floor_no: int, rng: RandomNumberGenerator, first_wave: bool) -> void:
	var want := count_in_wave(floor_no, wave.size())
	var pl := pool(floor_no)
	if want <= 0 or pl.is_empty():
		return
	var slots: Array = []
	for i in wave.size():
		var sc := wave[i] as PackedScene
		if sc == null or sc.resource_path != SCORPIUS_PATH:
			slots.append(i)
	for i in range(slots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = slots[i]
		slots[i] = slots[j]
		slots[j] = tmp
	var fresh := newest(floor_no) if first_wave else []
	var placed := 0
	while placed < want and not slots.is_empty():
		var choose: Array = fresh if not fresh.is_empty() else pl
		var scene: PackedScene = choose[rng.randi_range(0, choose.size() - 1)]
		if scene == GEMINI and slots.size() < 2:
			scene = ARIES if floor_no >= 4 else scene
		if scene == GEMINI:
			wave[slots.pop_back()] = GEMINI
			wave[slots.pop_back()] = GEMINI
			placed += 2
		else:
			wave[slots.pop_back()] = scene
			placed += 1
		if not fresh.is_empty():
			fresh.erase(scene)
