# Eclipse of Sidera

2D, hikayesiz aksiyon roguelite. Godot 4.4 (GDScript).

**Sidera** (yıldız) olarak oynarsın; gölgen **Umbra** peşinde. Isaac gibi eşya build'i kurarsın, Ultrakill gibi parry/dash ile agresif dövüşürsün. Her ödül odasında 2 eşya çıkar: birini alırsın, **seçmediğini Umbra alır** ve sana karşı kullanır. Umbra'nın saldırılarını parry'lersen eşyalarını geri çalarsın.

Düşmanlar burç adlıdır: **Taurus** (koşup vuran boğa goblin), **Sagitta** (yılan okçu), **Scorpius** (rapier'li akrep). Kat 4'ten itibaren yenileri gelir (`actors/enemies/roster.gd`): **Aries** (zırhlı koç; önden vuruş zırha çarpar, duvara çarpınca sersemler), **Cancer** (kalkanlı yengeç; kıskacını parry'lersen kalkan kırılır), kat 7: **Gemini** (ikizler; biri ölünce diğeri öfkelenir), **Leo** (aslan; kükremesi düşmanları hızlandırır, vurursan iptal olur), kat 10: **Libra** (terazi; parry'lediğin altın küre ikiye bölünüp başka bir düşmana da gider), **Aquarius** (kova; zemine su döker, birikinti yavaşlatır). Üç düşman tamamen ayrı mekanik getirir: kat 6 **Capricorn** (oğlak; çömelip tepene zıplar, inince iki yana zemin şok dalgası yollar: üstünden zıpla), kat 9 **Pisces** (balık; uçar, uyarıyla yukarıdan dalar, dalış sonrası karaya vurup savunmasız kalır, parry'lenirse düşer), kat 13 **Virgo** (başak; destek: dostlarına ilk vuruşu yutan koruma kalkanı verir, büyü sırasında vurursan bozulur: önce onu düşür). Burç dışı bir tür de var: kat 8 **Comet** (kuyruklu yıldız; bombacı. Yay çizerek bomba atar, bomba yere inince fitil yanar ve yerde patlama halkası dolar; bombaya vurursan geri fırlar ve düşmanları patlatır, 3 hasar). Sınırsız kipte dalga/3 ≈ kat olarak aynı sırayla karışırlar. **Not:** bunlar Godot'suz ortamda yazıldı, testleri (`burc_kadro`, `burc_dusmanlar`, `burc_farkli`) çalıştır.

Tasarım ve yol haritası: [`docs/PLAN.md`](docs/PLAN.md)

## Çalıştırma

1. Godot 4.4.x indir (standart sürüm, .NET gerekmez).
2. Godot'ta **Import** ile bu klasördeki `project.godot` dosyasını aç.
3. Editörde `F5` (ya da sağ üstteki ▶) ile oynat: oyun **ana menüyle** açılır (OYNA, KREDİLER, ÇIKIŞ). Doğrudan koşuyu denemek için menüde `F8` (kayıtsız hızlı koşu) ya da editörde `levels/run.tscn` açıp `F6` ("Geçerli sahneyi çalıştır"). (Oyunun içindeki `F5` başka işe yarar, aşağıya bak.)

## Kontroller (şimdilik)

| Tuş | İşlev |
|---|---|
| A / D veya ← / → | Koş |
| Space | Zıpla (W artık zıplatmaz: nişan yönü için ayrıldı). **S/↓ basılıyken Space**, tek yönlü platformun üstündeyken: platformdan aşağı süzül (katı zeminde normal zıplar) |
| Shift | Dash |
| K | Parry |
| J | **Birinci silah** (yakın dövüş: kılıç ya da yumruk; basılı tutunca kombo sürer) |
| I | **İkinci silah** (başlangıçta Yumruk). Sapan oyunda kapalı: kodu duruyor (`WeaponDB.sling_enabled`), kullanılmıyor |
| F3 | Debug paneli (parry penceresi, dash hızı vb. canlı ayar) |
| R | Yalnız eski test arenasında yeniden başlatır. Koşuda R yok: Esc menüsünde YENİDEN BAŞLA (onaylı), ölünce `M` ana menü |
| F4 | **Deneme modu (god)**: can düşmez, dash ve parry bekleme yok. Tekrar basınca kapanır, ölüp yeniden başlasan da açık kalır |
| Tab | **Envanter ekranı**: karakter, slotlar, silahlar, çanta. Oyunu durdurur. Yön tuşları/WASD/fare ile gez; Enter/E/J ya da tıkla: tak, çıkar, ye; **silah kutusunda** Enter = elindeki sıradaki silaha geç. Esc kapatır |
| F5 | **Eşya menüsü (deneme)**: listeden eşya seçip envantere ekler. Enter/E/J ekle, T yalnız çantaya, G +50 altın, H canı doldur, B +1 bağışıklık kalbi, C hepsini sil, **Y yumruğu ver, U silahları bir seviye yükselt** |
| F (ya da F6) | Geliştirici kısayolu: odadaki tüm düşmanlar ölür, kalan dalgalar iptal olur, oda hemen temizlenir (editörde F6 sahneyi çalıştırdığı için oyunda `F` daha rahat) |
| F7 | Geliştirici kısayolu: bir sonraki katın lobisine geç (kararma olmadan) |
| Esc | **Duraklatma menüsü**: devam, yeniden başla, ana menü, oyundan çık (koşuyu kaybettirenler ikinci basışta onaylanır) |
| M | Ölüm ekranında: ana menüye dön |

Altın uyarı = parry'lenebilir. Kırmızı uyarı = parry'lenemez, dash ile kaç.

## Durum

Aşama 0 ve 1 tamam: hareket, zıplama, dash (i-frame + şarj), 3'lü saldırı kombosu, parry (altın/kırmızı saldırı ayrımı, hitstop, ses), iki düşman tipi (Taurus, Sagitta) ve test arenası.
Ek olarak: vuruş flaşı + kıvılcım, yumuşak ekran sarsıntısı/kamera tepmesi, hasar/parry ekran flaşı, üst platformlara çıkabilen düşmanlar ve sprite/animasyon altyapısı.
Dinamik kamera (oyuncuyu yumuşak takip, baktığı yöne önden bakış, hafif zoom-in; dash'te açılır, kombo uzadıkça yaklaşır), fontlu hasar sayıları, 1 sn'lik kombo barı (COMBO yazısı + vuruş/parry/hasar sayaçları) ve ekranı kaplayan parry dalgası + yeni parry sesi.
Oyun artık **oda sistemiyle** açılıyor (`levels/run.tscn`): odalar sağa doğru dizilir; düşmanlar ışık sütunuyla dalga dalga doğar, hepsi ölünce kapı açılır, sağa geçince kapı arkandan kapanır. Her odanın yerleşimi (platformlar) ve dalgaları tohuma bağlıdır; her 4 katta renk teması değişir. Düşmanlar tek sürü olarak çıkmaz: doğma noktaları oda boyunca yayılır (birbirinden ≥ 170 px, yetmezse zemine yayılmış yedek noktalar), oyuncunun iki yanından gelir, oyuncunun dibinde doğmaz ve 0.22 sn arayla sırayla belirir (`Room._pick_spawn_points`, test `doga_dagilimi`). Ölünce özet ekranı çıkar (M ile ana menü). Eski test arenası `levels/test_arena.tscn` olarak duruyor.
Gövdeler katı: dash düşmanın içinden geçmez (çarpıp durur), birbirinizin başına düşerseniz yana kayarsınız. Kamera yukarı/aşağı da çok az oynar (zıplarken yükselir, düşerken aşağı bakar, sert inişte çöker).
Vuruş sersemletmesi: kombo yediği sırada düşman saldıramaz (hazırlığı iptal olur). Altın (parry'lenebilir) saldırılar seyrek, kırmızılar (kaçılacak) çoğunlukta; altın saldırıda sarı elmas, kırmızıda sadece kırmızı parıltı var.
**Scorpius** (3. düşman): mesafe oyunu oynar: fazla yakınsan geri takla atar, rapier menzilinde çok kısa bir altın uyarıyla ışık hızında dürtüp hemen geri çekilir. Bazen sahte dürtüş yapar: erken parry'lersen arkana ışınlanıp sırtından vurur, sakin kalırsan boşa gider. Gerçek dürtüşü tam zamanında parry'lersen 1.5 sn sersemler (tek güvenli hasar fırsatı). 3. odanın 2. dalgasından itibaren dalgalara karışır.
**Eşya sistemi** (Aşama 3'ün büyük kısmı): slotlar (ayak 1, charm 3, kafa 2, cep 1, bilek 1, zırh 1) + 24 hücrelik çanta + envanter ekranı (`I`) ve deneme için `F5` eşya menüsü. 10 donanım (Ayna Tabanlı Çizmeler, Hafif Tüy Botlar, Engerek Dişi Kolyesi, Yıldız Tozu Broşu, Vampir Yadigarı, Antika Muhafız Kaskı, Gözcü Bandı, Çatlak El Aynası, Satürn'ün Kum Saati, Hırsızın Zinciri) ve 3 yemek (Kule Ekmeği, Fırınlanmış Tatlı Patates, Kozmik Yıldız Çorbası). Fazla iyileşme mavi **bağışıklık kalbi** olur (bağışıklık kalbi varken yemek yenmez). Düşmanlar altın düşürür (sayaç HUD'da; harcama yeri mağaza). **Refleks** statı parry penceresini ölçekler. Satürn'ün Kum Saati: iki saldırıyı birlikte parry'lersen zaman 1.5 sn durur.
**Ana menü ve kayıt** (`ui/menu/`): başlık ekranı (OYNA / KREDİLER / ÇIKIŞ), 3 kayıt slotu (ad, zorluk, kaldığın yer, süre, rekorlar), yeni oyun sihirbazı (ad yaz + zorluk seç: EASY / NORMAL / DIFFICULT / IMMORTAL), kayıt menüsü (NORMAL ve SINIRSIZ kip için DEVAM / BAŞLA / YENİ KOŞU, zorluk değiştirme, kaydı silme), krediler ve oyun içi duraklatma menüsü. Klavye, fare ve kumandayla gezilir. Koşu her odaya girerken kendiliğinden kaydedilir (kayıt `user://saves/` altında, bozulursa yedeğe düşer). Zorluk düşman canını, hasarını, hızını, saldırı sıklığını ve **zekâsını** (sabır, ceza, önden hedefleme, kaçış, aldatma) ayarlar; tur ilerledikçe düşmanlar sınırsız ama yavaş güçlenir. Arka plan ve logo kodla çizilir; çizimlerin (`ui_menu_bg_far`, `ui_logo`...) `assets/` altına konunca otomatik onların yerine geçer (`art/art.gd`).
**Katlar** (`game/floor_plan.gd`, `levels/run.gd`): normal koşu **12 kat**tır (12 fener, aşağıya bak); her kat **6 oda**: 1. oda **lobi** (düşman yok, tüccarın **dükkânı**: tezgâha yaklaşıp `E`, altınla eşya ve yemek al), 2-5. odalar savaş, 6. oda **Gölge** (Umbra) odası. Gölge yenilince sağdaki **kat geçidi** açılır; içine yürüyünce ekran kararır, "KAT n" kartı çıkar, yeni katın lobisi kurulur. 12. katın Gölge'sini yenmek koşuyu hemen bitirmez: **ZİRVE** anı koridoru ve **SON FENER** gelir; son fener yanınca koşu **zaferle** biter (kayıtta ZAFER sayısı tutulur). Düşman gücü katlar boyunca sürekli artar (`progress`: kat başına 4 savaş odası; `FloorPlan.tier_of(kat)` ile 18 basamaklı güç ölçeğine oturur); dükkân rafı kat ilerledikçe pahalanır ve Nadir eşya sıklaşır, ama **Efsanevi/Lanetli eşya dükkâna hiç düşmez** (en değerli eşyalar Gölge ödülünden gelir; `items/shop_stock.gd`). Eski (sürümsüz) kayıtlar yeni yapıya aynı ilerlemeyle aktarılır. Eski "tek sonsuz şerit" davranışı yalnız testlerde (`floors_enabled = false`) kalıyor; asıl sonsuz kip ayrı bir mod olarak gelecek.
**Öğretici (kat 1)** (`game/tutorial.gd`, `levels/tutorial_guide.gd`, `ui/tutorial_hint.gd`): kat 1 oyunu öğretir. Lobide ekranın üstündeki panel tuş ikonlarıyla sırayla gösterir: **A/D koş → W/Space zıpla → Shift dash → J saldır (3 kez) → sağdaki kapıya ilerle** (sırası gelmeden yaptığın beceri atlanır). Savaş odaları elle yazılmıştır: düşmanlar **tek tek** gelir (ilk ikili yalnız 5. odada), yavaştır (hız düşük, uyarı ve toparlanma uzun) ve ilk derslerde **yalnız altın** saldırı yapar: oda 2 = Taurus ile parry, oda 3 = altın mermi (Sagitta) → **kırmızı** saldırı (dash dersi) → karışık, oda 4-5 = karışık ve ilk ikili. Altın uyarı çıkınca "K = PARRY" ipucu, kaçırınca "tekrar dene", parry sonrası "J = VUR", kırmızı uyarıda "SHIFT = DASH" (3 kez gösterilir ya da dash ile savuşturunca biter). Hepsi yapılınca (ya da kat 1 bitince) profile işlenir (`tutorial_done`) ve ipuçları bir daha çıkmaz; kat 1'in tek tek/yavaş akışı her koşuda kalır. Yeni profil açarak öğreticiyi yeniden görebilirsin.

**Gölge (Umbra) patronu** (`actors/enemies/umbra.gd`, `game/umbra_kit.gd`, `ui/boss_bar.gd`): her katın 6. odasında Umbra'yla dövüşülür. Umbra **her katta bir yeni yetenek** kazanır (öncekileri de korur); kat ilerledikçe canı ve hızı artar, hamle arası beklemesi kısalır, kırmızı (parry'lenemez) saldırı payı büyür. Ekranın üstünde **boss can barı** durur (adı, o katın yeni yeteneği, 18. katta yarı can çentiği); dövüş başında yeni yetenek duyurulur. Altın uyarı = parry'le, kırmızı uyarı = dash ile kaç (her hamle bu kurala uyar).

| Kat | Yeni yetenek | Kat | Yeni yetenek |
|---|---|---|---|
| 1 | **Bıçak** (yakın dövüş) | 10 | **Üçlü kombo** (sonuncusu kırmızı) |
| 2 | **Fırlatma** (altın bıçağı parry'lersen geri döner) | 11 | **Sürü** (çok minyon) |
| 3 | **Duvar tırmanışı** (tepeden atlar) | 12 | **Dönen bıçaklar** |
| 4 | **Minyon çağırma** | 13 | **Gizlenme** (neredeyse görünmez) |
| 5 | **Gölge adımı** (arkandan çıkar) | 14 | **Duvardan atış** (tepeden üç bıçak) |
| 6 | **Üçlü fırlatma** (yelpaze) | 15 | **İkinci nefes** (canı bitince bir kez kalkar) |
| 7 | **Yer darbesi** (şok dalgaları) | 16 | **Gölge klonu** (biri altın, biri kırmızı vurur) |
| 8 | **Zırh** (hazırlıkta yalnız parry bozar) | 17 | **Karşı duruş** (vurursan karşılık verir) |
| 9 | **Bıçak yağmuru** | 18 | **Gerçek dövüş** (hepsi bir arada, yarı canda 2. evre) |

Ayrıntılar: arka arkaya 3 sersemletme alırsa 1.5 sn zırhlanır (sonsuz sersemletme yok); parry'yi ıskalarsan hemen cezalandırır; seçmeyip bıraktığın eşyaların sayısal etkilerini (can, hasar, hız) kendine alır; kamera Gölge uzaktayken (örn. karşı duvarda asılıyken) açılıp ikinizi birden gösterir (`ShakeCamera` patron çerçevesi).

**Gölge KAÇIŞ hamlesi** (`Umbra.escape`, tüm katlarda): Gölge'ye tek kombo inerse (art arda 3 vuruş, vuruşlar arası en çok 1 sn; zırhlıyken ya da sersemlemeden alınan vuruşlar da sayılır) ya da parry sersemliği bitince anında oyuncudan 220-400 px uzağa ışınlanır ve uzaktan bıçak (üçlü fırlatma açıksa yelpaze) atar; dibine girip spamlamak işe yaramaz. Tekil/ikili ya da kopuk vuruşlar sayılmaz, parry sersemliği sırasındaki vuruşlar ve zaman durması da sayılmaz, taahhütlü hamle (tırmanış, yer darbesi) kesilmez. 2 sn bekleme. Ayrıca oyuncu 360 px'ten uzaktaysa (1. katta bile) yürümek yerine bıçak fırlatır. Testler: `umbra_kacis`, `umbra_kombo_kacis`. Son katın Gölge'si ölürken oyun 1,6 sn yavaş çekimde akar (`Hitstop.slowmo`; testlerde/başsız çalışmada kapalı).

**Gölge ödülü: 2 eşyadan 1** (`game/reward_choice.gd`, `levels/reward_stand.gd`, `ui/reward_menu.gd`): 18. kat dışında Gölge yenilince odanın ortasında **iki sunak** yükselir, her birinin üstünde bir eşya süzülür. Yaklaşıp `E` → ödül menüsü (oyun durur): ←/→ ya da A/D gezin, `Enter`/`E`/`J` ya da seçiliye ikinci tıklama **alır**, `Esc` kapatır (sonra yine seçebilirsin). **Seçmediğin eşya Gölge'nin olur** ve sonraki katlarda sana karşı kullanılır (menü "bunu alırsan Gölge şunu alır" bedelini gösterir; "Sadece Oyuncu" eşyalar Gölge'ye gitmez, yok olur). **Kat geçidi seçim yapılana kadar kapalı** kalır; seçince açılır ve koşu bir sonraki katın lobisinden kaydedilir. Eşyalar, sahip olduğun ve Gölge'nin elindekiler dışından, aynı koşu tohumuyla hep aynı çift olarak gelir; Efsanevi eşya kat ilerledikçe sıklaşır (1. katta ağırlık 0,4 → 9. katta tam; `ItemDB.roll_pair`). Son katta (18) ödül yoktur, zafer vardır. Sunakların ve Gölge elinin çizimleri `altar_rise/idle/take/dim` ve `fx_umbra_grab` adlarıyla `assets/` altına konunca kendiliğinden kullanılır. Ekran görüntüsü: `res://tools/screenshots_reward.tscn`.

**Silahlar** (`items/weapon_db.gd`, `items/weapon_loadout.gd`, `combat/aiming.gd`, `combat/sling_stone.gd`, `ui/weapon_bar.gd`): Cuphead gibi birden çok saldırı türü. İki silah slotu vardır: **J** (birinci) ve **I** (ikinci); ekranın altında ortada iki **silah kartı** (tuş, ad, seviye, sapanın beklemesi) durur. Koşu **KILIÇ** (J) ve **SAPAN** (I) ile başlar; **YUMRUK** dükkândan alınır. Silahı istediğin slota envanter ekranından (`Tab`) takarsın (iki yakın silahı birlikte de taşıyabilirsin). Her silahın **5 seviyesi** vardır; seviye **dükkândan** satın alınır (her silah için raf teklifi: yükseltme ya da henüz yoksa yeni silah; kat başına silah başına tek yükseltme, fiyat kat zammıyla artar) ve her seviye kendi tam değerlerini taşır (tablo `WeaponDB.DATA`).

| Silah | Tür | Özellik |
|---|---|---|
| **KILIÇ** | yakın | Dengeli üçlü kombo, son vuruş ağır ve geniş. Seviyeler: hasar, menzil +%20, hız +%15, vuruş alanı + geri itme |
| **YUMRUK** | yakın | Çok hızlı **dörtlü** kombo, kısa menzil, son vuruş sert (öne atılır). Aynı yükseltme çizgisi |
| **SAPAN** | menzilli | Baktığın yöne (sağ/sol, **yukarı**, **çapraz**) taş fırlatır; taş parry'lenmez, duvara çarpınca durur, zaman durunca (Satürn'ün Kum Saati) bile uçar. Seviyeler: daha sık, 2 hasar, **delici** (iki düşmana vurur), **çift taş** |

**Süperteknolojik Nişangâh** (kafa, Nadir): sapan taşları menzildeki en yakın düşmana kendiliğinden yönelir (hareketini de hesaba katarak); yukarı/aşağı tuşuna basarsan nişanı sen yönetirsin. **Gölge** bu eşyayı alırsa fırlattığı bıçaklar sana doğru hafifçe yön değiştirir. Silahlar koşu kaydına işlenir (kaldığın yerden devam edince aynı silahlar, seviyeler ve slotlar gelir).

**Sınırsız kip** (`levels/endless.gd`): tek geniş arena (3000 px, 7 platform), bitmeyen dalgalar. Düşman sayısı `2.5 + 1.2 * dalga^0.8` (1. dalga 3, 10. dalga 10, 100. dalga 50) ve güçleri `EnemyScaling` ile büyür; ekranda aynı anda en çok 4..10 düşman olur (dalga parçalara bölünür). Scorpius 4. dalgada gelir, dalganın en çok %40'ı olur. 5/10/25/50/75/100. dalgalar bitince ortada dükkân açılır; hazır olunca arenanın sağ ucundaki ışık sütununa yürüyerek sonraki dalga başlar. Her 3. dalgada 1 can yenilenir. Koşu her dalga başında kaydedilir (menüden DEVAM), rekor "en iyi dalga" olarak tutulur. Testler (`sinirsiz_matematik`, `sinirsiz_akis`) Godot 4.4.1 başsız modda koşuldu, geçiyor.

**Duvar sekmesi:** yalnız Reçineli Eldivenler (`resin_gloves`) takılıyken. Havada duvara doğru basılı tutarsan yavaş kayarsın; Space ile duvardan karşı yöne sekersin (kısa süre yatay girdi kilitli). Animasyonlar `sidera_wall_slide`, `sidera_wall_jump`. Testi `duvar_sekmesi`; **henüz çalıştırılmadı** (Godot yok).

Sıradaki: plan belgesi, sprite bağlama denetimi, son doğrulama.

**Yazı tipi**: oyun **Fraunces** (SIL OFL) kullanıyor: Times'ın klasik "Roman" serif iskeleti ama yumuşak/tombul, biraz çizgi film afişi gibi. Türkçe harflerin tamamı var (Ğ ğ Ş ş İ fontun kendi parçalarından eklendi). Tek yerden okunur: `ui/game_font.gd` `PATH` + proje ayarı `gui/theme/custom_font`; ayrıntı ve değiştirme adımları `assets/fonts/README.md`. Eski AGENTORANGE projeden çıkarıldı (lisansı belirsizdi; artık depoyu bu açıdan herkese açmak engel değil).

## Sprite eklemek

Çizimi `assets/` altında **herhangi bir klasöre** koymak yeterli, kod değişmez; **dosya adı** önemlidir (`sidera_walk.png`, `taurus_lunge.png`, `item_viper_fang.png`, `ui_logo.png`...). Tam liste (ad, boyut, kare sayısı, süre, ne zaman oynar) `art/art_manifest.gd` içindedir; doküman halini `tools/export_art_list.tscn` üretir. Kurallar: [`docs/SPRITES.md`](docs/SPRITES.md)

**Çizim kancaları** (hepsi çizim yokken görünümü değiştirmez): efektler `fx/art_fx.gd` (`ArtFx.play(parent, "fx_...", pos, {scale, flip, rot, life, follow, offset, z})`, çizim yoksa null) ve `fx/art_fx_director.gd` (parry parlaması/bölgesi, düşman ölümü, iyileşme, eşya alma, bağışıklık, zaman durdurma, kılıç izi) ile; dokunmatik yerler: düşman uyarısı/sersem/zehir (`EnemyBase._draw`), mermi/terazi küresi/su (`combat/`), doğuş işareti, Scorpius, toz (`DustFx` `art_file`), duvar tozu/tekmesi, para (`coin_*`, `fx_coin_sparkle`), kapı, tezgâh standı/fiyat etiketi. HUD: kalp/dash (`ui/hud_art.gd`; kırılma/dolma animasyonları), jeton, ritim çubuğu, zaman çubuğu, oda bandı, İLERLE oku, kat kartı, ölüm/özet/perde, duyuru bandı. Menüler: envanter (panel, başlık, hücre, imleç, slot silüeti, nadirlik çerçevesi, aura), dükkân (panel, başlık, SATILDI), ödül (başlık, Gölge kutusu, Umbra ikonu). Karakter animasyonları: Sidera `double_jump/land/eat/interact/appear/ascend` (`Player.play_oneshot`), tüccar `talk/buy/deny/greet`, NPC `npc_<id>_talk`. **Henüz kancasız** (yerleşim kararı ya da başka işi gerektiriyor): `ui_shop_card(_focus)`, `ui_reward_card(_focus)` (kartlı yerleşim yok), düşman `spawn` animasyonu, `ui_icon` (proje ayarından verilir). Testi `cizim_kancalari`; **henüz çalıştırılmadı**.

## Geliştirici notları

Otomatik testler (Godot kurulu olmadan editör açmaya gerek yok):

```
godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
# sadece belirli testler (isim kalıplarını virgülle ayır):
godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn -- hitstop,animasyon
```

Ekran görüntüsü alma (sanal ekranla):

```
xvfb-run -a -s "-screen 0 1280x720x24" env LIBGL_ALWAYS_SOFTWARE=1 \
  godot --path . --rendering-driver opengl3 --fixed-fps 60 res://tools/screenshots.tscn -- /cikti/klasoru
# oda sistemi için: res://tools/screenshots_run.tscn
# envanter ekranı, F5 menüsü ve duraklatma menüsü için: res://tools/screenshots_menus.tscn
# ana menü ekranları için: res://tools/screenshots_main_menu.tscn
# katlar, dükkân, Gölge odası, kat geçidi, zafer için: res://tools/screenshots_floors.tscn
# öğretici ipucu paneli (lobi adımları, parry, kırmızı uyarı) için: res://tools/screenshots_tutorial.tscn
# Gölge dövüşü (can barı, uyarılar, duvar tırmanışı, yer darbesi, klon, 2. evre) için: res://tools/screenshots_umbra.tscn (~4 dk; 2. argüman bölüm süzer: kat1, kat7...)
# Gölge ödülü (sunaklar yükselirken/hazır, ödül menüsü, çanta dolu, seçim sonrası) için: res://tools/screenshots_reward.tscn (~2 dk; 2. argüman = kat)
```

Gerçek tuş girdileriyle uçtan uca duman testi (menü -> yeni kayıt -> oyun -> duraklatma -> ana menü -> devam; ekransız çalışır, betik hatalarını yakalar):

```
godot --headless --fixed-fps 60 --path . res://tools/e2e_flow.tscn
```

Tam koşu botu (18 katı da geçer: odaları atlar, ödülü alır, kat geçidinden iner, son katta zafer ekranını bekler; takılırsa `TAKILDI` yazar):

```
godot --headless --fixed-fps 60 --path . res://tools/playthrough.tscn
```

Dayanıklılık botu (GERÇEK dövüş: ölümsüz oyuncu her odada vurur/parry/dash yapar; patron odalarında 25 sn; `SCRIPT ERROR` satırı yoksa temiz):

```
godot --headless --fixed-fps 60 --path . res://tools/soak.tscn -- <tohum> <kat_baslangic> <kat_bitis> 2>&1 | grep "SCRIPT ERROR"
```

Betik derleme kontrolü (tüm `.gd` dosyalarını yükler, hata varsa listeler):

```
godot --headless --path . res://tools/check_scripts.tscn
```

Yeni `class_name` eklediysen önce `godot --headless --path . --import` çalıştır.

Geçici ses efektleri `tools/make_sfx.py` ile üretilir.

Kamera ayarları `fx/shake_camera.gd` dosyasının en üstündeki `@export` değişkenlerinde (zoom `base_zoom`, takip hızı `follow_speed`, öne bakış `look_ahead` vb.). Kombo süresi oyuncunun `combo_window` değeridir (`actors/player/player.gd`, varsayılan 1 sn).

## Hikâye altyapısı (testler Godot'ta henüz koşulmadı)
- `game/story.gd`: kayıtlı hikâye bayrakları (`SaveSlot.story`), koşul dili (`a,!b`, `a|b`).
- `game/dialogue.gd`: konuşma düğümleri (metin, seçenek, `set`, `if`); `ui/dialogue_menu.gd`: konuşma kutusu (E/Enter/Boşluk/J ilerler, Yukarı/Aşağı seçer, Esc kapatır).
- `levels/npc.gd` + `game/npc_talk.gd`: konuşulabilen karakterler; lobide Fener Bekçisi Mira. Çizim adı `npc_<id>_idle`. Hikâyenin tamamı (kural, karakterler, kat kat ipuçları, üç son) `HIKAYE.md`'de.

## Ara oda, sandıklar, hikâye (testler Godot'ta henüz koşulmadı)
- (Etiketli "ARA ODA" kapısı artık kapalı; karakterleri lobide durur, aşağıya bak.) Eski tasarım: lobide "ARA ODA" kapısı (`SideDoor`, E ile girilir). Kararma altında dünyanın solundaki `SideRoom`'a geçilir: perdeye göre bir karakter (Tellal / Eskici / Terazi Yaşlısı / Su Taşıyıcı / Umbra), çıkış kapısı. Düşman ve sandık yok.
- `Chest`: türler gold / item / heal / rich; para saçar (`Coin.drop`), eşya verir. Açılanlar `Chest.opened_ids`'te, koşuyla birlikte kaydedilir. Sandıklar savaş odalarına serpiştirilir (oda başına %65 bir, %25 ek ikinci; lobide %50). Ara odada sandık yok, yalnız karakter.
- `NpcTalk`: Mira her kat farklı anlatır (12 parça) ve perdeye göre cevap veren konular sunar; kat 1'de her yeni ölümden sonra ölüm sayısına göre bir selam verir (`NpcTalk.death_greeting`, sayaç `SaveSlot.records["deaths"]`, bayrak `mira_deaths_seen`). Lobi karakterlerinin her kat için konuşması ve altın hediyeleri (`gold` + `gold_flag`) vardır.
- Testler: `hikaye_metni`, `ara_oda`, `ara_oda_gecis`.

## Demo / deneme tuşları
- **F8**: yaratık çağırma menüsü (11 yaratık, Enter ile önüne çağırır, menü açık kalır). **F** (ya da K / F6): odadaki herkesi öldür, kalan dalgaları iptal et ve odayı temizle. F5: eşya menüsü, F7: sonraki kat.
- Yengeç/Koç önden-arkadan ayrımı artık saldıranın konumuna bakar (dibine girince hitbox arkaya taşsa da önden sayılır).

## Bulmaca odaları (testler Godot'ta henüz koşulmadı)
- Kat 1 hariç Hangi odanın bulmaca olduğu `game/story_floors.gd`'te statik yazılı (0-2 bulmaca/kat; kat 1 öğretici) (sıra 2) **düşmansız bir bulmaca odasıdır**: lobi, savaş, **bulmaca**, savaş, savaş, Gölge. Kapı bulmaca çözülünce açılır. Tür kata göre seçilir (`PuzzleLogic.kinds_for`), tohuma bağlı sabittir (`RunController.puzzle_kind_of`). 180 sn takılırsan kilit gevşer (ödül ve kırıntı yok).
- Türler: **parry** (kule altın mermi atar, parry'le, mermi kuleye döner ve kristali yakar), **stars** (gösterilen yıldız sırasını kılıçla tekrarla), **simon / yıldız yankısı** (sıra tek tek büyür), **balance** (iki kule, iki kristal aynı anda yanık), **parkur** (platformlardaki basınç plakalarına süre dolmadan bas; kat 9+ yedi plaka, `bulmaca_parkur_kule` yerleşimi ve plakalar SIRAYLA 1-2-3... basılır), **mix** (parry + yıldız sırası birlikte), **lights / ışık zinciri** (vurduğun yıldız ve iki komşusu döner; her düzen çözülebilir üretilir; hepsini yak), **sum / toplam** (yıldızlardaki sayılardan yakılanların toplamı HEDEF sayıya eşit olmalı; aşarsan hepsi söner), **rhythm / ritim** (yıldızlardan biri sırayla parlar ve hızla yer değiştirir; yalnız parlayana vurunca yanar, yanmayana vurursan hepsi söner; kat 4 ve 10'da).
- Çözünce kilitli ödül sandığı açılır ve ilk kez çözülen katta **Yıldız Kırıntısı** kazanılır (`Story` bayrağı `shard_f<kat>`, sayaç `shards`; Mira sorulunca sayıyı söyler).
- Yerleşimler: `bulmaca_duz` (2000 px düz), `bulmaca_parkur` (2600 px, 6 platform), `bulmaca_parkur_kule` (2900 px, 7 platform, 3'ü çöken, kat 9+). Savaş havuzunda yoktur. Test: `bulmaca`.
- **Zorluk (v2):** tüm bulmacalar sıkılaştı (daha çok yıldız/vuruş, daha hızlı mermi, daha kısa pencere; parry kat 3'ten itibaren iki şeritten; simon kat 3'ten itibaren ters sıra; ışık zinciri ve toplam daha büyük). Sayılar `PuzzleLogic.spec_for`'da.
- **Parkur artık yerden yapılamaz:** yalnız ilk platforma yerden çıkılır (≤215 px); diğerleri çift zıplama/dash ister. Saat işlerken yere değersen plakalar söner ("DÜŞTÜN"), yerde kırmızı uyarı şeridi vardır. Sürenin dolması da sıfırlar. `RoomLayouts`: platformun 4. elemanı `"c"` = çöken platform, `hop_gap` = en büyük yatay atlama; `problems()` artık BFS ile erişilebilirlik denetler.

## Hikâye zenginleştirme (testler Godot'ta henüz koşulmadı)
- **Gölge'nin kat sonu sözleri:** her Gölge yenilgisinden sonra (kat 1-11) kısa bir konuşma açılır (tam iki satır) (`NpcTalk.umbra_after`). `RunController.story_enabled = false` ile kapatılır (testler kapatır).
- **Üç son** (`NpcTalk.ending_dialogue`, son kat Gölge'sinden sonra, zafer ekranından önce): "Seni yendim" (`ending=yen`), "Seni de götürüyorum" (`ending=tutulma`) ve 11 Yıldız Kırıntısının hepsi toplandıysa seçimsiz gizli son (`ending=birlikte`). Normal akışta bu seçim ZİRVE'deki Umbra konuşmasında yapılır (`Finale`); `ending_dialogue` yedek yoldur. Bayraklar `Story`'de, kayıt dosyasında kalır. Konuşmanın ardından **kapanış kartları** oynar (`RunOverlay.EPILOGUES`: sona göre 5 kart, yıldızlı gökyüzü ve 12 fener sırayla yanar; `E` kartı geçer; son kart açılıştaki "Beni duyabiliyor musun?" sorusuna cevap verir), sonra "SON: BİRLİKTE / YALNIZ IŞIK / TUTULMA" başlıklı zafer özeti (yıldız kırıntısı satırıyla) gelir. Ekran görüntüsü: `res://tools/screenshots_ending.tscn`.
- **Mira ikinci sayfa:** "Düşmanlar hakkında?" (her perde için oynanış ipucu), "Bulmaca odaları?" (her türün nasıl çözüldüğü), "Yıldız kırıntıları" (sayıyı söyler).
- Test: `hikaye_son`.

## Açılış, final sahnesi ve hikâye kitabı
- **`HIKAYE.md`**: hikâyenin kitabı (kural "çıkan bir şey bırakır", karakterler, o gece ne oldu, kat kat ipuçları, giriş/final sahnesi, üç son, mekanik-hikâye eşleşmeleri, yazım kuralları). Metin değiştirirken önce oraya bak.
- **Sahne oynatıcı** (`ui/story_scene.gd` `StoryScene`, resimler `ui/story_art.gd` `StoryArt`, metinler `game/story_scripts.gd` `StoryScripts`): Undertale tarzı kısa sahne; siyah zemin, üstte kodla çizilmiş küçük resim (alev, 12 fener, yağmurlu kapı, kapanan kapı ve küçük el, tutulma), altta daktilo gibi yazılan satırlar. Herhangi bir tuş/sol tık ilerletir, Esc sahneyi geçer. Beat biçimi: `{"art","args","lines":[yazı | {"t","c","wait"}],"auto"}`. Yeni resim eklemek: `StoryArt.draw` içine bir dal + `KNOWN` listesine ad. Ekran görüntüsü: `res://tools/screenshots_story.tscn`. Testi `hikaye_sahne`.
- **Açılış** (`ui/menu/intro_screen.gd`, 7 beat): yeni profilde (bayrak `intro_seen` yoksa) menüden oyuna geçerken bir kez oynar; bitince ya da Esc ile geçilince bayrak yazılır, kayıt tutulur ve koşu başlar. Devam edilen koşuda, sınırsız kipte ve kayıtsız F8 koşusunda yoktur (`SceneRouter.needs_intro`); testler `SceneRouter.intro_enabled = false` yapar.
- **Final sahnesi** (`RunController._play_final_cut`): hikâye kipinde 12. katın Gölge odasına girince oyun durur, `StoryScripts.final_boss` oynar (ilk görüşte 3 beat, sonrakilerde tek satır; bayrak `cut_final_seen`), bitince savaş başlar. Gölge ikinci evreye geçerken (`EventBus.boss_phase`) ekranda "BENİ DE GÖTÜR." belirir. Testlerde `story_enabled` kapalı olduğundan sahne çıkmaz; açık olanlar `_skip_final_cut` ile geçer.
- **Ölüm fısıltısı** (`RunOverlay.whisper`, `NpcTalk.death_whisper`): hikâye kipinde ölüm ekranının altında, ölüm sayısına göre dönen tek satır.


## Undertale tarzı etkileşim
- `Prop` (levels/prop.gd): odalarda E ile bakılan esprili eşyalar, `TEXTS` sözlüğünden satır.
- Q = iptal (konuşmada yazıyı bitirir / `"cancel": true` seçeneğini seçer), E = onay.
- `StoryFloors.SLIME_FLOORS` lobilerinde slime: "Dokunmak ister misin?" -> +10 DOPAMİN (`Story` bayrağı `dopamin`).
- Etiketsiz kapılar (`StoryFloors.SECRETS`): savaş odasında yazısız kapı, oda temizlenince girilir. `key` = parkur (fırlatıcı) sonunda anahtar, alınmadan odanın kapısı açılmaz; `treasure` = iki sandıklı oda. Kat 9+ anahtar parkurunda 3 platform çöker (`CrumblePlatform`: 0,55 sn üstünde durursan düşer, 2,6 sn sonra geri gelir). İp sallanması henüz yok.
- **Su baskını kulesi** (`FloodEvent`, `FloodTower`, `TowerBack`, `TowerLights`; `StoryFloors.FLOOD_FLOORS` = kat 4 sonu): Gölge ödülü/fener bitince tavan açılır, oda ~3700 px yükselen bir **dikey kuleye** dönüşür (Doodle Jump tarzı: 34 basamak, 8 basamakta bir geniş dinlenme platformu, 6 basamakta bir yaylı fırlatıcı; plan tohumdan deterministik, `FloodTower.problems` doğrular). Su sabit hızda değil **lastik bantla** yükselir (oyuncu gerideyse biraz hızlanır, 46-82 px/sn) ve tepenin altında durur; suda 1,4 sn'de bir 1 can. Tepede kenarda **çukur** ("KAT 5 ATLA") var: içine düşünce kat 5'e geçilir, oyuncu lobinin tavanındaki delikten (`CeilingHole`) **Slime'ın üstüne** düşer, zıplar ve konar (`RunController._begin_slime_drop`; düşüş sırasında oyuncu donuk, tavan açık, kamera yukarı genişler). Dört dönüm noktasında (`milestone` sinyali) `StoryFloors.FLOOD_LINES` satırları çıkar. Kule görünümü: fırtınalı gökyüzü + tutulma diski, tuğla şaft, kenar sütunlarında meşaleler. Ekran görüntüleri için `tools/screenshots_tower.tscn`. Testler: `kule`, `ara_kapi_zemin`.
- **Ara kapı çıkışı**: bulmaca odasındaki ara kapıdan (anahtar/hazine/konuşma odası) geri dönünce oyuncu kapının yanına, **kapının durduğu zemin yüksekliğine** konur (`RunController.door_exit_pos`); eski sabit y=600, engebeli (relief) zeminde oyuncuyu yerin altına gömüp yavaşça yüzeye çıkarıyordu.
- **Etkileşim hakemi** (`game/interact.gd`): Npc, Prop, Chest, SideDoor ve ShopStand `interactables` grubuna girer; birden çok alandaysan YALNIZ yatayda en yakın (ve `can_interact()` olan) çalışır ve "E" ipucunu o gösterir. Açılmış sandık sırayı çalmaz. Yeni etkileşimli nesne eklerken: gruba gir, `in_range` ve `can_interact()` sun, E işleyicisine `Interact.is_best(self)` ekle.
- **Lobi** 2100 px (dükkân x=1000). Soldan sağa: başlangıç, olay karakteri/slime (x=330), Mira (580), dükkân (1000), sandık (1230, %50), esprili eşyalar, ara oda kapısı (1890).
- **Esprili eşya** (`Prop`): lobide 2, kat 2+ savaş odalarında 1 (kat 1'de yok: öğretici bozulmasın), her savaş odasının sağ kapısına görünmez "bak" alanı (`Prop.attach`). Türün ilk bakışında +1 DOPAMİN. Her tür koddan çizilmiş siluet gösterir; `prop_<tür>` çizimi gelirse o kullanılır.
- **Olay çizelgesi** (`game/story_floors.gd`): kat 4 sonu su baskını (çukur geçidi) → kat 5 lobisi slime; kat 7 sonu altın yağmuru (`GoldRainEvent`); kat 9 sonu rüzgâr (`WindEvent`, çizgiler yönü önceden gösterir, esinti `Player.wind` ile iter, hasar yok); kat 10 sonu taş yağışı (`RockfallEvent`, zeminde kırmızı uyarı, altında kalırsan 1 can); kat 11 sonu ışıkların sönmesi (`BlackoutEvent`, yalnız çevren görünür, karanlıkta 3 antika para). Lobi olayları: kat 3 Kule Kemancısı (sessiz parça, 3 altın bahşiş); kat 6 Gezgin Ressam (10 altına portre = beyaz dikdörtgen, +1 can); kat 7 Kuru Balıkçı (çorba = 2 can); kat 8 Kapıcı (parola "Sidera", 8 altın); kat 9 Umbra'nın yazı-turası; kat 10 Bozuk Asansör anketi; kat 11 Umbra'nın doğum günü (pasta = tam can, konfeti); kat 12 Kule Sigortacısı (15 altına 3 can, poliçe geçersiz). Kat sonu olayları `StoryFloors.END_EVENTS` + `RunController.start_end_event()` ile; Gölge ödülü alınınca başlar. Kat adları (`FLOOR_TITLES`) kat kartında altyazı.
- **Efektler**: `AmbientFx` (her odada kata göre toz / kıvılcım / yağmur / kül; `THEMES`), `DustFx` (iniş, zıplama, dash tozu), `ConfettiFx` (konuşma düğümünde `fx: "confetti"`). Hepsi CPUParticles2D. Testi `yeni_olaylar`; **henüz çalıştırılmadı**.
- **Hikâye karakterleri lobide:** Tellal (kat 2-4) / Eskici (5-6) / Terazi Yaşlısı (7-8) / Su Taşıyıcı (9-10) / Umbra (12) (`NpcTalk.pocket_npc`) kat 2-12 lobisinde durur (`StoryFloors.has_pocket_npc`; kat 11'de olay karakteri zaten Umbra olduğundan ikincisi konmaz); olay veya slime varsa dükkânın sağında (x=shop_x+480). Kat 1 (öğretici) değişmedi.
- **Konuşma kapanırken** E basışı konuşmayı yeniden açmasın diye `GameMenu.close()` etkileşimi birkaç fizik karesi kilitler (`Interact.block()/blocked()`). Lobideki etiketli "ARA ODA" kapısı kapalı (`RunController.lobby_side_door`); gizli etiketsiz kapılar sürüyor.
- **Gizli konuşma odaları** (`StoryFloors.SECRETS` değeri `"talk:<npc>"`): kat 3 Nöbetçi Kedi (sev: +1 can, +10 dopamin), kat 8 Kira Faresi (5 öde, 12 kazan), kat 11 Kayıp Eşya Memuru. Karakterler `game/npc_extra.gd` içinde.
- **Konuşma düğümü anahtarları** (`DialogueMenu`): `gold`/`gold_flag`, `dopamin`/`dopamin_flag`/`dopamin_repeat`, `heal`/`heal_flag`, `sfx`, `set_before` (düğüme GİRİNCE bayrak; Esc ile erken çıkış ödülü tekrar kazandırmasın diye), seçenekte `cancel` (Q), `pay` + `fail`.
- Yeni testler: `etkilesim_hakemi`, `olay_cizelgesi`, `konusma_dugumleri`, `parkur_ogeleri`.

## 12 kat, 12 fener, ZİRVE, zindan odası görünümü (güncel)

- **Amaç fener yakmaktır.** Normal koşu **12 kat**tır (`FloorPlan.FLOOR_COUNT`). Her katın Gölge odasında bir **fener** (`levels/lantern_stand.gd`) bekler: Umbra yenilir, ödül sunakları seçilir, fener HAZIR olur ("E FENERİ YAK"), kısa bir tören sonunda yanar ve kat geçidi açılır. 12. feneri (SON FENER) oyunun sonunda, ZİRVE'de yakarsın. Alt ortada yanan fenerler HUD'da sıralanır.
- **Güç aşaması (tier):** düşman kadrosu, Umbra yetenekleri, dükkân/ödül değerleri ve zorluk eskiden 18 basamaklı ölçekteydi; 12 kat bu ölçeğe `FloorPlan.TIERS = [1,2,3,4,6,8,10,12,14,16,17,18]` ile oturur (ilk dört kat birebir, 12. kat = 18, Gerçek Dövüş). İçeriği kat numarasıyla değil aşamayla okuyan her yer `FloorPlan.tier_of(kat)` kullanır. Temalar: kat 1-3 mahzen, 4-6 arşiv, 7-9 dökümhane, 10-11 gözlemevi, 12 tutulma (`THEME_OF_FLOOR`). Yıldız Kırıntısı toplamı 11 (`NpcTalk.SHARD_TOTAL`; bulmaca katları 2-12).
- **ZİRVE** (`game/finale.gd`, `levels/side_room.gd` kind `finale`): son Gölge'den sonra Mira, Küçük El ve Umbra'nın durduğu anı koridoru; karar KAPI'sı ve üç son (yen / tutulma / birlikte). Son fener yanınca 5 kartlık kapanış ve zafer ekranı gelir (`RunOverlay.EPILOGUES`). Test: `zirve`, `fener`.
- **Oda görünümü** (`levels/room_decor.gd`): her oda bir zindan odası gibi çizilir; katmanlı arka plan (taş duvar, sütun, kemerli niş, pencere, flama, meşale, tema eşyaları: kütüphane rafları, ocaklar, gözlemevi çarkları), platformların altında taş yapı (≤140 px boşluk dolu blok, dar = sütunlu kaide, geniş = kemerli galeri) ve animasyonlu ışıklar. Lobi ve ZİRVE "ev" kipindedir (halı, mobilya, şömine; Undertale evleri gibi). Kapı/doğma noktaları temiz bırakılır, mobilya yalnız savaş odalarında. Bütün çizimler kod, `Art` ile gelen çizimler yine önceliklidir.
- **Oda düzenleri** (`levels/room_layouts.gd`): savaş havuzunda 10 düzen (düz, iki_kule, orta_kule, basamak, köprü, balkon, çift_balkon, sarnıç, uzun_geçit, iç_avlu); hepsi `oda_yerlesim` testiyle denetlenir. Platformlar havada durmaz, altlarında taş yapı vardır.
- **Bulmaca görünümü**: yıldızlar oyma **rün tabletleri** (taş kaide üstünde), kristaller demir yuvada, kuleler **gargoyl**, ipuçları duvara gömülü oyma levha. Hazine kapısı `levels/puzzle_gate.gd`: mühürlü taş kapı; bulmaca ilerledikçe (`PuzzleLogic.fraction()`) alın taşındaki 5 rün yuvası yanar, çözülünce kapak yukarı kayar ve içeride mum odası görünür (`puzzle_gate` çizimi eklenebilir).
- Ekran görüntüsü araçları: `tools/screenshots_puzzles.tscn` (bulmaca odaları), `tools/screenshots_layouts.tscn` (oda düzenleri; `RunController.dev_layouts` ile zorlanır).
- **Dinamik ışıklandırma** (`fx/ambient_light.gd`, `fx/flicker_light.gd`, `fx/light_fx.gd`): `Run` içinde tek bir `AmbientLight` (CanvasModulate) odanın temasına göre ortam rengini yumuşakça değiştirir (lobi sıcak, Gölge odası mor-karanlık). Gerçek `PointLight2D` ışıkları (`FlickerLight`): meşale/mum/ocak (titrer), oyuncu, fener standı (alev gücüne göre), bulmaca yıldız/kristalleri, mühürlü kapı, Umbra, dükkân, pencere hüzmesinin zemine düşen ışığı, parlayan mantar/kazan/süs sandık/altın yığını. Parry, vuruş ve patlamalarda kısa ışık çakması (`LightFx.flash`). HUD ayrı katman olduğundan karanlıktan etkilenmez.
- **Atmosfer efektleri**: meşale kıvılcımı + duman (`LightFx.embers/smoke`), yer ve orta yükseklik **sis** (`fx/fog_fx.gd`, tema renginde), animasyonlu pencere **ışık hüzmeleri** (içinde süzülen toz), tema başına süzülen ışıltılar (`AmbientFx`: mahzen toz, arşiv altın toz, dökümhane kor, gözlemevi yıldız tozu, tutulma mor kül, lobi ateş böceği).
- **Detay eşyalar** (`levels/decor_props.gd`): seramik vazo/küp/amfora, kafatası yığını, parlayan mantarlar, kazan, silah standı, süs sandık, altın yığını, tavandan zincir/fener/kafes; zeminde çakıl, su birikintisi, kemik, kırık çömlek, para. Kapı, sandık ve esprili eşyalar platform yapılarının (bacak/galeri) önüne yerleştirilmez (`Room.under_platform`). Ekran görüntüsü: `tools/screenshots_zirve.tscn`.

## Burç fenerleri ve final
- Her katın sonunda o katın **burç feneri** yanar (kat 1 Yay, 2 Boğa, 3 Koç, 4 İkizler, 5 Yengeç, 6 Aslan, 7 Başak, 8 Terazi, 9 Akrep, 10 Oğlak, 11 Kova, 12 Balık; `EnemyRoster.LIT_ORDER`).
- Feneri yanan burç sonraki katlarda dalgalara hep karışır ve her iki katta bir çoğalır (`EnemyRoster.apply_lit`). Kat 1 öğreticisi etkilenmez.
- Final (kat 12 boss odası): Gölge + 12 burcun hepsi bir arada.
- Ayarlar: Ses, ekran sarsıntısı, tam ekran (`GameSettings`, `user://settings.cfg`).

## Kabartmalı zemin (kat 2+)
- Odalar artık düz zeminli olmak zorunda değil: `RoomLayouts` yerleşimine `"relief": [[x, h], ...]` yazılır (x'te zemin h px yukarıda, negatif = çukur; aralar kosinüsle yumuşar, `"linear": true` düz rampa). Uçlar (ilk/son 300 px) düz kalır (kapılar, kat geçidi). Eğim 0,7'yi (35°) geçemez; `problems()` denetler.
- Çarpışma tek `CollisionPolygon2D` (`Room._build_solids`), görünüm `RoomTerrain` (taş levha katmanları + temaya göre yosun/kitap/kızıl çatlak/kristal/kıymık). `Room.ground_at(x)` eşya, sandık, kapı yüksekliğini verir; `under_platform` yokuşları da "dolu" sayar.
- Doğma noktası `[x]` (tek eleman) = o x'teki zemin. Yerleşimde `"min_floor"`: en erken hangi katta çıkacağı (kat 1 düz kalır). `RoomLayouts.pick(rng, kaçın, kat)`.
- Yeni yerleşimler: `tepeler`, `cukur`, `dalga` (kat 2+), `ziggurat`, `yamac` (kat 3+), `vadi`, `amfi` (kat 4+).
- **Tavan kütlesi** (`"ceiling": [[x, d], ...]`): tavan x'te d px aşağıda (en çok 130; uçlar düz). Çarpışma + `RoomTerrain` kemer/sarkıt çizimi. Zemin-tavan açıklığı ≥ 330, platform üstü-tavan ≥ 150 (`problems()`). Yerleşimler: `tonoz` (kat 3+), `magara` (4+, hem zemin hem tavan), `kemer_salonu` (5+).
- **Zemin havuzu** (`"pools": [[x, genişlik, min_kat], ...]`, `FloorPool`): düz zeminde sığ sıvı (temaya göre zehir/mürekkep/kor/ışık/boşluk); basan OYUNCU 1 can kaybeder ve yukarı fırlar, düşman etkilenmez. `cukur` ve `amfi` kat 4+, `vadi` kat 5+. Doğma noktası havuz içinde olamaz; eşya havuza konmaz.
- `ActorBase`: `floor_snap_length = 14`, `floor_constant_speed = true` (yokuşta kopmasın/yavaşlamasın). Test: `kabartma`. Ekran görüntüsü: `tools/screenshots_rooms.tscn`.

- **Kırılabilir vazolar** (`levels/vase.gd`, `RunController._place_vases`): kat 2+ savaş odalarında 1-3 vazo (platform altı, yokuş, havuz ve diğer eşyalardan uzak düz zemin). Kılıç/parry'lenmiş mermi kırar; 1-3 para, %8 antika, %12 kalp düşer. Koşudaki İLK vazo +1 DOPAMİN (`dp_vase` bayrağı). Test: `vazo`.

## Cila: oyun hissi (his)
- **Squash & stretch** (`ActorBase.pop`): her aktör bir yay üzerinde sıkışıp uzar; zıplama/iniş/dash/parry/vuruşta oyuncu, vurulunca ve doğarken düşmanlar "pat" diye oturur. Ayak noktası sabit kalır (`Visual` ayaktan ölçeklenir).
- **Dash izi** (`fx/after_image.gd`): dash boyunca oyuncunun silik, mavi kopyaları geride kalır. Dash'te toz, inişte toz bulutu, koşarken adım tozu/sesi.
- **Kamera**: `W` / `S` basılıyken kamera yukarı/aşağı bakar ("peek"); kalabalıkta (çok düşman) hafif uzaklaşır; ölünce yavaş çekimle oyuncuya yaklaşıp kararır (ölüm ekranı biraz gecikmeyle gelir ama `overlay.dead` hemen true olur).
- **Düşük can**: tek kalp kalınca kalp atışı sesi ve kenar vurgusu; can değişince kalp kutusu "pat" diye büyür, dash şarjı dönünce kutusu parlar, altın sayacı yuvarlanarak artar, kat/oda temizlenince küçük bir "temizlendi" gösterisi çıkar.
- **Platformdan süzülme**: tek yönlü platformun üstündeyken `S`/`↓` + `Space` → platformun içinden aşağı geçersin (0.2 sn platform katmanı yok sayılır; `Player._drop_through`). Katı zeminde S+Space normal zıplar. Test: `platform_sizma`.
- Yeni sesler (yer tutucu, `tools/make_sfx.py`): jump, jump_air, step, player_death, heartbeat, slowmo.
