# Yarım Kalan İşler — Kareli (devir notu)

Bu not, işi devralacak bir geliştiriciye ya da yapay zekâ ajanına yazıldı.
Her madde kendi başına anlaşılır; sırayla ya da ayrı ayrı yapılabilir.
**Son güncelleme:** 18 Aralık 2026 · **Dal:** `fix/economy-exploits-and-ui-cleanup` · **Sürüm:** `1.0.4+5`

---

## 0. Projeyi tanı (önce bunu oku)

- **Uygulama:** Flutter ile yazılmış Türkçe kare bulmaca oyunu "Kareli". Android paket adı `fatalsoft.kbulmaca`.
- **Arayüz:** `material_ui` paketi kullanılıyor; import satırı `package:material_ui/material_ui.dart`.
- **Durum yönetimi:**
  - Tüm durum tek bir `ChangeNotifier` içinde: [lib/state/app_state.dart](lib/state/app_state.dart).
  - Ekranlar `ListenableBuilder(listenable: appState)` ile yeniden çiziliyor.
- **Profil alanları:** Oyuncu profili `PlayerProfile` modelinde ([lib/models/puzzle_models.dart](lib/models/puzzle_models.dart)). Yeni bir alan eklerken altı yere dokunman gerekir:
  - constructor
  - alan tanımı
  - `copyWith`
  - `toJson` ve `fromJson`
  - [lib/core/models/profile_merger.dart](lib/core/models/profile_merger.dart)
  - `AppState` içindeki iki sıfırlama: `resetAllProgress` ve hesap silme
- **Renkler:** `AppPalette` ([lib/core/theme/app_theme.dart](lib/core/theme/app_theme.dart)) renkleri getter olarak veriyor, çünkü koyu tema var.
  - `const` ile ya da `static final` alanlara önbelleğe alma; tema değişince eski renkte kalır.
  - Dolgu ve buton arka planı için `AppPalette.inkFill`, üzerindeki yazı için `AppPalette.onInk` kullan.
- **Testlerde servisler:** Testler gerçek servisler yerine sahtelerini veriyor. Yeni bir servis eklersen [test/widget_test.dart](test/widget_test.dart) içindeki `_createSilentAppState`'e de NoOp ya da sahte sürümünü ekle. Şu an verilenler:
  - `NoOpReminderService`
  - `NoOpLeaderboardService`
  - `NoOpCloudSyncService`
  - `OfflineAuthService`
  - `StaticConnectivityService`
  - `clock:` (tarihi sabitlemek için)
- **Kontrol komutları:** Her değişiklikten sonra ikisi de temiz çıkmalı:
  ```powershell
  flutter analyze
  ```
  ```powershell
  flutter test
  ```
  Son durumda bütün testler geçiyordu.
- **Bulmaca içeriği:**
  - İçerik `assets/puzzles/*.json` dosyalarında.
  - Bu dosyalar `tools/generate_puzzles.py` ile üretiliyor.
  - İçerikte bir düzeltme yaparsan hem JSON'a hem araçtaki kelime bankasına uygula; yoksa yeniden üretimde düzeltme kaybolur.
  - Python'u kendi araç klasöründen çalıştır (`cd tools && python generate_puzzles.py --sunday-only`); başka bir klasörden çalıştırınca `extra_word_banks` modülünü bulamaz.
- **Satır sonları:** Bazı dosyalar CRLF, bazıları LF. Betikle düzenlerken dosyanın mevcut satır sonunu koru.
- **Kullanıcının çalışma kuralları:**
  - Her adım ayrı bir commit olmalı.
  - Push etme ve Firebase'e deploy etme; bunları kullanıcı kendisi yapıyor.
  - Commit mesajının sonuna şu satırı ekle: `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`

---

## 1. Firestore kurallarını ve indekslerini yükle (kullanıcı yapacak)

**Durum:** Liderlik tablosunun ("Günün Sıralaması") kodu commit `76bd74f` ile eklendi. Ama [firestore.rules](firestore.rules) ve [firestore.indexes.json](firestore.indexes.json) **henüz sunucuya yüklenmedi**. Yüklenmeden canlıda süre gönderme ve kayıt silme çalışmaz; uygulama hata vermez ama kayıtlar sessizce düşer.

**Yapılacak:** Firebase projesi `ekare-kbulmaca`. Proje kökünde şunu çalıştır:

```powershell
firebase deploy --only firestore:rules,firestore:indexes
```

**Kontrol:**
1. Gerçek bir cihazda Google ile giriş yap.
2. Profil → **Sıralamaya Katıl** seçeneğini aç.
3. Günün Bulmacası'nı ipucusuz çöz.
4. Firebase konsolunda `daily_scores/{YYYY-MM-DD_puzzleId}/entries/{uid}` belgesinin oluştuğunu gör.
5. Katılımı kapat; belgenin silindiğini gör.

---

## 2. Play Console Veri Güvenliği formunu güncelle (kullanıcı yapacak)

Liderlik tablosu yeni bir veri türü getirdi. Bu veri herkese açık görünüyor ve katılım isteğe bağlı. Kopyalanacak metin [store_listing/play_store_texts_tr.md](store_listing/play_store_texts_tr.md) dosyasının "Veri Güvenliği" bölümünde, "Uygulama etkinliği" maddesinde.

Gizlilik politikası güncel: [PRIVACY_POLICY.md](PRIVACY_POLICY.md), [docs/privacy-policy.html](docs/privacy-policy.html) ve [docs/delete-account.html](docs/delete-account.html). Web sitesi `docs/` klasöründen yayımlanıyorsa, sitenin de yeniden yayımlanması gerekir.

---

## 3. Liderlik tablosu ekranlarını görsel olarak kontrol et

**Durum:** Liderlik ekranının (`Günün Sıralaması`), ana ekrandaki "Sıralama" bağlantısının ve Profil'deki "Liderlik Tablosu" kartının ekran görüntüleri alınırken iş durduruldu; bu ekranlar **hiç gözle kontrol edilmedi**. Bu arada başka commit'ler de geldi: ana ekran açılışı ve sonuç diyaloğu değişti.

**Nasıl yapılır:** Commit'lenmemiş bir yardımcı test dosyası hazır: `tools/tmp_dark_capture_test.dart`.
- İçindeki `board light` ve `board dark` testleri sahte bir giriş yapmış kullanıcı (`_SignedAuth`) ve sahte bir sıralama listesi (`_Board`) kullanıyor.
- Testler ana ekranı, sıralama ekranını (katılmadan önce ve sonra) ve Profil kartını PNG olarak kaydediyor.

```powershell
flutter test tools/tmp_dark_capture_test.dart --plain-name board --update-goldens
```

**Bakılacaklar:** Görüntüler `tools/tmp_shots/{light,dark}_lb_*.png` dosyalarına düşer. Şunları kontrol et:
- Açık ve koyu temada yazılar okunuyor mu?
- Ana ekrandaki günlük kartta "Sıralama · Arşiv" bağlantıları sığıyor mu?
- Oyuncunun kendi satırı "(sen)" ve vurgulu çerçeveyle görünüyor mu?
- Profil'deki anahtar doğru çalışıyor mu?

**Olası sorun:**
- Yeni açılış ekranı (7,5 saniyelik splash) testte `pumpAndSettle` adımını uzatabilir ya da "Sıralama" yazısı bulunamayabilir.
- Böyle olursa testte splash'i atlatmanın yolunu `lib/main.dart` içinde ara; diğer testlerin nasıl geçtiğine bak.

**Bitince:** Sorun varsa düzelt ve ayrı commit at.

---

## 4. Günlük hatırlatmayı gerçek telefonda dene

**Durum:** Hatırlatma servisi ([lib/services/reminder_service.dart](lib/services/reminder_service.dart)) ve Profil'deki ayar ekranı hazır.
- Servis yalnızca Android'de çalışıyor ve `flutter_local_notifications` kullanıyor.
- Önümüzdeki 7 gün için her güne bir bildirim planlıyor; bildirim ID'leri 4100–4106.
- Ancak **hiçbir cihazda denenmedi**.

**Test adımları:**
1. Android 13 veya üstü bir cihaza kur.
2. Profil → Bildirimler → **Günlük Hatırlatma**'yı aç. Bildirim izni istenmeli.
3. Saati 2 dakika sonrasına ayarla. Günün Bulmacası'nı **çözme**.
4. Bildirim gelmeli. Pazar günü metni Pazar Eki'nden bahsetmeli.
5. Aynı gün bulmacayı çözersen o günün bildirimi iptal olmalı.
6. Telefonu yeniden başlat; bildirimler korunmalı.

İzni reddedersen anahtar kapalı kalmalı ve bir uyarı çıkmalı.

---

## 5. YENİ ÖZELLİK: Arkadaşına Meydan Oku

**Amaç:** Oyuncu Günün Bulmacası'nı çözdükten sonra süresini paylaşır. Arkadaşı aynı gün aynı bulmacayı çözüp o süreyi geçmeye çalışır.

**Önerilen en basit tasarım (sunucu gerektirmez):**

1. **Paylaşım metni:**
   - Sonuç diyaloğunda ([lib/widgets/completion_dialog.dart](lib/widgets/completion_dialog.dart)), sadece günlük bulmacada, mevcut "Sonucu Paylaş"ın yanına **"Meydan Oku"** butonu ekle.
   - Diyalog `game_screen.dart` içinden açılıyor; mevcut paylaşım kodu da orada, `onShare` içinde, `ShareCardFormatter` ve `ExternalUrlService.shareText` kullanıyor.
   - Paylaşılacak metin örneği:
     ```
     Kareli • Günün Bulmacası (2026-12-18)
     Bugünkü bulmacayı 03:12'de çözdüm ⭐⭐⭐ — sen geçebilir misin?
     https://play.google.com/store/apps/details?id=fatalsoft.kbulmaca
     ```
   - Paket adını elle yazma; `BrandConfig.androidPackageId` değerini kullan ([lib/core/brand/brand_config.dart](lib/core/brand/brand_config.dart)).
   - Metni üretmek için `ShareCardFormatter` dosyasına (`lib/core/utils/share_card_formatter.dart`) `formatChallenge(...)` adında bir fonksiyon ekle ve testini yaz.
2. **Bu sürümde yapılmayacak:**
   - Uygulamaya derin bağlantıyla dönüş ve hedef sürenin uygulamada gösterilmesi bu sürümde yok.
   - Bunun için ileride Android App Links ve `AndroidManifest.xml` intent filtreleri gerekir.
   - İlk sürüm sadece paylaşım metni olsun.
3. **Kurallar:**
   - Buton yalnızca **bugünün** günlük bulmacası için görünsün (`dailyDateKey == appState.todayDateKey`).
   - Süre `mm:ss` biçiminde olsun.
   - İpucu kullanıldıysa metin dürüst olsun; örneğin "(2 ipucuyla)" eklensin.
4. **Test:** Formatter için birim testi yaz. Mümkünse diyalogda butonun sadece günlük bulmacada çıktığını doğrulayan bir widget testi de ekle.
5. **Yol haritası:** [MONETIZATION_AND_GROWTH_ROADMAP.md](MONETIZATION_AND_GROWTH_ROADMAP.md) içindeki "Arkadaşına Meydan Oku" maddesini `[x]` yap.

---

## 6. Temizlik (en son yap)

- `tools/tmp_dark_capture_test.dart` ve `tools/tmp_shots/` klasörü geçici, sadece ekran görüntüsü almak için var. Madde 3 bitince ikisini de sil; commit'lenmemeleri gerekiyor.
- Mağaza ekran görüntüleri (`store_listing/screenshots`) koyu tema, Pazar Eki ve Sıralama gelmeden önce alınmıştı. İstenirse yenilenebilir; bu zorunlu değil.

---

## Bu turda tamamlananlar (bilgi için)

| Commit | İçerik |
|---|---|
| `18dcaa5` | Profil'e günlük hatırlatma ayarları (anahtar ve 24 saatlik saat seçici) |
| `45667a7` | **Pazar Eki:** Pazar günleri 10×10 bulmaca ve günlüğün iki katı altın. İçerik `assets/puzzles/sunday.json` dosyasında (12 bulmaca, haftalık döngü). |
| `76bd74f` | **Günün Sıralaması:** İsteğe bağlı liderlik tablosu. Sadece ipucusuz ilk çözüm sayılıyor ve gerçek ad yerine takma ad gösteriliyor. Katılımı kapatınca, çıkış yapınca ya da hesap silinince kayıtlar siliniyor. |
