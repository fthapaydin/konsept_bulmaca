# Kareli (`fatalsoft.kbulmaca`) — Google Play Mağaza Metinleri

Aşağıdaki metinler Google Play Console karakter sınırlarına ve mağaza politikalarına birebir uyumludur; doğrudan kopyalayıp yapıştırabilirsiniz.

---

## 1. Uygulama Adı *(maks. 30 karakter — 27/30)*
```text
Kareli: Günlük Kare Bulmaca
```
*(Kısa seçenek: `Kareli` — 6/30)*

---

## 2. Kısa Açıklama *(maks. 80 karakter — 78/80)*
```text
Yeşilçam, İngilizce, Türkiye ve genel kültür temalı kare bulmaca. İnternetsiz.
```

---

## 3. Uzun Açıklama *(maks. 4000 karakter — ~1463 karakter)*
```text
Gazetedeki kare bulmacayı telefonunuzda çözün. Kareli'de dört konulu paket, her gün yeni bir bulmaca ve kısa bir hız modu var.

PAKETLER
Her pakette 5×5'ten 8×8'e doğru zorlaşan 20 bulmaca var. Bir paketin içinde aynı kelime iki kez çıkmaz.
- Yeşilçam Klasikleri: Filmler, oyuncular ve replikler
- İngilizce Kelime Avı: A1–B1 seviyesinde günlük İngilizce kelimeler
- Türkiye & Mutfak: Şehirler, yöresel yemekler, tarih ve coğrafya
- Genel Kültür & Bilim: Uzay, sanat, spor ve teknoloji

GÜNÜN BULMACASI
Her gün yeni bir bulmaca gelir. Kaçırdığınız günleri arşivden çözebilirsiniz. Bir gün ara verirseniz Seri Kalkanı serinizi korur.

MİNİ SPRINT
90 saniyede art arda 5×5 bulmacalar çözün. Her doğru kelime 5 saniye, biten her bulmaca 15 saniye ekler.

KELİME DEFTERİ
İngilizce bulmacalarda çözdüğünüz kelimeler Türkçe anlamları ve seviyeleriyle deftere eklenir. Anlamları gizleyip kartlarla tekrar edebilirsiniz.

DEV BULMACALAR
12×12 ile 20×20 arası büyük bulmacalar siz ilerledikçe açılır. Tahtayı yakınlaştırıp kaydırabilirsiniz.

DİĞER
- Harf veya kelime açma, yanlış harfleri gösteren Kontrol
- İpucu almadan art arda bildiğiniz kelimelerde kombo ödülü
- 10 arka plan teması
- Çözümü ele vermeden sonucunuzu paylaşma
- Türkçe Q / F klavye, karanlık tema, yazı boyutu ayarı, isteğe bağlı günlük hatırlatma, kapatılabilen anında hata uyarısı ve kronometre
- İnternetsiz ve hesap açmadan oynanır. İsterseniz ilerlemenizi Google hesabınızla yedekleyebilirsiniz.

Soru ve önerileriniz için: fatalsoft.inc@gmail.com
FatalSoft Inc.
```

---

## 4. Mağaza Ayarları Özeti
- **Kategori:** Oyun → Kelime (`Word`)
- **Önerilen Etiketler (5 adet):** `Kelime`, `Kare Bulmaca`, `Çevrimdışı`, `Tek Oyunculu`, `Eğitici`
- **Geliştirici İletişim E-postası:** `fatalsoft.inc@gmail.com`
- **Gizlilik Politikası URL:** `https://fthapaydin.github.io/konsept_bulmaca/privacy-policy.html`
- **Fiyat:** Ücretsiz
- **İçerik Derecelendirmesi:** Herkes (3+)
- **Veri Güvenliği (Data Safety):** Misafir modunda veri toplanmaz, ama Google ile
  bağlanma seçeneği olduğu için formda **"Veri topluyor: Evet"** işaretlenmeli.
  Gizlilik politikasıyla aynı bilgiler:
  - **Kişisel bilgiler:** Ad, e-posta adresi, kullanıcı kimliği (UID). Amaç:
    *Uygulama işlevselliği* ve *Hesap yönetimi*. **İsteğe bağlı** (yalnızca Google ile bağlanınca).
  - **Uygulama etkinliği → Diğer işlemler:** Oyun ilerlemesi yedeği (bulmaca durumları,
    altın, yıldızlar). Amaç: *Uygulama işlevselliği*. **İsteğe bağlı.**
  - **Uygulama etkinliği → Diğer kullanıcı tarafından oluşturulan içerik / Oyun içi:** Liderlik
    tablosu kaydı (oyuncu adı/takma ad, çözüm süresi, yıldız, UID). Amaç: *Uygulama işlevselliği*.
    **İsteğe bağlı** (varsayılan kapalı, *Sıralamaya Katıl* açılınca). Diğer oyunculara görünür;
    kullanıcının kendi açtığı bu görünürlük Play tanımında "paylaşım" sayılmaz.
  - **Üçüncü taraflarla paylaşım:** Hayır (Firebase, Google'ın hizmet sağlayıcısı olarak işler).
  - **Aktarımda şifreleme:** Evet (Firebase bağlantıları HTTPS).
  - **Veri silme talebi:** Evet. Uygulamada *Profil ve Ayarlar → Hesabı ve Bulut Verilerini Sil*,
    web'de `https://fthapaydin.github.io/konsept_bulmaca/delete-account.html`.
  - Reklam (AdMob) eklendiğinde bu bölüm ve gizlilik politikası yeniden güncellenmeli.

---

## 5. Sürüm Notları — `v1.0.4` (`versionCode: 5`, maks. 500 karakter)

### Türkçe (`tr-TR` — 420/500 karakter)
```text
Kareli 1.0.4 yenilikleri:

• Pazar Eki: Her Pazar açılan 10×10 büyük bulmaca ve 2 kat günlük ödül eklendi.
• Günün Sıralaması: İsteğe bağlı günlük liderlik tablosu ve profil ayarı geldi.
• Profilde Günlük Hatırlatma saati seçimi ve bildirim ayarları eklendi.
• Her harf basışında bulmaca tahtasının büyüyüp küçülmesi sorunu giderildi.
• Yeni gazete konseptli açılış ekranı ve Google ile giriş kararlılık iyileştirmeleri.
```

### İngilizce (`en-US` — 345/500 karakter)
```text
What's new in Kareli 1.0.4:

• Sunday Edition: A bigger 10×10 weekly puzzle every Sunday with double daily rewards.
• Daily Leaderboard: Opt-in daily rankings & Profile toggle.
• Daily Reminder time picker in Profile settings.
• Fixed crossword board resizing on keypress, refreshed editorial splash, and improved Google Sign-In reliability.
```

---

## 6. Önceki Sürüm Notları — `v1.0.3` (`versionCode: 4`)

### Türkçe (`tr-TR` — 419/500 karakter)
```text
Kareli 1.0.3 yenilikleri:

• Karanlık Tema: Açık, Koyu ve Sistem görünüm seçeneği eklendi.
• Yazı Boyutu Ayarı: Daha rahat okuma için yazı büyütme seçeneği geldi.
• Günlük Hatırlatma: Seçtiğin saatte Günün Bulmacası bildirimi (çözdüysen gelmez).
• Yeni Ana Ekran Düzeni: Konsept Bulmaca, İngilizce Bulmaca ve yakında Anagram.
• Büyük bulmacalarda tahta sığdırma, daha sade ekranlar, Mini Sprint ve ekonomi düzeltmeleri.
```

### İngilizce (`en-US` — 354/500 karakter)
```text
What's new in Kareli 1.0.3:

• Dark Mode: Switch between Light, Dark, and System themes.
• Text Size Scaling: Larger text option for comfortable reading.
• Smart Daily Reminder: Optional notification at your chosen time (skipped if solved).
• Cleaner modular home layout, better large-board fit, Mini Sprint & economy fixes.
```
