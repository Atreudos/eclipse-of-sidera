# Eclipse of Sidera — Karakter Tasarım Rehberi

Çizimler yan görünüş (platform oyunu), **sağa bakan** çizilir; oyun gerekince çevirir. Ayak hizası karenin alt-ortasıdır.
Dosya adları `art/art_manifest.gd` ile birebir uyar (örn. `taurus_idle`, `taurus_walk`).
Ölçüler: **normal karakter kare 96×96**, minyon 64×64, NPC 128×128. Gövde, karenin ortalama 40-60 px'ini kaplasın; silah/boynuz/kuyruk kareden taşabilir.

## Okunabilirlik kuralı (çok önemli)
Oyun parry üstüne kurulu, bu yüzden saldırı **hazırlığı** (telegraph) belli olmalı: vurmadan önce net bir "çömelme / kolu geri çekme / nişan" pozu.
- **ALTIN uyarı** = parry'lenebilir saldırı. **KIRMIZI uyarı** = parry'lenemez, kaçılmalı. Renkli ışığı oyun kodu üstüne biner; çizimde renk vermeyin, yalnız poz verin.
- Düşman vurulunca `hurt`, parry'lenince `stun` (sersem, yıldız/dönen) pozu gerekir.
- Her düşmanın ortak karesi: `idle, walk, jump, fall, telegraph, attack, recover/stun, hurt, death, spawn`.

---

## 1) OYUNCU — SIDERA
Fener Bekçisi, kuleye çıkan kahraman. Kalp tabanlı can. 3 silah arasında geçiş yapar (J / I tuşları).
- **Kılıç:** 3 vuruşluk kombo (1. ve 2. hızlı, ters yönlü; 3. ağır, büyük ve uzun).
- **Yumruk:** 4 vuruşluk kombo (düz, ters el, kanca, 4. ağır/öne atılır), kısa menzil.
- **Sapan:** fırlatma (yukarı, çapraz, düz).
- **Hareket:** yürü/koş, zıpla, çift zıplama (takla), dash (kısa atılış), düşüş, sert iniş çömelmesi.
- **Savunma:** PARRY duruşu (kılıcı kaldırır, etkili pencere 0.12 sn), kaçırınca `parry_fail`.
- Hurt, death (son karede kalır). Eşya/yer hareketleri `sidera_*` listesinde (manifest).
Çizim listesi: `idle, walk, jump, fall, dash, attack1-3, parry, parry_fail, hurt, death, double_jump, land, punch1-4, throw*`.

---

## 2) 12 BURÇ DÜŞMANI
(Burç 12 tanedir; **Comet burç değil**, ekstra bomba atan düşmandır, bkz. 3.)
Can = kolay-orta ayar; kata göre artar. Hasar: normal saldırı 1 kalp, kırmızı/ağır saldırı 2 kalp.

### 1. Aries — Koç (zırhlı, ağır, yavaş) · Can 7
- **Saldırı:** yere eşinip (0.75 sn) uzun, ağır **kafa atışı** yapar. Altın ya da kırmızı olabilir.
- **Özellik:** ÖNDEN vuruşlar zırha çarpar (hasar azalır, geri itmez). Arkadan ve sersemken tam hasar. Duvara çarparsa kafası takılır, uzun sersemler.
- **Çizim ipucu:** kalın boynuz, zırhlı kafa/omuz; en büyük gövdelerden biri.

### 2. Taurus — Boğa (temel düşman) · Can 4
- **Saldırı:** yaklaşır, geri çömelir (0.55 sn), **boynuzla ileri atılır** (hızlı). Çoğu kırmızı (2 hasar), ara sıra altın.
- Parry'lenirse sersemler. Oyunda en sık gördüğün düşman.
- **Çizim:** boğa kafalı goblin, boynuz öne.

### 3. Gemini — İkizler (hızlı, hafif, İKİ ayrı düşman) · Can 3 (her biri)
- **Saldırı:** hızlı çömelme (0.4 sn) + **iki hançerle atılış**.
- **Özellik:** biri ölünce diğeri ÖFKELENİR (daha hızlı, daha kısa uyarı, daha çok kırmızı).
- **Çizim:** iki yakın ama ayırt edilebilir ikiz (biri mavimsi, biri pembemsi); öfke hâli kızarmış ifade.

### 4. Cancer — Yengeç (kalkanlı, yavaş) · Can 5
- **Saldırı:** büyük **kıskaç** kaldırır (0.5 sn), kısa menzilli sert çarpma (0.2 sn).
- **Özellik:** kalkanı önden gelen her vuruşu durdurur. Çözüm: arkasına geç ya da kıskacını parry'le (kalkan kırılır).
- **Çizim:** yarım yengeç/insan; sol kolda yarım daire kalkan (ayrı kalkan çizimi gerekmez, kod ışıltı çizer).

### 5. Leo — Aslan (komutan) · Can 6
- **Saldırı 1:** orta mesafeden kolunu geri çekip (0.6 sn) **pençe dalgası** fırlatır (mermi gibi gelen dalga).
- **Saldırı 2 — KÜKREME:** ~8 sn'de bir başını kaldırıp kükrer (1.5 sn, savunmasız). Etraftaki tüm düşmanlar 4.5 sn %35 hızlanır. Vurursan kükreme iptal.
- **Çizim:** yeleli, heybetli, kasıllı yürüyüş; roar pozu çok önemli (ağız açık, baş yukarı).

### 6. Virgo — Başak (destek) · Can 3
- **Saldırı:** kendi savaşmaz; yakın bir dostuna iki elini uzatıp (0.75 sn) **koruma kalkanı** verir (ilk vuruşu yutan yeşil balon). Büyü sırasında vurulursa bozulur. Yalnızsa zayıf kırmızı mermi atar.
- Mesafeyi korur, kaçgan. **Çizim:** zarif, sakin, uzun elbiseli/başaklı; eller açık büyü pozu.

### 7. Libra — Terazi (okçu tipi) · Can 4
- **Saldırı:** terazisini dengeler (0.45 sn), **iki kefeden iki küre** atar: ALTIN küre (parry'le) + KIRMIZI küre (kaç). Altın küre parry'lenirse hasar en yakın başka düşmana da gider.
- **Çizim:** elinde terazi/kefeler; küreler ayrı efekt (`fx_balance_orb`).

### 8. Scorpius — Akrep (düellocu, "mini boss" hissi) · Can 3
- **Saldırı:** iki rapier. Mesafe oyunu oynar. **Dürtüş** (çok hızlı, ince, parry'lenebilir). Fazla yaklaşırsan **geriye takla**.
- **Hile:** SAHTE saldırı yapar; erken parry'lersen kaybolup (vanish) **arkandan** vurur (kırmızı).
- Parry'lenen gerçek dürtüş: 1.5 sn sersemler. **Çizim:** en çevik, ince, kuyruğu/akrep temalı; çok kare gerektirir (windup, thrust, backflip, retreat, vanish, stab_windup, stab, stun).

### 9. Sagitta — Yay / Okçu (Sagittarius, menzilli) · Can 3
- **Saldırı:** mesafeyi korur (260–560 px), nişan alıp (0.45 sn) **ok/mermi** atar. Çoğu kırmızı, her 3. altın. Hedefi önden tahmin eder.
- *Planlanan:* daha seri ateş (atış aralığı kısalacak), ilerleyen katlarda daha sık görülecek.
- **Çizim:** yılan gövdeli okçu (kuyruk), yay; `aim` ve `shooting` pozları.

### 10. Capricorn — Oğlak (zıplayan) · Can 4
- **Saldırı:** çömelir (0.7 sn, kırmızı), yüksek **zıplayış**; indiği yerde yer sarsılır, iki yana **zemin şok dalgası** gider (zıpla/dash ile kaç). İnişte 1.1 sn savunmasız. Parry yoktur.
- **Çizim:** boynuzlu, güçlü bacaklar; `crouch`, `leap` (havada boynuz aşağı), `slam` (yere çökmüş).

### 11. Aquarius — Kova (alan kontrolü) · Can 3
- **Saldırı:** testiyi omzuna kaldırır (0.6 sn, kırmızı), oyuncunun durduğu yere **su döker** (1 hasar). Yerde 4.5 sn **su birikintisi** kalır; içinde yavaşlarsın.
- **Çizim:** testi taşıyan figür; efektler: `fx_water_puddle`, `fx_water_warning`.

### 12. Pisces — Balık (UÇAN) · Can 3
- **Saldırı:** yerçekimsiz, başının üstünde süzülür. Eğilip (0.6 sn) **dikine dalar**; altın ya da kırmızı (kırmızı 2 hasar). Dalış sonunda karaya vurur ve 1.1 sn yerde çırpınır (fırsat).
- **Çizim:** uçan balık-insan; `coil` (yay gibi gerilmiş), `dive` (baş aşağı uzun gövde), `flop` (yerde çırpınma). Gövde küçük (~44×40).

---

## 3) EKSTRA DÜŞMAN (burç değil)
### Comet — Kuyruklu Yıldız (bombacı) · Can 3
- **Saldırı:** bombayı başının üstüne kaldırır (0.55 sn, kırmızı), **yay çizerek bomba** atar. Bomba yere inince fitil yanar, patlama halkası dolar. Bombaya VURURSAN düşmanlara geri fırlar (3 hasar). Parry'lenmez.
- **Çizim:** `fx_bomb` ayrı efekt. Karakter küçük, parlak kuyruklu.

---

## 4) BOSS — UMBRA (Gölge)
Oyuncunun gölgesi/ikizi; her katın sonunda çıkar. **30 can × kat çarpanı**, kata göre hızlanır, bekleme süreleri kısalır.
Her kat yeni bir yetenek kazanır (önceki hepsi kalır), 18 yetenek:
Bıçak (yakın, altın/kırmızı) · Fırlatma · Duvar tırmanışı (tepeden atlar) · Minyon çağırma · Gölge adımı (arkadan çıkar) · Üçlü fırlatma · Yer darbesi (şok dalgası) · Zırh · Bıçak yağmuru · Üçlü kombo · Sürü · Dönen bıçaklar · Gizlenme (yarı görünmez) · Duvardan atış · İkinci nefes (canı bitince bir kez kalkar) · Gölge klonu · Karşı duruş · **Gerçek Dövüş** (son kat, yarı canda 2. evre).
Çizim: `umbra_*` (temel hareketler + saldırı hamleleri + gölge yetenekleri, bkz. manifest satır 370-396). Oyuncuya benzer ama koyu, mor-siyah silüet, parlak gözler.
- **Umbra Minyonu** (64×64, can 2): yerden yükselir (doğarken vurulamaz), hızlı atılır; çoğu altın. 
- **Gölge Klonu:** minyon çizimi, mavimsi ton; tek kırmızı atılış yapıp kaybolur, tek vuruşta ölür.
- **Umbra Bıçağı:** fırlatılan bıçak efekti.

---

## 5) NPC'LER (128×128, çoğu konuşan, sakin)
Tüccar (dükkâncı) · **Mira**, Fener Bekçisi (hikâyenin kalbi) · Tellal (haberci) · Kırık Ayna (Umbra'nın sesi) · Terazi Yaşlısı · Su Taşıyıcı · Umbra sakin hâli · Bozuk Asansör (komik makine) · Nöbetçi Kedi (sevilmek ister) · Kira Faresi (gözlüklü, defterli) · Kayıp Eşya Memuru (masada uyuyor) · Kule Kemancısı (telsiz keman) · Kuru Balıkçı (çizmeli, kuruda olta) · Gezgin Ressam (boş tuval) · Kapıcı (kapısız duvar önünde) · Kule Sigortacısı (kravatlı gölge) · ZİRVE sonu: **Mira (son hâl)**, **Küçük El** (duvarda parlayan çocuk eli izi), **Umbra (dingin)**.

---

## ÇİZİM ÖNCELİK SIRASI (öneri)
1. **Sidera** (her yerde görünüyor)
2. **Taurus, Sagitta** (ilk katlarda hep var), **Umbra + Minyon**
3. **Scorpius**, ardından Aries, Cancer, Gemini, Leo (4-7. katlar)
4. Capricorn, Pisces, Libra, Aquarius, Virgo, Comet
5. NPC'ler (Mira ve Tüccar önce)
