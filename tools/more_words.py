"""Tahtaları sıklaştırmak için eklenen, çoğu kısa Türkçe cevaplar.

Biçim: cevap|tanım|zorluk (1 kolay, 2 orta, 3 zor; yazılmazsa 1).
Aynı cevap ana havuzda varsa oradaki tanım kullanılır.
"""


def _parse(text):
    rows = []
    for line in text.strip().splitlines():
        parts = line.split("|")
        rows.append((parts[0], parts[1], int(parts[2]) if len(parts) > 2 else 1))
    return rows


MORE_YESILCAM = _parse("""
KEMAL|İnek Şaban'ı canlandıran komedi ustası ... Sunal
MÜNİR|Yaşar Usta rolüyle gönüllere giren ... Özkul
TÜRKAN|Dört yapraklı yoncanın 'Sultan'ı ... Şoray
AKAN|Canım Kardeşim filminin yıldızı Tarık ...|2
ARKIN|Tarihi filmlerin attan ata atlayan yıldızı Cüneyt ...|2
ASYA|Selvi Boylum Al Yazmalım'ın kadın kahramanı|2
İLYAS|Al Yazmalım'da Kadir İnanır'ın canlandırdığı şoför|2
CEMŞİT|Al Yazmalım'da Ahmet Mekin'in canlandırdığı karakter|3
NURİ|Kötü adam rolleriyle hatırlanan ... Alço|2
ALÇO|İçkiye ilaç atan kötü adam rolleriyle bilinen Nuri ...|2
COŞKUN|Kötü adam rollerinin ünlü ismi ... Göğen|3
AKIN|Dört yapraklı yoncanın sarışın yıldızı Filiz ...|2
GİRİK|Dört yapraklı yoncanın mavi gözlü yıldızı Fatma ...|2
DORUK|Küçük Hanımefendi filmlerinin yıldızı Belgin ...|3
HUN|Romantik filmlerin sevilen jönü Ediz ...|2
SAYIN|Mavi Boncuk filminde kaçırılan şarkıcı Emel ...|2
ALASYA|Akpınar'ın ayrılmaz ikilisi Zeki ...|2
ITIR|Bizim Aile'de Tarık Akan'ın karşısında oynayan ... Esen|3
MİNE|Atıf Yılmaz'ın Türkan Şoray'lı 1982 filmi|3
YILMAZ|Umut ve Sürü filmlerinin yaratıcısı ... Güney|2
ENDİŞE|Şerif Gören'in pamuk işçilerini anlatan 1974 filmi|3
HAZAL|Ali Özgentürk'ün Türkan Şoray'lı 1979 filmi|3
KIZ|Zengin ..., fakir oğlan: eski filmlerin değişmez konusu
OĞLAN|Zengin kız, fakir ...: eski filmlerin değişmez konusu
ZENGİN|Filmlerde fakir gencin âşık olduğu kızın ailesi böyledir
YALI|Filmlerde zengin ailenin Boğaz kıyısındaki evi
KÖŞK|Filmlerde zengin ailenin bahçe içindeki gösterişli evi
AŞÇI|Filmlerdeki köşkün mutfağında yemek pişiren kişi
PAVYON|Filmlerde kahramanın şarkıcıya âşık olduğu gece eğlence yeri|2
KADEH|Meyhane sahnelerinde tokuşturulan ayaklı bardak|2
MEYHANE|Filmlerde dertlenen kahramanın gidip içtiği yer|2
SİLAH|Filmlerde kötü adamların belinden çıkardığı ateşli araç
YUMRUK|Kavga sahnelerinde savrulan sıkılmış el
POLİS|Filmin sonunda siren sesiyle yetişen güvenlik görevlisi
HAPİS|Suçsuz yere ceza alan kahramanın girdiği yer
VEREM|Eski filmlerde âşıkları ayıran akciğer hastalığı|2
KÖR|Filmlerde kazadan sonra gözleri görmeyen kişi
HEMŞİRE|Filmlerin hastane sahnelerinde hastaya bakan görevli
ÖKSÜZ|Filmlerde annesini kaybetmiş çocuk|2
YETİM|Filmlerde babasını kaybetmiş çocuk|2
EVLAT|Filmlerde yıllar sonra anne babasına kavuşan çocuk
KADER|Âşıkları ayıran alın yazısı
İNTİKAM|Film kahramanının öç alma isteği|2
ŞEREF|Aile ...i: Münir Özkul'un başrolde olduğu 1976 filmi|2
GURUR|Fakir gencin paraya değişmediği onur duygusu
VEDA|Gar sahnelerinde ayrılırken edilen son söz|2
BUSE|Eski filmlerde öpücüğe verilen zarif ad|2
HASRET|Uzaktaki sevgiliye duyulan özlem
GÖZYAŞI|Melodram izlerken yanaktan süzülen damla
MENDİL|Gar sahnesinde giden trenin arkasından sallanan bez
BAKIŞ|Yakın planda sevgililerin birbirine attığı anlamlı göz
DANSÖZ|Gazino sahnelerinde göbek dansı yapan sanatçı|2
MEZAR|Filmlerde kahramanın başında ağladığı yer
BEBEK|Filmlerde cami avlusuna bırakılan minik çocuk
AVLU|Eski mahalle evlerinin ortasındaki üstü açık alan|2
KOMŞU|Mahalle filmlerinde duvarın üstünden seslenen yan ev sakini
MUHTAR|Mahalle filmlerinde herkesin danıştığı seçilmiş yönetici
BEKÇİ|Eski filmlerde geceleri mahalleyi dolaşan görevli
DÜDÜK|Mahalle bekçisinin gece çaldığı küçük araç
KAHYA|Köy filmlerinde ağanın işlerini yürüten adam|3
MARABA|Köy filmlerinde ağanın toprağında çalışan ortakçı|3
TARLA|Köy filmlerinde ırgatların çalıştığı ekili arazi
TRAKTÖR|Köy filmlerinde tarlayı süren motorlu araç
EŞEK|Köy filmlerinde yük taşıyan uzun kulaklı hayvan
ATLI|Tarihi filmlerde at üstünde savaşan kişi
SAVAŞ|Tarihi filmlerde orduların karşı karşıya gelmesi
ZIRH|Tarihi filmlerde askerin giydiği metal koruyucu|2
MIZRAK|Tarihi filmlerde kullanılan uzun saplı, sivri uçlu silah|2
ZİNDAN|Tarihi filmlerde kahramanın kapatıldığı karanlık yer|2
BEY|Muhsin ...: müzik yapımcısını Şener Şen'in oynadığı film
BANKER|... Bilo: İlyas Salman'ın dolandırılan köylüyü oynadığı film|2
KAPICI|Bir Kemal Sunal filminde krallığa yükselen apartman görevlisi
ÇÖPÇÜ|Bir Kemal Sunal filminin kralı olan temizlik işçisi
ŞAKİR|Kemal Sunal'ın sakarlığıyla ünlü film karakteri|2
KİBAR|... Feyzo: başlık parasını hicveden film|2
BAYRAM|Sarı Mercedes'iyle köyüne dönen film kahramanı|3
KADRO|Bir filmde rol alan oyuncuların tümü|2
SEANS|Sinemada bir filmin gösterildiği her oturum
MEGAFON|Yönetmenin sette sesini yükselttiği huni biçimli araç|2
STÜDYO|Film çekmek için hazırlanmış kapalı mekân
ÇEKİM|Bir sahnenin kamerayla kaydedilmesi
DUBLÖR|Tehlikeli sahnelerde oyuncunun yerine geçen kişi|2
OYUNCU|Filmde bir karakteri canlandıran sanatçı
ARTİST|Eskiden film yıldızlarına verilen ad
PROVA|Kayıttan önce sahnenin denenmesi
REJİ|Film veya oyun yönetme işi|3
REJİSÖR|Yönetmenin eski filmlerdeki adı|2
IŞIKÇI|Sette lambaları kuran görevli
FON|Sahnenin arkasında kalan görüntü veya müzik|2
PELİKÜL|Eski kameralara takılan film şeridi|3
MÜZİKAL|Şarkı ve dansla ilerleyen film türü|2
KONU|Bir filmin anlattığı olay
GONG|Sinemada film başlamadan önce çalınan vurmalı araç|2
SALON|Sinemada koltukların ve perdenin bulunduğu geniş yer
PERUK|Oyuncunun rol için taktığı takma saç
PUDRA|Makyajda yüze sürülen ince toz
RUJ|Kadın oyuncuların dudağına sürülen boya
BONCUK|Mavi ...: gazino şarkıcısının kaçırıldığı film
SARAY|Tarihi filmlerde padişahın yaşadığı yapı
TAHT|Tarihi filmlerde hükümdarın oturduğu süslü koltuk
KASKET|Köylü ve işçi rollerinde takılan siperlikli başlık|2
FULAR|Jönlerin boynuna bağladığı ince eşarp|2
PALTO|Kış sahnelerinde giyilen uzun, kalın üstlük
YELEK|Takım elbisenin kolsuz parçası
KRAVAT|Patron rollerinde gömlek yakasına bağlanan şerit
PİPO|Köşk sahibinin tütün içtiği saplı araç
PURO|Fabrikatörün ağzından düşmeyen kalın sarma tütün|2
MASUM|Filmde suçsuz olduğu hâlde hapse düşen
SUÇLU|Filmin sonunda polisin yakaladığı kişi
İFTİRA|Kötü adamın kahramana attığı asılsız suç|2
TUZAK|Kötü adamın kahramana kurduğu gizli düzen
ŞANTAJ|Kötü adamın fotoğrafları gösterip yaptığı tehdit|2
FİDYE|Filmlerde kaçırılan kişi için istenen para|2
KUMAR|Filmlerde baba servetini masada tüketen oyun
İFLAS|Filmlerde fabrikatörün bütün servetini yitirmesi|2
HACİZ|Filmlerde borçlu ailenin eşyasına el konması|2
KİRACI|Ev sahibiyle kira kavgası eden kişi
KUNDURA|Eski filmlerde ayakkabıya verilen ad|2
DARBUKA|Gazino sahnelerinde parmaklarla çalınan vurmalı çalgı
KANUN|Gazino sahnelerinde dizde çalınan çok telli saz|2
BALIKÇI|Sahil filmlerinde ağ atarak geçinen kişi
MASKE|Soyguncu rolündeki oyuncunun yüzünü gizleyen örtü
BABA|Filmlerde kızını fakir gence vermek istemeyen aile reisi
ANNE|Filmlerde evladına yıllar sonra kavuşan fedakâr kadın
ABLA|Filmlerde kardeşlerine annelik eden büyük kız
DEDE|Filmlerde torununu yıllar sonra bulan yaşlı adam
DAYI|Filmlerde anne tarafından gelen erkek akraba
AMCA|Filmlerde baba tarafından gelen erkek akraba
HALA|Filmlerde babanın kız kardeşi rolündeki akraba
GECE|Filmlerde gazinonun müşteriyle dolduğu vakit
ŞİŞE|Meyhane kavgası sahnelerinde kırılan cam kap
YUVA|Filmin sonunda âşıkların evlenip kurduğu
RÜYA|Filmde kahramanın uyurken gördüğü sahne
SÖZ|Filmlerde nişandan önce iki aile arasında kesilen
BORÇ|Filmlerde esnafın tefeciye ödeyemediği para
TOP|Mahalle filmlerinde çocukların sokakta peşinden koştuğu
SOBA|Eski film evlerinde odayı ısıtan odunlu araç
KIŞ|Filmlerdeki karlı sahnelerin çekildiği mevsim
POZ|Oyuncunun fotoğrafçıya verdiği duruş
JEST|Oyuncunun duygu anlatan el veya baş hareketi|2
MİMİK|Oyuncunun duyguyu yüzüyle anlatması|2
ESPRİ|Komedi filminde seyirciyi güldüren söz
GAF|Komedi filminde yanlış yerde söylenen söz, pot|2
AJAN|Casusluk filmlerinin gizli görevlisi
KOVBOY|Yerli western filmlerinin atlı silahşoru
ŞERİF|Yerli western filmlerinde göğsünde yıldız taşıyan kanun adamı|2
İMZA|Hayranların film yıldızından istediği
NOT|Filmde kahramanın masaya bırakıp gittiği kısa yazı
VALS|Balo sahnelerinde dönerek yapılan dans|2
TANGO|Filmlerde çiftlerin yaptığı Arjantin dansı|2
BALO|Filmlerde zenginlerin düzenlediği danslı gece
ÇETE|Filmlerde kötü adamın yönettiği suç grubu
ESİR|Tarihi filmlerde düşmanın eline düşen asker
GÖÇ|Birçok filme konu olan köyden kente yolculuk
ÇARE|Filmde hasta sevgili için aranan çözüm
İLAÇ|Filmde hasta anne için parası bulunamayan
DERT|Meyhane sahnesinde dosta anlatılan sıkıntı
KAZA|Filmlerde kahramanın hafızasını yitirdiği olay
YARA|Kavga sahnesinden sonra pansumanı yapılan yer
KAN|Kavga sahnesinde dudaktan sızan
AYNA|Oyuncunun kuliste karşısında makyaj yaptığı
MUM|Eski filmlerde elektrik yokken yakılan
ODA|Sette dekor olarak kurulan ev bölümü
TAŞ|Köy filmlerinde değirmende buğdayı öğüten
MASA|Gazino sahnesinde müşterinin oturduğu yer
KAPI|Filmlerde kovulan damat adayının yüzüne çarpılan
ÇAN|Filmlerde kilise kulesinde çalan
DAĞ|Eşkıya filmlerinde kahramanın sığındığı yüksek yer
KUPA|Futbol filmlerinde şampiyonun kaldırdığı
GÖZ|Melodramlarda ameliyatla açılan organ
KAR|Kış sahnelerinde yapay olarak da yağdırılan
""")

MORE_TURKIYE = _parse("""
SOMA|Manisa'nın kömür ocaklarıyla bilinen ilçesi|2
KOZAN|Adana'nın kalesiyle bilinen ilçesi|3
TARSUS|Mersin'in şelalesiyle ünlü ilçesi|2
ANAMUR|Mersin'in muzuyla bilinen ilçesi|2
FİNİKE|Antalya'nın portakalıyla ünlü ilçesi|2
DEMRE|Aziz Nikolaos Kilisesi'nin bulunduğu Antalya ilçesi|3
ÜNYE|Ordu'nun sahildeki ilçelerinden biri|3
FATSA|Ordu'nun fındığıyla bilinen sahil ilçesi|3
TİRE|İzmir'in şiş köftesiyle ünlü ilçesi|2
ÖDEMİŞ|İzmir'in patatesiyle bilinen ilçesi|3
GÖKOVA|Muğla'nın uçurtma sörfüyle bilinen körfezi|2
OLİMPOS|Antalya'da Yanartaş yakınındaki antik kent|2
TUNCA|Edirne'de Meriç'e karışan nehir|3
GÖKSU|Silifke'den Akdeniz'e dökülen ırmak|3
SEYHAN|Adana'nın içinden geçen nehir|2
CEYHAN|Çukurova'yı sulayan iki büyük nehirden biri|2
PORSUK|Eskişehir'in ortasından geçen çay|2
HARPUT|Elazığ'ın kalesiyle ünlü eski yerleşimi|3
AHLAT|Bitlis'in Selçuklu mezarlığıyla ünlü ilçesi|3
PERGE|Antalya'da stadyumu ve sütunlu caddesiyle ünlü antik kent|3
MYRA|Demre'deki kaya mezarlarıyla ünlü Likya kenti|3
ASSOS|Çanakkale'de Athena Tapınağı bulunan antik kent|2
KNİDOS|Datça Yarımadası'nın ucundaki antik kent|3
LİKYA|Teke Yarımadası'nda kurulan antik uygarlık|2
FRİGYA|Kral Midas'ın ülkesi olan Anadolu uygarlığı|3
LİDYA|Parayı ilk basan Anadolu uygarlığı|2
URARTU|Van Kalesi'ni yapan eski uygarlık|2
MİDAS|Dokunduğu her şeyi altına çevirdiği anlatılan Frig kralı|2
ZİGANA|Trabzon ile Gümüşhane arasındaki dağ geçidi|2
OVİT|Rize ile Erzurum'u bağlayan dağ geçidi ve tünel|3
SÜPHAN|Van Gölü'nün kuzeyindeki sönmüş volkan|3
ILGAZ|Kastamonu ile Çankırı arasındaki kayak merkezi dağ|2
İDA|Kaz Dağları'nın mitolojideki adı|3
AVŞA|Marmara Denizi'nin yazlıkçılarla dolan adası|2
KONAK|İzmir Saat Kulesi'nin bulunduğu ilçe|2
BUCA|İzmir'in büyük ilçelerinden biri|3
ŞİLE|İstanbul'un feneri ve beziyle ünlü ilçesi|2
SİLİVRİ|İstanbul'un yoğurduyla bilinen ilçesi|2
KADIKÖY|İstanbul'un Boğa heykeliyle bilinen ilçesi
ÜSKÜDAR|Kız Kulesi'nin karşısındaki İstanbul ilçesi
KARAKÖY|Galata Köprüsü'nün kuzey ucundaki İstanbul semti|2
EYÜP|Pierre Loti Tepesi'nin bulunduğu İstanbul semti|2
FATİH|İstanbul'u alan padişahın unvanı
SİNAN|Selimiye'yi yapan Mimar ...
KUMPİR|Ortaköy'de içi bol malzemeyle doldurulan fırın patates
TOST|Ayvalık'ın bol malzemeli ekmek arası lezzeti
SİYEZ|Kastamonu'da yetişen atalık buğday|3
KUYMAK|Karadeniz'in mısır unu ve peynirle yapılan sıcak yemeği|2
KATMER|Gaziantep'in kaymaklı, fıstıklı çıtır tatlısı|2
ŞIRA|Bursa'da kebabın yanında içilen üzüm içeceği|2
TİRİT|Bayat ekmek ve et suyuyla yapılan yemek|3
ŞİŞ|Kebap etlerinin dizilip közde çevrildiği çubuk
CİĞER|Edirne'nin yaprak gibi doğranıp kızartılan lezzeti
PAÇA|Kelle ile birlikte anılan çorba|2
LOR|Tuzsuz, yumuşak, ufalanan peynir|2
KAŞAR|Kars'ın sarı renkli sert peyniri
ÇEÇİL|Erzurum'un tel tel ayrılan peyniri|3
TULUM|Erzincan'ın deri içinde olgunlaştırılan peyniri|2
EZİNE|Çanakkale'nin beyaz peyniriyle ünlü ilçesi|2
SALÇA|Yaz sonunda güneşte koyulaştırılan domates ezmesi
BÖRÜLCE|Ege'de zeytinyağlısı yapılan baklagil|2
KÖZ|Mangalda alevi geçmiş, hâlâ yanan kömür
MANGAL|Piknikte et pişirilen kömürlü ocak
SEMAVER|Çay demlenen musluklu büyük kap|2
DEMLİK|Çaydanlığın üstte duran küçük bölümü
SİNİ|Yer sofrasında kullanılan büyük yuvarlak tepsi|2
SOFRA|Yemek yenmek üzere hazırlanan yer
SAHAN|Yumurta pişirilen yayvan, kulplu kap|2
KAZAN|Aşurenin kaynatıldığı çok büyük kap
BAZLAMA|Sacda pişirilen mayalı köy ekmeği
SAC|Gözlemenin üzerinde pişirildiği demir levha
OKLAVA|Yufka açmaya yarayan ince uzun silindir
ÇEYİZ|Gelinin yeni evi için hazırlanan eşya
TESPİH|Erzurum'da oltu taşından da yapılan boncuk dizisi|2
NAZAR|Mavi boncuğun koruduğuna inanılan kem göz
YAZMA|Kenarı oyayla süslenen başörtüsü|2
YEMENİ|Gaziantep'in el yapımı deri ayakkabısı|3
HEYBE|Omza asılan iki gözlü dokuma torba|2
KEÇE|Yünün dövülmesiyle yapılan kalın kumaş|2
CEPKEN|Halk oyunlarında giyilen kısa, işlemeli ceket|3
ŞALVAR|Bol kesimli geleneksel pantolon
EFE|Zeybek oynayan Ege yiğidi
SEMAH|Cem törenlerinde dönülen ritüel|3
BAR|Erzurum'un yan yana dizilerek oynanan halk oyunu|2
CURA|Bağlama ailesinin en küçük çalgısı|3
SİPSİ|Burdur yöresinin küçük üflemeli çalgısı|3
KAVAL|Çobanın çaldığı üflemeli çalgı
ÇOBAN|Yaylada sürüyü otlatan kişi
KARAGÖZ|Gölge oyununda Hacivat'ın arkadaşı
HACİVAT|Gölge oyununun bilgiç konuşan kahramanı
MEDDAH|Tek başına hikâye anlatıp taklit yapan halk sanatçısı|2
MEVLANA|Mesnevi'nin yazarı, türbesi Konya'da
KİSPET|Yağlı güreşte giyilen deri pantolon|3
MEHTER|Osmanlı askerî müziğini çalan topluluk|2
KÖS|Mehter takımının en büyük davulu|3
SEBİL|Hayır için su dağıtılan Osmanlı yapısı|3
MİNARE|Camide ezan okunan yüksek yapı
KUBBE|Ayasofya'yı örten yarım küre biçimli çatı|2
CAMİ|Sultanahmet'teki altı minareli yapı
TÜRBE|Ünlü bir kişinin üstü örtülü anıt mezarı|2
MEDRESE|Osmanlı'da ders verilen okul|2
ÇARŞI|İstanbul'daki Kapalı ...
ARASTA|Aynı işi yapan esnafın dizildiği tarihi çarşı|3
HİSAR|Fatih'in Boğaz kıyısında yaptırdığı Rumeli ...ı|2
SUR|Diyarbakır'ı çevreleyen siyah taşlı duvar|2
KULE|Galata'nın simgesi olan yuvarlak, yüksek yapı
MENGEN|Bolu'nun aşçılarıyla ünlü ilçesi|2
KULA|Manisa'nın volkanik arazisi ve eski evleriyle ünlü ilçesi|3
GEVREK|İzmir'de simide verilen ad
ÇİĞDEM|İzmir'de ay çekirdeğine verilen ad|2
HAŞHAŞ|Afyonkarahisar'ın simgesi olan tohumlu bitki|2
TÜTÜN|Ege'de yetişen, yaprağı kurutulan bitki
PAMUK|Çukurova'nın beyaz tarım ürünü
ÇELTİK|Edirne'de yetişen kabuğu ayıklanmamış pirinç|3
BUĞDAY|Konya Ovası'nın altın sarısı tahılı
MAHLEP|Çöreklere koku veren, yabani kiraz çekirdeği baharatı|3
SAKIZ|Çeşme'de yetişen ağacın kokulu reçinesi|2
İĞDE|Gümüşi yapraklı ağacın unlu, sarı meyvesi|2
KANGAL|Sivas'ın ünlü çoban köpeği
TİFTİK|Ankara keçisinin parlak, ince tüyü|2
OBRUK|Konya Ovası'nda yerin çökmesiyle oluşan çukur|2
KEBAN|Fırat üzerindeki ilk büyük baraj|2
ORTAKÖY|Boğaz kıyısındaki camisiyle ünlü İstanbul semti|2
BEŞİKTAŞ|Dolmabahçe Sarayı'nın bulunduğu İstanbul ilçesi|2
""")

MORE_GENEL = _parse("""
ANNE|Çocuğu dünyaya getiren kadın
BABA|Bir ailede çocukların erkek ebeveyni
DEDE|Anne veya babanın babası
NİNE|Anne veya babanın annesi
TEYZE|Annenin kız kardeşi
HALA|Babanın kız kardeşi
AMCA|Babanın erkek kardeşi
DAYI|Annenin erkek kardeşi
ABLA|Yaşça büyük kız kardeş
KUZEN|Teyze, hala, amca veya dayının çocuğu
TORUN|Bir kişinin çocuğunun çocuğu
YENGE|Amcanın veya dayının eşi
DAMAT|Düğünde gelinin yanındaki erkek
İKİZ|Aynı doğumda dünyaya gelen iki kardeşten her biri
KULAK|Duymayı sağlayan organ
DUDAK|Ağzın çevresindeki yumuşak, kırmızı bölüm
YANAK|Yüzün gözle çene arasındaki etli kısmı
ÇENE|Yüzün konuşurken oynayan alt bölümü
BOYUN|Başı gövdeye bağlayan bölüm
ENSE|Boynun arka tarafı
DİRSEK|Kolun ortasındaki eklem
BİLEK|Saatin takıldığı eklem yeri
TIRNAK|Parmak ucundaki sert, uzayan yapı
DİZ|Bacağın ortasındaki eklem
TOPUK|Ayağın arka alt kısmı
KARIN|Midenin ve bağırsakların bulunduğu vücut bölgesi
GÖBEK|Karnın ortasındaki küçük çukur
KİRPİK|Göz kapağının kenarındaki kıl
DAMAR|Kanın içinde dolaştığı ince kanal
AVUÇ|Elin iç kısmı
DERİ|Vücudu saran en büyük organ
İLİK|Kemiğin içindeki yumuşak doku|2
EKLEM|İki kemiğin birleştiği yer|2
DALAK|Karnın solunda, eski kan hücrelerini süzen organ|3
KEL|Başında saç olmayan kişi
SİNEK|Vızıldayan küçük kanatlı böcek
AKREP|Kuyruğunun ucunda zehirli iğnesi olan eklembacaklı
FOK|Buzların üzerinde güneşlenen yüzgeçli memeli
KATIR|Eşek ile atın melez yavrusu|2
TAVŞAN|Uzun kulaklı, zıplayan kemirgen benzeri hayvan
MANDA|Suda serinlemeyi seven iri, kara sığır|2
CEYLAN|Zarif bacaklı, hızlı koşan otçul
TİMSAH|Nehirlerde yaşayan güçlü çeneli sürüngen
PAPAĞAN|İnsan sesini taklit edebilen renkli kuş
KAZ|Paytak yürüyen, ördekten iri kümes hayvanı
KUĞU|Uzun boyunlu, zarif beyaz su kuşu
PELİKAN|Gagasının altında kesesi olan su kuşu|2
ATMACA|Küçük kuşları avlayan yırtıcı kuş|2
AKBABA|Leşle beslenen, başı tüysüz iri kuş|2
PİRE|Köpeklerin tüyünde yaşayan zıplayan böcek
KENE|Deriye yapışıp kan emen küçük eklembacaklı|2
LÜFER|Boğaz'ın sonbaharda beklenen değerli balığı|2
KEFAL|Limanlarda sık görülen gümüş renkli balık|2
GÜVE|Yünlü giysileri yiyen küçük kelebek|2
KOALA|Okaliptüs yaprağıyla beslenen keseli hayvan
LAMA|And Dağları'nda yük taşıyan yünlü hayvan|2
KOBRA|Boynunu kapüşon gibi açan zehirli yılan
PUMA|Amerika'da yaşayan, dağ aslanı da denen kedi|2
ÇİTA|En hızlı koşan kara hayvanı
ÇAMUR|Su ile toprağın karışımı
TOPRAK|Bitkilerin kök saldığı yer katmanı
BAYIR|Küçük yokuş, yamaç|2
TEPE|Dağdan alçak yükselti
PINAR|Yerden çıkan suyun kaynağı|2
ŞAFAK|Güneş doğmadan önceki alaca aydınlık|2
GECE|Güneşin batışından doğuşuna kadar geçen süre
SABAH|Kahvaltının yapıldığı gün bölümü
AKŞAM|Güneşin battığı gün bölümü
ÖĞLE|Günün ortası
HAFTA|Yedi günlük süre
ASIR|Yüz yıllık süre|2
ÇAĞ|Tarihte ilk, orta, yeni ve yakın diye bölünen dönem
DAKİKA|Altmış saniyelik süre
SANİYE|Dakikanın altmışta biri
YARIN|Bugünden sonraki gün
DÜN|Bugünden önceki gün
BAHAR|Ağaçların çiçek açtığı mevsim
GÜZ|Sonbaharın diğer adı
KIŞ|Kar yağan mevsim
SERİN|Ne sıcak ne soğuk, hafif üşüten
SOĞUK|Sıcağın karşıtı
NİSAN|23'ünde Çocuk Bayramı kutlanan ay
MAYIS|19'unda Gençlik Bayramı kutlanan ay
EKİM|29'unda Cumhuriyet Bayramı kutlanan ay
KASIM|Yılın on birinci ayı
ŞUBAT|Yılın en kısa ayı
MART|İlkbaharın ilk ayı
SALI|Pazartesiden sonraki gün
CUMA|Perşembe ile cumartesi arasındaki gün
HALAT|Gemi bağlamaya yarayan kalın ip
TORBA|İçine eşya konan ağzı açık kese
ŞİŞE|Su konan dar boyunlu kap
KAPAK|Tencerenin üstünü örten parça
TIPA|Şişe ağzını kapatan tıkaç|2
BÜFE|Gazete ve atıştırmalık satan küçük dükkân
KANEPE|Birkaç kişinin oturabildiği döşemeli mobilya
TABURE|Arkalıksız sandalye
BEŞİK|Bebeğin sallanarak uyutulduğu yatak
SOBA|Odun yakılarak odayı ısıtan araç
BORU|İçinden su veya gaz geçen silindir
VANA|Borudaki akışı açıp kapatan parça|2
POMPA|Lastiğe hava basmaya yarayan araç
DİŞLİ|Çarkları birbirine geçiren makine parçası|2
SOMUN|Cıvataya takılan delikli metal parça|2
CIVATA|Somunla sıkılan yivli metal çubuk|2
BALTA|Odun kesmeye yarayan saplı araç
ORAK|Ekin biçilen kavisli el aracı
TIRPAN|Ot biçilen uzun saplı araç|2
TIRMIK|Kuru yaprak toplamaya yarayan dişli bahçe aracı|2
ÇİT|Bahçeyi çevreleyen alçak engel
TUĞLA|Duvar örülen pişmiş kil blok
KİREMİT|Çatıya dizilen kırmızı kil parça
HARÇ|Tuğlaları birbirine yapıştıran karışım|2
BETON|Çimento, kum ve çakıldan yapılan yapı malzemesi
MERMER|Heykel ve basamak yapılan parlak taş
GRANİT|Çok sert, benekli magma kayacı|2
LEĞEN|İçinde çamaşır yıkanan geniş, yayvan kap
FIÇI|Turşu kurulan tahta çemberli kap|2
VARİL|Petrolün ölçüldüğü silindir kap|2
BİDON|Su taşınan kapaklı plastik kap
URGAN|Kalın ve sağlam ip|2
SİCİM|İnce, bükülmüş ip|3
ROZET|Yakaya takılan küçük simge
KOLYE|Boyna takılan süs
KÜPE|Kulağa takılan süs
BROŞ|Elbiseye iğnelenen süs|2
BOT|Kışın giyilen bilekli ayakkabı
PİJAMA|Uyurken giyilen rahat takım
KAZAK|Kışın giyilen örgü üst
CEP|Pantolonda anahtar konan küçük bölme
YAKA|Gömleğin boynu saran kısmı
KUMAŞ|Terzinin kesip diktiği dokuma
KADİFE|Yüzeyi kısa tüylü yumuşak kumaş|2
KETEN|Yazlık giysi yapılan bitkisel kumaş|2
SATEN|Parlak yüzlü kaygan kumaş|2
DANTEL|İnce iplikle örülen delikli süs
NAKIŞ|Kumaşa iplikle işlenen süsleme
TIĞ|Dantel örmeye yarayan ucu çengelli iğne
KÖMÜR|Yer altından çıkarılan siyah yakıt
ODUN|Sobada yakılan ağaç parçası
KÜL|Odun yandıktan sonra kalan toz
DUMAN|Yanan şeyden yükselen gri bulut
KİBRİT|Kutusuna sürtülerek yakılan küçük çöp
MEŞALE|Olimpiyatlarda elden ele taşınan ateş
SINIF|Okulda ders yapılan oda
ÖDEV|Öğretmenin evde yapılması için verdiği çalışma
SORU|Cevabı aranan cümle
CEVAP|Sorunun karşılığı
HECE|Sözcüğün tek nefeste söylenen parçası
HARF|Alfabeyi oluşturan işaretlerden her biri
CÜMLE|Bir düşünceyi anlatan sözcük dizisi
VİRGÜL|Cümlede kısa duraklama gösteren işaret
NOKTA|Cümlenin sonuna konan işaret
ÜNLEM|Sevinç veya şaşkınlık bildiren cümlenin işareti
FİİL|Cümlede iş, oluş veya hareket bildiren sözcük|2
İSİM|Varlıkları karşılayan sözcük türü
ZAMİR|Adın yerini tutan sözcük|2
SIFAT|Adın rengini, sayısını veya niteliğini bildiren sözcük|2
EDAT|'Gibi' ve 'için' sözcüklerinin türü|3
SIFIR|Kendisiyle çarpılan her sayıyı yok eden rakam
TOPLAM|Artı işleminin sonucu
EKSİ|Çıkarma işleminin işareti
ARTI|Toplama işleminin işareti
ÇEYREK|Bir bütünün dörtte biri
YARIM|Bir bütünün ikiye bölünmüş parçası
İYOT|Sofra tuzuna katılan, tiroide gerekli element|2
KÜKÜRT|Bağlarda kullanılan sarı renkli element|3
NİKEL|Madeni para yapımında kullanılan gümüşi metal|2
KALAY|Bakır kapların içine kaplanan metal|2
ÇİNKO|Simgesi Zn olan metal|2
KURŞUN|Simgesi Pb olan ağır, yumuşak metal|2
KROM|Paslanmaz çeliğe parlaklık veren metal|3
TİTAN|Satürn'ün en büyük uydusu|3
RADON|Topraktan sızan radyoaktif soy gaz|3
ARGON|Havada en çok bulunan soy gaz|3
FLOR|Diş macununa katılan element|2
KLOR|Havuz suyunu temizleyen element|2
FOSFOR|Kemiklerde bulunan, simgesi P olan element|3
BOR|En büyük rezervi Türkiye'de bulunan element|2
PLATİN|Altından pahalı olabilen beyaz soy metal|2
YAKUT|Kırmızı renkli değerli taş|2
ZÜMRÜT|Yeşil renkli değerli taş|2
SAFİR|Mavi renkli değerli taş|3
İNCİ|İstiridyenin içinde oluşan değerli tane
TÜP|Laboratuvarda sıvı konan ince cam kap
PLÜTON|2006'da cüce gezegen sayılan gök cismi
UFO|Kimliği belirsiz uçan cisim
BANJO|Country müziğinin yuvarlak gövdeli telli çalgısı|3
NAKARAT|Şarkının her kıtadan sonra tekrarlanan bölümü|2
BESTE|Bir müzik eserinin ezgisi|2
GÜFTE|Şarkının sözleri|3
MAKAM|Türk müziğinde hicaz veya nihavent gibi ezgi düzeni|2
MARŞ|Tören yürüyüşünde söylenen coşkulu parça
NİNNİ|Bebeği uyutmak için söylenen ezgi
TENOR|En tiz erkek sesi|2
ALTO|En kalın kadın sesi|3
VİYOLA|Kemandan biraz büyük yaylı çalgı|2
ORG|Kiliselerde borularla ses veren tuşlu çalgı|2
LİR|Antik Yunan'ın küçük arpa benzeyen telli çalgısı|3
KONSER|Dinleyici önünde verilen müzik gösterisi
SMAÇ|Voleybolda sert vuruşla yapılan hücum|2
SERVİS|Teniste oyunu başlatan vuruş
RAKET|Tenis topuna vurulan saplı araç
FİLE|Voleybol sahasını ikiye bölen ağ
POTA|Basketbolda topun atıldığı çember ve levha
RİNG|Boks maçının yapıldığı ipli alan
NAKAVT|Boksta rakibin on saniyede kalkamaması|2
PİST|Koşu yarışının veya uçuşun yapıldığı yol
SÖRF|Dalgaların üzerinde tahtayla yapılan spor
KULAÇ|Yüzücünün her kol hareketi|2
TRİBÜN|Stadyumda seyircilerin oturduğu yer
TAKIM|Birlikte oynayan sporcu topluluğu
FORMA|Sporcunun numaralı üst giysisi
LİDER|Puan sıralamasının başındaki takım
ŞAH|Satrançta korunması gereken en önemli taş
VEZİR|Satrancın en güçlü taşı
PİYON|Satrançta her oyuncunun sekiz tane olan taşı
MAT|Satrançta oyunu bitiren hamle
TAVLA|Zar ve pullarla oynanan iki kişilik oyun
ZAR|Oyunlarda atılan, yüzleri noktalı küp
DAMA|Taşların çapraz ilerleyip rakibin üstünden atladığı oyun
DOMİNO|Noktalı taşların uç uca dizildiği oyun
AFRİKA|Sahra Çölü'nün bulunduğu kıta
AVRUPA|Fransa ve Almanya'nın bulunduğu kıta
İTALYA|Çizmeye benzeyen Avrupa ülkesi
FRANSA|Eyfel Kulesi'nin bulunduğu ülke
JAPONYA|Suşi ve samurayların ülkesi
ÇİN|Büyük Seddi'yle ünlü ülke
İRAN|Başkenti Tahran olan komşumuz
SURİYE|Başkenti Şam olan komşumuz
MALTA|Sicilya'nın güneyindeki ada ülkesi|2
KIBRIS|Lefkoşa'nın bulunduğu Akdeniz adası
KÜBA|Başkenti Havana olan ada ülkesi|2
PERU|Machu Picchu'nun bulunduğu ülke|2
ŞİLİ|Güney Amerika'nın batısında ince uzun ülke|2
KANADA|Bayrağında akçaağaç yaprağı olan ülke
NORVEÇ|Fiyortlarıyla ünlü İskandinav ülkesi|2
İSVEÇ|Başkenti Stockholm olan ülke|2
NEPAL|Bayrağı dikdörtgen olmayan Himalaya ülkesi|3
KENYA|Başkenti Nairobi olan Afrika ülkesi|3
GANA|Başkenti Akra olan Afrika ülkesi|3
LİBYA|Başkenti Trablus olan ülke|2
TUNUS|Kartaca kalıntılarının bulunduğu ülke|2
FAS|Başkenti Rabat olan ülke|2
SUDAN|Başkenti Hartum olan ülke|3
YEMEN|Başkenti Sana olan Arap Yarımadası ülkesi|2
KATAR|2022 Dünya Kupası'na ev sahipliği yapan ülke|2
KORE|Kuzey ve Güney olarak ikiye ayrılan yarımada|2
OSLO|Norveç'in başkenti|2
SOFYA|Bulgaristan'ın başkenti|2
BAKÜ|Azerbaycan'ın başkenti
MİLANO|İtalya'nın moda başkenti sayılan şehri|2
VENEDİK|Gondollarıyla ünlü İtalyan şehri
DELHİ|Hindistan'ın başkentinin adında geçen şehir|2
GANJ|Hindistan'ın kutsal sayılan nehri|2
VOLGA|Avrupa'nın en uzun nehri|3
REN|Köln'den geçen Avrupa nehri|3
PASTA|Doğum gününde mum üflenen tatlı
SALAM|Dilimlenerek yenen işlenmiş et
SOSİS|Hot dog ekmeğinin arasındaki et ürünü
MAKARNA|İtalyan mutfağının haşlanan hamur ürünü
PİRİNÇ|Pilavı yapılan beyaz tahıl
SALATA|Çiğ sebzelerin doğranıp karıştırılmasıyla yapılan yemek
MAYDANOZ|Yemeklerin üstüne doğranan yeşil yapraklı ot
VANİLYA|Orkide meyvesinden elde edilen tatlı koku|2
KASAP|Et satan esnaf
ÇİFTÇİ|Toprağı işleyerek geçinen kişi
ECZACI|Reçetedeki ilaçları veren kişi
SAVCI|Mahkemede iddia makamını temsil eden kişi|2
ASKER|Vatan görevini yapan üniformalı kişi
GARSON|Lokantada siparişleri getiren çalışan
MOTOR|Arabayı hareket ettiren makine
PEDAL|Bisiklette ayakla çevrilen parça
VİTES|Arabada hız kademesini değiştiren düzenek
BENZİN|Arabaya konan petrol ürünü yakıt
MAZOT|Dizel motorlarda kullanılan yakıt|2
JANT|Lastiğin takıldığı metal çember|2
TAMPON|Arabanın önünde ve arkasında darbeyi karşılayan parça|2
KASK|Motosiklette başı koruyan başlık
PERVANE|Helikopteri havalandıran dönen kanatlar
TABLET|Telefondan büyük dokunmatik cihaz
YAZICI|Bilgisayardaki belgeyi kâğıda basan cihaz
SEVGİ|Birine duyulan sıcak bağlılık
KORKU|Tehlike karşısında duyulan kaygı
ÖFKE|Kızgınlık duygusu
NEŞE|Sevinç, keyif
KEDER|Derin üzüntü|2
SABIR|Bekleyebilme erdemi
DOST|Güvenilen yakın arkadaş
DÜŞMAN|Dostun karşıtı
RÜYA|Uyurken görülen görüntüler
UYKU|Gözleri kapatıp gece dinlenme hâli
HAYAL|Zihinde canlandırılan, gerçek olmayan şey
FİKİR|Bir konuda akla gelen düşünce
KİBİR|Kendini herkesten üstün görme|2
BARIŞ|Savaşın karşıtı
ADALET|Terazinin simgelediği hak kavramı
SEÇİM|Sandıkta oy verilen süreç
MECLİS|Milletvekillerinin toplandığı kurum
VERGİ|Devletin gelirden aldığı pay|2
BÜTÇE|Gelir ve giderlerin planı|2
BORÇ|Geri verilmek üzere alınan para
FAİZ|Bankanın borç paradan aldığı ek ücret|2
SENET|Borcun yazılı belgesi|2
BANKA|Paranın yatırılıp çekildiği kurum
KREDİ|Bankadan taksitle geri ödemek üzere alınan para
MAAŞ|Çalışana her ay ödenen para
TIR|Uzun yolda yük taşıyan çok tekerlekli kamyon
SOL|Sağın karşıtı olan yön
SAĞ|Türkiye'de trafiğin aktığı taraf
ALT|Üstün karşıtı
ÜST|Altın karşıtı olan konum
DIŞ|İçin karşıtı
İÇ|Bir şeyin dışta kalmayan bölümü
TEZ|Doktora öğrencisinin savunduğu çalışma|2
HAL|Sebze ve meyvenin toptan satıldığı yer|2
HAP|Suyla yutulan küçük ilaç
İLK|Sıralamada en başta gelen
İKİ|En küçük asal sayı
ALTI|Zarın en büyük sayısı
YEDİ|Gökkuşağındaki renk sayısı
SEKİZ|Ahtapotun kol sayısı
DOKUZ|Tek basamaklı en büyük sayı
DÖRT|Bir karenin kenar sayısı
KIRK|Bir fincan kahvenin hatırının sürdüğü yıl sayısı
YÜZ|Bir metredeki santimetre sayısı
BİN|Bir kilogramdaki gram sayısı
YAŞ|Doğum günü pastasındaki mumların gösterdiği sayı
TOP|Futbolcuların peşinden koştuğu yuvarlak
SAP|Çiçeği yaprağı taşıyan ince gövde
DAR|Genişin karşıtı
BOL|Kıtın karşıtı, çok miktarda
CİN|Alaaddin'in lambasından çıkan varlık
ŞOK|Beklenmedik olayın yarattığı sarsıntı|2
PAY|Kesirde çizginin üstündeki sayı
RUH|Bedenin karşıtı olan manevi varlık
SÖZ|Nişandan önce iki aile arasında kesilen
ZIT|Karşıt, ters
BEZ|Toz almaya yarayan kumaş parçası
HIZ|Yolun zamana bölümü
GÜÇ|Watt ile ölçülen büyüklük|2
DİP|Denizin en alt kısmı
YEM|Balık tutarken oltaya takılan
NAZ|Sevilen kişinin kendini ağırdan satması|2
BAĞ|Üzüm yetiştirilen arazi
YAĞMA|Bir yeri zorla talan etme|3
TURNİKE|Metroya kart basarak geçilen döner engel
KURAL|Oyunda herkesin uyması gereken ilke
OYUN|Çocukların eğlenmek için yaptığı etkinlik
OYUNCAK|Çocuğun oynadığı bebek veya araba
UÇURTMA|Rüzgârda iple uçurulan oyuncak
MİSKET|Çocukların yere atıp yuvarladığı cam bilye
ZİYAFET|Konuklara verilen bol yemekli sofra|2
BÜYÜ|Masallarda cadının yaptığı sihir
CADI|Masallarda süpürgeye binen kötü kadın
DEVLET|Sınırları ve hükûmeti olan siyasi kurum|2
KRALİÇE|Arı kovanının yumurtlayan başı
ŞEHİR|Çok sayıda insanın yaşadığı büyük yerleşim
SOKET|Ayak bileğinde biten kısa çorap|2
BORSA|Hisse senetlerinin alınıp satıldığı yer|2
YAKIT|Yanarak enerji veren madde
KUYU|Kovayla su çekilen derin çukur
KAFES|Kuşun içinde beslendiği telli kutu
YUVA|Kuşun yumurtalarını bıraktığı yer
TÜY|Kuşun vücudunu kaplayan hafif yapı
GAGA|Kuşun sert ağız yapısı
PENÇE|Aslanın tırnaklı ayağı
BOYNUZ|Koçun başındaki sert çıkıntı
KUYRUK|Köpeğin sevinince salladığı uzantı
YELE|Erkek aslanın boynunu çevreleyen kıllar
TOYNAK|Atın ayağındaki sert tabaka|2
YUMAK|Kedinin oynadığı yün topu
ÇADIR|Kampta kurulan bez barınak
KAMP|Doğada çadırda kalarak yapılan tatil
OLTA|Ucuna yem takılan balık tutma aracı
DÜMEN|Gemiye yön veren parça
FERİBOT|Arabaları karşı kıyıya taşıyan gemi|2
YAT|Zenginlerin gezinti teknesi
BİLYE|Rulmanın içindeki küçük çelik küre|2
""")
