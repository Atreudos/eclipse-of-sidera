class_name Finale
extends RefCounted
## ZİRVE: son Gölge yenildikten sonra oyun BİTMEZ. Boss odasında "ZİRVE" kapısı açılır; arkasında yürünen bir anı koridoru vardır:
## Mira (kapıda bırakılan küçük kardeş; kim olduğunu ilk kez burada söyler), Küçük El (o geceki anı), Umbra ("Hemen dönerim" sözünün gölgesi; son karar).
## Sondaki SON FENER (12.), karar verilince yanar ve oyun biter.
## Seçim `ending` bayrağına ("yen" / "tutulma" / "birlikte") yazılır; kapanış kartları buna göre oynar.

const IDS := ["mira_son", "el", "umbra_son"]
## Bu bayraklar her ZİRVE girişinde sıfırlanır (önceki koşudan kalan seçim kapıyı açmasın).
const RUN_FLAGS := ["ending", "fin_mira", "fin_hand", "fin_umbra", "finale_done", "shards_all", "shards_half"]


static func has(id: String) -> bool:
	return id in IDS


## ZİRVE'ye girerken: bayrakları sıfırla, kırıntı durumunu yaz.
static func begin() -> void:
	for k in RUN_FLAGS:
		Story.set_flag(k, "" if k == "ending" else false)
	var shards := int(Story.get_flag("shards", 0))
	Story.set_flag("shards_all", shards >= NpcTalk.SHARD_TOTAL)
	Story.set_flag("shards_half", shards >= 6)
	Story.set_flag("finale_seen", true)


## SON FENER yakılabilir mi: Mira'yla konuşulmuş ve bir son seçilmiş olmalı. Değilse neden (boşsa açık).
static func door_block_reason() -> String:
	if not Story.has("fin_mira"):
		return "*Fener yanmak istemiyor. Önce Mira'yla konuş.*"
	if not Story.has("ending"):
		return "*Fener yanmak istemiyor. Umbra'yla konuş ve karar ver.*"
	return ""


static func dialogue(id: String) -> Dictionary:
	match id:
		"mira_son":
			return _mira()
		"el":
			return _hand()
		"umbra_son":
			return _umbra()
	return Dialogue.linear("", ["..."])


static func _mira() -> Dictionary:
	if Story.has("fin_mira"):
		var chosen := Story.has("ending")
		return {"speaker": "Mira", "start": "done", "nodes": {
			"done": {"text": "Fener sende, Sidera. Karar verdiysen yak. Vermediysen... Umbra seni bekliyor." if not chosen else "Seçtin. Fener seni bekliyor. Ben buradayım, Sidera. Söz verdiğim yerde.", "next": "end"},
		}}
	return {"speaker": "Mira", "start": "a", "nodes": {
		"a": {"text": "Umbra düştü. Duyuyor musun? Kule ilk kez sustu.", "next": "b"},
		"b": {"text": "Sidera. Artık söyleyebilirim: ben bu kulenin bekçisi değilim. Bu kuleye hiç ait olmadım.", "next": "c"},
		"c": {"text": "Ben seni bekleyenim.", "next": "d"},
		"d": {"text": "Yağmurlu bir gece kuleye çıktın. Ben kapıda kaldım. 'Beni de götür' dedim; sen 'hemen dönerim' dedin. Elimi bıraktın, kapı kapandı.", "next": "e"},
		"e": {"text": "Kule çıkanlardan hatıra alır. Yükseldikçe beni unuttun. Ben de defterinden fener yakmayı öğrendim ki yolunu göresin.", "choices": [
			{"text": "O küçük el... sendin.", "next": "f1"},
			{"text": "Neden bana hiç söylemedin?", "next": "f2"},
			{"text": "Çok mu geç kaldım?", "next": "f3"},
		]},
		"f1": {"text": "Evet. Sen on iki kat çıkarken ben on iki yıl bekledim. Kulede bir gece, aşağıda bir yıl.", "next": "g"},
		"f2": {"text": "Çünkü kule onu senden geri alırdı. Hatırlanmayan bir sevgi, anlatılınca yalana dönüşür. Kendin bulmalıydın. Buldun.", "next": "g"},
		"f3": {"text": "Hayır. Geç kalmak, hiç gelmemekten çok farklı bir şey. Sen geldin.", "next": "g"},
		"g": {"text": "Küçük El'e dokun, hazırsan. Sonra Umbra'yla konuş. O senin 'hemen'inden doğdu; seni en çok o özledi.", "set": "fin_mira", "next": "end"},
	}}


## Küçük El: o gecenin anısı. Kırıntı sayısı anının ne kadar net olduğunu belirler.
static func _hand() -> Dictionary:
	var clarity := "*Anı bulanık. Daha çok yıldız kırıntısı toplasaydın netleşirdi: yağmur, bir kapı, bir ses.*"
	if Story.has("shards_all"):
		clarity = "*Ve on bir kırıntı birleşti. Hatırlıyorsun: küçük elin eldiveni yere düştü; eğilip almadın, geç kalırım diye. O gece ağlamadın. Döneceğine inanıyordun. O da inanıyordu.*"
	elif Story.has("shards_half"):
		clarity = "*Kırıntıların yarısından fazlası seninle. Anı net: yağmur, açık bir kapı, tutunan küçük bir el. Eli ıslak.*"
	return {"speaker": "Küçük El", "start": "again" if Story.has("fin_hand") else "a", "nodes": {
		"a": {"text": "*Duvarda küçük bir el izi. Bir çocuk eli kadar. Hâlâ sıcak.*", "next": "b"},
		"b": {"text": "Dokunmak ister misin?", "choices": [
			{"text": "Dokun.", "next": "t1"},
			{"text": "Dokunma.", "next": "no", "cancel": true},
		]},
		"t1": {"text": "*Dokundun. Yağmur sesi. Kapının ardından küçük bir ses: 'Beni de götür.'*", "next": "t2"},
		"t2": {"text": "*Kendi sesin cevap verdi: 'Hemen dönerim.' Sonra bir kapı kapandı. Kule o geceyi senden aldı.*", "next": "t3"},
		"t3": {"text": clarity, "next": "t4"},
		"t4": {"text": "*Elin sıcaklığı bir an kaldı. Sonra anı usulca kapandı. Biri sana bakıyormuş gibi hissettin.*", "set": "fin_hand", "sfx": "heal", "next": "end"},
		"no": {"text": "*Elini çektin. Bazı anılar hazır olunca açılır. O el burada beklemeye devam edecek. Beklemeyi bilir.*", "next": "end"},
		"again": {"text": "*Küçük el izi hâlâ orada. Bu kez dokunmak korkutmuyor. Sadece biraz acıtıyor.*", "next": "end"},
	}}


## Umbra: son karar. Üçüncü yol yalnız bütün kırıntılar toplanmışsa görünür.
static func _umbra() -> Dictionary:
	var chosen := Story.has("ending")
	var nodes := {
		"a": {"text": "*Umbra, yanan fenerlerin gölgesinde duruyor. İlk kez saldırmıyor.*", "next": "b"},
		"b": {"text": "Hatırladın. Biliyorum; yüzünden okunuyor.", "next": "c"},
		"c": {"text": "Söylemiştim: ben o sözün gölgesiyim. Dönmediğin her an biraz daha ağırlaştım. Seni her düşüşünde kapıya geri götürmemin sebebi buydu; söz buydu.", "next": "c2"},
		"c2": {"text": "Sana 'beni de götür' diyen de ben değildim. Kapıda bırakılanın sesiydi. Ben sadece yankısıyım.", "next": "d"},
		"d": {"text": "Önünde iki yol var. Üçüncüsü yalnız hepsini toplayanlara açılır. Hangisi?", "next": "pick"},
		"pick": {"text": "Karar senin.", "choices": [
			{"text": "Dönmek istemeyi bırakıyorum. Işığa yürüyorum.", "next": "y1"},
			{"text": "Özlemimi taşıyorum. Sen de benimle gel.", "next": "k1"},
			{"text": "Kimseyi geride bırakmıyorum. Üçümüz de buradan çıkıyoruz.", "next": "b1", "if": "shards_all"},
		]},
		"y1": {"text": "Anlıyorum. O hâlde ben sönüyorum. Sen yalnız ama hafif yürürsün. Mira'ya... hoşça kal de. Bu kez gerçekten.", "set": "ending=yen,fin_umbra", "next": "ok"},
		"k1": {"text": "Özlem de senindir. Onu bırakma, taşı. Karanlık da ışığın bir yüzü; sadece arkada kalıyor. Gidelim.", "set": "ending=tutulma,fin_umbra", "next": "ok"},
		"b1": {"text": "Üç el... On bir kırıntının hepsi sende. O zaman bu kez kimse beklemeyecek, kimse bırakılmayacak.", "set": "ending=birlikte,fin_umbra", "next": "ok"},
		"ok": {"text": "*Fener hazır. İstersen kararını değiştirebilirsin: yakana kadar.*", "next": "end"},
		"again": {"text": "Kararını verdin. Değiştirmek ister misin?", "choices": [
			{"text": "Evet, yeniden düşüneceğim.", "next": "pick"},
			{"text": "Hayır. Fenere gidiyorum.", "next": "end", "cancel": true},
		]},
	}
	return {"speaker": "Umbra", "start": "again" if chosen else "a", "nodes": nodes}
