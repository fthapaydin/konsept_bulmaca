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
- [ ] **İlk Açılış Mini Turu:** Yeni oyuncuya ilk oyunda 3 kısa ipucu balonuyla (yön değiştirme, kesişen ipucu, Geri Al) mekanikleri 10 saniyede tanıtan tek seferlik rehber.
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
