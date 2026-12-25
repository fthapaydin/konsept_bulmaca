# Kareli (`fatalsoft.kbulmaca`) — Ürün, Gelir Modeli ve Büyüme Yol Haritası

**Geliştirici:** FatalSoft Inc. (`fatalsoft.inc@gmail.com`)  
**Mevcut Durum:** `v1.0.4+5` imzalı `.aab` ve `.apk` hazır (`Kareli`, Firebase `ekare-kbulmaca` + Google ile Giriş aktif), **117 doğrulanmış bulmaca** + **12 adet 10×10 Pazar Eki** (4 tematik paket, paket içi %0 tekrar), isteğe bağlı **Günün Sıralaması** (günlük liderlik tablosu), modüler ana ekran (*Konsept*, *İngilizce*, *Anagram — Yakında* içerik bankası hazır), 7,5 sn gazete açılış ekranı, Karanlık Tema (`Açık / Koyu / Sistem`), erişilebilir yazı boyutu ölçeklemesi, profilde saat seçicili yerel akıllı günlük hatırlatma bildirimi, sabit yükseklikli ipucu kartı, 90sn Mini Sprint, İki Sütunlu EN–TR Kelime Defteri, 12×12–20×20 Dev Bulmacalar, Çevrimiçi Günün Bulmacası & Günlük Arşiv, Seri Kalkanı, Gazete Küpürü skor paylaşımı, kategori başına maks. 3 açık bulmaca + Altın ile kilit açma, 30 adımlık Geri Al, Türkçe Q/F klavye ve hazır `RewardAdService` arayüzü.

---

## 0. Tamamlanan Kilometre Taşları (`v1.0.0 – v1.0.4`)
- [x] **Kareli Yeniden Markalaşma & Gazete Küpürü İkonu:** 4×4 `KARE / Lİ` uygulama ikonu, Adaptive Icon, Splash ve 1024×500 Play Store özellik grafiği.
- [ ] **5. Konsept Paketi (`Atasözleri & Deyimler`):** İpucu kalitesi yetersiz bulunduğu için kaldırıldı; yeniden yazılacak.
- [x] **Firebase Auth + Firestore Bulut Yedekleme:** İsteğe bağlı Google ile Giriş, kayıpsız yerel–bulut birleştirme ve arka planda otomatik çevrimdışı senkronizasyon.
- [x] **Çevrimiçi Günün Bulmacası, Günlük Arşiv & Seri Kalkanı:** Firestore tabanlı günlük takvim altyapısı ve seri koruyucu kalkan (`maks. 3`).
- [x] **Gazete Küpürü Skor Paylaşımı:** Wordle tarzı spoilersız metin kartı + yerel Android paylaşım menüsü (`Intent.ACTION_SEND`).
- [x] **Oynanış, Modüller & Erişilebilirlik (`v1.0.2 – v1.0.3`):** Modüler ana ekran + 30×8 Anagram içerik bankası, Karanlık Tema (`Açık / Koyu / Sistem`), yazı boyutu büyütme, akıllı yerel günlük hatırlatma bildirimi, büyük tahta genişliğe sığdırma, kategori başına maks. 3 açık bulmaca + Altın/Puan ile açma, yüksek kontrastlı ipucu kartı + kesişen ipucu önizlemesi, 30 adımlık Geri Al, Türkçe Q/F klavye, Klasik Gazete Modu, Mini Sprint ve ekonomi düzeltmeleri.

---

## 1. Ürünün Pazardaki Güçlü Yönleri (Neden Para Kazandırır?)

Türkiye Google Play'de **kare bulmaca ve kelime oyunları** en yüksek günlük geri dönüş (retention) oranına sahip kategorilerden biridir (25–65 yaş geniş kitle, otobüste/kahve molasında/akşam günlük alışkanlık). **Kareli**'yi klasik rakiplerden ayıran 3 güçlü koz:

1. **Konsept Dünyaları (Yüksek Merak & İçerik Genişletilebilirliği):** *Yeşilçam*, *Türkiye & Mutfak*, *İngilizce A1–B1* ve *Genel Kültür* gibi temalar hem organik aramalarda niş kelimeleri yakalar hem de her ay yeni paketlerle oyuncuyu geri getirir.
2. **Eğlence + İngilizce Öğrenme Kesişimi:** İki sütunlu `İngilizce | Türkçe` Kelime Defteri, *"Anlamı Gizle"* ve Kart Tekrarı özelliği; oyunu sadece vakit geçirme değil, *"faydalı alışkanlık"* konumuna taşır. Bu kitlede **ödeme isteği ve reklam eCPM değeri** klasik oyunlardan daha yüksektir.
3. **Altyapı Gelir Elde Etmeye Zaten Hazır:** Artan ipucu fiyatlandırması (`10 → 15 → 25 → 40`), Puan/Altın çift ekonomisi, 10 tema ve soyutlanmış `RewardAdService` kodu halihazırda projede mevcut.

---

## 2. Hibrit Gelir Modeli (Oyuncuyu Kaçırmadan Gelir Maksimizasyonu)

Kare bulmaca oyuncusu agresif reklamdan nefret eder; 1 yıldızlı yorumların %80'i *"her tıklamada reklam çıkıyor"* şikayetidir. Bu yüzden **Ödüllü Reklam + Yumuşak Geçiş + Reklamsız Satın Alma** dengesi kurulmalıdır:

### A. Ödüllü Video Reklamlar (Google AdMob — Toplam Gelirin ~%55–65'i)
Oyuncu reklamı **kendi isteğiyle** ödül için izler; hem memnuniyet yüksek kalır hem de en yüksek eCPM buradan gelir:
1. **Altın/İpucu Bittiğinde:** *"Video İzle → +30 Altın"* veya *"Ücretsiz 1 Harf Aç"* (mevcut `10 → 15 → 25 → 40` artan ipucu eğrisiyle doğal talep yaratır).
2. **90sn Mini Sprint Ek Süre (En Yüksek Dönüşüm!):** 90 saniye dolduğunda rekor kırmaya yakın oyuncuya tur başına 1 kez *"Reklam İzle → +20 Saniye Devam Et"*.
3. **Bölüm Sonu 2× Ödül:** Bölüm tamamlandığında *"İzle → Kazandığın Altını 2'ye Katla"*.
4. **Günlük Hediye 2×:** `40 Altın` yerine `80 Altın` alma seçeneği.

### B. Kontrollü Geçiş Reklamları (Interstitial — Toplam Gelirin ~%15–20'si)
- **İlk 3 bölümde 0 zorunlu reklam** (oyuncu önce oyunun kalitesini görsün).
- Sonrasında yalnızca **her 3 bölüm bitişinde 1 kez** ve **en az 3 dakika aralıkla** (oyun ortasında ASLA çıkmaz).
- **Oyun ekranında alt banner reklam KULLANMA:** Özel klavye tuşlarına yanlış tıklama yaratır, hem kullanıcıyı kızdırır hem AdMob geçersiz trafik riskine yol açar.

### C. Uygulama İçi Satın Alımlar (Google Play Billing — Toplam Gelirin ~%20–30'u)
| Ürün | Tür | Önerilen TR Fiyatı | Neden Satar? |
| :--- | :--- | :--- | :--- |
| **Reklamsız Oyna + 300 Altın** | Tek seferlik | `49,99 ₺ – 69,99 ₺` | Türkiye'de bulmaca oyunlarının en çok satan ürünü. Zorunlu geçiş reklamlarını kalıcı kapatır. |
| **Başlangıç Destek Paketi** | Tek seferlik (1 kez) | `29,99 ₺` | `500 Altın + 5 Harf + 3 Kelime İpucu` (ilk gün teklifi). |
| **İpucu & Altın Sandıkları** | Tüketilebilir | `39,99 ₺ / 89,99 ₺ / 169,99 ₺` | Özellikle `15×15` ve `20×20` Dev Bulmaca seven oyuncular alır. |
| **Kareli Plus (İleri Aşama)** | Aylık / Yıllık Abonelik | `39,99 ₺/ay` veya `299 ₺/yıl` | Reklamsız + sınırsız Hata Kontrolü + tüm temalar + tüm Dev Bulmacalar + İngilizce sesli telaffuz. |

---

## 3. Gerçekçi Gelir Projeksiyonu (Türkiye + Avrupa Türk Diasporası)

> **Önemli Strateji:** Google Play'de oyunu yalnızca Türkiye'ye değil; **Almanya, Hollanda, Avusturya, Belçika, Fransa, İngiltere, İsviçre ve ABD** ülkelerine de mutlaka açık yayınlayın. Bu ülkelerdeki Türkçe konuşan oyuncuların AdMob eCPM değeri Türkiye'nin **3×–5× katıdır**!

Ortalama varsayımlar (hibrit TR + %20 Avrupa trafiği, oyuncu başı günde ~2 ödüllü + ~1 geçiş reklamı, %1,5 IAP dönüşümü):

| Günlük Aktif Kullanıcı (DAU) | Aylık Tahmini Reklam Geliri | Aylık Tahmini IAP Geliri | Toplam Tahmini Aylık Gelir |
| :--- | :--- | :--- | :--- |
| **500 DAU** *(Başlangıç)* | `$120 – $250` | `$40 – $90` | **`$160 – $340 / ay`** |
| **2.000 DAU** *(İlk Büyüme)* | `$500 – $1.000` | `$180 – $380` | **`$680 – $1.380 / ay`** |
| **10.000 DAU** *(Oturmuş Oyun)* | `$2.600 – $5.200` | `$950 – $2.000` | **`$3.550 – $7.200 / ay`** |
| **30.000 DAU** *(Kategori Liderleri)* | `$8.000 – $15.000` | `$3.000 – $6.500` | **`$11.000 – $21.500 / ay`** |

*(Not: Rakamlar kategori ortalamalarına dayalı tahmindir; elde tutma oranı D7 > %15 ve puanlama > 4.5★ olduğunda üst banda yaklaşılır.)*

---

## 4. Aşamalı Ürün, İçerik ve Büyüme Yol Haritası

### Faz 1 (Hemen — Canlıya Hazırlık & Oynanış Konforu — `v1.0.x → v1.1`)
- [ ] **Canlı Günlük Bulmaca Yüklemesi (Firestore Seed):** Hazır 45 günlük paketin (`tools/firebase_daily_puzzles.json`) `tools/seed_daily_puzzles.mjs` ile Firestore `daily_puzzles` koleksiyonuna aktarılması.
- [x] **Gece Gazetesi (Karanlık Tema):** Akşam bulmaca çözenler için göz yormayan kömür/mürekkep karanlık modu (`Açık / Koyu / Sistem`) tamamlandı (`v1.0.3`).
- [ ] **Kurşun Kalem (Taslak) Modu:** Gerçek gazete bulmacası gibi emin olunmayan harfleri *soluk/eğik* yazıp sonra kesinleştirme (klavye üstüne tek dokunuşluk geçiş).
- [x] **Yazı & Kare Boyutu (Erişilebilirlik) + Mega Yakınlaştırma:** `textScaleFactor` yazı büyütme ayarı ve büyük tahtalarda ekrana sığdırma + zoom koruması tamamlandı (`v1.0.3`).
- [x] **İlk Açılış Turu:** Yeni oyuncuya bir kez gösterilen, dokunarak denenen tanıtım turu (`v1.0.7`) ve güncellemeden sonra bir kez çıkan Yenilikler ekranı (`v1.0.6`, [URUN_SPEC](URUN_SPEC.md) T-1–T-4).
- [ ] **Google Play Yayın & Ölçüm:** Kapalı test → Üretim geçişi (Avrupa/ABD diasporası ülkeleri dahil), **Firebase Analytics + Crashlytics** takibi.
- [ ] **Akıllı Mağaza Puanlama İsteği (`in_app_review`):** Oyuncu 3. bulmacasını 3 yıldızla bitirdiği mutlu anda (asla hata yaptıktan sonra değil!) tek seferlik yerel Play Store yıldızlama penceresi.

### Faz 2 (Gün 15–45 — Geri Dönüş, Rekabet & Gelir Motoru — `v1.2`)
- [x] **Günlük Liderlik Tablosu (`Günün Sıralaması`, Firestore):** İsteğe bağlı katılım, takma ad koruması, ipucusuz çözüm kuralı ve otomatik silme ile tamamlandı (`v1.0.4`; kurallar/indeksler deploy edilecek).
- [x] **Akıllı Günlük Hatırlatma (`flutter_local_notifications`):** Seçilen saatte sadece o günkü bulmaca çözülmediyse bildirim gönderen 7 günlük yerel hatırlatma planlayıcı ve Profil saat seçicisi tamamlandı (`v1.0.3 – v1.0.4`).
- [x] **Pazar Eki (Hafta Sonu Özel Bulmaca):** Her Pazar açılan 12 adet `10×10` bulmaca ve `2×` günlük (`4×` toplam) Altın ödülü tamamlandı (`v1.0.4`).
- [ ] **Google AdMob Ödüllü Video Entegrasyonu (`google_mobile_ads`):** Mevcut `PlaceholderRewardAdService` yerine gerçek `AdMobRewardAdService` bağlanır — zorunlu reklam koymadan sadece oyuncu isterse *"Kısa video izle → +25 Altın / +1 İpucu"*, Mini Sprint `+20sn Ek Süre` ve bölüm sonu `2× Altın`.
- [ ] **`docs/app-ads.txt` & Gizlilik/Veri Güvenliği Güncellemesi:** AdMob açıldığında `docs/app-ads.txt`, `docs/privacy-policy.html` ve Play Console Data Safety formu güncellenir.
- [ ] **Google Play Billing (`in_app_purchase`):** *"Reklamsız Oyna + 300 Altın"* ve altın/ipucu paketleri Puan Mağazası'na eklenir.

### Faz 3 (Gün 46–75 — Yeni İçerik Dalgaları, Kelime Defteri & ASO — `v1.3`)
- [x] **Wordle Tarzı Gazete Kupürü Paylaşım Kartı:** Spoilersız skor kartı paylaşımı tamamlandı (`v1.0.1`); sonraki aşamada görsel PNG hikâye kartı seçeneği eklenebilir.
- [ ] **Kelime Defteri Tekrar Testi (Mini Quiz):** Oyuncunun biriken `Kelime Defteri` kelimelerinden 5 soruluk hızlı hatırlatma testi çözüp ekstra Altın kazanması.
- [ ] **İngilizce Sözlüğe Sesli Telaffuz (`flutter_tts`):** Kelime Defterim'de her İngilizce kelimenin yanına telaffuz dinleme butonu.
- [ ] **Yeni Tematik Paketler (Paket İçi %0 Kelime Tekrarı — 20'şer Bölüm):**
  - *Türk Mutfağı & Lezzetler*
  - *Spor & Futbol Tarihi*
  - *Tarih & Medeniyet*
  - *Bilim & Doğa*
  - *90'lar & Türkçe Müzik*
  - *YKS / YDS İngilizce (B1–B2)*
- [ ] **Play Console ASO & A/B Testleri:** İkon, özellik grafiği ve ekran görüntüsü sıralaması için Google Play Store Listing Experiments açılır; Türkçe arama kelimeleri (*kare bulmaca, internetsiz bulmaca, yeşilçam bulmaca, ingilizce kelime bulmaca*) optimize edilir.
- [ ] **Kısa Video İçerikleri (Ücretsiz Trafik):** TikTok / Instagram Reels / YouTube Shorts'ta haftada 3 adet 15 saniyelik *"Bu Yeşilçam sorusunu 5 saniyede bilebilir misin?"* veya *"90sn Mini Sprint rekor denemesi"* videoları.

### Faz 4 (Gün 76–90+ — Ölçekleme & Sürekli Gelir — `v2.0`)
- [ ] **Uzaktan İçerik Güncelleme (Remote Puzzle Packs):** Uygulama güncellemesi gerektirmeden her ay yeni *Günün Bulmacası* takvimi ve yeni konsept paketleri indirebilme.
- [ ] **Arkadaşına Meydan Oku (Süre Karşılaştırma):** Günün bulmacasında süreni paylaşıp arkadaşının aynı tahtada süreni geçmeye çalışması.
- [ ] **Kârlı Reklam Ölçekleme (Google App Campaigns):** Organik veride **Kullanıcı Başı Ömür Boyu Gelir (LTV) > Kurulum Maliyeti (CPI)** kanıtlandıktan sonra küçük günlük bütçeyle (`100–250 ₺/gün`) Türkiye + Almanya/Hollanda Türkçe hedeflemesiyle büyüme test edilir.

---

## 5. Kritik Kurallar & Uzak Durulacak Hatalar

1. **AdMob Hesap Güvenliği:** Geliştirme ve test sırasında **her zaman Google'ın resmi Test Ad Unit ID'lerini** kullan; kendi canlı reklamlarına asla tıklama (kalıcı AdMob ban sebebidir).
2. **İlk 30 Günde Hemen Reklama Para Yakma:** Önce organik ilk 200–500 oyuncuda **D1 (> %35)**, **D7 (> %15)** ve **Crash-free (> %99.5)** metriklerini doğrula; sızıntısı olan kovaya reklam bütçesi harcama.
3. **Veri Odaklı Zorluk Ayarı:** Analytics'te oyuncuların %40'ından fazlasının takılıp çıktığı bir seviye görürsen o bölümün ipuçlarını/açık harflerini anında iyileştir.
4. **Sürekli Canlılık:** Play Store algoritması 3–4 haftada bir düzenli güncellenen (yeni paket / küçük iyileştirme) uygulamaları aramalarda yukarı taşır.

---

## 6. Rakip Analizi ve Önerilen Eklemeler (Aralık 2026)

> Araştırma tarihi: **18.12.2026**. Kaynaklar, alıntılar ve ayrıntılar `research_notes/Kareli rakip analizi/` klasöründe (4 dosya). Play verileri mağaza sayfalarından; AppGoblin, Sensor Tower vb. üçüncü taraf rakamları **tahmini**dir. Bu bölüm yalnızca öneri listesidir; yukarıdaki fazlara henüz işlenmedi.

### 6.1 Pazar Özeti

| Uygulama | Geliştirici | Kurulum (Play) | Puan | Öne çıkan özellik |
| :--- | :--- | :--- | :--- | :--- |
| Çengel Bulmaca: Kelime Bul | Planck Games | 1M+ (~1,78M) | 4,0★ | Saf çengelde tek 1M+ oyuncu; ağır reklam, bölüm açmak için altın |
| Çengel Bulmaca : Kelime Oyunu | Berni Mobile | 500K+ | 4,2★ | Sözlükten "sonsuz" üretim, 3x3–25x25 ızgara; IAP yok, sadece reklam |
| Çengel Bulmaca - Günlük | WizPie | 100K+ (~191K) | 4,73★ | "Gerçek bulmaca yazarı" vurgusu, günde 3 bulmaca; 1 yıldır güncelleme yok |
| Çengel Bulmaca - Kelime Ustası | quickpuzzle | 100K+ (~114K) | 4,61★ | Rakiple aynı bulmacayı çözme yarışı; reklam şikâyeti yoğun |
| Kare Bulmaca - Günlük | WizPie | 10K+ (~17,7K) | 4,76★ | **Klasik kare formatında tek kayda değer rakip**; arşiv, bulut kayıt |
| Çengel Bulmaca – Kelime Oyunu | Bellis Labs | 5K+ (Kas 2026) | 4,87★ | "Çözerken reklam yok", "seri tehlikede" bildirimi, hatalı soru bildirme |
| Tipo: Günlük Çengel | Risustech | 1K+ (Haz 2026) | 4,55★ | 81 il turu, mevsimle değişen ana ekran; tekrar eden soru şikâyeti |
| Çengel Vakti | Çengel Vakti | 1K+ (Kas 2026) | 4,65★ | En zengin set: canlı kapışma, meydan okuma linki, tek seferlik Plus |
| Punto / Çözmece | Viennasoft / S. Küçükpehlivan | 1K+ / 500+ | 4,64★ / 4,79★ | Kâğıt dokusu, istatistik; Çözmece'de Yılbaşı Takvimi + Premium |
| Çengel (iOS) | Yogurt Games | — (49.497 puan) | 4,61★ | iOS'un en büyük yerlisi; VoiceOver iddiası olan tek uygulama |
| Kelimelik / Kelime Gezmece | He2 Apps / Unico | 10M+ / 24M+ (tahmini) | 4,5★ / 4,7★ | Kelime oyunu liderleri: asenkron 1v1 / harf çemberi |

- **Liderler eski ve orta ölçekli:** Saf çengelde 1M+ sadece Planck var; diğerleri 100–500K bandında, WizPie'nin iki uygulaması bir yıldır güncellenmiyor. Kategori zayıf korunuyor.
- **Klasik kare formatı neredeyse boş:** Pazarın çoğu İsveç tipi (oklu) çengel. Kare formatında yalnızca WizPie Kare (~17K) ve birkaç küçük yeni uygulama var.
- **2026 yeni giriş dalgası:** Kasım–Aralık 2026'da Play ve App Store'a 15'ten fazla yeni "çengel bulmaca" girdi (muhtemelen YZ destekli). ASO rekabeti sertleşiyor; yeni girişler "reklamsız çözüm" vaadiyle yüksek puan alıyor.
- **Kitle orta yaş ve üstü:** "Gazete bulmacası", "yaşlılar için gerekli" gibi yorumlar; büyük yazı, zoom ve koyu tema talepleri bu kitleyle uyumlu.
- **Saf konsept bulmaca yok:** Rakipler temayı ilerleme haritası (Tipo, Bulmaca Dedektifi) ya da tek resimli soru olarak kullanıyor; "bütün sorular tek konsept etrafında" formatını ana kimlik yapan rakip bulunamadı.

### 6.2 Rakiplerden Öğrendiklerimiz

**Gelir modeli**
- Neredeyse herkes reklam + IAP hibrit. Yükselen model: **bulmaca ortasında reklam yok + isteğe bağlı ödüllü reklam + tek seferlik Plus/reklamsız** (Bellis, Tipo, Çengel Vakti). Bu modeldeki yeni girişler 4,55–4,87★ alıyor.
- TRY fiyat noktaları: Reklamları Kaldır **59,99 ₺** (Gezmece), **99,99 ₺** (Kelimelik Solo), **399,99 ₺ + 250 altın** (Crossword Jam TR); Çengel Vakti Plus tek seferlik **99,99–154,99 ₺**; WizPie tek IAP **399,99 ₺**; Kelimelik Pro **599 ₺**. Altın paketi girişi ~59,99–119,99 ₺. (Çoğu App Store TR fiyatı; Play TR fiyatları doğrulanmadı.)
- Türk kullanıcı için tek seferlik satın alma abonelikten daha kabul edilebilir görünüyor (çıkarım). Abonelik az: Punto, Çözmece (7 gün deneme), iOS İnternetsiz.
- Oyuncunun nefret ettiği: uzun/kapatılamayan reklam, kapat tuşunun Play Store'a yönlendirmesi, bölüm geçmek için para istenmesi, ödenen PRO'nun hesaba yansımaması (Birol).
- TR reklam eCPM'i düşük (Orta Doğu vekil verisi: ödüllü ~8,4 $ Android); ödüllü reklamın asıl değeri iyi niyet ve ödemeyenleri ekonomiye bağlamak. Bölüm 3'teki reklam geliri varsayımları bu ışıkta temkinli okunmalı.
- **Google Play Türkiye (20.11.2026 duyurusu):** 31.12.2026'dan itibaren alternatif ödeme sistemleri ve harici satın alma linklerine izin, daha düşük hizmet ücreti; Play Billing alımlarına ek %5 faturalama ücreti. Kesin ücret tablosu Google destek sayfasından kontrol edilmeli.

**Elde tutma**
- Standart set: günlük bulmaca, seri, hatırlatma, günlük hediye/çark, XP/rozet, haftalık/aylık sıralama.
- Ayırt ediciler: "seri tehlikede" akşam bildirimi (Bellis), kaçırılan günü arşivden çözme (Bellis, Punto, WizPie), mevsimsel ana ekran (Tipo), Yılbaşı Takvimi 22–31 Aralık (Çözmece), CodyCross'ta seri kalkanı.
- Hedef kıyas: iyi oyun D1/D7/D30 ≈ %35/%15/%5; Adjust'a göre Türkiye'de tutma küresel ortalamanın altında (Bölüm 5 hedefleriyle uyumlu).

**Sosyal / rekabet**
- Kanıtlanmış Türk modeli asenkron: Kelimelik (sıra tabanlı) ve Kelime Oyunu "Düello" (aynı 5 soru, puan karşılaştırma).
- Canlı çok oyunculu, oyuncu havuzu olmadan geri tepiyor (Çengel Vakti'de rakip bulunamadığı şikâyeti).
- Kelimelik'te sohbet ciddi taciz şikâyeti kaynağı.
- NYT ve Puzzmo yatırımı **tanıdıklar arası** sıralamaya kaydırdı: NYT Mini arkadaş tablosu (100 kişi, her bulmacada sıfırlanır), Puzzmo kulüpleri (davet URL'i, 2024'ten beri ücretsiz).

**Kullanıcı şikâyetleri (sıklık sırasıyla, ölçülmemiş)**
1. Reklam: sıklık, süre, bulmaca ortasında reklam ("ikinci gün reklamlar yüzünden kaldırdım", WizPie Kare).
2. Tekrar eden soru/bulmaca (Tipo, WizPie Çengel, Kelimelik, CodyCross); çözülmüş bulmacanın tekrar verilmesi.
3. Yanlış anlam, yabancı/nadir kelime, marka sorusu; sözlük hataları (Kelimelik'te en çok şikâyet edilen konu).
4. Çok kolay / çok küçük bulmaca; daha zor ve gazete boyutu isteği.
5. Küçük yazı, zoom yok, koyu tema yok; VoiceOver desteği yok (Gezmece).
6. İlerleme kaybı (CodyCross Facebook), satın alma yansımaması / geri yüklenmemesi.

**Editoryal ürünlerden dersler (NYT, Guardian, Puzzmo, WaPo)**
- **Günlük ücretsiz, derinlik ücretli:** NYT'de arşiv, ekstra boyutlar (Midi), analiz botları ve istatistik derinliği ücretli; paylaşılan günlük oyunlar ücretsiz.
- **Altın / mavi yıldız:** Kontrol/Göster kullanılınca çözüm "yardımlı" sayılır, seri bozulur, süre istatistiğe girmez. Yorumcular sistemi fazla kaba buluyor (1 gün geç = yardımlı).
- NYT günlük bulmacası için 48 saatlik pencere; serisi kaybolması en duygusal an (Wordle 2022 sıfırlama tepkisi).
- Kalem/kurşun kalem modu, isteğe bağlı Autocheck, Mini → Midi → günlük → Pazar boyut merdiveni.
- Küçük ekip (Puzzmo ~10 kişi) tasarım ve toplulukla rekabet edebiliyor; her yeni mod tutmuyor (NYT Digits iki kez başarısız) — modlar ucuza test edilmeli.

### 6.3 Kareli'nin Farkları ve Fırsatlar

**Zaten öndeyiz:**
- Saf konsept bulmaca (Yeşilçam, Türkiye, genel kültür) ve klasik kare formatı: iki boşluğu aynı anda dolduran rakip yok.
- Hiç reklam yok; rakiplerin 1 numaralı şikâyetine karşı en güçlü pazarlama mesajı.
- İngilizce bulmaca + Kelime Defteri: kişisel sözlük yalnızca Çengel Vakti'de var.
- Yazı boyutu, zoom, koyu tema, Dev Bulmacalar ve Pazar Eki: "küçük yazı" ve "gazete boyutu" taleplerini zaten karşılıyor.
- Seri Kalkanı, 31 günlük arşiv, gece yarısı sonrası dünkü günlüğü sayma, Google ile bulut yedek.

**Pazardaki boşluklar:**
- Erişilebilirlik (ekran okuyucu): yalnızca Yogurt (iOS) iddia ediyor; Android'de boş.
- Arkadaş/grup sıralaması ve asenkron düello: Türk çengel uygulamalarında neredeyse yok.
- Görünür içerik kalitesi garantisi (tekrarsız, denetlenmiş, hatalı soru bildirimi).
- Zor bulmaca isteyen deneyimli çözücü ("Usta" katmanı).

### 6.4 Önerilen Eklemeler (öncelik sırasıyla)

**Yüksek öncelik**
1. **Reklam politikası (sözleşme gibi):** Yalnızca isteğe bağlı ödüllü reklam; bulmaca ortasında asla reklam yok; tek seferlik "Reklamsız" ürünü (~59,99–99,99 ₺ bandı; mevcut 49,99–69,99 ₺ planıyla uyumlu). — **S**
   - Neden: Rakiplerin 1 numaralı şikâyeti; Bellis/Tipo bu vaatle 4,55–4,87★. Bölüm 2B'deki "her 3 bölümde geçiş reklamı" planı lansmanda açılmamalı; açılırsa da yalnızca bulmacalar arasında, 2 bulmacada 1'den seyrek. Play Billing için Türkiye alternatif ödeme değişikliği (31.12.2026) ücretlerle birlikte değerlendirilmeli.
2. **İçerik tazeliği / tekrarsızlık:** Çözülmüş bulmacayı asla yeniden vermeme, paketler ve günlükler arasında cevap-ipucu tekrar kontrolü (araç/test). — **S–M**
   - Neden: İkinci büyük şikâyet (Tipo, WizPie, Kelimelik, CodyCross); "denetlenmiş içerik" güven sinyali.
3. **Uygulama içi hatalı ipucu bildirme:** İpucu kartında "Bu ipucu hatalı" bayrağı, Firestore'a kayıt. — **S**
   - Neden: Bellis'te var; WizPie'de "yanlış anlam" en büyük problem olarak yazılmış.
4. **Temiz / yardımlı çözüm ayrımı:** Kontrol/Harf/Kelime kullanılmadan çözüme "temiz" rozeti; paylaşım kartında ve istatistikte görünür. Seri için yardımlı çözüm de sayılsın (NYT'nin kaba sistemine yönelik şikâyetten kaçınmak için). — **S**
   - Neden: NYT altın/mavi yıldız; Günün Sıralaması zaten ipucusuz kuralı kullanıyor, mantık hazır.
5. **"Seri tehlikede" akşam bildirimi:** Seri ≥ birkaç gün ve günlük çözülmemişse akşam ikinci bir hatırlatma. — **S**
   - Neden: Bellis'te var; seri kaybı en duygusal an. Mevcut hatırlatma altyapısının üzerine kurulur.
6. **Arkadaşına Meydan Oku (Düello tarzı, Faz 4'teki maddenin genişletilmiş hali):** Aynı bulmaca kodu paylaşılır, iki taraf asenkron çözer; süre + hata + temiz/yardımlı karşılaştırması. Sohbet yok. — **M**
   - Neden: Kelime Oyunu Düello ve Kelimelik asenkron modeli Türkiye'de kanıtlı; canlı mod havuz olmadan çalışmıyor (Çengel Vakti). v1'de deep link yerine kısa kod yeterli.

**Orta**
7. **Arkadaş / grup sıralaması:** Davet koduyla özel grup, günlük bulmaca süresi (temiz çözümler önce); WhatsApp'a "grup kartı" paylaşımı. Grup kurmak ücretsiz. — **M–L**
   - Neden: NYT Mini tablosu, Puzzmo kulüpleri (ücretsize döndü); WhatsApp, Puzzmo'nun Slack/Discord kancasının yerel karşılığı (çıkarım).
8. **İstatistik sayfası:** Çözülen, çözüm oranı, mevcut/en uzun seri, ortalama/en iyi süre, süre dağılım grafiği. — **M**
   - Neden: NYT, Strands, Punto ("İstatistiklerim"). Histogram NYT'de "çubuk grafik" olarak doğrulandı; ayrıntısı doğrulanmadı.
9. **Kurşun kalem modu + isteğe bağlı Autocheck:** Kalem zaten Faz 1'de; Autocheck ayarı açıksa çözüm "yardımlı" sayılır. — **S–M**
   - Neden: NYT; WizPie'de anında doğru/yanlışın kaldırılmasına tepki, iOS İnternetsiz'de anında yeşil övülüyor.
10. **Zorluk katmanları / "Usta":** Paketlerde Kolay–Orta–Zor etiketi ve günlüğe haftalık zorluk artışı ya da ayrı "Usta" bulmacası. — **M**
    - Neden: Çengel Vakti "Usta", Vartix 4 seviye, NYT haftaiçi artış; Bellis, Vartix, WizPie Kare, Berni'de "çok kolay" yorumları.
11. **Mini günlük (5x5):** 1–2 dakikalık giriş bulmacası, aynı seri/profil altında. — **M**
    - Neden: NYT Mini (paywall öncesi giriş kapısı), Yogurt günlük mini, Çengel Vakti "Isınma". Çok formatlı oynayan abone daha iyi tutuluyor (NYT).
12. **Mevsimsel etkinlik ve görsel mevsimsellik:** Yılbaşı/Ramazan/bayram gibi dönemlere özel takvim, tema ve küçük ödül. — **M**
    - Neden: Çözmece Yılbaşı Takvimi, Tipo mevsimsel ekran (yorumlarda övülüyor), Wordscapes sezonluk etkinlikleri. Bu yılbaşı için zaman dar; ilk hedef 2027 olabilir (tahmin).
13. **Anagram modu tasarımı (mevcut "yakında" kartı):** Harf çemberi, 4→7 harf kademeli; bulunan kelimeler küçük ızgaraya yerleşir (WoW modeli); bonus kelimeler "kumbara"da birikip altına döner; "Karıştır" ücretsiz, "Harf aç" altın/ödüllü reklam. — **L**
    - Neden: Türkiye'de anagram fiilen Gezmece (24M+, tahmini) ve WoW ile temsil ediliyor; saf tek kelime anagramlar niş.

**Düşük / ileride**
14. **Kareli Plus (önce tek seferlik):** Ücretsiz kalanlar: günlük, paylaşım, sosyal. Plus: 31 günden eski arşiv + Pazar Eki arşivi, ayrıntılı istatistik/çözüm analizi, reklamsız. Tek seferlik ~99,99–399,99 ₺ bandı; Bölüm 2C'deki aylık/yıllık abonelik ikinci aşama. — **M**
    - Neden: NYT "derinlik ücretli" modeli; Çengel Vakti Plus tek seferlik; Türk kullanıcı tek seferliği tercih ediyor (çıkarım).
15. **Erişilebilirlik (TalkBack):** Izgara hücreleri ve ipuçları için anlamlı etiketler, ekran okuyucuyla çözülebilir akış. — **M–L**
    - Neden: Yalnızca Yogurt (iOS) VoiceOver iddia ediyor; Gezmece'de eksikliği şikâyet ediliyor; yaşlı kitle. Android'de rakipsiz alan.
16. **Çözüm sonrası analiz ("Kareli Bot"):** İpucu başına süre, kullanılan yardım, medyana göre kıyas. — **M**
    - Neden: Wordle Bot / Cross Bot NYT'de popüler ücretli özellik; Plus için aday.
17. **Günün bulmacası istatistik paylaşımı:** "Bugünün en zor kelimesi", ortalama süre gibi spoilersız kartlar. — **S**
    - Neden: Wordle Türkçe'nin şehir sıralaması verisi basında ilgi gördü (2022, eski veri).
18. **Aylık koleksiyon:** Günlükleri tamamlayana aylık koleksiyon parçası (ör. konsept kartı). — **M**
    - Neden: Wordscapes fotoğraf albümü; son parçanın çok nadir olması şikâyet konusu, oranlar cömert tutulmalı.

### 6.5 Kaçınılacaklar

- Bulmaca ortasında, uzun ya da kapatılınca Play Store'a yönlendiren reklam; reklam sayısını zamanla artırmak (CodyCross, Planck, WizPie Kare).
- Sonraki bölümü para/altın duvarının arkasına koymak (Planck şikâyeti).
- Mağazada "reklamsız" deyip Play bayrağında "reklam içerir" görünmesi (Birol).
- Ödenen ürünün yansımaması, "Satın alımları geri yükle"nin çalışmaması (Birol, Kelimelik/Şikayetvar).
- Tekrarlanan soru/bulmaca, YZ ile denetimsiz hızlı içerik üretimi (Tipo).
- Marka sorusu ("deterjan markası" tipi) ve sözlükle uyumsuz kelimeler.
- Moderasyonsuz serbest sohbet (Kelimelik taciz şikâyetleri); gerekirse yalnızca hazır mesaj/emoji.
- Oyuncu havuzu yokken canlı çok oyunculu mod (Çengel Vakti).
- İlerlemeyi üçüncü taraf bir girişe bağlayıp kaybettirmek (CodyCross Facebook); seri verisini her zaman yedeklemek.
- Sosyal özellikleri ücretli yapmak (Puzzmo bundan geri döndü); çocuklara uygunsuz reklam içeriği (CodyCross) — reklam açılırsa içerik filtresi sıkı tutulmalı.

---

## 7. Sıradaki Sürümler (23 Aralık 2026)

Bölüm 6.4'teki önerilerden seçilen kısa liste. Başlamadan önce her madde [URUN_SPEC](URUN_SPEC.md) içine kabul kriteriyle yazılır.

### `v1.0.8`: küçük ama etkili eklemeler
- [ ] **Hatalı soruyu bildir:** Soru kartından yanlış soru veya cevap bildirme. Yanlış sorular rakip yorumlarında en sık geçen şikâyetlerden biri, bizde bildirme yolu yok. Kayıt Firestore'a yazılırsa kurallar, gizlilik politikası ve Veri Güvenliği formu da güncellenir. — **S**
- [ ] **"Serin bozulmak üzere" bildirimi:** Serisi olan oyuncu günlüğü çözmediyse akşam ikinci bir hatırlatma. Yalnızca Günlük Hatırlatma'yı açmış oyuncuya gider. — **S**
- [x] **Play'de puan isteme (`in_app_review`):** `v1.0.7`'ye alındı. En az 3 bulmaca bitirildikten sonra, üç yıldızlı bir bitişte bir kez. Hatadan veya yarım bırakılan bölümden sonra sorulmaz. — **S**

### `v1.0.9`: yeni mod
- [ ] **Karışık Harf (M-1):** Satırda `AZOK` yazar, oyuncu `KOZA` yapar. Kabul kriterleri URUN_SPEC Bölüm 7'de hazır, yeni kelime yazmak gerekmez. — **M**

### Sonra
- [ ] **Arkadaşına Meydan Oku:** Aynı bulmaca, süre karşılaştırması, WhatsApp'tan davet. — **M**
- [ ] **Bugünün 5 Kelimesi (M-2):** Kelime Defteri'ndeki İngilizce kelimeleri 1, 3 ve 7 gün arayla yeniden sorar. — **S**

### Tarihi olan iş
- [ ] **Yeni günlük bulmaca takvimi, en geç 1 Mart 2027:** Uygulamadaki takvim 30 Mart 2027'de bitiyor. Yenisi eklenmezse 15 bulmacalık yedek havuz dönmeye başlar. — **M**
