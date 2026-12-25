# Kareli: Ürün ve Davranış Spec'i

[DESIGN_SPEC.md](DESIGN_SPEC.md) görünüşü, bu belge davranışı bağlar. Çalışma sırası şöyledir: önce madde ve ölçülebilir kabul kriteri yazılır, sonra kod ve test. Commit mesajları madde kodunu taşır.

**Durum işaretleri:** ✅ yapıldı ve testi var · 🟡 kod hazır, sunucuya yüklenmesi gerekiyor · ⬜ yapılmadı

**Ölçüm tarihi:** 22 Aralık 2026, sürüm `1.0.5+6`

---

## 1. Güvenlik ve veri (G)

| Kod | Bulgu | Kabul kriteri | Durum |
|---|---|---|---|
| G-1 | Çıkış yapmışken "Tüm İlerlemeyi Sıfırla" denip aynı hesaba dönülünce boş profil bulut yedeğinin üzerine yazılıyordu. | Misafirken yapılan sıfırlama hiçbir hesabın bulut yedeğini silmez. Tekrar girişte yedek geri gelir. Giriş yapmışken sıfırlama eskisi gibi bulutu da sıfırlar. | ✅ |
| G-2 | Sıralama kaydı veya bulut yedeği silinemezse hata yutuluyor, oyuncuya "silindi" deniyordu. Hesap gittikten sonra kayıt artık silinemez. | Hesap silmede iki silme de doğrulanır. Biri başarısızsa hesap silinmez ve oyuncu uyarılır. Katılım kapatılırken silme başarısızsa istek cihazda saklanır, bağlantı gelince yeniden denenir. | ✅ |
| G-3 | Oyuncu adı herkese açık. Küfür, bağlantı veya görünmez karakter süzülmüyordu. | Sıralamada uygunsuz ad yerine "Oyuncu XXXX" görünür. Süzgeç hem gönderirken hem listelerken çalışır. | ✅ |
| G-4 | Kurallar geçmiş veya gelecek tarihe skor yazılmasına ve bütün oyuncuların kayıtlarının topluca okunmasına izin veriyordu. | Skor yalnızca tahtanın gününde yazılır (saat dilimi payıyla). Tahtalar arası sorgu yalnızca kişinin kendi kayıtlarını döndürür. Profil belgesine yalnızca bilinen alanlar yazılır. | 🟡 |
| G-5 | Bulut profili her harf için dizin kaydı üretiyor. Firestore sınırı belge başına 40.000. Bütün tahtalar yaklaşık 21.000, her günlük yaklaşık 100 kayıt ekliyor. Her gün oynayan biri 6 ay kadar sonra sınırı aşar ve yedekleme sessizce durur. | Biten bulmacanın harfleri saklanmaz. `users.profile` dizinden çıkarılır. | 🟡 |
| G-6 | Uygulama her türlü bağlantıyı açabiliyordu. | Yalnızca `https` adresleri açılır. | ✅ |
| G-7 | Sıralamaya katılmış oyuncu "Tüm İlerlemeyi Sıfırla" deyince katılım kapalı görünüyor, herkese açık kayıtları ise listede kalıyordu. | Sıfırlama katılım ayarını değiştirmez. Katılım yalnızca oyuncu kapatınca kapanır ve kayıtlar o zaman silinir. | ✅ |
| G-8 | Gizlilik metni "misafirken cihaz dışına veri çıkmaz" diyordu, oysa günlük bulmaca Firebase'den iniyor. Profil fotoğrafı bağlantısı, Android yedeği, saklama süresi, yurt dışı işleme ve KVKK hakları yazmıyordu. | [Gizlilik politikası](docs/privacy-policy.html) ve [silme sayfası](docs/delete-account.html) kodun gerçekten yaptığını anlatır. Yeni veri türü eklenince aynı commit'te güncellenir. | ✅ |

**🟡 maddeler:** Kural ve dizin değişiklikleri `firebase deploy --only firestore:rules,firestore:indexes` ile yüklenince geçerli olur. Kurallar Firestore öykünücüsünde denenmedi. Yüklemeden sonra bir test hesabıyla sıralamaya kayıt, listeleme ve katılımı kapatma akışları denenmeli.

## 2. Oynanış hataları (H)

| Kod | Bulgu | Kabul kriteri | Durum |
|---|---|---|---|
| H-1 | Son harfte uygulama kapanırsa tahta dolu ama "bitmedi" kaydediliyor, bulmaca bir daha bitirilemiyordu. | Dolu ve doğru kaydedilmiş tahta açılınca tamamlanır, ödül bir kez verilir. | ✅ |
| H-2 | Kayıtlı yanlış harf, sonradan eklenen açık harfin üzerine yazılıp kilitlenirse tahta çözülemez hâle gelir. | Açık ve kilitli kareler yüklemede her zaman doğru harfi gösterir. | ✅ |
| H-3 | `TIPI` cevabı yanlış yazılmış. | Cevap `TİPİ`. | ✅ |

## 3. Zorluk ve oyuncuyu oyunda tutma (Z)

Ölçü **beklenen takılma**dır: ortalama bir oyuncunun bulmacayı bitirmek için kaç kez Harf ipucuna ihtiyaç duyacağı. [tools/difficulty_report.py](tools/difficulty_report.py) hesaplar. Katsayılar varsayımdır, gerçek oyuncu verisi değildir. Tahtaları birbiriyle karşılaştırmak için güvenilirdir, mutlak sayı olarak değil.

| Kod | Bulgu | Kabul kriteri | Durum |
|---|---|---|---|
| Z-1 | "Zorlu" (3,15) ile "Usta" (3,03) arasında fark yok, ikisinde de hiç açık harf yok. Türkiye 11 "Kolay" etiketli ama takılma 2,2. | Paketlerde ortalama takılma Başlangıç < Kolay < Orta < Zorlu < Usta sırasındadır. "Kolay" bir tahta ortalama "Orta"dan zor değildir. | ✅ |
| Z-2 | Yedek günlükte "Zorlu" (0,94) "Orta"dan (1,60) kolay. | Günlük etiketleri ölçülen zorluğa göredir. | ✅ |
| Z-3 | Bölümler tek tek açılıyor. Zorluk karışık olduğu için 5. bölümde 10×10 bir tahtaya takılan oyuncunun altın harcamadan başka yolu yok. | Her pakette çözülmemiş en az iki bölüm ücretsiz açıktır. Aynı anda en çok üç açık bölüm kuralı sürer. | ✅ |

**Sonuç (uygulandı, önce → sonra):** Kolay 0,64 → 0,55 · Orta 1,51 → 1,35 · Zorlu 3,15 → 2,29 · Usta 3,03, değişmedi. En zor "Kolay" bölüm 2,22'den 1,34'e indi. Yedek günlükte Kolay 0,62, Orta 1,14, Zorlu 1,71. Sırayı `python tools/difficulty_report.py` denetler, bozulursa hata verir.

**Rakiplerden gelen sınır:** Rakip yorumlarında "çok kolay" şikâyeti de var ([yol haritası, 6.2](MONETIZATION_AND_GROWTH_ROADMAP.md)). Bu yüzden Usta tahtalar bilerek zor kalır, açık harfleri yoktur.

**Ekonomi:** Kelime artışıyla ipucusuz biten bir paket bölümü ortalama 38 yerine 63 altın kazandırıyor. Bir Harf ipucu 10, bir Kelime ipucu 25 altından başlıyor. Reklam ve satın alma olmadığı için şimdilik değiştirilmedi. Satın alma eklenmeden önce yeniden ayarlanmalı.

## 4. İçerik (K)

| Kod | Bulgu | Kabul kriteri | Durum |
|---|---|---|---|
| K-1 | Canlı Firestore'da hiç günlük bulmaca yok. Oyuncular 15 günde bir başa dönen yedek havuzu görüyor. Hazır takvim yalnızca `tools/` içinde duruyor. | 90 günlük takvim uygulamayla gelir, Firestore boş olsa da 31 Aralık 2026 – 30 Mart 2027 arasında her gün farklı bulmaca çıkar. 31 günlük arşivde cevap tekrarı olmaz. Yarım kalmış günlükler kendi tahtasıyla açılır. | ✅ |
| K-2 | Mini Sprint 16 tahtaya düşmüş. Havuzu çözülmüş 5×5 bölümlerle büyüten kod, paketlerde 5×5 kalmadığı için çalışmıyor. | En az 40 tahta. Tahtalar bitmeden tekrar etmez, önceki turda görülenler sona atılır. | ✅ |
| K-3 | Günün Bulmacası takvimi artık uygulamanın içinde, yine de internet olmadan açılmıyor. | Bağlantı yokken takvimdeki günlük oynanır, sıralama kaydı yalnızca bağlantı varken gönderilir. Ürün kararı bekliyor. | ⬜ |

**Genel kural:** Paketler, Anagram, yedek günlük, Pazar Eki, Dev ve Mini Sprint arasında bir cevap ve bir tanım yalnızca bir kez geçer. Testler denetler.

## 5. Performans (P)

| Kod | Bulgu | Kabul kriteri | Durum |
|---|---|---|---|
| P-1 | Her harfte bütün profil diske yazılıyor. Kayıt, biten bulmacaların harfleriyle büyüyor. | Biten bulmacanın harfleri kayıttan çıkar (G-5 ile aynı değişiklik). Üst üste gelen kayıtlar birleştirilir, son hâl her zaman yazılır. | ✅ |
| P-2 | Açılışta içerik dosyaları sırayla okunuyor. | Dosyalar aynı anda okunur. | ✅ |

---

## 6. Karşılama ve yenilikler (T)

Görüldü bilgisi yalnızca telefonda tutulur, oyun ilerlemesine ve bulut yedeğine girmez. Yeni sürüm hazırlama adımları [release_notes.dart](lib/core/releases/release_notes.dart) dosyasının başındadır.

| Kod | İhtiyaç | Kabul kriteri | Durum |
|---|---|---|---|
| T-1 | Yeni oyuncu oyunun nasıl oynandığını ve neler sunduğunu bilmiyor. | İlk açılışta 5 sayfalık tanıtım turu çıkar. Bitirilince, "Geç" denince veya ilk sayfada geri tuşuna basılınca bir daha çıkmaz. Yarıda uygulama kapatılırsa görülmüş sayılmaz. | ✅ |
| T-2 | Güncelleyen oyuncu nelerin değiştiğini görmüyor. | Yenilikler ekranı güncellemeden sonraki ilk açılışta bir kez çıkar. Atlanan sürümlerin notları birlikte, en yeni üstte gösterilir. Notu olmayan sürümde ekran çıkmaz. | ✅ |
| T-3 | İki ekran üst üste gelmemeli, eski oyuncu tanıtımla uğraşmamalı. | Yeni kurulumda yalnızca tur, güncellemede yalnızca Yenilikler çıkar. İlerlemeyi sıfırlamak veya hesabı silmek ikisini de geri getirmez. | ✅ |
| T-4 | Sürüm numarası iki yerde duruyor. Biri unutulursa Yenilikler hiç çıkmaz. | `pubspec.yaml` ile `BrandConfig` aynı değilse test hata verir. | ✅ |
| T-5 | Yazıyla anlatılan tur okunmadan geçiliyordu, soru kartının yeri de yanlış anlatılıyordu. | Oyuncu turda harf yazar, ipucu dener, tema ve yazı boyutunu seçer; denemeler altın veya ipucu harcamaz. Turda anlatılan her şey uygulamadakiyle aynıdır. Son buton ilk bulmacayı açar. | ✅ |
| T-6 | Play'de puan yok, memnun oyuncuya sorulmuyor. | En az 3 bulmaca bitirmiş oyuncu bir bulmacayı üç yıldızla bitirip sonuç penceresini kapatınca Google Play'in puan penceresi istenir. Telefon başına bir kez istenir; ilerlemeyi sıfırlamak veya hesabı silmek yeniden istetmez. İnternet yoksa hak harcanmaz. Pencere sonraki ekrana geçişi bekletmez, önünde "Beğendin mi?" gibi bir soru yoktur ve puan karşılığı ödül verilmez. | ✅ |

---

## 7. Yeni mod adayları (M)

Sıralama üç soruya göre: Yeni içerik gerekiyor mu? Rakiplerde karşılığı kanıtlanmış mı? Kareli'nin sakin, gazete tarzına uyuyor mu?

| Sıra | Mod | Nasıl oynanır | Yeni içerik | Büyüklük |
|---|---|---|---|---|
| 1 | **Karışık Harf** | Tahtada her satırda harfleri karışmış bir kelime durur (`AZOK`). Oyuncu harfleri sürükleyip doğru sıraya koyar (`KOZA`). | Gerekmez, eldeki cevap ve tanımlar kullanılır | Küçük–orta |
| 2 | **Bugünün 5 Kelimesi** | Kelime Defteri'nden zamanı gelen 5 İngilizce kelime, Türkçe anlamından yazılır. 1, 3 ve 7 gün sonra tekrar sorulur. | Gerekmez | Küçük |
| 3 | **Arkadaşına Meydan Oku** | Günlük bulmaca süresi paylaşılır, arkadaş aynı tahtada geçmeye çalışır. | Gerekmez | Küçük |
| 4 | **Isınma** | Günün Bulmacası'ndan önce süresiz 5×5 tahta. | Günde bir tahta | Orta |
| 5 | **Dörtlü Gruplar** | 16 kelime, ortak konusuna göre dört gruba ayrılır (dört Yeşilçam oyuncusu, dört göl…). | Elle hazırlanmış gruplar | Orta |

**Önerilen: M-1 Karışık Harf.** Oyunun sahibinin ilk fikri buydu. Yeni kelime yazmadan başlar ve Anagram'dan farklıdır: Anagram'da tek harf havuzundan çok kelime çıkar, burada her satır kendi kelimesidir.

### M-1 kabul kriterleri (taslak)

1. Bir tahtada aynı uzunlukta olması gerekmeyen 6–8 satır vardır, en az üç satır 5 harf veya daha uzundur.
2. Karışık hâl cevabın kendisi değildir ve oyunun kelime listesindeki başka bir kelimeyi vermez.
3. Aynı harflerden geçerli ikinci bir kelime çıkıyorsa (`KALEM` / `KELAM` gibi) o cevap kullanılmaz.
4. Tanım ilk başta kapalıdır. Oyuncu isterse açar, açılan satır yıldızı bir düşürür.
5. Tanımlar oyuncunun çözmediği paket bölümlerinin cevabını ele vermez. Yalnızca çözülmüş bölümler ve ayrılmış havuz kullanılır.
6. Sürükleme tek elle çalışır, dokunarak yer değiştirme de vardır.

### Ölçüm ihtiyacı

Uygulamada kullanım ölçümü yok. Bu yüzden "oyuncuyu bağlıyor" gibi bir sonuç şu an kanıtlanamaz. Yeni moddan önce ya da onunla birlikte bölüm başlama, bitirme ve ipucu sayıları ölçülmeli. Bu, gizlilik politikası ve Play veri güvenliği formunda değişiklik gerektirir ve ürün sahibinin kararıdır.
