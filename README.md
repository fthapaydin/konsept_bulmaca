# Kareli

Türkçe arayüzlü, Flutter ile geliştirilmiş Android kare bulmaca oyunu. Tematik paketler, Dev Bulmacalar ve Mini Sprint çevrimdışı oynanabilir. Günün Bulmacası, günlük arşiv ve Pazar Eki için internet bağlantısı gerekir.

## İçerik

Uygulamayla gelen **173 güncel bulmacada 1.986 farklı cevap** var. Bunlara ek olarak 31 Aralık 2026 – 30 Mart 2027 için 90 günlük takvimde 375 farklı cevap daha bulunur. Testler, içerik dosyaları arasında aynı yazılıştaki cevapların ve klasik bulmacalardaki soru metinlerinin tekrarlanmasını denetler.

| İçerik | Bulmaca | Cevap | Boyut |
| --- | ---: | ---: | --- |
| Yeşilçam Klasikleri | 20 | 240 | 6×6 – 10×10 |
| Türkiye & Mutfak | 20 | 228 | 6×6 – 10×10 |
| Genel Kültür & Bilim | 20 | 240 | 6×6 – 10×10 |
| İngilizce Kelime Avı | 20 | 260 | 6×6 – 10×10 |
| Günlük yedek havuz | 15 | 164 | 7×7 ve 8×8 |
| Pazar Eki | 12 | 204 | 10×10 |
| Mini Sprint | 40 | 198 | 5×5 |
| Dev Bulmacalar | 6 | 175 | 12×12, 15×15 ve 20×20 |
| Türkçe Anagram | 20 | 277 | 12×12 |
| **Toplam** | **173** | **1.986** | |

- Seviyelerde zorluk düz artmaz: kolay ve zor bölümler karışık gelir.
- Türkçe Anagramda bir seviyedeki tüm kelimeler tek bir 5–8 harfli havuzdan türetilir. Kelime anlamları gösterilmez. Gönderilen hedef kelime tahtadaki yerine otomatik yerleşir. Bilinen ek kelimeler tahtayı veya cüzdanı değiştirmez.
- Mini Sprint 90 saniye sürer. Her kelime 5 saniye, tamamlanan her tahta 15 saniye kazandırır. Pas geçmek 5 saniye götürür. Tahtalar bitmeden tekrar etmez, önceki turda görülenler sona atılır.
- İngilizce Kelime Defteri A1, A2, B1 ve B2 düzeyindeki kelimeleri Türkçe anlamlarıyla kaydeder. Arama, favori ve seviye filtreleri kart tekrarında da geçerlidir.
- Günün Bulmacası ilk bitirmede 2 kat, pazar günleri açılan Pazar Eki 4 kat bitirme ödülü verir. Günlük arşiv son 31 günün çevrimiçi içeriğini ya da uygulamayla gelen takvimi (`assets/puzzles/calendar.json`) gösterir. Takvim dışındaki günlerde son 15 gün için yerel havuz kullanılır. Döngü tamamlanınca yerel bulmacalar yeniden gelebilir.
- Eski kayıtları açmak için saklanan `assets/puzzles/previous.json` (1. baskı) ve `previous_v2.json` (2. baskı) ile tarihli çevrimiçi takvimler bu sayılara dahil değildir.

## Ödüller ve ipuçları

- İlk tamamlamada yıldız sayısına göre 10, 12 veya 14 altın ve 15, 30 veya 45 puan kazanılır. Günlük ve özel bulmaca bitirme çarpanları korunur.
- Günlük hediye 10 altın, ödüllü reklam 15 altındır. Mini Sprint'te yalnızca kişisel rekorla geçilen her 50 skor puanı için 1 altın ve her 4 skor puanı için 1 cüzdan puanı kazanılır (tur başına en fazla 20 altın ve 80 puan).
- 50 ve 150 altın paketlerinin dönüşüm oranı aynıdır (1 altın = 4 puan).

- Ücretsiz haklar bittikten sonra aynı bölümdeki harf ipucu bedeli sırasıyla 10, 15, 25, 40, 60, 85, 115 ve 150 altındır. Kelime açma 25 altından başlar. Altın yetersizse ve puan yeterliyse 1 altın karşılığı 4 puan kullanılır. Düğmedeki P, puanla ödemeyi gösterir.
- Art arda ipucusuz çözülen ilk dört kelime sırasıyla 1, 2, 3 ve 4 altın ile 5, 8, 12 ve 16 puan kazandırır. Üst sınır kelime başına 5 altın ve 20 puandır.
- Tamamlanan bir bölümü yeniden oynamak kombo ödülü kazandırmaz. Oyuncu yıldız rekorunu yükseltirse 5 altın ve 10 puan alır.

## Modüler Klasör Mimarisi
```text
lib/
├── core/
│   ├── brand/brand_config.dart       # Merkezi marka (Kareli) & modül tanımları
│   ├── economy/hint_pricing.dart     # Artan ipucu fiyatlandırma eğrisi
│   ├── models/notebook_models.dart   # Kelime Defteri & CEFR ayrıştırıcı
│   ├── models/profile_merger.dart    # Kayıpsız yerel + bulut birleştirme motoru
│   └── models/sync_basket.dart       # Çevrimdışı Senkronizasyon Sepeti (Outbox)
├── features/
│   ├── sprint/mini_sprint_screen.dart      # 90sn Mini Sprint hız modu
│   └── notebook/word_notebook_screen.dart  # İngilizce Kelime Defteri & Kart Tekrarı
├── models/                           # Bulmaca, arka plan ve görev modelleri
├── services/                         # Offline depo, depolama, özel ses & haptik motoru
├── state/                            # AppState ve GameController
├── screens/                          # Ana ekran, seviye haritası, oyun, Dev Bulmacalar, galeri
└── widgets/                          # Izgara, TR/EN klavye, konfeti, ödül & mağaza
```

## Komutlar

```bash
# Yerel bulmacaları yeni baskı olarak baştan üret (Mini Sprint değişmez).
# Önce yayımdaki tahtaları previous_vN.json olarak sakla, manifest'e ekle
# ve currentPuzzleEdition değerini artır.
python tools/generate_puzzles.py --relayout

# Eski takvimi koruyarak sonraki 45 günü ayrı bir dosyada üret
python tools/generate_firebase_dailies.py --start 2027-03-31 --days 45 --history assets/puzzles/calendar.json --output tools/yeni_takvim.json

# Firestore belge biçimini yerelde kontrol et
node tools/seed_daily_puzzles.mjs --dry-run --data assets/puzzles/calendar.json

# Özel ses efektleri (8 WAV) ve uygulama ikonlarını yeniden üret
python tools/generate_sounds.py
powershell -ExecutionPolicy Bypass -File tools/install_app_icon.ps1

# Statik analiz ve testler
flutter analyze --no-pub
flutter test --no-pub

# Android çalıştırma, release APK ve Google Play imzalı AAB derleme
flutter run
powershell -ExecutionPolicy Bypass -File tools/build_apk.ps1
powershell -ExecutionPolicy Bypass -File tools/build_release.ps1
```

Günlük takvim üretecinin varsayılan çıktı yolu `tools/firebase_daily_puzzles.json` olduğundan her yeni dönemde `--history` ve `--output` için farklı dosyalar kullanın. Yukarıdaki `--dry-run` komutu veri yayımlamaz.

## Geliştirici & İletişim
- **Geliştirici:** FatalSoft Inc.
- **Android Paket Adı (`applicationId`):** `fatalsoft.kbulmaca`
- **İletişim E-posta:** `fatalsoft.inc@gmail.com`
- **Gizlilik Politikası:** [Gizlilik politikası](https://fthapaydin.github.io/konsept_bulmaca/privacy-policy.html)
- **Hesap ve Veri Silme:** [Hesap silme](https://fthapaydin.github.io/konsept_bulmaca/delete-account.html)
- **Tasarım Sözleşmesi (Spec-Driven Development):** [DESIGN_SPEC.md](DESIGN_SPEC.md)
- **Firebase & Google ile Giriş Kurulumu:** [FIREBASE_KURULUM.md](FIREBASE_KURULUM.md)
- **Gelir & Büyüme Yol Haritası:** [MONETIZATION_AND_GROWTH_ROADMAP.md](MONETIZATION_AND_GROWTH_ROADMAP.md)
- [Uygulama incelemesi, rakip karşılaştırması ve ürün önerileri](INCELEME_VE_RAKIP_ANALIZI.md)
