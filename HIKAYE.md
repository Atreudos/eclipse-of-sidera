# Eclipse of Sidera — Hikâye Kitabı

Bu dosya oyunun hikâyesinin tek kaynağıdır. Metin yazarken/değiştirirken önce buraya bak; kodda nerede yaşadığı her bölümün sonunda yazılı.

## Tek cümle

Sidera Kulesi'ni on iki fenerle ayakta tutan bir fener çırağı, yağmurlu bir gece kapıda küçük kardeşine "Hemen dönerim" deyip kuleye çıktı; dönmedi. O söz kulede kaldı ve gölgeye dönüştü: **Umbra**. Oyun, o sözün hesabını kapatma yolculuğudur.

## Dünyanın kuralı

> **Çıkan bir şey bırakır.**

- Kuleye çıkan herkes bir şey bırakır (eşya, söz, hatıra). Kule hiçbir şeyi atmaz; bırakılanlar birikir.
- Bırakılanların toplamı **Umbra**'dır. Oyunun ödül sunağı bu kuralın kendisidir: iki eşyadan birini alırsın, **seçmediğini Umbra alır** ve sana karşı kullanır. ("Seçmek, bırakmaktır." — Terazi Yaşlısı)
- Kule **sözleri saklar**. Yerine gelen söz silinir; gelmeyen kalır ve ağırlaşır.
- Kulede zaman yukarı çıktıkça yavaşlar: yukarıda bir gece, aşağıda bir yıl. (12 kat = 12 yıl.)
- 12 fener yanıkken gökyüzü ayakta durur. Sönen fenerin burcu aklını yitirip kuleyi dolaşır (düşmanlar bunlardır; kötü değil, yitik).
- Kule, çıkanlardan hatıra alır. Bu yüzden Sidera hiçbir şey hatırlamıyor.

## O gece (gerçekte ne oldu)

Fenerler sönüyordu. Sidera, fener çırağı, hepsini yakmak için kuleye çıkacaktı. Yağmurlu bir geceydi. Küçük kardeşi **Mira** kapıda kaldı: sol elinden tutuyordu, bırakmak istemedi. "Beni de götür" dedi. Sidera çocuğu götüremezdi (kule küçüklere kapalı); elini bıraktı ve arkasına bakmadan **"Hemen dönerim"** dedi. Mira'nın tek eldiveni kapının önünde yere düştü. Sidera eğilip almadı: geç kalırım diye. Kapı kapandı.

Kule sözü aldı. Sidera yükseldikçe Mira'yı unuttu (kuralın bedeli). Mira aşağıda bekledi ve Sidera'nın defterinden (kenarlarında küçük notlar var) fener yakmayı öğrendi; fenerleri alttan yakıp yukarıdaki çırağın yolunu aydınlattı.

Tutulmayan "Hemen dönerim" sözü ile kapıda bırakılan "Beni de götür" çığlığı kulede birleşti: **Umbra**. Sidera her düştüğünde (ölüm) Umbra onu kapıya geri götürür: **"Hemen dönerim" sözü, kelimesi kelimesine yerine getirilir.** Oyunun ölüm/yeniden başlama döngüsü budur.

## Karakterler

| Karakter | Kim | Ses / ton |
|---|---|---|
| **Sidera** | Oyuncu. Hiçbir şey hatırlamayan fener çırağı. Kuleyi bir kez çıkmış, söz vermiş, unutmuş. Konuşmaz; seçimleri konuşur. | — |
| **Mira** | Fener Bekçisi (lobiler). Aslında kapıda bırakılan küçük kardeş. Kim olduğunu ZİRVE'ye kadar söylemez: "Hatırlanmayan bir sevgi, anlatılınca yalana dönüşür." | Sıcak, kısa, kuru bir mizahla; ağız sürçmeleri var ("Yine mi—"). |
| **Umbra** | Bırakılanların toplamı; en çok "Hemen dönerim"in gölgesi. Düşman, ama intikam peşinde değil: geri alınmak istiyor. | Soğuk başlar, katlar ilerledikçe yumuşar; "Beni de götür." |
| **Tellal** (2-4) | Haberci. Dedikodu satar, bazen susar. Yağmuru önceden haber verir. | Şakacı |
| **Eskici** (5-6) | Bırakılanların Tüccarı (Bit Pazarı). Atılanı toplar, satmaz, saklar. Tek bir çocuk eldiveni ve Sidera'nın kılıç kılıfı onda. | Pratik, bilge |
| **Terazi Yaşlısı** (7-8) | Tartıcı. "Seçmek, bırakmaktır." | Kuru |
| **Su Taşıyıcı** (9-10) | Geçmişi kovayla taşır; kovada küçük bir el gösterir. | Sakin, acıtan |
| **Gölgenin sakin hâli** (9, 11, 12) | Umbra'nın lobilerdeki yazı-tura, doğum günü ve son konuşma anları. | Utangaç, komik, içten |
| Absürt kule sakinleri | Kedi, Fare, Memur, Asansör, Kemancı, Balıkçı, Ressam, Kapıcı, Sigortacı: oyunun esprisi (dopamin sayacı). Hikâyeyi taşımaz, kuleyi canlı tutar. | Saçma, tatlı |

## Kat kat anlatı yayı

Mira'nın her kat anlattığı parça `NpcTalk.MIRA_BEATS`, Umbra'nın kat sonu sözü `NpcTalk.UMBRA_AFTER` (tam 2 satır), lobi karakterleri `NpcTalk.POCKET`, olaylar `StoryFloors`.

| Kat | Başlık | Mira'nın ipucu | Umbra'nın sözü (özet) | Not |
|---|---|---|---|---|
| 1 | Kulenin Dibi | "Yine mi— ...Pardon." Adın Sidera. Işığı yak, ben buradayım. | "Seçmediğin her eşya bende kalacak." | Öğretici (dokunulmaz). |
| 2 | İlk Fener | Çıkan bir şey bırakır. | Aşağıda seni bekleyen biri var. | Seçilmeyen eşya Umbra'ya gider. |
| 3 | Boğa'nın Avlusu | Düşman sandığın şey bekçiydi. | Bana da bir fener yakarsın. | |
| 4 | Kapı Bekçileri | Defterden fener yakmayı öğrendim; yağmur sesi, su yükselirse yukarı çık. | Koç açık tutar, Yengeç kapalı; sen kapıyı açık bırakırdın. Yağmur tanıdık gelmeli. | Kat sonu: **su baskını kulesi**, çukurdan Slime'a düşüş. |
| 5 | Bit Pazarı | Eskici; sana ait bir şey çıkabilir. | Düşen şey benim olur; bir kereliğine sıyrıldın. | Eskici'de tek bir çocuk eldiveni. Slime'a düşüş. |
| 6 | Bırakılan Kılıç | Kılıcın sapında yalnız sağ elinin izi var; sol el hep başka bir şeyi tutuyor. | Sol elin neyi tutuyordu? | Sol el = küçük el. |
| 7 | İkizler ve Aslan | Biri düşünce öbürü delirir. Umbra geri alınmak için dövüşüyor. | "Beni de götür." (ilk kez) | Kayıp insanı öfkeli yapar. |
| 8 | Terazi Katı | Seçmek bırakmaktır. Yukarıda bir gece, aşağıda bir yıl. | Bıraktığın eşyalarla savaşıyorum; teşekkürler, aslında. | Yarı yol; zaman ipucu. |
| 9 | Su Katı | Su Taşıyıcı sana bir şey gösterir; hazır değilsen sorma. | Kovada bir şey var; bakma, derdim. | |
| 10 | Küçük El | Kovadaki küçük el. "Hemen dönerim." Tutulmayan söz gölgeye dönüşür. Gerisini tepede. | O el senin tuttuğun el. Ben o "hemen"i bekledim. | Umbra'nın ne olduğu açıklanır. |
| 11 | Tutulma | Arkanda her zaman biri var. Yenmek, kabul etmek, bırakmak. | Tepede ikimizden biri kalacak, ya da hiçbirimiz. | Karanlık olayı. |
| 12 | Son Fener | "Orada olacağım. Söz." | — | Final sahnesi → ZİRVE. |

Ölüm sayısına göre Mira'nın kat 1 selamı: 1 ölüm "Hemen döndün. Kule sözleri çok ciddiye alıyor." … 10+ "Kule seni bırakmıyor, ben de bırakmıyorum." Ölüm ekranının altında dönen fısıltılar `NpcTalk.DEATH_WHISPERS`.

## Açılış (7 beat, `StoryScripts.intro`)

Alev: "Beni duyabiliyor musun?" → "...Duydun. Uzun zamandır soruyorum. Cevap veren olmamıştı." → 12 fener ve kule → fenerler sönüyor → yağmurda kapı: "Biri fenerleri yakmak için kuleye çıktı. Biri kapıda kaldı." → kapanan kapı ve küçük el: "Çıkan, arkasına bakmadan bir söz verdi: 'Hemen dönerim.' Kule sözleri saklar. Hepsini." → "Şimdi sen buradasın. Hangisi olduğunu hâlâ bilmiyorsun. Sorun değil. Işığı yak. Gerisini yolda anlatırım."

Konuşan: Mira (alevin içinden). Oyuncu hangisi olduğunu bilmiyor: çıkan mı, kapıda kalan mı? Cevap ZİRVE'de. Bu "Beni duyabiliyor musun?" sorusu üç sonda da cevaplanır ("Duyuyorum").

## Final sahnesi (12. kat Gölge odası, `StoryScripts.final_boss`)

Tutulma diski: Umbra "Sonunda buradasın." Kapıdaki sözü hatırlatır: "Ben o sözün gölgesiyim, Sidera. Düştüğün her seferde seni ona geri götürdüm. Bu kez de götüreceğim. Söz ya tutulur ya da seni tutar." İkinci görüşte tek satır. Gölge ikinci evreye geçerken ekranda **"BENİ DE GÖTÜR."** (kapıda bırakılanın sesi) belirir.

## ZİRVE (`Finale`)

Son Gölge'den sonra üç durak:

1. **Mira** (Bekleyen): kim olduğunu söyler. "Sen on iki kat çıkarken ben on iki yıl bekledim." Sidera'nın defteri, kapıda kalış, hatırlanmayan sevgi. Üç tepki seçeneği (sendin / neden söylemedin / çok mu geç kaldım).
2. **Küçük El** (anı): duvarda sıcak el izi. Yağmur; "Beni de götür." / "Hemen dönerim." Kırıntı sayısı anının netliğini belirler (11 kırıntıda: eldiven düştü, eğilip almadın; ağlamadın çünkü döneceğine inanıyordun; o da inanıyordu).
3. **Umbra** (karar): "Ben o sözün gölgesiyim... 'beni de götür' diyen de ben değildim; kapıda bırakılanın sesiydi, ben yankısıyım." Üç yol.

Sonra **SON FENER** (12.) yakılır ve oyun biter.

## Üç son (`RunOverlay.EPILOGUES`, 5 kart + başlık + 12 fener)

| Son | Koşul | Anlam |
|---|---|---|
| **YALNIZ IŞIK** (`yen`) | "Dönmek istemeyi bırakıyorum." | Söz ağırlığını yitirir. Mira ilk kez "hoşça kal" der. Sidera aşağıdan gelen "Beni duyabiliyor musun?"yu duyar, dönmez, el sallar. Fenerler yanar, yanında kimse yok. |
| **TUTULMA** (`tutulma`) | "Özlemimi taşıyorum, sen de gel." | Işık ve gölge karışır. "Dönerim" (bu kez "hemen" yok), "Biliyorum." Kimse geride kalmaz ama kimse tam dönmez. Tutulma bitmez, artık korkutmaz. |
| **BİRLİKTE** (`birlikte`) | 11 yıldız kırıntısının hepsi | Kule her şeyi geri verir. "Döndüm." / "Geç kaldın." / "Gel." Üçü kapıdan yan yana çıkar; kule boş kalır ve yine de yanar. "Duyuyorum." |

## Mekanik ↔ hikâye

- **Seçilmeyen eşyayı Umbra alır** = kuralın kendisi. Parry ile geri çalmak = bırakılanı geri almak.
- **Ölüm → kat 1** = "Hemen dönerim" sözünün yerine gelmesi.
- **Yıldız kırıntıları** (kat 2-12 bulmacaları, 11 tane) = kuleye bırakılmış hatıralar; hepsi toplanınca kule bıraktığı her şeyi geri verir.
- **Fener yakmak** = her katta bir yıl, bir burcu geri kazanmak.
- **Su baskını (kat 4 sonu)** = o gecenin yağmuru kulenin içine sızıyor; tepede çukur: aşağı düşüş (Slime'a yumuşak iniş) = "Kule bu kez seni tuttu."
- **Slime / Kedi / Balıkçı vb.** = oyunun absürt tarafı; dopamin sayacı şakadır. Hikâyeyi bozmaz, nefes aldırır.

## Tekrarlayan cümleler (motifler)

- **"Hemen dönerim."** — söz (intro, saat, bavul, Umbra, el anısı, Mira, tutulma sonu).
- **"Beni de götür."** — kapıda bırakılanın çığlığı (Umbra kat 7, boss 2. evre, el anısı, birlikte sonu).
- **"Beni duyabiliyor musun?" / "Duyuyorum."** — Mira'nın açılıştaki sorusu, üç sonda cevap.
- **"Çıkan bir şey bırakır."** / **"Seçmek, bırakmaktır."** — kural.
- **Sol el** — kılıç sapı (Eskici), Umbra, kova, anı.
- **Tek eldiven** — Eskici'de, finalde düşen eldiven.
- **Yağmur** — Tellal, Mira, Umbra, sel, anı.

## Yazım kuralları

- **"Ayna/mirror" motifi yok.** Hiçbir konuşmada, olayda, eşya sözünde, kat adında ya da kartta "ayna" geçmez (eşya adları Çatlak El Aynası / Ayna Tabanlı Çizmeler hariç; sanat dosyası adları bunlara bağlı). Test: `hikaye_metni`.
- Mira ve Umbra cümleleri kısa; açıklama değil ima. Sır sırası: 1 ağız sürçmesi → 4 defter/yağmur → 6 sol el → 8 zaman → 10 söz → 12 vaat → ZİRVE kimlik.
- Gerilim konuşmalarında şaka yok; absürt karakterlerde şaka serbest. Tek istisna: Umbra'nın yazı-turası/doğum günü (şaka + bir yırtık).
- Metinde düz kesme işareti kullan (yazı tipi tipografik tırnakları güzel çizmeyebilir).
- Yeni NPC/sahne/prop eklenirse `art/art_manifest.gd` listesine adıyla eklenir (sanat kullanıcıdan gelir).
