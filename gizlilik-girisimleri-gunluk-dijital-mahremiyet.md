# Gizlilik girişimleri — dördüncü fikir havuzu

İlk üç havuz korunmaktadır: [ilk 25 fikir](./gizlilik-odakli-girisim-firsatlari.md), [15 ek fikir](./gizlilik-girisimleri-yeni-fikirler.md), [12 yaratıcı fiziksel kullanım fikri](./gizlilik-girisimleri-yaratici-qr.md). Bu çalışmada QR kod kullanılmadan da değer oluşturabilecek 14 yeni hipotez geliştirilmiştir. Fikirler gündelik, çoğu kez görünmez veri ifşasına odaklanır. Açık internet araştırması belirli ürünleri ve teknik alternatifleri doğrular; pazarın tamamında rakip bulunmadığı veya ticari talebin kesin olduğu iddia edilmez. Fiyat ve süreler küçük ölçekli pilot varsayımlarıdır.

| No | Fikir | Günlük problem | İlk ödeme yapan kesim | Ticari öncelik |
|---:|---|---|---|---|
| 53 | VeriFişi | Kişisel veri verdiğimiz yerleri ve veri türlerini unutmak | Küçük işletmeler ve gizlilik duyarlı kullanıcılar | Yüksek |
| 54 | ÖnceSor | Arkadaşının numarasını üçüncü kişiye izinsiz vermek | Profesyoneller, freelancer ve ekipler | Orta–yüksek |
| 55 | SesSade | Sesli mesajda fark edilmeden söylenen veya arka planda duyulan özel bilgiler | İçerik üreticileri, freelancer, bireyler | Yüksek |
| 56 | ZincirKes | Bir e-postayı iletirken geçmiş yazışmaları ve kişilerin bilgilerini açığa çıkarmak | KOBİ, danışman, çalışan | Çok yüksek |
| 57 | Yorumİzi | Harita ve mekân yorumlarından günlük rutin hakkında çıkarım yapılabilmesi | Tüketici, hassas profilli kullanıcı | Orta |
| 58 | BağlantıFreni | Paylaşılan URL'nin kişisel veya erişim sağlayan gizli parametreler içermesi | Freelancer, yazılım ve destek ekipleri | Yüksek |
| 59 | DevirTemiz | İkinci el akıllı cihaz satarken açık kalan hesaplar | İkinci el satıcıları, yenileme merkezleri | Yüksek |
| 60 | ÖzelAlarm | Bildirimde ilaç, terapi, borç veya kişisel etkinliğin başkalarınca görülmesi | Tüketici | Orta |
| 61 | ArkaSayfa | Dosyada görünmeyen yorum, eski düzenleme, gizli sayfa veya kişisel veri | Küçük ofis, danışman, finans ve İK ekibi | Çok yüksek |
| 62 | KörÇeviri | Çeviri veya yapay zekâya gönderilen kişisel belge ve mesaj | Çevirmen, öğrenci, profesyonel ve KOBİ | Yüksek |
| 63 | GaleriNöbeti | Galeride yıllarca kalan ve yedeklenen hassas belge/ekran görüntüleri | Tüketici ve saha çalışanı | Orta–yüksek |
| 64 | TekGöster | Telefonda tek bir fotoğraf göstermek isterken diğer resimlerin görülmesi | Tüketici | Orta |
| 65 | YanlışAlıcı | Yanlış kişiye veya yanlış iş/kişisel hesaptan mesaj gönderilmesi | KOBİ ve serbest çalışan | Yüksek |
| 66 | EskiNumara | Telefon numarası değişikliğinde eski numaraya açık kalan hesaplar | Operatör, tüketici, KOBİ | Orta–yüksek |

## 53. VeriFişi — kişisel veriyi nereye verdiğini gösteren yerel kayıt

Bir alışveriş sitesi, yemek uygulaması veya üyelik formuna girdiğinde ad, adres, doğum tarihi, telefon ve başka bilgiler paylaşılabilir. Birkaç ay sonra hangi şirketin hangi bilgiyi istediğini unutabilirsin. Tarayıcı uzantısı gerçekten gönderilen formun yalnız alan türlerini, site adını, tarihi ve kullanıcının belirttiği amacı cihazda kaydeder. Form gönderilmeden önce gereksiz görünen alanları işaretler, gönderimi kullanıcı yönetir. Alışveriş sonrasında gönderilen bilgi sınıflarını, örneğin telefon ve doğum tarihi, gösteren bir kişisel veri fişi çıkarır. Kullanıcının ham değerlerini kaydetmez ve bankacılık/şifre/OTP alanlarıyla çalışmaz.

- Örnek: Üç ay önce bir kafe kampanyasında telefonunu verdiğini kayıttan bulabilir, iletişim tercihlerini değiştirmek için ilgili sayfaya gidebilirsin. Pazarlama mesajının kesin kaynağı olduğu yönünde otomatik iddia yapılmaz.
- Rakipler: [Pryvc](https://business.pryvc.com/extension/), [SeeYourData](https://chromewebstore.google.com/detail/seeyourdata/jlnjfahjoobngfmpmcpmoiadddfbooha), [Formspill](https://chromewebstore.google.com/detail/formspill-website-privacy/nfmikodhbmphogmllefhefjgldhagikk), [Where's My Data?](https://addons.mozilla.org/en-US/firefox/addon/where-s-my-data/). Alan türü bazlı veri fişi ve paylaşım öncesi karar anına odaklanma Türkiye'deki küçük işletmeler ve bireyler için farklılaşma hipotezidir.
- İş modeli: Temel kayıt ücretsiz, yıllık 149–399 TL; şirketlere yerel tarayıcı politikası ve şeffaf form denetimi. 4–6 hafta MVP, $10–60/ay. Sınırlı alan erişimi, yerel depolama, form doğrulama ve manuel kayıt. Çok sayıda siteye erişim isteyen uzantının kendisi mahremiyet riski yaratabileceğinden izinler dar tutulur. Sistem, bir sitenin daha sonra üçüncü tarafla hangi bilgiyi paylaştığını kesin olarak bilemez.

## 54. ÖnceSor — başkasının numarasını paylaşmadan tanıştır

Birisi senden arkadaşının, tesisatçının, eski iş arkadaşının veya doktor tanıdığının numarasını isteyebilir. Rehberinden doğrudan gönderirsen aranan kişinin tercihine danışmadan kalıcı kişisel veri vermiş olursun. Uygulama kişinin iletişim bilgisini paylaşmak yerine bir tanışma isteği oluşturur. İsteği arkadaşına iletirsin. Arkadaşın talep sebebini görür, kabul ederse WhatsApp/e-posta/telefon gibi kendi seçtiği iletişimi doğrudan geri döner veya süreli mesaj kanalı seçer. Üç tarafın da uygulama kurması gerekmez.

- Rakipler: [BothConnect](https://bothconnect.com/) tanıştırma odaklı bir ürün; iletişim kartı ve doğrudan mesaj paylaşımı yakın çözümler. Buna ek olarak rehber verisi erişimi ve üçüncü kişi mahremiyeti konusu [CNIL mobil uygulamalar tavsiyelerinde](https://www.cnil.fr/sites/cnil/files/2025-05/recommendation-mobiles-app.pdf) ele alınır. İlk hipotez kullanıcının bütün rehberini yüklememesi, istenen kişiye mevcut iletişim kanalından kendi davetini gönderebilmesi ve açık seçimle bilgiyi paylaşmasıdır.
- Gelir: Temel ücretsiz, iş bağlantısı/serbest çalışan Pro 99–299 TL/yıl, ekip başı lisans. MVP 2–4 hafta, $10–50/ay. Üç rol, süreli bağlantılar, seçime bağlı doğrudan iletişim, spam kısıtı. Her tanışma üç taraflı organik büyüme fırsatı. Tüketicinin ücretli abonelik isteği henüz belirsiz.

## 55. SesSade — sesli mesajını göndermeden önce kontrol et

WhatsApp, Telegram ve e-posta ile sesli not gönderirken arkadan bir çocuğun ismi, evdeki bir konuşma, kart numarası veya iş yerindeki müşteri adı duyulabilir. Kullanıcı ses kaydını uygulamaya açıkça aktarır, yerel transkripsiyonla özel ifadeleri işaretler; seçtiği bölümleri sessize alır veya siler ve temiz kaydı paylaşır. Arka plan seslerinin ve anlaşılmayan konuşmaların rapora aday olarak eklenmesi ancak yeterli model doğruluğuyla sunulur. Önizleme her zaman gerekir.

- Rakipler: [WhatsApp sesli mesaj önizleme](https://faq.whatsapp.com/1044960269529733/), [WhatsApp View Once](https://about.fb.com/news/2023/12/whatsapp-view-once-voice-messages/), [CaseGuard](https://caseguard.com/help-center/manual/manual-audio-redaction-guide/), [Audo](https://audo.ai/audio-redaction). Tüketici için kısa, cihaz üstünde sesli not temizleme ve Türkçe kişisel veri adaylarıyla ayrışma araştırılabilir.
- Gelir: Ücretsiz kısa kayıtlar, Pro 199–399 TL/yıl, içerik üreticisi ve şirketler için toplu paket. MVP 5–8 hafta, cihazda çalışırsa $5–60/ay. Manuel zaman aralığı temizleme, cihaz üstünde konuşma tanıma, ses çıktısı, paylaşım menüsü. Başka uygulamanın kayıt ekranına yetkisiz sürekli mikrofon erişimi yapılmaz.

## 56. ZincirKes — iletilen e-postadan gereksiz yazışmaları çıkar

Bir fiyat teklifini, randevu onayını veya resmi yazıyı başka birine aktardığında aşağıdaki eski yazışmalar, adres listeleri, müşteri bilgileri ve yorumlar da aktarılabilir. Tarayıcı eklentisi iletme ekranında geçmiş zincirleri, gizli kalması gereken adresleri ve yeniden paylaşılan ekleri gösterir. Kullanıcı yalnız alıcıya gerekli mesaj parçasını seçer. Uygulama çalışan imzasından üçüncü kişinin telefonunu kaldırmayı veya metindeki e-postaları maskelemeyi önerebilir. Orijinali kendi gelen kutusunda kalır.

- Rakipler: [EmailThread](https://chromewebstore.google.com/detail/emailthread-print-full-em/edcobjnkmoaanhkfdinhjcbnemhamogb), [ThreadTrim](https://threadtrim.com.au/), genel güvenli e-posta paylaşım çözümleri ve yerleşik seçili metni iletme seçenekleri. Bu yüzden pazar tamamen boş değil. Farklılaşma, tek tıklık gönderim öncesi alıcıya göre zincir denetimi ve ham e-postaları dış sunucuya aktarmayan küçük ekip çözümüdür.
- Gelir: Aylık 99–299 TL/çalışan veya $5–12/ay; küçük danışmanlık, muhasebe, İK ekibi. MVP 3–6 hafta, $5–60/ay. İlk olarak tek e-posta web istemcisi için eklenti; ileri ek denetimi sonradan. E-postanın arşiv ve yasal saklama ödevleri korunur, temiz parça iletildiğini müşteri bilir.

## 57. Yorumİzi — kendi açık yorumlarından ortaya çıkan mahremiyet izlerini fark et

Yıllar içinde Google Maps'te bir restoran, okul, klinik, spor salonu ve market hakkında yaptığın yorumlar bir araya geldiğinde yaşadığın mahalle, iş yerin, ziyaret ettiğin sağlık kurumu veya günlük rutin hakkında tahmin yapılabilmesine yol açabilir. Kullanıcı yalnız kendi yorumlarını uygulamaya seçerek getirir. Cihazda tarih, konu ve yaklaşık bölge yoğunluğu denetlenir, kendisine hangi yorumların daha fazla hassas bilgi içerebileceği gösterilir. Yorum silme/düzenleme kararını kullanıcı platformun resmi ayarlarından gerçekleştirir.

- Rakipler: [Google Maps profil görünürlüğü ve katkılar](https://support.google.com/maps/answer/9514690?hl=en), [Google profil ayarları](https://support.google.com/maps/answer/15294714?co=GENIE.Platform%3DAndroid&hl=en), genel dijital ayak izi araçları. Araştırmada Türkiye'de yalnız kişinin kendi mekân yorumlarını bu şekilde değerlendiren belirli bir ürün tespit edilmedi. Yorumların herkese açık olduğu ve profil kısıtlamasının her yorumu her yerde gizlemeyebileceği Google'ın resmi açıklamasında belirtiliyor.
- Gelir: Ücretsiz tek seferlik tarama, yıllık 99–249 TL kişisel dijital ayak izi paketi, güvenlik farkındalık lisansı. MVP 3–5 hafta, $5–50/ay. Kendi verisini yükleme/elle seçme, cihaz üstünde sınırlı sınıflandırma, düzenleme kontrol listesi. Üçüncü kişileri takip etme veya haritalandırma özelliği sunulmaz. Gelir ve tekrar kullanım riski yüksek olabilir.

## 58. BağlantıFreni — gizli bilgi taşıyan bağlantıyı paylaşmadan önce fark et

İnternette bir bağlantı kopyaladığında, görünürde sıradan bir URL olsa bile müşteri kimliği, e-posta, kampanya referansı veya özel bir dosyaya erişim veren geçici token taşıyabilir. Uygulama sistem paylaşım menüsünde URL'yi yerel olarak analiz eder, kişisel bilgi ve erişim yetkisi taşıyabilecek parametreler hakkında uyarır. Zararsız takip parametreleri kullanıcının isteğiyle çıkarılır; imzalı giriş veya dosya bağlantısı bozulmaya çalışılmaz, açık paylaşım riski hakkında bilgilendirilir.

- Rakipler: [TidyURLs](https://www.tidyurls.org/blog/check-url-for-personal-information-before-sharing), [URL Anatomy](https://www.urlanatomy.com/), [WebLibre URL Cleaning](https://docs.weblibre.eu/privacy/url-cleaning.html) ve diğer link temizleyiciler. [LeakyLinks araştırması](https://shubhamagarwal.de/papers/leakylinks.pdf) URL tarama hizmetleriyle ilişkili gizlilik ve güvenlik risklerini inceler. Fırsat, erişim token'ına sahip bağlantıların cihaz üzerinde paylaşım anında işaretlenmesi ve şirket politikasıyla görünürlüğün kontrolüdür.
- Gelir: Tüketici temel ücretsiz, profesyonel 99–199 TL/ay, ekip ve tarayıcı uzantısı lisansı. MVP 2–4 hafta, $5–40/ay. Ürünün kendisi gizli URL'yi üçüncü parti tarama hizmetine göndermez, erişim yetkisini doğruladığını iddia etmez. Basit parola ve token kalıplarında yanlış negatifler mümkün olduğundan kullanıcıya önizleme sunulur. Kopyalanan link her daim potansiyel sır taşıyabilir.

## 59. DevirTemiz — bağlantılı cihazları yeni sahibine güvenli devret

İkinci el kamera, yazıcı, oyun konsolu, çocuk tableti, akıllı saat veya TV satarken cihazdaki hesap bilgileri, bağlı bulut hesabı, geçmiş görüntüler ve eşleştirilmiş cihazlar unutulabilir. Üreticinin resmi talimatlarına göre kullanıcıya cihaz modeli seçtirilir, uygun hesap ayırma ve sıfırlama adımları gösterilir. Alıcıya yapılan işlemlerin tarihli kontrol listesi verilir. O adımlar uygulanmadıysa kesin silme veya resmi temizleme sertifikası verilmez.

- Rakipler: [NCSC cihazları alıp satma güvenlik rehberi](https://www.ncsc.gov.uk/guidance/buying-selling-second-hand-devices), üretici fabrika ayarlarına döndürme araçları, [Swappa cihaz satış rehberi](https://swappa.com/blog/how-to-sell-used-smart-home-devices/). Alıcı ve satıcı arasında model bazlı, akıllı ev cihazlarını da içeren devrin takibini sağlayan yerel B2B2C ürün hipotezi.
- Gelir: İkinci el mağazasına 299–999 TL/ay, işlem başı paket; bireye ücretsiz rehber. MVP 3–5 hafta, $10–80/ay. Cihaz kataloğu, resmi rehber bağlantıları, kontrol listesi ve tarihli işlem çıktısı. Yedekleme ve hesap erişimini güvenceye almadan veri silme başlatılmaz.

## 60. ÖzelAlarm — kilit ekranında özel hatırlatmanın içeriğini gizle

Telefon masasındayken ilaç, terapi seansı, finansal borç, özel ilişki veya sağlık takibi bildirimleri çevredeki kişilere görünebilir. Kullanıcı ÖzelAlarm'a hatırlatmayı yerel olarak girer. Kilit ekranında yalnız seçilen zararsız etiket veya simge gösterilir, gerçek metin biyometrik doğrulama veya cihaz PIN'iyle uygulamanın içinde açılır. Sistem yalnız kullanıcının bu uygulamada oluşturduğu hatırlatmaları yönetir.

- Rakipler: [Hushknock](https://hushknock.com/discreet-medication-reminder), [PrivacyNotes](https://privacynotes.app/help/notification-privacy) ve Android/iOS bildirim gizlilik seçenekleri. Özellikle ilaç hatırlatması doğrudan rakipli. Farklı özel hayat olayları için cihazda çalışan hatırlatma ve özelleştirilebilir nötr bildirim hedeflenebilir.
- Gelir: 99–249 TL/yıl veya $10–20/yıl. MVP 2–3 hafta, $0–20/ay. Yerel zamanlayıcı, cihaz güvenlik doğrulaması, hatırlatma tekrarları ve erişilebilirlik. Sağlık açısından kritik bir ilaç takip sistemi olarak konumlandırılırsa güvenilirlik ve ek gereksinimler ayrıca incelenmelidir. Kilit ekranı içeriği kullanım örneği olur, diğer uygulamalar değiştirilmez.

## 61. ArkaSayfa — ek dosyadaki görünmeyen özel verileri incele

Word, Excel ve PowerPoint dosyalarında gizli çalışma sayfası, hücre, açıklama, düzeltmeler ve önceki yazarın adı veya belge metadata'sı bulunabilir. Kişi dosyayı görünüşte temiz olduğunu sanarak bir müşteriye gönderir. ArkaSayfa, oluşturduğu kopyanın görünür ve gizli alanlarını yerel olarak tarar. Hassas içeriği bulursa kullanıcıya gösterir; seçtiği alanları güvenli biçimde temizlenmiş dosya kopyasına dönüştürür. Kaynak dosyası korunur. Formüller, imzalar ve işlev kayıpları hakkında kullanıcıya kontrol gösterilir.

- Rakipler: [Microsoft Document Inspector](https://support.microsoft.com/en-us/office/collab-files/remove-hidden-data-and-personal-information-by-inspecting-documents-presentations-or-workbooks), [Preflance](https://preflance.com/), [fibub](https://www.fibub.com/documents/send-check/). Doğrudan/komşu rakipler mevcut. Farklılaşma biçimi, farklı formatları gönderimden önce ortak bir akışta taramak, yerel işlem yapmak ve küçük Türkçe ofis ekiplerine şablon sunmaktır.
- Gelir: Profesyonel 99–299 TL/ay veya $8–15/ay, kurum paketi. MVP 4–7 hafta, $5–50/ay. İlk sürüm sadece okuma/rapor, temiz kopya desteği güvenilir şekilde format bazında eklenebilir. İmza ve belge bütünlüğünün bozulma riski gözden geçirilir.

## 62. KörÇeviri — özel bilgiyi açmadan çeviri ve yapay zekâ kullan

İnsanlar yabancı dilde bir sözleşme, müşteri desteği e-postası, iş teklif metni veya okul mesajını anlamak için bulut çeviri aracına kopyalayabilir. KörÇeviri, önce kullanıcı cihazında ad-soyad, adres, iletişim ve müşteri kodu adaylarını geçici anlamsal yer tutucularla değiştirir. Çeviri hizmetine azaltılmış içerik gönderilir. Sonuç döndüğünde kullanıcı isterse kendi telefonunda orijinal değerleri geri yerleştirir. Dönüştürülen metin bile bazı durumlarda yeniden kişiyi tanımaya yeterli olabilir, kullanıcı bu riski görür.

- Rakipler: [MachineTranslation anonimleştirme](https://www.machinetranslation.com/blog/mt-launches-anonymization-and-docx-export-features), [TranslaQE](https://translaqe.com/en/tools/anonymizer), [anymize/DeepL](https://anymize.ai/en/dokumentation/uebersetzen), [SwapMask](https://chromewebstore.google.com/detail/swapmask-%E2%80%94-local-prompt-p/ifeahmfhmloecnaadbeofiiipglpcehn). Çeviri ve AI maskeleme rekabeti bulunuyor. Türkçe özel isimler, yerel cümle bütünlüğü ve tek bir iletişim ihtiyacının hızlı çözülmesine odaklanmak gerekir.
- Gelir: Pro 99–299 TL/ay, küçük ekiplere 999 TL/ay. MVP 3–6 hafta, $5–60/ay + çeviri API maliyetleri. Yerel desenler, model ve elle seçim, kontrollü dönüş/geri yerleştirme. API sağlayıcısı, uluslararası aktarım ve yanlış maskeleme riski değerlendirilir.

## 63. GaleriNöbeti — bulutta unutulmuş olabilecek belge ekran görüntülerini fark et

Kişi bir kimlik, biniş kartı, sağlık belgesi, adres veya banka dekontunun fotoğrafını bir kez kaydedip yıllarca galeride tutabilir. GaleriNöbeti kullanıcının seçtiği fotoğraf grubunu cihaz üzerinde inceler, muhtemel hassas görselleri gösterir, hangisinin gerekli olduğu ve güvenli saklamaya alınması/silinmesi kararını kullanıcıya bırakır. Bulut yedekleme durumunu desteklenen işletim sistemi ve sağlayıcı sınırlarında açıkça belirtir. Uygulama iCloud/Google Photos yedeklemesini kendiliğinden engelleyemez veya eski kopyaların silindiğini garanti edemez.

- Rakipler: [Privacy Guard](https://apps.apple.com/us/app/privacy-guard-photos-docs/id6736571311), [RollGuard](https://rollguard.app/), [GHOST](https://play.google.com/store/apps/details?id=com.aistudio.ghost.prvcy), Traces. Bu fikirde doğrudan rakipler doğrulandı. Farklılaşma, Türkçe hassas belge türleri, haftalık kullanıcı kontrollü temizlik önerileri ve toplu silme yerine anlaşılır karar akışıdır.
- Gelir: Yıllık 199–399 TL, şirket cihazları için ekip lisansı. MVP 4–7 hafta, $5–40/ay. Yerel OCR, hassas belge adayları, thumbnail ve kullanıcı seçimi. Galeri yetkileri sınırlı olmalı, ham görüntüler dışa aktarılmamalı.

## 64. TekGöster — seçtiğin tek fotoğrafı veya ekranı göster

Birine tatil fotoğrafını, konser biletini ya da bir adres ekran görüntüsünü göstermek için telefonu verirsin; kişi istemeden veya bilerek galeriye geçip başka resimleri görebilir. Bir veya birkaç görsel seçilir ve uygulama yalnız seçilen görselleri gösteren ayrı ekran açar. Uygulamanın dışına geçmenin fiziksel cihaz erişimiyle mümkün olduğu durumlar için sistemin resmi ekran sabitleme/Guided Access seçenekleri kullanılır. Uygulama kendi başına cihazı tamamen kilitleyemez.

- Rakipler: [Show Only](https://play.google.com/store/apps/details?id=com.shiponfriday.showonly), [NoSwipe](https://play.google.com/store/apps/details?id=com.regube.noswipe) ve işletim sistemi ekran sabitlemeleri. Doğrudan rakipler vardır. Farklılaşma, kolay paylaşım menüsü, geçici belge görünümü ve birden çok platform için erişilebilir kullanıcı deneyimiyle sınırlıdır.
- Gelir: Tek seferlik 49–149 TL veya ücretsiz temel özellik. MVP 2–3 hafta, $0–20/ay. Seçili fotoğrafa erişim, uygulama içi görüntücü, yerleşik ekran sabitleme ile kurulum. Talep geniş olsa da ödeme isteği ve özgünlük düşüktür.

## 65. YanlışAlıcı — kişisel/iş hesabı ve alıcı karışıklığını önle

Bir kişi iş e-postasıyla kişisel yazışma veya dış müşteri yerine benzer isimli başka bir kişiye hassas bir ek gönderebilir. Ürün tarayıcıda kendi hesabının adını ve alıcının alan adını görünür şekilde kontrol eder. Kullanıcının belirlediği dış adres ve hassas belge kuralları devreye girince gönderimden önce küçük bir onay ekranı açar. Gönderilen metni dış sunucuya yüklemeden çalışır.

- Rakipler: [Mimecast SendShield](https://mimecastsupport.zendesk.com/hc/en-us/articles/56555387654163-Email-Security-MX-SendShield-Overview-Guide), [Sendasta](https://sendasta.com/), [VIPRE SafeSend](https://vipre.helpjuice.com/safesend-onboarding/safesend-deployment-guide-pc-addin). Kurumsal e-posta güvenliği alanında doğrudan rekabet vardır. Tek kullanıcılı veya az kişili ekipler için ekonomik, yerel ve bağlam odaklı tarayıcı desteğiyle ayrışılabilir.
- Gelir: 99–299 TL/ay kullanıcı veya $5–12/ay. MVP 3–6 hafta, $5–50/ay. İlk istemci için alıcı ve hesap denetimi, hassas ek türleri ve kullanıcı tarafından düzenlenebilir kurallar. Mesajın bağlamına ilişkin etik ve yanlış uyarılar, destek gereksinimleri kontrol edilmelidir.

## 66. EskiNumara — numara değişikliğinin ardından eski dijital bağları kes

Kişi operatör veya telefon numarası değiştirdiğinde banka, e-posta, alışveriş ve üyeliklerde eski numara kurtarma/iletişim bilgisi olarak kalabilir. Daha sonra numaranın başka kullanıcıya tahsisi halinde istenmeyen çağrılar, özel ileti veya hesap kurtarma riskleri oluşabilir. Uygulama kişiden kullandığı hizmetleri seçmesini ister, cihazda güncelleme listesi oluşturur ve resmi ayar sayfalarına yönlendirir. Numaranın yeni sahibini aramaz, kişisel hesapları izinsiz otomatik taramaz, kişiden OTP istemez.

- Rakip ve kaynaklar: Operatörlerin numara değişikliği destek süreçleri, [Princeton üniversitesinin numara tekrar tahsisi araştırması](https://recyclednumbers.cs.princeton.edu/) ve [önceki numaraya ilişkin kontrol listeleri](https://www.datapacific.com/important-steps-to-take-before-you-recycle-a-mobile-phone-number/). Araştırma ABD pazarına ilişkindir; Türkiye'deki tahsis ve operatör davranışı ayrı doğrulanmalıdır. Bu taramada Türkiye'de kişisel numara değişikliğinin hizmetler bazında kapatılmasını uçtan uca takip eden ayrı tüketici ürünü bulunamadı.
- Gelir: Operatör, telefon bayisi ve KOBİ'ye işlem/abonelik paketi. 3–5 hafta MVP, $10–60/ay. Manuel hizmet seçimi, yerel takip, güvenli resmi bağlantılar. Bireysel tekrar kullanım düşüktür; dağıtım ortaklığı ve kurum tarafının ödeme isteği belirleyici.

## Bu fikir havuzunda öncelik

1. **ZincirKes:** Sık kullanılan bir iş akışında yanlış veri paylaşımını azaltabilir. Küçük işletmeye ödeme karşılığında günlük zaman ve gizlilik değeri sunma ihtimali var.
2. **VeriFişi:** Kişisel veri kontrolünü insanların kendileri için hatırlanabilir bir kayda dönüştürüyor. Farkındalık ve güven yaratabilir; uzantı izinleri ve gerçek form algılama doğruluğu belirleyici.
3. **ÖnceSor:** Her gün yaşanan sosyal paylaşım problemini kısa bir davetle çözüyor. Viral mekanizması en doğal fikirlerden biri, ancak ücretsiz alternatifler ve düşük bireysel ödeme isteği test edilmeli.
4. **ArkaSayfa:** Gizli dosya içeriği somut ve ekonomik olarak etkili olabilecek bir B2B problem. Doğrudan Microsoft ve bağımsız rakipler olduğu için ilk pilotta farklı formatlar ve küçük ekip ihtiyaçları test edilmeli.
5. **Yorumİzi:** Günlük kullanımda daha az fark edilen kişisel veri risklerinden biri. Doğrudan dar niş çözüm bu aramada belirlenmedi; ücretli talep ve sürdürülebilir kullanım açısından öncelikle araştırma/prototip işi olarak uygun.

Maliyetler erken aşama altyapı tahminidir; mağaza komisyonu, işçilik, vergi, güvenlik denetimi, dış API ücretleri ve müşteri edinimi ayrıca hesaplanır. İşletim sistemi, tarayıcı ve üçüncü taraf uygulama entegrasyon sınırları ürün geliştirmeye başlanmadan önce resmi belgelerle ve pilot ortamında doğrulanmalıdır. Bu fikirlerde ortak temel, kişisel içeriği olduğunca kullanıcının cihazında tutmak ve paylaşım kararını kullanıcıya vermektir.
