class_name NpcExtra
extends RefCounted
## Ek konuşma karakterleri (Undertale tarzı, tek seferlik küçük sahneler): ara odalardaki gizli konuşma odaları ve lobi olayları.
## Her konuşma bir kez tamamlanınca bayrak (`ev_<id>`) kurulur; sonra kısa bir "bitti" düğümüne gider.
## Düğüm anahtarları (DialogueMenu): gold/gold_flag, dopamin/dopamin_flag/dopamin_repeat, heal/heal_flag, sfx;
## seçenek anahtarları: cancel (Q), pay (altın öder), fail (yetmezse düğüm).

const IDS := ["kedi", "fare", "memur", "asansor", "muzisyen", "balikci", "ressam", "kapici", "sigortaci"]


static func has(id: String) -> bool:
	return id in IDS


static func dialogue(id: String) -> Dictionary:
	match id:
		"kedi":
			return _kedi()
		"fare":
			return _fare()
		"memur":
			return _memur()
		"asansor":
			return _asansor()
		"muzisyen":
			return _muzisyen()
		"balikci":
			return _balikci()
		"ressam":
			return _ressam()
		"kapici":
			return _kapici()
		"sigortaci":
			return _sigortaci()
	return Dialogue.linear("", ["..."])


static func _yes_no(yes: String, no: String, yes_text: String = "Evet", no_text: String = "Hayır") -> Array:
	return [{"text": yes_text, "next": yes}, {"text": no_text, "next": no, "cancel": true}]


## Nöbetçi Kedi: sevilmek ister.
static func _kedi() -> Dictionary:
	var done := Story.has("ev_kedi")
	return {"speaker": "Nöbetçi Kedi", "start": "done" if done else "a", "nodes": {
		"a": {"text": "*Miyav.* (Bu kedi odanın nöbetçisi. Nöbet ücreti: sevilmek.)", "next": "b"},
		"b": {"text": "Kediyi sevmek ister misin?", "choices": _yes_no("yes", "no", "Sev", "Sevme")},
		"yes": {"text": "*Kediyi sevdin. Kedi mırıldadı. Kule bir an daha az soğuktu.*", "sfx": "heal", "heal": 1, "heal_flag": "hl_kedi", "dopamin": 10, "dopamin_flag": "dp_kedi", "dopamin_repeat": false, "set_before": "ev_kedi", "next": "end"},
		"no": {"text": "*Kedi esneyip arkasını döndü. Kimse kırılmadı. (Kedi biraz kırıldı.)*", "next": "end"},
		"done": {"text": "*Kedi uyuyor. Dokunursan uyanır. Dokunmazsan da uyanır. Kedi bu.*", "next": "end"},
	}}


## Kira Faresi: odanın sahibi olduğunu iddia eder.
static func _fare() -> Dictionary:
	var done := Story.has("ev_fare")
	return {"speaker": "Kira Faresi", "start": "done" if done else "a", "nodes": {
		"a": {"text": "*Gözlüklü küçük bir fare. Önünde 'KİRA' yazan koca bir defter.*", "next": "b"},
		"b": {"text": "Merhaba! Bu oda bana ait. Kira zamanı: 5 altın. Ödemek ister misin?", "choices": [
			{"text": "Öde (5 altın)", "pay": 5, "next": "paid", "fail": "poor"},
			{"text": "Ödemem", "next": "no", "cancel": true}]},
		"paid": {"text": "Harika! Yatırım getirisi: 12 altın. Fare iş bilir.", "gold": 12, "gold_flag": "gd_fare", "dopamin": 5, "dopamin_flag": "dp_fare", "dopamin_repeat": false, "set_before": "ev_fare", "next": "end"},
		"poor": {"text": "Cebin boş mu? Peki, borç asılı kalsın. Ben de sana asılı kalırım.", "next": "end"},
		"no": {"text": "*Fare defterine bir şey karaladı. Sanırım artık adın 'Kötü Kiracı'.*", "next": "end"},
		"done": {"text": "*Fare altınlarını sayıyor. 'Yalnız çalışıyorum,' diyor, 'kuleye sormayın.'*", "next": "end"},
	}}


## Kayıp Eşya Memuru: ne kaybettiğini sorar.
static func _memur() -> Dictionary:
	var done := Story.has("ev_memur")
	return {"speaker": "Kayıp Eşya Memuru", "start": "done" if done else "a", "nodes": {
		"a": {"text": "*Kayıp Eşya Bürosu. Sırada 0 kişi var. Memur uyuyor.*", "next": "b"},
		"b": {"text": "Hıh? Ha, müşteri! Bir şey mi kaybettin?", "choices": [
			{"text": "Kılıcımı", "next": "sword"},
			{"text": "Hafızamı", "next": "memory"},
			{"text": "Hiçbir şey", "next": "none", "cancel": true}]},
		"sword": {"text": "Kılıç mı... Bir gölge getirmişti, evet. Ama gölgelere iade yapmayız. Şunu al, avuntu ödülü.", "gold": 10, "gold_flag": "gd_memur", "dopamin": 3, "dopamin_flag": "dp_memur", "dopamin_repeat": false, "set_before": "ev_memur", "next": "end"},
		"memory": {"text": "Hafıza mı? Bu bürodan çıkan her şey bir noktada unutulur. (Bu bir 'hayır'.) Ama formu doldurdun, tebrikler.", "gold": 5, "gold_flag": "gd_memur", "dopamin": 5, "dopamin_flag": "dp_memur", "dopamin_repeat": false, "set_before": "ev_memur", "next": "end"},
		"none": {"text": "Harika. Kayıp olmayan en iyi kayıptır. *Memur tekrar uyudu.*", "next": "end"},
		"done": {"text": "*Memur horluyor. Masasında 'Hafızanı Bul' kitapçığı açık duruyor.*", "next": "end"},
	}}


## Bozuk Asansör (kat 13 lobisi): anket yapar.
static func _asansor() -> Dictionary:
	var done := Story.has("ev_anket")
	return {"speaker": "Bozuk Asansör", "start": "done" if done else "a", "nodes": {
		"a": {"text": "*BİP.* Bu asansör arızalı. Arıza sebebi: sen. Çıkmadan önce kısa bir anket.", "next": "b"},
		"b": {"text": "Kuleyi nasıl buldun?", "choices": [
			{"text": "Çok yüksek", "next": "r"},
			{"text": "Çok karanlık", "next": "r"},
			{"text": "Ben bu anketi sevdim", "next": "r"},
			{"text": "Cevap vermeyeceğim", "next": "no", "cancel": true}]},
		"r": {"text": "*BİP BOP.* Teşekkürler! Cevabın Umbra'ya iletildi. Merak etme, o da cevaplamadı.", "set_before": "ev_anket", "next": "r2"},
		"r2": {"text": "*Asansör sana '1 ücretsiz iç çekiş' kuponu verdi. Yanında 20 altın da çıktı.*", "gold": 20, "gold_flag": "gd_anket", "dopamin": 3, "dopamin_flag": "dp_anket", "dopamin_repeat": false, "next": "end"},
		"no": {"text": "*BİP.* Anlaşıldı. 'Cevapsız' da bir cevaptır.", "next": "end"},
		"done": {"text": "*BİP.* Anket sonuçları: herkes yorgun. Asansör de.", "next": "end"},
	}}


## Kule Kemancısı: teli kopuk kemanla sessiz parça çalar; bahşiş ister.
static func _muzisyen() -> Dictionary:
	var done := Story.has("ev_keman")
	return {"speaker": "Kule Kemancısı", "start": "done" if done else "a", "nodes": {
		"a": {"text": "*Köşede kemanlı bir adam. Telin biri kopuk, ötekiler zaten yok. Yine de çalıyor.*", "next": "b"},
		"b": {"text": "Sessiz bir parça çalıyorum. Beğenirsen bahşiş bırakabilirsin. (Beğeneceksin.)", "choices": [
			{"text": "Dinle (3 altın bahşiş)", "pay": 3, "next": "yes", "fail": "poor"},
			{"text": "Dinleme", "next": "no", "cancel": true}]},
		"yes": {"text": "*Adam yayı salladı, hiçbir ses çıkmadı. Gözlerin doldu. Belki toza bakıyordun.* Bu parçanın adı 'Tutulma Öncesi'.", "sfx": "heal", "heal": 1, "heal_flag": "hl_keman", "dopamin": 8, "dopamin_flag": "dp_keman", "dopamin_repeat": false, "set_before": "ev_keman", "next": "end"},
		"poor": {"text": "Cebin boş mu? Olsun. Sessizlik ücretsiz, kemanın sessizliği ise 3 altın.", "next": "end"},
		"no": {"text": "*Adam saygıyla başını eğdi ve çalmaya, yani çalmıyor gibi yapmaya devam etti.*", "next": "end"},
		"done": {"text": "*Kemancı bu sefer bir parçayı iki kere çalıyor. İkisi de aynı ses: hiç.*", "next": "end"},
	}}


## Kuru Balıkçı: kuruda olta atar, çorba ikram eder.
static func _balikci() -> Dictionary:
	var done := Story.has("ev_balik")
	return {"speaker": "Kuru Balıkçı", "start": "done" if done else "a", "nodes": {
		"a": {"text": "*Elinde olta, ayağında çizme, etrafında su yok. Yerdeki çatlağa olta sallıyor.*", "next": "b"},
		"b": {"text": "Üç gündür bir şey tutmadım. Dördüncü kattaki selin balıkları buralara kaçtı diyorlardı. Çorba ister misin?", "choices": [
			{"text": "İste", "next": "yes"},
			{"text": "Çatlağa bakmak", "next": "crack"},
			{"text": "İstemem", "next": "no", "cancel": true}]},
		"yes": {"text": "*Çorbayı içtin. İçinde balık yok. Balıkçı 'sürpriz' dedi.* Bu da kulenin tadı.", "sfx": "heal", "heal": 2, "heal_flag": "hl_balik", "dopamin": 4, "dopamin_flag": "dp_balik", "dopamin_repeat": false, "set_before": "ev_balik", "next": "end"},
		"crack": {"text": "*Çatlağa baktın. Çatlak da sana baktı. Aranızda bir şey oldu ama adını koyamadık.*", "next": "b"},
		"no": {"text": "Gönlün bilir. Ben çorbayı kendim içerim, ağlamam.", "next": "end"},
		"done": {"text": "*Balıkçı olta ucundaki eski çizmeye 'sonunda' diye fısıldıyor.*", "next": "end"},
	}}


## Gezgin Ressam (kat 6 lobisi): portre çizer; sonuç hep bir dikdörtgen.
static func _ressam() -> Dictionary:
	var done := Story.has("ev_portre")
	return {"speaker": "Gezgin Ressam", "start": "done" if done else "a", "nodes": {
		"a": {"text": "*Elinde fırça, önünde tuval. Tuval boş ama çok emin bakıyor.*", "next": "b"},
		"b": {"text": "Portre çizeyim mi? 10 altın. Modeller genelde hayatta kalır.", "choices": [
			{"text": "Çiz (10 altın)", "pay": 10, "next": "yes", "fail": "poor"},
			{"text": "Tablodaki boşluğa bak", "next": "look"},
			{"text": "Çizme", "next": "no", "cancel": true}]},
		"yes": {"text": "*Ressam beş dakika sessizce çizdi. Tuvalde beyaz bir dikdörtgen var.* Eser adı: 'Sen'. Bence çok benziyor.", "sfx": "heal", "heal": 1, "heal_flag": "hl_portre", "dopamin": 7, "dopamin_flag": "dp_portre", "dopamin_repeat": false, "set_before": "ev_portre", "next": "end"},
		"look": {"text": "*Boşluğa baktın. Boşluk fena değildi. Ressam 'minimalizm' dedi.*", "next": "b"},
		"poor": {"text": "Altının yok mu? Sanatçı da yok bu kuleden kazanç. Seni gönlümde çizerim.", "next": "end"},
		"no": {"text": "*Ressam fırçayı kulağına taktı.* Anlıyorum. Herkes bir gün kendisiyle yüzleşmeye hazır olmaz.", "next": "end"},
		"done": {"text": "*Ressam yine aynı dikdörtgeni çiziyor. 'Seri üretim,' diyor.*", "next": "end"},
	}}


## Kapıcı (kat 8 lobisi): parola sorar; doğru cevap oyunun adıdır.
static func _kapici() -> Dictionary:
	var done := Story.has("ev_parola")
	return {"speaker": "Kapıcı", "start": "done" if done else "a", "nodes": {
		"a": {"text": "*Kapısız bir duvarın önünde duran, şapkalı bir kapıcı.* Dur! Parola?", "next": "b"},
		"b": {"text": "Parolayı söylersen geçmene gerek yok, ama ödül veririm.", "choices": [
			{"text": "Sidera", "next": "right"},
			{"text": "Umbra", "next": "wrong"},
			{"text": "Lütfen", "next": "wrong2"},
			{"text": "Parolayı bilmiyorum", "next": "no", "cancel": true}]},
		"right": {"text": "*Kapıcı alnına vurdu.* DOĞRU! Kimse bilmezdi. Ben de bilmiyordum, listede yazıyor. Al bakalım.", "sfx": "coin", "gold": 8, "gold_flag": "gd_parola", "dopamin": 6, "dopamin_flag": "dp_parola", "dopamin_repeat": false, "set_before": "ev_parola", "next": "end"},
		"wrong": {"text": "Umbra mı? O benim patronum, parola değil. Ama kulağa doğru geldi, bir daha dene.", "next": "b"},
		"wrong2": {"text": "'Lütfen' nazik ama parola değil. Yine de puan kazandın. Bir daha dene.", "next": "b"},
		"no": {"text": "Bilmeyen girmesin, bilen de girmesin. Kural bu, ben koymadım.", "next": "end"},
		"done": {"text": "*Kapıcı sana selam durdu. Duvar hâlâ duvar.*", "next": "end"},
	}}


## Sigortacı (kat 16 lobisi): kuleye karşı sigorta satar; poliçe hep geçersizdir.
static func _sigortaci() -> Dictionary:
	var done := Story.has("ev_sigorta")
	return {"speaker": "Kule Sigortacısı", "start": "done" if done else "a", "nodes": {
		"a": {"text": "*Kravatlı bir gölge, elinde kalın bir dosya.* Kulede kaç kat kaldı, biliyor musun? Ben biliyorum. Sigorta lazım.", "next": "b"},
		"b": {"text": "Can sigortası: 15 altın. Poliçe: 400 sayfa. Özet: 'Belki'.", "choices": [
			{"text": "Sigortalan (15 altın)", "pay": 15, "next": "yes", "fail": "poor"},
			{"text": "Poliçeyi oku", "next": "read"},
			{"text": "Sigortalanmam", "next": "no", "cancel": true}]},
		"yes": {"text": "*İmzayı attın. Sigortacı hemen bir bandaj uzattı.* Hasar anında ödeme: 3 can. Ek maddeler için bana ulaşma.", "sfx": "heal", "heal": 3, "heal_flag": "hl_sigorta", "dopamin": 9, "dopamin_flag": "dp_sigorta", "dopamin_repeat": false, "set_before": "ev_sigorta", "next": "end"},
		"read": {"text": "*Poliçenin 399. sayfasında: 'Kule dahil değildir.'* Küçük harfle yazdık ki mutlu kalasın.", "next": "b"},
		"poor": {"text": "Altın yok mu? O zaman 'sigortasız kahraman' paketi, bedava: hiçbir şey.", "next": "end"},
		"no": {"text": "Sigortasız yaşamak cesaret ister. Ya da hesap bilmemek. İkisi de güzel.", "next": "end"},
		"done": {"text": "*Sigortacı dosyanı arşive kaldırdı. Kapakta 'HASAR YOK (HENÜZ)' yazıyor.*", "next": "end"},
	}}
