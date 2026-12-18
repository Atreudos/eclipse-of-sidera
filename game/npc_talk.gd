class_name NpcTalk
extends RefCounted
## Konuşulan karakterlerin tanımları ve konuşma metinleri.
## Mira her lobide (kat kat ilerleyen ana hikâye + sorulabilir konular); lobideki diğer karakterler perdeye göre değişir:
## Tellal (kat 2-4), Eskici (5-6), Terazi Yaşlısı (7-8), Su Taşıyıcı (9-10), sakin Umbra (11-12).
## Hikâyenin özeti `HIKAYE.md`'dedir: bırakılanlar birikir; Umbra, "Hemen dönerim" sözünün gölgesidir; Mira kapıda kalan küçük kardeştir.

const NPCS := {
	"mira": {"name": "Mira", "title": "Fener Bekçisi", "tint": Color(1.0, 0.8, 0.4)},
	"tellal": {"name": "Tellal", "title": "Haberci", "tint": Color(0.9, 0.55, 0.35)},
	"eskici": {"name": "Eskici", "title": "Bırakılanların Tüccarı", "tint": Color(0.78, 0.66, 0.48)},
	"terazi": {"name": "Terazi Yaşlısı", "title": "Tartıcı", "tint": Color(0.75, 0.8, 0.5)},
	"su": {"name": "Su Taşıyıcı", "title": "Geçmişin Bekçisi", "tint": Color(0.4, 0.7, 1.0)},
	"umbra": {"name": "Umbra", "title": "Gölge", "tint": Color(0.75, 0.5, 1.0)},
	"kedi": {"name": "Nöbetçi Kedi", "title": "Nöbetçi", "tint": Color(0.95, 0.78, 0.45)},
	"fare": {"name": "Kira Faresi", "title": "Ev Sahibi", "tint": Color(0.72, 0.72, 0.78)},
	"memur": {"name": "Kayıp Eşya Memuru", "title": "Memur", "tint": Color(0.55, 0.78, 0.72)},
	"asansor": {"name": "Bozuk Asansör", "title": "Anketçi", "tint": Color(0.6, 0.72, 0.88)},
	"muzisyen": {"name": "Kule Kemancısı", "title": "Çalgıcı", "tint": Color(0.85, 0.62, 0.7)},
	"balikci": {"name": "Kuru Balıkçı", "title": "Oltacı", "tint": Color(0.5, 0.75, 0.85)},
	"ressam": {"name": "Gezgin Ressam", "title": "Portreci", "tint": Color(0.9, 0.6, 0.45)},
	"kapici": {"name": "Kapıcı", "title": "Bekçi", "tint": Color(0.6, 0.65, 0.5)},
	"sigortaci": {"name": "Kule Sigortacısı", "title": "Poliçeci", "tint": Color(0.55, 0.55, 0.7)},
	"mira_son": {"name": "Mira", "title": "Bekleyen", "tint": Color(1.0, 0.85, 0.5)},
	"el": {"name": "Küçük El", "title": "Anı", "tint": Color(0.7, 0.85, 1.0)},
	"umbra_son": {"name": "Umbra", "title": "Gölge", "tint": Color(0.75, 0.5, 1.0)},
}


static func ids() -> Array:
	return NPCS.keys()


static func display_name(id: String) -> String:
	return str((NPCS.get(id, {}) as Dictionary).get("name", id))


static func tint(id: String) -> Color:
	return (NPCS.get(id, {}) as Dictionary).get("tint", Color(0.6, 0.7, 1.0))


## Perde (0-4), güç aşamasına göre (FloorPlan.tier_of): kat 1-4, 5-6, 7-8, 9-10, 11-12.
static func act_of(floor_no: int) -> int:
	return clampi((FloorPlan.tier_of(floor_no) - 1) / 4, 0, 4)


## Bu katın lobisindeki karakter.
static func pocket_npc(floor_no: int) -> String:
	return ["tellal", "eskici", "terazi", "su", "umbra"][act_of(floor_no)]


## Karakterin şu anki konuşması (kata ve bayraklara göre).
static func dialogue(id: String, floor_no: int = 1) -> Dictionary:
	if id == "mira":
		return _mira(floor_no)
	if Finale.has(id):
		return Finale.dialogue(id)
	if NpcExtra.has(id):
		return NpcExtra.dialogue(id)
	if POCKET.has(id):
		return _pocket(id, floor_no)
	return Dialogue.linear(display_name(id), ["..."])


# ---------------------------------------------------------------- Mira

## Katın ana hikâye anlatımı (ilk konuşmada tam anlatılır; sonra sorulabilecek konulara geçilir).
## Sır sırası: 1 küçük bir ağız sürçmesi, 2 kural (çıkan bir şey bırakır), 4 defter ve yağmur, 6 sol el, 8 zaman,
## 10 "Hemen dönerim" ve Umbra'nın ne olduğu, 12 verilen söz. Mira'nın kim olduğu yalnız ZİRVE'de (Finale) söylenir.
const MIRA_BEATS := {
	1: ["Yine mi— ...Pardon. Işığını görünce başka biri sandım.", "Ben Mira, bu kulenin fener bekçisiyim. On iki kat, on iki fener. Hepsi yanıkken gökyüzü ayakta durur.", "Fenerler birer birer sönüyor. Sönen her fenerde bir burç aklını yitirip kuleyi dolaşıyor. Sen en tepeye çıkıp hepsini yeniden yakacaksın.", "Bir de Umbra var. Senin gölgen, ya da ona benzer bir şey. Her katın sonunda karşına çıkar. Yenebilirsin ama yok edemezsin.", "Hiçbir şey hatırlamıyorsun, değil mi? Sorun değil. Adın Sidera. Gerisini kule hatırlatır.", "Işığı yak. Ben buradayım."],
	2: ["Gölgeyi yendin ama yok etmedin. Gölgeler yok olmaz, sadece geri çekilir.", "Fark ettin mi? Seçmediğin eşya ona gidiyor. Kulenin bir kuralı var: çıkan bir şey bırakır. Bunu kule istiyor, ben değil.", "Gölgenin ardında bir fener duruyor. Dokun ona; her fenerde biraz daha hatırlarsın. ...Hatırlamak istersen."],
	3: ["Her fener bir burcu ayakta tutar: Boğa, Yay, Akrep. Fenerler sönünce burçlar kendinden geçip kuleyi dolaşmaya başlıyor.", "Düşman sandığın şeyler aslında bekçiydi. Işık gidince akılları da gitti. Onlara kızmak kolay; ama kule bekçilerini unuttu, o kadar."],
	4: ["Koç ve Yengeç bu katta uyandı. İkisi eskiden kapıları tutardı: biri açık tutar, biri kapalı.", "Fener yakmayı bir defterden öğrendim. Kenarlarında küçük notlar var; kimin yazısı olduğunu hâlâ çözemedim.", "Dördüncü fener yandığında kule bir an sustu. Hissettin mi? ...Bir şey daha: yukarıdan su sesi geliyor, yağmur gibi. Su yükselirse yukarı çık. Aşağı değil."],
	5: ["Bit Pazarı. Çıkanların arkasında bıraktığı her şey buraya düşer; Eskici de hepsini toplar.", "Aşağıdan düştüğünü gördüm. Neyse ki yumuşak bir şeyin üstüne inmişsin. O Slime kötü değil, sadece sevilmek istiyor.", "Eskici'yle konuş. Eşyalarının arasında sana ait bir şey çıkabilir. Çıkmasa da bakmakta zarar yok."],
	6: ["Altıncı kat. İlk çıkışında kılıcını burada bırakmışsın. Hatırlamıyorsun, ama kılıcın seni hatırlıyor.", "Eskici sapına bakmış: yalnız sağ elinin izi varmış. Sol elin hep başka bir şeyi tutuyormuş. Neyi tuttuğunu söylemedi. Ben de sormadım.", "Altıncı fener yarı yolda. Buradan sonrası dönülmez; Umbra da bunu biliyor."],
	7: ["İkizler ve Aslan bu katta uyanıyor. İkizler hep birlikte doğar; biri düşünce öbürü delirir.", "Aslan kükreyince herkes coşar. Önce onu sustur.", "Umbra'nın kullandığı eşyaları fark ettin mi? Hepsi senin vazgeçtiklerin. O seni yenmek için değil, geri alınmak için dövüşüyor."],
	8: ["Terazi katı. Burada her şeyin bir bedeli var: altının da, sözün de, pişmanlığın da.", "Terazi Yaşlısı aldığınla bıraktığını tartar. 'Seçmek, bırakmaktır' der. Hep haklı olması can sıkıcı.", "Kulede zaman yukarı çıktıkça yavaşlar, biliyor musun? Sen bir katı bir gecede çıkıyorsun; aşağıda bir yıl geçiyor.", "Yarıyı geçtik. Sekiz fener yandı. Duyuyor musun? Kule ısınıyor."],
	9: ["Su katı. Geçmiş burada akar; tutmaya çalışma, boğulursun.", "Su Taşıyıcı geçmişi kovayla taşır. Sorarsan sana bir şey gösterir. Hazır değilsen sorma."],
	10: ["Su Taşıyıcı kovasındaki küçük eli gösterir sana. Önceden söylemedim; bazı şeyler görülmeden anlaşılmaz.", "Kuleye çıkarken bir söz vermişsin: 'Hemen dönerim.' Kule sözleri saklar. Tutulmayan söz gölgeye dönüşür. Umbra o sözün gölgesi.", "Daha fazlasını tepede anlatacağım. Önce oraya çık."],
	11: ["Tutulma başladı. Fenerlerin hepsi titriyor. On biri yandı.", "On ikinci fener kulenin içinde değil, tepede. Orada Umbra bekliyor; bu kez gerçek hâliyle.", "Arkana bakma derler. Ben derim ki bak. Arkanda her zaman biri var, Sidera.", "Yenmek de var, kabul etmek de, bırakmak da. Hangisinin cesaret olduğunu bilmiyorum. Sen bileceksin."],
	12: ["Son kat. Buraya kadar geldin, Sidera.", "Umbra'yı yendiğinde yukarı çık. Orada olacağım. Söz.", "Şimdi git. Işığı yak."],
}

## Sorulabilen konular: [soru, [perde 0..4 cevapları]]
const MIRA_TOPICS := {
	"kule": ["Kule hakkında anlat.", [
		"Sidera Kulesi göğe uzanır. On iki kat, on iki fener. Fenerler yanıkken gökyüzü ayakta durur; sönerse sarkar.",
		"Kule bırakılanları saklar. Çıkanlar bir şey bırakır; kule hiçbirini atmaz. Beşinci kattaki pazar bunun için.",
		"Kule bir söz arşivi gibi. Verilen her söz bir yere yazılır, yerine gelince silinir. Gelmeyen kalır.",
		"Kulenin temelinde bir kaynak var. Yukarı çıktıkça katlar suya, geçmişe yaklaşır. Biri kovayla taşıyor, o kadar.",
		"Tutulmada kule göğe değer. Işıkla gölge aynı kapıdan geçer; kule kimin geçeceğini seçmez.",
	]],
	"umbra": ["Umbra kim?", [
		"Senin geride bıraktıklarının toplamı. Seçmediğin her eşya ona gider; o da seni yenmek için onları kullanır.",
		"Seni izleyerek öğreniyor. Her katta yeni bir şey. Senin gibi hareket etmeye başladığını fark ettin mi?",
		"İntikam peşinde değil. Geri alınmak istiyor. Bu kadar basit, bu kadar zor.",
		"Bıraktığın her şey bir söz taşıyordu. Umbra, tutulmayan sözlerin gölgesi. En ağırı da en kısası.",
		"Onu yenmek de, kabul etmek de bir seçim. Hangisinin cesaret olduğunu bilmiyorum. Sen bilirsin.",
	]],
	"ben": ["Ben kimim?", [
		"Sen Sidera'sın. Fener çırağı. Başka bir şey hatırlamıyorsan şimdilik bu yeter. Kule senin adını taşıyor, ya da sen kulenin; hangisi önce geldi, kimse bilmiyor.",
		"Sen çok kez çıktın. Her çıkışta biraz daha hatırlarsın, biraz daha bırakırsın.",
		"Sen almayı da bırakmayı da öğrendin. Terazi bunu görür. Ben de görüyorum.",
		"Sen geçmişinden kaçan değil, ona yürüyensin. Yavaş yürüyorsun ama yürüyorsun.",
		"Sen Sidera'sın. Kuleye çıkan, söz veren, unutan. Bugün ise karar veren.",
	]],
}


## İkinci sayfa konuları (perde 0..4 cevapları): oynanışa ipucu veren hikâye anlatımı.
const MIRA_TOPICS2 := {
	"dusman": ["Düşmanlar hakkında?", [
		"Boğa dalar, Yay uzaktan ateş eder. Altın parıltıyı parry'le, kırmızıdan kaç. Akrep yerden dolanır, onu sonraya sakla.",
		"Koç zırhını önde taşır: arkasına dolan ya da onu duvara çarptır. Yengeç kalkanını önde tutar; parry'lenen pençesi kalkanını kırar.",
		"İkizler iki yarı: biri ölünce öbürü öfkelenip hızlanır. Aslan kükreyince herkes hızlanır; kükremesini kesersen susar.",
		"Terazi'nin parry'lenen küresi ikiye bölünür, yarısı yan düşmana gider. Kova ayağının dibine su bırakır: ıslanınca yavaşlarsın, kalkma geç.",
		"Bütün bekçiler bir arada gelir. Sıra, parry ve soğukkanlılık, başka bir şey değil.",
	]],
	"bulmaca": ["Bulmaca odaları?", [
		"Her katın üçüncü odası bulmaca. Altın mermili bir kule varsa parry'le: mermi kuleye döner, arada duran kristali yakar.",
		"Yıldızlar sırayla parlar. Sırayı aklında tut, kılıçla aynı sırada vur. Yankı odalarında sıra her turda bir adım uzar.",
		"Terazi odalarında iki kule var. İki kristali aynı anda yanık tutmalısın. Biri sönmeden öbürünü yak.",
		"Su katlarında plakalar platformlarda. İlkine basınca süre başlar; koşarak hepsine bas, yoksa sönerler.",
		"Son odalarda kilitler iç içe: hem kristali yak hem yıldız sırasını çöz. Acele etme, sıra da acele etmez.",
	]],
}

## Gölge yenilince söylediği sözler (kat 1-11). Her biri tam iki satır. Gidişat: soğuk bir meydan okuma, sonra yavaş yavaş
## ne olduğunu sızdırır: bekleyen biri, açık bırakılan kapı, yağmur, kılıç, "beni de götür", "Hemen dönerim".
const UMBRA_AFTER := {
	1: ["Yenildim. Şimdilik.", "Seçmediğin her eşya bende kalacak. Bunu hatırla."],
	2: ["Yine mi? Her katta biraz daha tanıyorsun beni.", "Acele etme. Aşağıda seni bekleyen biri var; yukarısı kaçmaz."],
	3: ["Fenerler seni seviyor. Ben sadece bekliyorum.", "Bir gün bana da bir fener yakarsın."],
	4: ["Koç kapıyı açık tutar, Yengeç kapalı. İkisini de geçtin.", "Yukarıda yağmur başlıyor. O sesi tanırsın, Sidera."],
	5: ["Bit Pazarı'na düştün, hem de yumuşak. Şanslısın.", "Düşen her şey benim olur normalde. Bir kereliğine sıyrıldın."],
	6: ["Kılıcın sapını gördün mü? Sağ elin tutardı.", "Sol elin başka bir şeyi tutardı. Neydi o, hatırlıyor musun?"],
	7: ["İkizler birbirini kaybetti. Biz de kaybedecek miyiz?", "Beni de götür. Hep bunu söylüyorum, değil mi? Bu sefer kulak ver."],
	8: ["Terazi katı. 'Seçmek bırakmaktır' derler. Doğru.", "Senin bıraktığın eşyalarla savaşıyorum. İyi çalışıyorlar. Teşekkür ederim, aslında."],
	9: ["Su katı. Su her şeyi taşır, seni de beni de.", "Kovada bir şey var. Bakma, derdim. Ama sen bakarsın."],
	10: ["O el senin elin değil. Senin tuttuğun elin.", "Sana kızgın değilim. Sadece 'hemen' demiştin; ben de o 'hemen'i bekledim."],
	11: ["Son kapının önündeyiz. Korkuyor musun? Ben korkuyorum.", "Tepede ikimizden biri kalacak. Ya da hiçbirimiz."],
}

## Tüm yıldız kırıntıları: bulmacalı katlar 2-12 (kat 1 öğretici), katta bir kırıntı.
const SHARD_TOTAL := 11


## Gölge'nin yenildikten sonraki konuşması (kat 1-11).
static func umbra_after(floor_no: int) -> Dictionary:
	var lines: Array = UMBRA_AFTER.get(clampi(floor_no, 1, 11), ["..."])
	return Dialogue.linear("Umbra", lines, "umbra_talk_%d" % floor_no)


## Oyun sonu konuşması. Kırıntıların hepsi toplandıysa gizli son (seçim yok), yoksa Yen / Kabul et seçimi.
## Seçim `ending` bayrağına ("yen" / "tutulma" / "birlikte") ve `ending_<ad>` bayrağına yazılır.
static func ending_dialogue(shards: int) -> Dictionary:
	if shards >= SHARD_TOTAL:
		return {"speaker": "Umbra", "start": "a", "nodes": {
			"a": {"text": "Son fener yanıyor. Umbra dizlerinin üstüne çöküyor; ilk kez saldırmıyor.", "next": "b"},
			"b": {"text": "Hepsini topladın. On bir kırıntı... Kule bıraktığı her şeyi geri veriyor, Sidera.", "next": "c"},
			"c": {"text": "Sidera elini uzattı. Umbra tuttu. Fenerler sönmeden, birlikte aşağı indiler.", "next": "d"},
			"d": {"text": "Kule ilk kez bir şey bırakmadan çıkanı gördü. Ve yine de yandı.", "next": "end", "set": "ending=birlikte,ending_birlikte"},
		}}
	return {"speaker": "Umbra", "start": "a", "nodes": {
		"a": {"text": "Son fener yanıyor. Umbra dizlerinin üstüne çöküyor; ilk kez saldırmıyor.", "next": "b"},
		"b": {"text": "Bitti. Fenerler yanıyor. Ama gitmeden önce sor kendine: beni yenmek mi, götürmek mi?", "choices": [
			{"text": "Seni yendim. Bu yeter.", "next": "y1"},
			{"text": "Seni de götürüyorum.", "next": "k1"},
		]},
		"y1": {"text": "Anlıyorum. O hâlde fenerler yansın, ben sönüyorum. Yalnız yürüyeceksin, Sidera. Ama hafif.", "next": "y2"},
		"y2": {"text": "Işık kuleyi doldurdu. Umbra söndü. Sidera tek başına yürüdü; fenerler hep yandı.", "next": "end", "set": "ending=yen,ending_yen"},
		"k1": {"text": "Tutulma başlıyor. Işık ve gölge aynı kapıdan geçiyor.", "next": "k2"},
		"k2": {"text": "Sidera ve gölgesi tek bir figür oldu. Kule ikisini de bırakmadı; ikisini birden taşıdı.", "next": "end", "set": "ending=tutulma,ending_tutulma"},
	}}


## Mira'nın kat 1'de, her yeni ölümden sonra söylediği ilk söz (en yakın alt eşik). Ölümler `SaveSlot.records["deaths"]`'tan sayılır.
const DEATH_GREETINGS := {
	1: "Hemen döndün. Kule sözleri çok ciddiye alıyor.",
	2: "Yine buradasın. Çay yok, ama kapı hep açık.",
	3: "Sayıyorum. Saymamı istemiyorsun, biliyorum; ama sayıyorum.",
	6: "Seni bu kapıda karşılamaya alıştım. İyi bir şey mi, bilmiyorum.",
	10: "Kule seni bırakmıyor, ben de bırakmıyorum. Garip bir ortaklık bu.",
}

## Ölüm ekranının altında, ölüm sayısına göre dönen fısıltılar.
const DEATH_WHISPERS := [
	"\"Hemen dönerim.\"  Kule sözü tuttu.",
	"Kapı seni yine geri bıraktı.",
	"Aşağıda biri kapıyı açık tuttu.",
	"Umbra: \"Beni de götür.\"",
	"Düşen her şey bir yere varır. Sen kapıya vardın.",
]


## Bu profildeki toplam ölüm (kayıtsız oyunda 0).
static func deaths() -> int:
	if GameState.slot == null:
		return 0
	return int((GameState.slot.records as Dictionary).get("deaths", 0))


static func death_greeting(count: int) -> String:
	var best := 1
	for k in DEATH_GREETINGS:
		if int(k) <= count and int(k) > best:
			best = int(k)
	return str(DEATH_GREETINGS[best])


static func death_whisper(count: int) -> String:
	return str(DEATH_WHISPERS[posmod(count - 1, DEATH_WHISPERS.size())])


static func _mira(floor_no: int) -> Dictionary:
	var act := act_of(floor_no)
	var beat_key := "mira_beat_%d" % floor_no
	var died := deaths()
	var nodes := {}
	var start := "hub"
	var beat: Array = MIRA_BEATS.get(clampi(floor_no, 1, FloorPlan.FLOOR_COUNT), ["..."])
	if not Story.has(beat_key):
		start = "b0"
		for i in beat.size():
			var n := {"text": str(beat[i]), "next": ("b%d" % (i + 1)) if i + 1 < beat.size() else "hub"}
			if i + 1 == beat.size():
				n["set"] = "%s,mira_met,mira_deaths_seen=%d" % [beat_key, died]
			nodes["b%d" % i] = n
	elif floor_no == 1 and died > int(Story.get_flag("mira_deaths_seen", 0)):
		start = "dg"  # yeni bir ölümden sonra kat 1'e dönüldü: Mira bunu bir kez söyler
		nodes["dg"] = {"text": death_greeting(died), "set": "mira_deaths_seen=%d" % died, "next": "hub"}
	var hub_text := "Başka bir şey öğrenmek ister misin?" if start == "b0" else "Hâlâ buradasın. Bir şey mi soracaktın?"
	var choices: Array = []
	for key in MIRA_TOPICS:
		var topic: Array = MIRA_TOPICS[key]
		choices.append({"text": str(topic[0]), "next": "t_" + key})
		nodes["t_" + key] = {"text": str((topic[1] as Array)[act]), "next": "hub"}
	choices.append({"text": "Başka konular...", "next": "hub2"})
	choices.append({"text": "Hoşça kal.", "next": "end"})
	nodes["hub"] = {"text": hub_text, "choices": choices}
	var choices2: Array = []
	for key in MIRA_TOPICS2:
		var topic2: Array = MIRA_TOPICS2[key]
		choices2.append({"text": str(topic2[0]), "next": "t_" + key})
		nodes["t_" + key] = {"text": str((topic2[1] as Array)[act]), "next": "hub2"}
	if Story.has("shards"):
		choices2.append({"text": "Yıldız kırıntıları nedir?", "next": "t_shards"})
		nodes["t_shards"] = {"text": "Bulmaca odalarındaki parıltılar: sönen fenerlerden dökülen ışık, kuleye bırakılmış hatıralar. Şu ana kadar %d tane buldun. On birini de toplarsan kule bıraktığı her şeyi geri verir." % int(Story.get_flag("shards", 0)), "next": "hub2"}
	choices2.append({"text": "Geri dön.", "next": "hub"})
	nodes["hub2"] = {"text": "Neyi merak ediyorsun?", "choices": choices2}
	return {"speaker": "Mira", "start": start, "nodes": nodes}


# ---------------------------------------------------------------- Lobi karakterleri

## id -> kat -> {"lines": [...], "ask": [[soru, cevap], ...], "gold": n}. Her karakter yalnız kendi katlarında durur.
const POCKET := {
	"tellal": {
		2: {"lines": ["Ooo, bir misafir! Ben Tellal. Kulenin haberlerini duyururum; para karşılığı bazen susarım da.", "Günün başlığı: 'Tuhaf bir gölge fener söndürüyor.' Sana benziyormuş. Ben sormam."],
			"ask": [["Hangi gölge?", "Umbra derler. Ama bence adı o değil. Adı olmayan şeye isim koymak kolay."], ["Fenerleri kim yakıyor?", "Mira. Tek başına, aşağıdan yukarıya. Ona nazik ol; uzun zamandır yalnız."]]},
		3: {"lines": ["Bak kimin geldiğine! Sana bir borcum var: ağzından çıkan ne varsa satmışım.", "Al, bu kadarı yeter. Kule hepimize bir şey borçlu."], "gold": 8,
			"ask": [["Neyi sattın?", "Biraz fener hikâyesi, biraz senin adın. Pişmanım. Altınla telafi."], ["Dükkâncı kim?", "Konuşmaz. Ama raflarındaki her şey birinin bıraktığı. Kimin olduğunu sorma."]]},
		4: {"lines": ["Dördüncü kat. Benim için son durak; yukarısı benim işim değil.", "Bedava bir haber: yukarıdan yağmur sesi geliyor. Kulenin içinde yağmur! Ben olsam ayakkabılarımı hazırlardım. Hatta yukarı taşınırdım.", "Mira'ya selam söyle. Yolun açık olsun, Sidera."], "gold": 12,
			"ask": [["Neden yukarı çıkmıyorsun?", "Herkesin çıkacağı kat başkadır. Benimki burası."]]},
	},
	"eskici": {
		5: {"lines": ["Dikkat, basma! Bunların hepsi bırakılmış, ama hepsinin bir sahibi var.", "Ben Eskici. Kule çıkana bir şey bırakmayı öğretir, bıraktığını atmaz. Atılanı ben toplarım.", "Pazarda her şeyin bir fiyatı var, bir şey hariç: geri alınmak. O bedava."],
			"ask": [["Şu küçük eldiven ne?", "Çocuk eldiveni. Tek. Kulenin kapısının önünde bulunmuş, yağmurlu bir gecede. Eşi hiç gelmedi. Satılık değil."], ["Burada ne satıyorsun?", "Hiçbir şey. Saklıyorum; biri gelip 'bu benim' diyene kadar. Satış için dükkâncıya git. Onun raflarında da bırakılmış şeyler var, ama o bunu bilmez."]]},
		6: {"lines": ["Sen! Dur, bir şey göstereceğim. Şu kılıç. Tanıdın mı? Hayır, tanımazsın.", "Sapında yalnız sağ elinin izi var. Sol el hiç tutmamış; hep başka bir şeyi tutuyormuş.", "Kılıcı Umbra aldı, bende yalnızca kılıfı kaldı. Kılıfın içinden bu çıktı; senin. Al."], "gold": 10,
			"ask": [["Sol elim neyi tutuyordu?", "Bilmem. Küçük bir şeydi herhalde. Tek eldiven rafına bir daha bak."], ["Kılıç neden Umbra'da?", "Kule bırakılan her şeyi ona verir. Kılıcı sen bıraktın, o aldı. Kimse zorlamadı."]]},
	},
	"terazi": {
		7: {"lines": ["Hoş geldin evlat. Terazi katı bir yukarıda ama ben önden geldim. Alışkanlık: gelenin ağırlığını önceden tartarım.", "Seni tarttım: aldıkların hafif, bıraktıkların ağır."],
			"ask": [["Neyi tartıyorsun?", "Aldığınla bıraktığını. İkisinin farkı sensin."], ["Terazi düşmanları neden öyle?", "Terazi bozuldu, mermiler dengesini yitirdi. Parry'le, dengeyi geri ver."]]},
		8: {"lines": ["Bugün terazim eğri. Bir kefede aldıkların, öbüründe bıraktıkların. Hangisini ağır görüyorsun?", "Bir şey söyleyeyim, bedava: seçmek, bırakmaktır. Birini kaldırdığın an, ötekini yere koymuşsundur."], "gold": 10,
			"ask": [["Bıraktıklarım.", "Dürüst cevap. Bıraktıkların seni daha çok yorar."], ["Aldıklarım.", "Güzel. Ama aldığın her şey bir başkasının kaybıdır. Unutma."]]},
	},
	"su": {
		9: {"lines": ["Su akar, geçmiş de. Ben Su Taşıyıcı. Kovama her şeyi doldururum: yağmuru, gözyaşını, unutuşu."],
			"ask": [["Kovada ne var?", "Senin unuttukların. Bir yudum ister misin? Hatırlamak acıtır."], ["Kova neden taşıyor?", "Kule sızdırıyor. Dördüncü kattaki sel de benim kovamdan kaçmıştı; artık kaçırmıyorum."]]},
		10: {"lines": ["Bugün sana bir şey göstereceğim. Kovaya bak. Bir el görüyor musun? Küçük bir el.", "Yağmurlu bir geceden kalma. Bir kapıdan sarkıyormuş; sıkı tutmuş, sonra tutamamış."], "gold": 15,
			"ask": [["Kimin eli?", "Seni bırakmayanın. Kova bundan fazlasını söylemez; sınırı var."], ["Neden bana gösteriyorsun?", "Çünkü taşıyan ben değilim, sensin. Ben sadece suyu tutarım."]]},
	},
	"umbra": {
		12: {"lines": ["Son oda. Birazdan karşılaşacağız.", "Sana kızgın değilim. Hiç olmadım. Sadece 'hemen' demiştin; ben de o 'hemen'i bekledim.", "Kuleye çıkanlar bir şey bırakır, Sidera. Sen en çok bıraktın. Bu yüzden en yükseğe sen geldin.", "Hazır olduğunda gel. Seni yenmek için savaşıyorum, sanma. Seninle konuşmanın tek yolu bu."], "gold": 30,
			"ask": [["Neden bana saldırıyorsun?", "Beni görmen için başka yolum yoktu. Sen ancak yenerken bakıyorsun."], ["Seni yenersem ne olur?", "Ben sönerim. Sen hafif ve yalnız yürürsün. Fenerler yanar. İkisi de doğru."], ["Barışabilir miyiz?", "Belki. Karar sende. Tutulma bunun için var."]]},
	},
}


static func _pocket(id: String, floor_no: int) -> Dictionary:
	var by_floor: Dictionary = POCKET[id]
	var keys: Array = by_floor.keys()
	keys.sort()
	var f: int = keys[0]
	for k in keys:
		if int(k) <= floor_no:
			f = k
	var spec: Dictionary = by_floor[f]
	var lines: Array = spec["lines"]
	var asks: Array = spec.get("ask", [])
	var nodes := {}
	var talked := "talk_%s_%d" % [id, f]
	var heard := Story.has(talked)
	var start := "hub" if heard else "n0"
	var after := "hub" if not asks.is_empty() else "end"
	for i in lines.size():
		var n := {"text": str(lines[i]), "next": ("n%d" % (i + 1)) if i + 1 < lines.size() else after}
		if i + 1 == lines.size():
			n["set"] = talked
			if int(spec.get("gold", 0)) > 0:
				n["gold"] = int(spec["gold"])
				n["gold_flag"] = "gift_%s_%d" % [id, f]
		nodes["n%d" % i] = n
	if not asks.is_empty():
		var choices: Array = []
		for i in asks.size():
			var a: Array = asks[i]
			choices.append({"text": str(a[0]), "next": "a%d" % i})
			nodes["a%d" % i] = {"text": str(a[1]), "next": "hub"}
		choices.append({"text": "Hoşça kal.", "next": "end"})
		nodes["hub"] = {"text": "Başka bir şey?" if not heard else "Yine mi geldin? Sor bakalım.", "choices": choices}
	return {"speaker": display_name(id), "start": start, "nodes": nodes}
