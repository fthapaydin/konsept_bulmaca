#!/usr/bin/env python3
"""
Konsept Bulmaca — Otomatik Kare Bulmaca Üreteci ve Doğrulayıcısı (v2 — 20 Seviye / Konsept).

Kullanım:
    python tools/generate_puzzles.py              # kayıtlı yerleşimlerle üret
    python tools/generate_puzzles.py --relayout   # konseptleri baştan diz (yeni baskı)

Her konsept paketi için oyuncuyu sıkmadan bağlayan 20 kademeli seviye
(5x5 -> 6x6 -> 7x7 -> 8x8), yüksek kesişimli, kopuksuz ve matematiksel
olarak doğrulanmış kare bulmacalar üretip assets/puzzles/ klasörüne yazar.
"""

from __future__ import annotations

import json
import multiprocessing
import random
import re
import sys
from collections import deque
from pathlib import Path
from typing import Dict, List, Optional, Set, Tuple

from dense_fill import dense_fill
from editorial import EXCLUDED, EXTRA_SHORT, PACK_CLUES
from extra_word_banks import (
    EXTRA_GENEL_KULTUR,
    EXTRA_INGILIZCE,
    EXTRA_TURKIYE,
    EXTRA_YESILCAM,
)
from more_words import MORE_GENEL, MORE_TURKIYE, MORE_YESILCAM

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "puzzles"

TR_UPPER_MAP = str.maketrans({
    "i": "İ",
    "ı": "I",
    "ş": "Ş",
    "ğ": "Ğ",
    "ü": "Ü",
    "ö": "Ö",
    "ç": "Ç",
})

VALID_TR_CHARS = set("ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ")
VALID_EN_CHARS = set("ABCDEFGHIJKLMNOPQRSTUVWXYZ")


def normalize_word(word: str, lang: str) -> str:
    w = word.strip()
    if lang == "tr":
        w = w.translate(TR_UPPER_MAP).upper()
        bad = set(w) - VALID_TR_CHARS
    else:
        w = w.upper()
        bad = set(w) - VALID_EN_CHARS
    if bad:
        raise ValueError(f"Geçersiz karakter ({bad}) -> kelime: {word!r}, dil: {lang}")
    return w


# ---------------------------------------------------------------------------
# 20 SEVİYE: zorluk düz bir merdiven değil, kolay ve zor bölümler karışık gelir.
# (level, rows, cols, min_words, max_words, ingilizce_ek, initial_reveals,
#  difficulty_label, tier, title_no) — title_no, paketin başlık listesindeki sıra (1-20).
# ---------------------------------------------------------------------------
_KINDS = {
    "B": (6, 7, 8, 1, 2, "Başlangıç", 1),
    "K": (7, 8, 10, 2, 1, "Kolay", 1),
    "O": (9, 11, 13, 4, 1, "Orta", 2),
    "Z": (10, 12, 15, 5, 0, "Zorlu", 3),
    "U": (10, 12, 16, 5, 0, "Usta", 3),
}
_ORDER = [
    ("B", 1), ("K", 5), ("O", 10), ("B", 2), ("Z", 15),
    ("K", 6), ("O", 11), ("U", 18), ("B", 3), ("O", 12),
    ("K", 7), ("Z", 16), ("O", 13), ("K", 8), ("U", 19),
    ("B", 4), ("O", 14), ("Z", 17), ("K", 9), ("U", 20),
]
LEVEL_BLUEPRINTS = [
    (i, _KINDS[k][0], _KINDS[k][0], *_KINDS[k][1:], title)
    for i, (k, title) in enumerate(_ORDER, 1)
]

# ---------------------------------------------------------------------------
# 1) YEŞİLÇAM KLASİKLERİ (Ultra Çeşitli Havuz — Her Yıldız/Film İçin En Fazla 1-2 Soru!)
# ---------------------------------------------------------------------------
YESILCAM_WORDS: List[Tuple[str, str, int]] = [
    # Tier 1 — Farklı yıldızlar, efsane filmler ve sinema kültürü (sıfır çift-isim tekrarı!)
    ("SUNAL",    "Gülen yüzüyle Türk sinemasına damga vuran komedi ustası Kemal ...", 1),
    ("ADİLE",    "Masalcı Teyze ve sıcak kahkahasıyla hafızalara kazınan ... Naşit", 1),
    ("ÖZKUL",    "Hababam Sınıfı'nın Mahmut Hoca'sı Münir ...", 1),
    ("TARIK",    "Maden ve Sürü gibi başyapıtların yakışıklı yıldızı ... Akan", 1),
    ("ŞENER",    "Eşkıya'nın Baran'ı, Muhsin Bey'in kendisi ... Şen", 1),
    ("ŞORAY",    "'Sultan' lakabıyla anılan oyuncu Türkan ...", 1),
    ("KADİR",    "Tatar Ramazan'ın ve Al Yazmalım'daki İlyas'ın oyuncusu ... İnanır", 1),
    ("FİLİZ",    "Yeşilçam'ın 'dört büyükler'inden ... Akın", 1),
    ("FATMA",    "Şişli belediye başkanlığı da yapan oyuncu ... Girik", 1),
    ("HÜLYA",    "Susuz Yaz ve Gelin filmlerinin ödüllü yıldızı ... Koçyiğit", 1),
    ("CÜNEYT",   "Tarihi aksiyon ve macera sinemamızın efsane aktörü ... Arkın", 1),
    ("SADRİ",    "Turist Ömer'e hayat veren oyuncu ... Alışık", 1),
    ("ZEKİ",     "Köyden İndim Şehire'nin usta komedyeni ... Alasya", 1),
    ("AKPINAR",  "Devekuşu Kabare'nin kurucularından Metin ...", 1),
    ("HULUSİ",   "Babacan zengin rolleriyle bilinen oyuncu ... Kentmen", 1),
    ("AYHAN",    "'Taçsız Kral' diye anılan aktör ... Işık", 1),
    ("BELGİN",   "Küçük Hanımefendi filmlerinin yıldızı ... Doruk", 1),
    ("EDİZ",     "Filiz Akın'la pek çok filmde eşleşen jön ... Hun", 1),
    ("EMEL",     "Mavi Boncuk'ta kaçırılan şarkıcıyı oynayan ... Sayın", 1),
    ("MÜJDE",    "Arabesk ve Aaahh Belinda'nın cesur yıldızı ... Ar", 1),
    ("KARTAL",   "Hem Tarkan'ın yıldızı hem usta yönetmen ... Tibet", 1),
    ("AYŞEN",    "Tiyatroda ve Yeşilçam komedilerinde parlayan ... Gruda", 1),
    ("HALİT",    "Güdük Necmi rolüyle sevilen sıcakkanlı oyuncu ... Akçatepe", 1),
    ("EROL",     "Sert bakışlı kötü adam rollerinin unutulmaz ustası ... Taş", 1),
    ("ŞABAN",    "Saf ve iyi niyetli tavırlarıyla sevilen komedi karakteri", 1),
    ("TURŞU",    "Neşeli Günler'de sirke mi limon mu kavgasının lezzetli sebebi", 1),
    ("SELVİ",    "Cengiz Aytmatov uyarlaması '... Boylum Al Yazmalım' başyapıtı", 1),
    ("TOSUN",    "Tellioğulları ile Seferoğulları'nın rekabetindeki meşhur '... Paşa'", 1),
    ("VECİHİ",   "Gülen Gözler’de uçağıyla eve dalan âşık pilot", 1),
    ("HABABAM",  "Rıfat Ilgaz'ın romanından uyarlanan lise komedisi: ... Sınıfı", 1),
    ("AŞK",      "Melodramların ana konusu olan sevgi", 1),
    ("FİLM",     "Beyaz perdede izlenen yedinci sanat eseri", 1),
    ("ROL",      "Oyuncunun kamera karşısında büründüğü karakter", 1),
    ("JÖN",      "Eski sinemada başroldeki yakışıklı erkek yıldız", 1),
    ("SAHNE",    "Filmde tek bir mekan ve zamanda geçen bölüm", 1),
    ("PERDE",    "Sinema salonunda görüntünün yansıtıldığı büyük beyaz yüzey", 1),
    ("OKUL",     "Lise komedilerinin haylazlıklarına ev sahipliği yapan mekan", 1),
    ("SET",      "Kamera ve ışıkların kurulduğu film çekim alanı", 1),
    ("SES",      "Görüntüyle birlikte kaydedilen, kulakla algılanan öge", 1),
    ("STAR",     "Dönemin gişe rekorları kıran parlak sinema yıldızı", 1),
    ("DRAM",     "Gözyaşlarıyla izlenen duygusal sinema türü", 1),
    ("YAZ",      "Açık hava bahçe sinemalarının açıldığı sıcak mevsim", 1),
    ("GAZOZ",    "Yazlık sinemalarda çekirdek yanında içilen serin içecek", 1),
    ("BİLET",    "Sinema gişesinden koltuk numarasıyla alınan giriş kağıdı", 1),
    ("GİŞE",     "Sinema girişinde bilet satılan küçük camlı pencere", 1),
    ("KOLTUK",   "Sinema salonunda film izlenen kırmızı kadife oturak", 1),
    ("SOKAK",    "Türk sinemasına adını veren, Beyoğlu'ndaki Yeşilçam ...", 1),
    ("ALİ",      "Usta karakter oyuncusu, Şener Şen'in babası ... Şen", 1),
    ("OYA",      "Neşeli ve güçlü kadın rollerinin sevilen yüzü ... Aydoğan", 1),
    ("SAMİ",     "Komedi filmlerinin kısa boylu emektarı ... Hazinses", 1),
    ("BORA",     "Soğukkanlı jön ve ağır rollerin ustası Ekrem ...", 1),
    ("BANU",     "80'li yılların Afrodit lakaplı sinema yıldızı ... Alkan", 1),
    ("VAHİ",     "Sayısız komedide oynayan emektar oyuncu ... Öz", 1),
    ("AJDA",     "60'larda filmlerde de başrol oynayan Süperstar ... Pekkan", 1),
    ("MÜREN",    "'Sanat Güneşi' diye anılan Zeki ...", 1),

    # Tier 2 — Çok yönlü filmler, karakterler, farklı oyuncular ve sinema dünyası
    ("GÜLŞEN",   "Yapımcı Türker İnanoğlu'nun eşi olan oyuncu ... Bubikoğlu", 2),
    ("SALMAN",   "Bilo ve Çiçek Abbas'a hayat veren oyuncu İlyas ...", 2),
    ("ABBAS",    "İlyas Salman'ın minibüs şoförü karakteri Çiçek ...", 2),
    ("FEYZO",    "Ağalık düzenini hicveden başyapıt karakteri Kibar ...", 2),
    ("BİLO",     "Almanya hayaliyle İstanbul'a bırakılan saf köylü Banker ...", 2),
    ("ZÜĞÜRT",   "Toprağını kaybedip İstanbul'a göçen ağanın filmi: ... Ağa", 2),
    ("ZÜBÜK",    "Aziz Nesin eserinden uyarlanan politik taşlama klasiği", 2),
    ("DAVARO",   "Kemal Sunal'ın oynadığı, töreyi alaya alan 1981 yapımı komedi", 2),
    ("SALAKO",   "Kemal Sunal'ın köyün saf delikanlısını oynadığı film", 2),
    ("HAFİZE",   "Hababam Sınıfı'nın şefkatli hademesi ... Ana", 2),
    ("ZİYA",     "Neşeli Günler’de abartılı av hikâyeleriyle tanınan ... Dayı", 2),
    ("BATTAL",   "Bizans kalelerini tek başına aşan tarihi kahraman ... Gazi", 2),
    ("TARKAN",   "Sezgin Burak'ın çizgi romanından uyarlanan Hun savaşçısı", 2),
    ("HALI",     "Tezgâhta ilmek ilmek dokunan yer örtüsü", 2),
    ("RAMAZAN",  "Kadir İnanır'ın canlandırdığı Tatar ...", 2),
    ("SİNEMA",   "Film izlemek için gidilen salon", 2),
    ("REPLİK",   "Filmlerden günlük dile geçen söz", 2),
    ("KAMERA",   "Sette 'Motor!' komutuyla kayda başlayan görüntü cihazı", 2),
    ("AFİŞ",     "Sinema cephelerini süsleyen elle boyanmış film posteri", 2),
    ("DUBLAJ",   "Eski filmlerde stüdyoda seslendirme sanatçılarıyla yapılan kayıt", 2),
    ("SENARYO",  "Filmin sahne ve diyaloglarını içeren yazılı taslak", 2),
    ("KASET",    "80'lerde video oynatıcılarda izlenen manyetik film şeridi", 2),
    ("BEYOĞLU",  "Türk sinemasının doğduğu tarihi İstanbul ilçesi", 2),
    ("ŞOFÖR",    "Kamyon veya dolmuş direksiyonundaki emekçi film kahramanı", 2),
    ("DOMATES",  "Menemenin salçaya da dönüştürülen kırmızı malzemesi", 2),
    ("MİNİBÜS",  "Çiçek Abbas'ta rekabetin yaşandığı ulaşım aracı", 2),
    ("UÇAK",     "Vecihi'nin sevgilisini etkilemek için kullandığı hava aracı", 2),
    ("GAZİNO",   "Müzikli eski İstanbul filmlerinin şatafatlı eğlence mekanı", 2),
    ("KÖYLÜ",    "Şehre göç filmlerinin saf ve temiz kalpli karakteri", 2),
    ("TURİST",   "Uzay Yolu'na bile giden gezgin komedi serisi: ... Ömer", 2),
    ("APTİ",     "Çöpçüler Kralı'nda mahalleyi süpüren temiz kalpli aşık", 2),
    ("ARABESK",  "Melodram klişeleriyle zekice dalga geçen 1988 müzikali", 2),
    ("MUHSİN",   "Yavuz Turgul'un Şener Şen'li filmi: ... Bey", 2),
    ("EŞKIYA",   "90'larda salonları yeniden dolduran Türk sineması başyapıtı", 2),
    ("SUSUZ",    "Berlin Film Festivali'nde Altın Ayı kazanan ilk filmimiz: ... Yaz", 2),
    ("VESİKA",   "Lütfi Akad'ın manav Halil ile Sabiha aşkı: ...lı Yarim", 2),
    ("GÖKSEL",   "Samanyolu ve Altın Çocuk filmlerinin yakışıklı jönü ... Arsoy", 2),
    ("FİKRET",   "Yılanların Öcü'nün güçlü aktörü ... Hakan", 2),
    ("SERDAR",   "Yeşilçam'ın sert bakışlı jönlerinden ... Gökhan", 2),
    ("MEKİN",    "Al Yazmalım'da Cemşit'i oynayan aktör Ahmet ...", 2),
    ("TUNCEL",   "Sürü ve Umut'un gür sesli usta oyuncusu ... Kurtiz", 2),
    ("ÇOLPAN",   "Sadri Alışık'ın eşi olan oyuncu ... İlhan", 2),
    ("ÇEHRE",    "1960'ta Türkiye güzeli seçilen oyuncu Nebahat ...", 2),
    ("SELDA",    "Yeşilçam'ın sarışın yıldızlarından ... Alkor", 2),
    ("MERAL",    "Kemal Sunal komedilerinin kadın oyuncularından ... Zeren", 2),
    ("SERPİL",   "80'ler sinemasının popüler kadın oyuncusu ... Çakmaklı", 2),
    ("AYDAN",    "Çalıkuşu uyarlamasıyla hafızalara kazınan oyuncu ... Şener", 2),
    ("BİLAL",    "Sert ve unutulmaz kötü adam rollerinin aktörü ... İnci", 2),
    ("HAYATİ",   "Tarihi ve dram filmlerinin gür sesli oyuncusu ... Hamzaoğlu", 2),
    ("KAZIM",    "Kötü adam rolleriyle tanınan karakter oyuncusu ... Kartal", 2),
    ("CEVAT",    "Yüzlerce filmde oynayan karakter oyuncusu ... Kurtuluş", 2),
    ("NUBAR",    "Sıcakkanlı baba ve berber rollerinin emektarı ... Terziyan", 2),
    ("SEZER",    "Çocuk yıldız Sezercik serisinin başrolü ... İnanoğlu", 2),
    ("NEJAT",    "Tiyatro ve komedi sinemasının büyük ustası ... Uygur", 2),
    ("FERHAN",   "Ortaoyuncular tiyatrosunun kurucusu ... Şensoy", 2),
    ("KIRCA",    "Olacak O Kadar ve komedi filmlerinin ustası Levent ...", 2),
    ("UĞUR",     "Muhsin Bey ve Eşkıya'nın ödüllü aktörü ... Yücel", 2),
    ("HALUK",    "Masumiyet ve Kış Uykusu'nun oyuncusu ... Bilginer", 2),
    ("ZUHAL",    "Gizli Yüz'ün oyuncusu, aynı zamanda şarkıcı ... Olcay", 2),
    ("SÜRER",    "Uçurtmayı Vurmasınlar'ın oyuncusu Nur ...", 2),
    ("DEMET",    "Vizontele'nin unutulmaz oyuncusu ... Akbağ", 2),
    ("MANÇO",    "Baba Bizi Eversene filminde de oynayan müzisyen Barış ...", 2),
    ("SEZEN",    "Minik Serçe filminde başrol oynayan pop kraliçesi ... Aksu", 2),
    ("GÖNÜL",    "60'larda hem şarkıcı hem oyuncu olarak parlayan ... Yazar", 2),

    # Tier 3 — Yönetmenler, besteciler, dublaj ustaları ve derin sinema kültürü
    ("ATIF",     "Al Yazmalım ve Aaahh Belinda'nın usta yönetmeni ... Yılmaz", 3),
    ("ERTEM",    "Arzu Film ekolünün efsane yönetmeni ... Eğilmez", 3),
    ("ARZU",     "Ertem Eğilmez'in aile komedileri çeken yapım şirketi ... Film", 3),
    ("ERLER",    "Türker İnanoğlu'nun kurduğu köklü yapım şirketi ... Film", 3),
    ("METİN",    "Sevmek Zamanı ve Susuz Yaz'ın dahi yönetmeni ... Erksan", 3),
    ("AKAD",     "Türk sinemasına modern dili kazandıran yönetmen Ömer Lütfi ...", 3),
    ("REFİĞ",    "Gurbet Kuşları ve Teyzem'in yönetmeni Halit ...", 3),
    ("YAVUZ",    "Züğürt Ağa'nın senaristi, Eşkıya'nın yönetmeni ... Turgul", 3),
    ("MEMDUH",   "Üç Arkadaş'ın yönetmeni ... Ün", 3),
    ("SEDEN",    "Yüzden fazla filme imza atan usta yönetmen Osman F. ...", 3),
    ("AKSOY",    "Neşeli Günler'in yönetmeni Orhan ...", 3),
    ("NATUK",    "Korkusuz Korkak ve Sakar Şakir'in yönetmeni ... Baytan", 3),
    ("GÜNEY",    "Umut ve Yol ile dünya sinemasına damga vuran Yılmaz ...", 3),
    ("TÜRKER",   "Erler Film'in kurucusu yapımcı ... İnanoğlu", 3),
    ("PERİHAN",  "Yeşilçam'dan televizyona uzanan oyuncu ... Savaş", 3),
    ("NECLA",    "70'ler ve 80'lerin sevilen kadın oyuncusu ... Nazır", 3),
    ("HALE",     "Yeşilçam'dan sanat filmlerine uzanan oyuncu ... Soygazi", 3),
    ("İZZET",    "Vesikalı Yarim'in jönü ... Günay", 3),
    ("ŞEVKET",   "Perihan Abla ve Süper Baba'nın sevilen ustası ... Altuğ", 3),
    ("PERRAN",   "Gırgıriye ve Hayat Bilgisi'nin enerjik yıldızı ... Kutman", 3),
    ("İHSAN",    "Hem senarist hem usta karakter oyuncusu ... Yüce", 3),
    ("ÖZTÜRK",   "'Yeşşe!' repliğiyle bilinen komedyen ... Serengil", 3),
    ("ORHAN",    "Batsın Bu Dünya filminin bağlamalı başrolü ... Gencebay", 3),
    ("FERDİ",    "Çeşme ve Derbeder filmlerinin gişe rekorlu yıldızı ... Tayfur", 3),
    ("CAHİT",    "Al Yazmalım'ın müziğini yapan Moğollar üyesi ... Berkay", 3),
    ("MELİH",    "Hababam Sınıfı müziğinin bestecisi ... Kibar", 3),
    ("ATİLLA",   "Sinema eleştirmeni ve yazar ... Dorsay", 3),
    ("BELKIS",   "Yeşilçam filmlerinde pek çok şarkıyı seslendiren ... Özener", 3),
    ("JEYAN",    "Kadın başrolleri yıllarca seslendiren dublaj efsanesi ... Tözüm", 3),
    ("PALAY",    "Yeşilçam'ın usta dublaj sanatçılarından Abdurrahman ...", 3),
    ("TORON",    "Yeşilçam'ın usta dublaj seslerinden ... Karacaoğlu", 3),
    ("ERBİL",    "Eski filmlerin usta dublaj sanatçısı Sadettin ...", 3),
    ("YADİGAR",  "İriyarı ama kalbi pamuk karakterlerin emektarı ... Ejder", 3),
    ("MÜŞFİK",   "Tiyatronun ve şiir okumalarının usta ismi ... Kenter", 3),
    ("KENTER",   "Tiyatro ve sinemanın usta oyuncusu Yıldız ...", 3),
    ("DİNÇER",   "Kemal Sunal filmlerinden tanıdık yan rol oyuncusu ... Çekmez", 3),
    ("TURAN",    "Sadık dost rollerinin sevilen aktörü Süleyman ...", 3),
    ("GAZANFER", "Kuruntu Ailesi ve tiyatro sahnelerinin ustası ... Özcan", 3),
    ("EŞREF",    "1950'lerden 2000'lere uzanan usta aktör ... Kolçak", 3),
    ("SAVUN",    "Mert ve babacan Anadolu adamlarının yüzü Kadir ...", 3),
    ("TEKÇE",    "50'lerin unutulmaz karakter oyuncusu Ahmet Tarık ...", 3),
    ("NECATİ",   "70'ler ve 80'ler filmlerinin yan rol oyuncusu ... Bilgiç", 3),
    ("SENAR",    "'Cumhuriyetin divası' diye anılan Müzeyyen ...", 3),
    ("KAMYON",   "Al Yazmalım'da İlyas'ın kullandığı yük aracı", 3),
    ("VİLLA",    "Zengin aile filmlerinin bahçeli büyük evi", 3),
    ("PLATO",    "Dönem filmlerinin çekildiği büyük dekorlu stüdyo alanı", 3),
    ("FİGÜRAN",  "Kalabalık sahnelerde arka planda yer alan yardımcı oyuncu", 3),
    ("KLAKET",   "Çekim başında sahne numarasıyla şaklatılan tahta levha", 3),
    ("GALA",     "Yeni bir filmin oyuncularla yapılan ilk özel gösterimi", 3),
    ("YÖNETMEN", "Sette 'Motor!' ve 'Kestik!' komutlarını veren baş sorumlu", 3),
]

# ---------------------------------------------------------------------------
# 2) İNGİLİZCE KELİME AVI (Türkiye'de herkesin severek çözebileceği A1 - A2 - Basit B1!)
# ---------------------------------------------------------------------------
INGILIZCE_WORDS: List[Tuple[str, str, int]] = [
    # Tier 1 — A1 Çok Bilinen Temel Kelimeler
    ("HELLO",    "Merhaba (A1)", 1),
    ("THANK",    "Teşekkür etmek (A1)", 1),
    ("SORRY",    "Üzgünüm, pardon (A1)", 1),
    ("HAPPY",    "Mutlu (A1)", 1),
    ("APPLE",    "Elma (A1)", 1),
    ("WATER",    "Su (A1)", 1),
    ("HOUSE",    "Ev (A1)", 1),
    ("HOME",     "Yuva, ev (A1)", 1),
    ("BOOK",     "Kitap (A1)", 1),
    ("TREE",     "Ağaç (A1)", 1),
    ("STAR",     "Yıldız (A1)", 1),
    ("MOON",     "Ay (gök cismi) (A1)", 1),
    ("SUN",      "Güneş (A1)", 1),
    ("CAT",      "Kedi (A1)", 1),
    ("DOG",      "Köpek (A1)", 1),
    ("CAR",      "Araba (A1)", 1),
    ("BUS",      "Otobüs (A1)", 1),
    ("TAXI",     "Taksi (A1)", 1),
    ("DAY",      "Gün (A1)", 1),
    ("NIGHT",    "Gece (A1)", 1),
    ("KEY",      "Anahtar (A1)", 1),
    ("TEA",      "Çay (A1)", 1),
    ("CAFE",     "Kafe (A1)", 1),
    ("MENU",     "Yemek listesi, menü (A1)", 1),
    ("MAP",      "Harita (A1)", 1),
    ("PEN",      "Tükenmez kalem (A1)", 1),
    ("HAT",      "Şapka (A1)", 1),
    ("BED",      "Yatak (A1)", 1),
    ("CUP",      "Fincan, kupa (A1)", 1),
    ("SEA",      "Deniz (A1)", 1),
    ("SKY",      "Gökyüzü (A1)", 1),
    ("RED",      "Kırmızı (A1)", 1),
    ("BLUE",     "Mavi (A1)", 1),
    ("GREEN",    "Yeşil (A1)", 1),
    ("WHITE",    "Beyaz (A1)", 1),
    ("BLACK",    "Siyah (A1)", 1),
    ("GOLD",     "Altın (A1)", 1),
    ("COLOR",    "Renk (A1)", 1),
    ("MILK",     "Süt, sağmak (A1)", 1),
    ("CAKE",     "Pasta, kek (A1)", 1),
    ("PIZZA",    "Pizza (A1)", 1),
    ("PASTA",    "Makarna (A1)", 1),
    ("SALAD",    "Salata (A1)", 1),
    ("SALT",     "Tuz (A1)", 1),
    ("FISH",     "Balık (A1)", 1),
    ("BIRD",     "Kuş (A1)", 1),
    ("DOOR",     "Kapı (A1)", 1),
    ("HAND",     "El (A1)", 1),
    ("FOOD",     "Yiyecek (A1)", 1),
    ("TIME",     "Zaman (A1)", 1),
    ("NAME",     "İsim, ad (A1)", 1),
    ("RAIN",     "Yağmur (A1)", 1),
    ("SNOW",     "Kar (A1)", 1),
    ("WIND",     "Rüzgar (A1)", 1),
    ("FIRE",     "Ateş (A1)", 1),
    ("ROAD",     "Yol (A1)", 1),
    ("CITY",     "Şehir (A1)", 1),
    ("PARK",     "Park (A1)", 1),
    ("BANK",     "Banka (A1)", 1),
    ("SHOP",     "Mağaza, dükkan (A1)", 1),
    ("LOVE",     "Sevgi, aşk (A1)", 1),
    ("WORK",     "İş, çalışmak (A1)", 1),
    ("PLAY",     "Oynamak, oyun (A1)", 1),
    ("GAME",     "Oyun (A1)", 1),
    ("TEAM",     "Takım (A1)", 1),
    ("GOAL",     "Gol, hedef (A1)", 1),
    ("SPORT",    "Spor (A1)", 1),
    ("READ",     "Okumak (A1)", 1),
    ("WALK",     "Yürümek (A1)", 1),
    ("SWIM",     "Yüzmek (A1)", 1),
    ("OPEN",     "Açık, açmak (A1)", 1),
    ("START",    "Başlamak (A1)", 1),
    ("FAST",     "Hızlı (A1)", 1),
    ("EASY",     "Kolay (A1)", 1),
    ("COLD",     "Soğuk (A1)", 1),
    ("WARM",     "Ilık, sıcak (A1)", 1),
    ("DARK",     "Karanlık, koyu (A1)", 1),
    ("GOOD",     "İyi (A1)", 1),
    ("SMALL",    "Küçük (A1)", 1),
    ("SHORT",    "Kısa (A1)", 1),
    ("LONG",     "Uzun (A1)", 1),
    ("SHIP",     "Gemi (A1)", 1),
    ("SONG",     "Şarkı (A1)", 1),
    ("KING",     "Kral (A1)", 1),
    ("HERO",     "Kahraman (A1)", 1),
    ("BEAR",     "Ayı (A1)", 1),
    ("LION",     "Aslan (A1)", 1),
    ("WOLF",     "Kurt (A1)", 1),
    ("ROSE",     "Gül (A1)", 1),
    ("LAKE",     "Göl (A1)", 1),
    ("YEAR",     "Yıl, sene (A1)", 1),
    ("WEEK",     "Hafta (A1)", 1),
    ("RING",     "Yüzük, zil sesi (A1)", 1),
    ("GIFT",     "Hediye (A1)", 1),
    ("BOSS",     "Patron (A1)", 1),
    ("CHEF",     "Aşçı, şef (A1)", 1),
    ("EXAM",     "Sınav (A1)", 1),

    # Tier 2 — A2 Günlük Yaşam, Teknoloji, Seyahat, Mutfak
    ("PLEASE",   "Lütfen (A1)", 2),
    ("MONEY",    "Para (A2)", 2),
    ("PRICE",    "Fiyat (A2)", 2),
    ("COFFEE",   "Kahve (A2)", 2),
    ("BREAD",    "Ekmek (A2)", 2),
    ("SUGAR",    "Şeker (A2)", 2),
    ("HONEY",    "Bal (A2)", 2),
    ("LEMON",    "Limon (A2)", 2),
    ("CHEESE",   "Peynir (A2)", 2),
    ("BUTTER",   "Tereyağı (A2)", 2),
    ("BANANA",   "Muz (A2)", 2),
    ("TOMATO",   "Domates (A2)", 2),
    ("POTATO",   "Patates (A2)", 2),
    ("CHERRY",   "Kiraz (A2)", 2),
    ("CARROT",   "Havuç (A2)", 2),
    ("PEPPER",   "Biber (A2)", 2),
    ("ORANGE",   "Portakal, turuncu (A2)", 2),
    ("YELLOW",   "Sarı (A2)", 2),
    ("PURPLE",   "Mor (A2)", 2),
    ("SILVER",   "Gümüş (A2)", 2),
    ("TIGER",    "Kaplan (A2)", 2),
    ("HORSE",    "At (A2)", 2),
    ("EAGLE",    "Kartal (A2)", 2),
    ("SHARK",    "Köpekbalığı (A2)", 2),
    ("MONKEY",   "Maymun (A2)", 2),
    ("RABBIT",   "Tavşan (A2)", 2),
    ("ANIMAL",   "Hayvan (A2)", 2),
    ("FLOWER",   "Çiçek (A2)", 2),
    ("CLOCK",    "Duvar/masa saati (A2)", 2),
    ("WATCH",    "Kol saati, izlemek (A2)", 2),
    ("PHONE",    "Telefon (A2)", 2),
    ("EMAIL",    "E-posta (A2)", 2),
    ("PHOTO",    "Fotoğraf (A2)", 2),
    ("VIDEO",    "Video (A2)", 2),
    ("CAMERA",   "Kamera, fotoğraf makinesi (A2)", 2),
    ("SCREEN",   "Ekran (A2)", 2),
    ("BUTTON",   "Düğme, buton (A2)", 2),
    ("ONLINE",   "Çevrimiçi (A2)", 2),
    ("SEARCH",   "Aramak, arama (A2)", 2),
    ("SHARE",    "Paylaşmak (A2)", 2),
    ("TABLE",    "Masa (A2)", 2),
    ("CHAIR",    "Sandalye (A2)", 2),
    ("PILLOW",   "Yastık (A2)", 2),
    ("MIRROR",   "Ayna (A2)", 2),
    ("WINDOW",   "Pencere (A2)", 2),
    ("GLASS",    "Cam, bardak (A2)", 2),
    ("LIGHT",    "Işık, hafif (A2)", 2),
    ("MUSIC",    "Müzik (A2)", 2),
    ("MOVIE",    "Sinema filmi (A2)", 2),
    ("CINEMA",   "Sinema salonu (A2)", 2),
    ("ACTOR",    "Oyuncu, aktör (A2)", 2),
    ("STAGE",    "Sahne (A2)", 2),
    ("STORY",    "Hikaye, öykü (A2)", 2),
    ("RADIO",    "Radyo (A2)", 2),
    ("SOUND",    "Ses (A2)", 2),
    ("VOICE",    "İnsan sesi (A2)", 2),
    ("DREAM",    "Rüya, hayal (A2)", 2),
    ("SMILE",    "Gülümseme (A2)", 2),
    ("HEART",    "Kalp, yürek (A2)", 2),
    ("MAGIC",    "Sihir, büyü (A2)", 2),
    ("QUEEN",    "Kraliçe (A2)", 2),
    ("EARTH",    "Yerküre, toprak (A2)", 2),
    ("WORLD",    "Dünya, âlem (A1)", 2),
    ("SPACE",    "Uzay, boşluk (A2)", 2),
    ("CLOUD",    "Bulut (A2)", 2),
    ("STORM",    "Fırtına (A2)", 2),
    ("RIVER",    "Nehir, ırmak (A2)", 2),
    ("OCEAN",    "Okyanus (A2)", 2),
    ("BEACH",    "Plaj, sahil (A2)", 2),
    ("ISLAND",   "Etrafı suyla çevrili kara parçası (A2)", 2),
    ("FOREST",   "Orman (A2)", 2),
    ("GARDEN",   "Bahçe (A2)", 2),
    ("DESERT",   "Çöl (A2)", 2),
    ("TRAIN",    "Tren (A2)", 2),
    ("METRO",    "Şehir içi yer altı treni (A2)", 2),
    ("PLANE",    "Uçak (A2)", 2),
    ("FLIGHT",   "Uçuş (A2)", 2),
    ("TICKET",   "Bilet (A2)", 2),
    ("HOTEL",    "Otel (A2)", 2),
    ("TRAVEL",   "Seyahat etmek (A2)", 2),
    ("BRIDGE",   "Köprü (A2)", 2),
    ("STREET",   "Sokak, cadde (A2)", 2),
    ("SQUARE",   "Meydan, kare (A2)", 2),
    ("MARKET",   "Pazar, çarşı (A2)", 2),
    ("MUSEUM",   "Müze (A2)", 2),
    ("CASTLE",   "Kale, şato (A2)", 2),
    ("TOWER",    "Kule (A2)", 2),
    ("OFFICE",   "Ofis, büro (A2)", 2),
    ("SCHOOL",   "Okul (A2)", 2),
    ("CLASS",    "Sınıf, ders (A2)", 2),
    ("LESSON",   "Ders (A2)", 2),
    ("FRIEND",   "Arkadaş (A1)", 2),
    ("FAMILY",   "Aile (A1)", 2),
    ("MOTHER",   "Anne (A1)", 2),
    ("FATHER",   "Baba (A1)", 2),
    ("SISTER",   "Kız kardeş (A2)", 2),
    ("DOCTOR",   "Doktor (A2)", 2),
    ("NURSE",    "Hemşire (A2)", 2),
    ("PILOT",    "Uçağı kullanan kişi (A2)", 2),
    ("ARTIST",   "Sanatçı (A2)", 2),
    ("WINTER",   "Kış mevsimi (A2)", 2),
    ("SUMMER",   "Yaz mevsimi (A2)", 2),
    ("SPRING",   "İlkbahar (A2)", 2),
    ("SUNDAY",   "Pazar günü (A2)", 2),
    ("MONDAY",   "Pazartesi (A2)", 2),
    ("FRIDAY",   "Cuma günü (A2)", 2),
    ("LUNCH",    "Öğle yemeği (A2)", 2),
    ("DINNER",   "Akşam yemeği (A2)", 2),
    ("JACKET",   "Ceket (A2)", 2),
    ("SHIRT",    "Gömlek (A2)", 2),
    ("SHOES",    "Ayakkabı (A2)", 2),
    ("POCKET",   "Cep (A2)", 2),
    ("LETTER",   "Mektup, harf (A2)", 2),
    ("PAPER",    "Kağıt (A2)", 2),
    ("STONE",    "Taş (A2)", 2),
    ("METAL",    "Demir, bakır gibi madde (A2)", 2),
    ("CLEAN",    "Temiz (A2)", 2),
    ("FRESH",    "Taze, ferah (A2)", 2),
    ("SWEET",    "Tatlı, şekerli (A2)", 2),
    ("READY",    "Hazır (A2)", 2),
    ("LARGE",    "Büyük, geniş (A2)", 2),
    ("SMART",    "Akıllı, zeki (A2)", 2),
    ("LUCKY",    "Şanslı (A2)", 2),
    ("STRONG",   "Güçlü (A2)", 2),
    ("SIMPLE",   "Basit, sade (A2)", 2),
    ("FINISH",   "Bitirmek, son (A2)", 2),

    # Tier 3 — Basit ve Bilindik B1 Kelimeler (Günlük İngilizceden tanıdık)
    ("MORNING",  "Sabah (A1)", 3),
    ("KITCHEN",  "Mutfak (A1)", 3),
    ("BEDROOM",  "Yatak odası (A1)", 3),
    ("TEACHER",  "Öğretmen (A1)", 3),
    ("STUDENT",  "Öğrenci (A1)", 3),
    ("BROTHER",  "Erkek kardeş (A1)", 3),
    ("CONCERT",  "Konser (A2-B1)", 3),
    ("PLANET",   "Gezegen (B1)", 3),
    ("ROCKET",   "Roket (B1)", 3),
    ("ROBOT",    "Robot (B1)", 3),
    ("NATURE",   "Doğa (B1)", 3),
    ("ENERGY",   "Enerji (B1)", 3),
    ("POWER",    "Güç (B1)", 3),
    ("SPEED",    "Hız (B1)", 3),
    ("FUTURE",   "Gelecek (B1)", 3),
    ("MEMORY",   "Hafıza, anı (B1)", 3),
    ("FREEDOM",  "Özgürlük (B1)", 3),
    ("SUCCESS",  "Başarı (B1)", 3),
    ("SUPPORT",  "Destek (B1)", 3),
    ("SERVICE",  "Hizmet, servis (B1)", 3),
    ("QUALITY",  "Kalite (B1)", 3),
    ("DESIGN",   "Tasarım (B1)", 3),
    ("STYLE",    "Stil, tarz (B1)", 3),
    ("TREND",    "Eğilim, moda akımı (B1)", 3),
    ("BRAND",    "Marka (B1)", 3),
    ("TARGET",   "Hedef (B1)", 3),
    ("WINNER",   "Kazanan, galip (B1)", 3),
    ("LEADER",   "Lider, önder (B1)", 3),
    ("CHOICE",   "Seçim, tercih (B1)", 3),
    ("CHANCE",   "Şans, fırsat (B1)", 3),
    ("CHANGE",   "Değişim, değiştirmek (B1)", 3),
    ("REASON",   "Sebep, neden (B1)", 3),
    ("RESULT",   "Sonuç (B1)", 3),
    ("ANSWER",   "Cevap, yanıt (B1)", 3),
    ("SIGNAL",   "Sinyal, işaret (B1)", 3),
    ("SYSTEM",   "Sistem (B1)", 3),
    ("MODERN",   "Çağdaş, modern (B1)", 3),
    ("GLOBAL",   "Küresel (B1)", 3),
    ("PUBLIC",   "Halka açık, kamu (B1)", 3),
    ("SOCIAL",   "Sosyal, toplumsal (B1)", 3),
    ("ACTIVE",   "Aktif, hareketli (B1)", 3),
    ("NORMAL",   "Normal, olağan (B1)", 3),
    ("PERFECT",  "Mükemmel, kusursuz (B1)", 3),
    ("SPECIAL",  "Özel (B1)", 3),
    ("POPULAR",  "Popüler, sevilen (B1)", 3),
    ("NATURAL",  "Doğal (B1)", 3),
    ("CLASSIC",  "Klasik (B1)", 3),
    ("DIGITAL",  "Dijital, sayısal (B1)", 3),
    ("NETWORK",  "Ağ, şebeke (B1)", 3),
    ("HISTORY",  "Tarih (B1)", 3),
    ("SCIENCE",  "Bilim (B1)", 3),
    ("CULTURE",  "Kültür (B1)", 3),
    ("LIBRARY",  "Kütüphane (B1)", 3),
    ("THEATER",  "Tiyatro (B1)", 3),
    ("FACTORY",  "Fabrika (B1)", 3),
    ("MACHINE",  "Makine (B1)", 3),
    ("BATTERY",  "Pil, batarya (B1)", 3),
    ("JOURNEY",  "Yolculuk (B1)", 3),
    ("HOLIDAY",  "Tatil, bayram (B1)", 3),
    ("WEATHER",  "Hava durumu (B1)", 3),
    ("BALANCE",  "Denge (B1)", 3),
    ("DIAMOND",  "Elmas (B1)", 3),
    ("CRYSTAL",  "Kristal (B1)", 3),
    ("CAPTAIN",  "Kaptan (B1)", 3),
    ("MESSAGE",  "Mesaj, ileti (B1)", 3),
    ("PROJECT",  "Proje (B1)", 3),
    ("PROGRAM",  "Bilgisayarda çalışan uygulama (B1)", 3),
    ("PROBLEM",  "Sorun, problem (B1)", 3),
    ("PRODUCT",  "Ürün (B1)", 3),
    ("COMPANY",  "Şirket, firma (B1)", 3),
    ("MANAGER",  "Yönetici, müdür (B1)", 3),
    ("PARTNER",  "Ortak, eş (B1)", 3),
    ("COUNTRY",  "Ülke (B1)", 3),
    ("VILLAGE",  "Köy (B1)", 3),
    ("CAPITAL",  "Başkent (B1)", 3),
    ("STATION",  "İstasyon, durak (B1)", 3),
    ("AIRPORT",  "Havalimanı (B1)", 3),
    ("PASSPORT", "Pasaport (B1)", 3),
    ("CALENDAR", "Takvim (B1)", 3),
    ("COMPUTER", "Bilgisayar (A1)", 3),
    ("INTERNET", "İnternet (B1)", 3),
    ("LANGUAGE", "Dil, lisan (B1)", 3),
    ("FESTIVAL", "Şenlik, şölen (B1)", 3),
    ("CHAMPION", "Şampiyon (B1)", 3),
    ("HOSPITAL", "Hastane (B1)", 3),
    ("MEDICINE", "İlaç, tıp (B1)", 3),
    ("TRAINING", "Antrenman, eğitim (B1)", 3),
    ("FOOTBALL", "Futbol (A1)", 3),
    ("BIRTHDAY", "Doğum günü (A1)", 3),
    ("SANDWICH", "Sandviç (A1)", 3),
    ("UMBRELLA", "Şemsiye (B1)", 3),
    ("BACKPACK", "Sırt çantası (B1)", 3),
    ("SUITCASE", "Valiz, bavul (B1)", 3),
    ("MOUNTAIN", "Dağ (B1)", 3),
]

# ---------------------------------------------------------------------------
# 3) TÜRKİYE & MUTFAK (Genişletilmiş Havuz — 165+ kelime)
# ---------------------------------------------------------------------------
TURKIYE_WORDS: List[Tuple[str, str, int]] = [
    # Tier 1
    ("ÇAY",      "Rize yamaçlarında yetişen sıcak içecek", 1),
    ("VAN",      "Kedisi ve büyük gölüyle ünlü doğu ilimiz", 1),
    ("EGE",      "Zeytin ağaçları ve koylarıyla ünlü bölgemiz", 1),
    ("BOLU",     "Aşçıları ve Abant Gölü ile meşhur ilimiz", 1),
    ("KARS",     "Kaşarı, kazı ve Ani Harabeleri ile bilinen şehir", 1),
    ("RİZE",     "Ayder Yaylası ve çay bahçeleriyle ünlü il", 1),
    ("URFA",     "Balıklıgöl ve Göbeklitepe'nin şehri", 1),
    ("ORDU",     "Fındığı ve Boztepe'siyle ünlü Karadeniz ili", 1),
    ("AĞRI",     "Türkiye'nin en yüksek dağıyla aynı adı taşıyan il", 1),
    ("EFES",     "İzmir Selçuk'taki antik kent", 1),
    ("PİDE",     "Taş fırından çıkan uzun, çıtır hamur işi", 1),
    ("MEZE",     "Rakı sofrasında yemekten önce gelen küçük tabaklar", 1),
    ("BOZA",     "Kış akşamlarının tarçınlı ve leblebili içeceği", 1),
    ("SİMİT",    "Susamlı, halka biçimli hamur işi", 1),
    ("MANTI",    "Kayseri ile özdeşleşen yoğurtlu hamur yemeği", 1),
    ("KEBAP",    "Adana ve Urfa usulüyle ünlü ızgara et yemeği", 1),
    ("BÖREK",    "Yufka katmanlarıyla hazırlanan peynirli veya kıymalı lezzet", 1),
    ("DÖNER",    "Dikey şişte pişirilen et yemeği", 1),
    ("LOKUM",    "Türk kahvesinin yanında ikram edilen tatlı", 1),
    ("AYRAN",    "Yoğurt, su ve tuzla çırpılan ferahlatıcı içecek", 1),
    ("KAHVE",    "Kırk yıl hatırı olan köpüklü geleneksel içecek", 1),
    ("SALEP",    "Tarçın serpilerek içilen sıcak kış içeceği", 1),
    ("HELVA",    "İrmik veya unla kavrulan geleneksel tatlı", 1),
    ("AŞURE",    "Muharrem ayında pişirilip komşulara dağıtılan tatlı", 1),
    ("DOLMA",    "Biber veya patlıcanın pirinçli harçla doldurulmuş hali", 1),
    ("SARMA",    "Asma yaprağına pirinçli iç konarak yapılan zeytinyağlı yemek", 1),
    ("CACIK",    "Yoğurt, salatalık ve naneyle yapılan soğuk yemek", 1),
    ("SUCUK",    "Baharatlı, kahvaltıların gözdesi et ürünü", 1),
    ("İNCİR",    "Aydın ilimizin dünyaca meşhur meyvesi", 1),
    ("İZMİR",    "Saat Kulesi ve Kordon'uyla Ege'nin incisi", 1),
    ("BURSA",    "Uludağ, kestane şekeri ve İskender'in şehri", 1),
    ("ADANA",    "Taşköprü, şalgam ve acılı kebabın şehri", 1),
    ("KONYA",    "Mevlana Müzesi ve etli ekmeğiyle ünlü şehir", 1),
    ("SİVAS",    "Kangal köpeği ve Kongre binasıyla bilinen il", 1),
    ("HATAY",    "Künefesi ve zengin mutfağıyla medeniyetler şehri", 1),
    ("ANTEP",    "Baklavası ve yeşil fıstığıyla gastronomi başkenti", 1),
    ("MUĞLA",    "Bodrum, Fethiye ve Marmaris'in bağlı olduğu il", 1),
    ("AYDIN",    "Didim ve Kuşadası'na ev sahipliği yapan Ege ili", 1),
    ("SİNOP",    "Türkiye'nin en kuzey ucundaki sakin liman şehri", 1),
    ("TRUVA",    "Çanakkale'de tahta atıyla ünlü antik kent", 1),
    ("BOĞAZ",    "İstanbul'da Asya ile Avrupa'yı ayıran su yolu", 1),
    ("FIRAT",    "Keban ve Atatürk barajlarının kurulu olduğu büyük nehir", 1),
    ("DİCLE",    "Diyarbakır surlarının yanından akan nehir", 1),
    ("TOROS",    "Akdeniz kıyılarına paralel uzanan sıradağlar", 1),
    ("ÇİNİ",     "İznik ve Kütahya ile özdeşleşen sırlı seramik sanatı", 1),
    ("EBRU",     "Su üzerine boya serpilerek yapılan geleneksel sanat", 1),
    ("HALI",     "Hereke, Uşak ve Isparta'da dokunan geleneksel zemin örtüsü", 1),
    ("HORON",    "Karadeniz'in kemençe eşliğinde oynanan hızlı halk oyunu", 1),
    ("HALAY",    "Davul zurna eşliğinde el ele tutuşularak çekilen oyun", 1),
    ("KÖFTE",    "Tekirdağ, Akçaabat ve İnegöl çeşitleriyle ünlü et yemeği", 1),
    ("ÇORBA",    "Mercimek ve ezogelinle sofranın sıcak başlangıcı", 1),
    ("PİLAV",    "Kuru fasulyenin ayrılmaz pirinçli eşlikçisi", 1),
    ("TURŞU",    "Lahanadan salatalığa sofraların ekşi tamamlayıcısı", 1),
    ("REÇEL",    "Kahvaltıların meyveli tatlı eşlikçisi", 1),
    ("BAL",      "Anzer ve çiçek çeşitleri olan arı ürünü", 1),
    ("NAR",      "Bereket simgesi, ekşisi salatalarda kullanılan meyve", 1),
    ("ÜZÜM",     "Manisa bağlarında yetişen şifalı yaz meyvesi", 1),
    ("ELMA",     "Amasya ve Isparta bahçelerinin meşhur meyvesi", 1),
    ("KİRAZ",    "Afyon ve Kemalpaşa ile anılan kırmızı yaz meyvesi", 1),
    ("UŞAK",     "Tarhanası ve halısıyla bilinen Ege ilimiz", 1),
    ("TOKAT",    "Kebabı ve asma yaprağıyla ünlü Karadeniz ili", 1),
    ("NİĞDE",    "Aladağlar ve patatesiyle bilinen İç Anadolu ili", 1),
    ("ÇORUM",    "Leblebisi ve Hattuşa'sıyla bilinen ilimiz", 1),
    ("BARTIN",   "Amasra sahiliyle meşhur Batı Karadeniz ili", 1),

    # Tier 2
    ("ANKARA",   "Anıtkabir'in bulunduğu Türkiye Cumhuriyeti başkenti", 2),
    ("MARDİN",   "Taş evleri ve Mezopotamya manzarasıyla bilinen il", 2),
    ("EDİRNE",   "Selimiye Camii ve Kırkpınar güreşlerinin şehri", 2),
    ("AMASYA",   "Yeşilırmak kıyısındaki Yalıboyu evleri ve elmasıyla ünlü il", 2),
    ("BODRUM",   "Beyaz evleri ve kalesiyle ünlü tatil beldesi", 2),
    ("GALATA",   "Beyoğlu'ndaki tarihi Ceneviz kulesi", 2),
    ("SÜMELA",   "Trabzon Maçka'da sarp kayalığa kurulu tarihi manastır", 2),
    ("NEMRUT",   "Adıyaman'da dev heykelleriyle gün doğumu izlenen dağ", 2),
    ("ULUDAĞ",   "Bursa'daki ünlü kış turizmi ve kayak merkezi", 2),
    ("KAÇKAR",   "Rize ile Artvin arasında uzanan yüksek dağlar", 2),
    ("MERİÇ",    "Yunanistan sınırımızı çizen Trakya nehri", 2),
    ("GEDİZ",    "Ege Bölgesi'nden denize dökülen verimli ova nehri", 2),
    ("KÜNEFE",   "Sıcak şerbetli, uzayan peynirli Hatay tatlısı", 2),
    ("SÜTLAÇ",   "Üzeri fırında kızartılan pirinçli süt tatlısı", 2),
    ("KEŞKEK",   "Buğday ve etin dövülerek pişirildiği düğün yemeği", 2),
    ("ZEYTİN",   "Gemlik ve Ayvalık sofralarının baş tacı meyve", 2),
    ("PEYNİR",   "Ezine, tulum ve kaşar gibi onlarca yöresel çeşidi olan gıda", 2),
    ("KAYISI",   "Malatya ilimizin güneşte kurutulan altın meyvesi", 2),
    ("FINDIK",   "Giresun ve Ordu'nun dünyaya ihraç ettiği kuruyemiş", 2),
    ("FISTIK",   "Baklavanın vazgeçilmez yeşil malzemesi", 2),
    ("ŞALGAM",   "Mor havuçtan yapılan acılı veya acısız Adana içeceği", 2),
    ("PİYAZ",    "Antalya usulünde tahinle tatlandırılan fasulye salatası", 2),
    ("KİLİM",    "Düz dokuma tekniğiyle üretilen motifli Anadolu örtüsü", 2),
    ("ZEYBEK",   "Ege bölgesinin ağır ve heybetli halk oyunu", 2),
    ("MARMARA",  "İç denizimiz ve Türkiye'nin en kalabalık bölgesi", 2),
    ("AKDENİZ",  "Turkuaz koyları ve sıcak iklimiyle güney denizimiz", 2),
    ("ERCİYES",  "Kayseri'deki sönmüş yanardağ", 2),
    ("TRABZON",  "Uzungöl ve kemençesiyle ünlü Doğu Karadeniz şehri", 2),
    ("ANTALYA",  "Düden Şelalesi ve antik kentleriyle turizm başkenti", 2),
    ("BAKLAVA",  "İnce yufka katları arasına fıstık konan şerbetli tatlı", 2),
    ("TARHANA",  "Yazdan kurutulup kışın pişirilen çorba", 2),
    ("MENEMEN",  "Domates, biber ve yumurtayla tavada yapılan yemek", 2),
    ("GÖZLEME",  "Sac üzerinde pişirilen incecik açılmış Anadolu hamuru", 2),
    ("KADAYIF",  "Tel veya burma çeşitleriyle sevilen çıtır tatlı", 2),
    ("KESTANE",  "Bursa'da şekerlemesi yapılan, kışın közlenen meyve", 2),
    ("TANTUNİ",  "Mersin'in ince doğranmış etle yapılan dürümü", 2),
    ("TOPKAPI",  "Osmanlı padişahlarına yüzyıllar boyu ev sahipliği yapan saray", 2),
    ("BAĞLAMA",  "Âşık Veysel ve Neşet Ertaş’ın elinde dillenen telli çalgı", 2),
    ("KEMENÇE",  "Karadeniz türkülerine eşlik eden yaylı çalgı", 2),
    ("DERVİŞ",   "Konya'da sema dönen tasavvuf ehli", 2),
    ("KAYSERİ",  "Mantısı, pastırması ve Erciyes'iyle ünlü ilimiz", 2),
    ("MERSİN",   "Tantunisi ve limanıyla Akdeniz'in canlı şehri", 2),
    ("DENİZLİ",  "Horozu ve Pamukkale travertenleriyle ünlü ilimiz", 2),
    ("MANİSA",   "Mesir macunu ve Spil Dağı ile bilinen Ege ili", 2),
    ("SAMSUN",   "Kurtuluş Mücadelesi'nin başladığı Karadeniz şehri", 2),
    ("GİRESUN",  "Fındık ve kiraz diyarı yeşil Karadeniz ili", 2),
    ("ARTVİN",   "Karagöl'ü ve yeşil vadileriyle bilinen il", 2),
    ("ERZURUM",  "Cağ kebabı ve Palandöken'iyle ünlü Doğu şehri", 2),
    ("ELAZIĞ",   "Harput Kalesi ve orcik tatlısıyla bilinen il", 2),
    ("MALATYA",  "Dünyanın kayısı başkenti olan ilimiz", 2),
    ("ISPARTA",  "Gül bahçeleri ve lavanta tarlalarıyla ünlü il", 2),
    ("AFYON",    "Kaymağı, sucuğu ve termalleriyle meşhur ilimiz", 2),
    ("YALOVA",   "Termal kaplıcaları ve Marmara sahiliyle bilinen il", 2),
    ("KOCAELİ",  "İzmit pişmaniyesi ve sanayisiyle tanınan Marmara ili", 2),
    ("ÇEŞME",    "Ilıca plajı ve Alaçatı'sıyla ünlü İzmir ilçesi", 2),
    ("FETHİYE",  "Ölüdeniz ve yamaç paraşütüyle ünlü Muğla ilçesi", 2),
    ("KAŞ",      "Dalış noktaları ve begonvilleriyle ünlü Antalya ilçesi", 2),

    # Tier 3
    ("LAHMACUN", "İnce hamurun üstüne kıyma sürülerek fırınlanan yemek", 3),
    ("İSKENDER", "Tereyağı ve yoğurtla sunulan Bursa döneri", 3),
    ("PASTIRMA", "Çemenle kaplanarak kurutulan Kayseri eti", 3),
    ("KAHRAMAN", "İstiklal madalyalı ...maraş şehrimizin unvanı", 3),
    ("PERİBACA", "Kapadokya’nın simgesi olan kaya sütunu, ... ...sı (iki sözcük)", 3),
    ("SAFRAN",   "Karabük'ün tarihi konaklı ilçesine adını veren değerli bitki", 3),
    ("BERGAMA",  "Parşömene adını veren tarihi İzmir ilçesi", 3),
    ("ZEUGMA",   "Çingene Kızı mozaiğiyle ünlü Gaziantep antik kenti", 3),
    ("ASPENDOS", "Mükemmel akustiğiyle ünlü Antalya antik tiyatrosu", 3),
    ("HATTUŞA",  "Çorum Boğazkale'deki Hitit başkenti", 3),
    ("PATARA",   "Likya Birliği'nin meclis binasıyla ünlü antik kent", 3),
    ("KEKOVA",   "Tekne turuyla gezilen batık şehir koyu", 3),
    ("CUNDA",    "Ayvalık'ta taş sokaklarıyla ünlü huzurlu ada", 3),
    ("ALAÇATI",  "Rüzgar sörfü ve taş değirmenleriyle ünlü Çeşme beldesi", 3),
    ("UZUNGÖL",  "Trabzon Çaykara'da çam ormanlarıyla çevrili göl", 3),
    ("AYDER",    "Rize Çamlıhemşin'in sisli ve yeşil yaylası", 3),
    ("ABANT",    "Bolu'da çam ormanlarıyla çevrili ünlü göl", 3),
    ("SALDA",    "Burdur'daki beyaz kumsallı turkuaz göl", 3),
    ("TUZGÖLÜ",  "İç Anadolu'nun flamingolara ev sahipliği yapan beyaz gölü", 3),
    ("ARAS",     "Doğu Anadolu'dan doğup Hazar'a yönelen nehir", 3),
    ("SAKARYA",  "Adını büyük ırmaktan alan Marmara ilimiz", 3),
    ("ÇANAK",    "Avanos'ta çömlekçi çarkında yapılan toprak kap", 3),
    ("OYA",      "Anadolu kadınlarının tığ ve iğneyle işlediği zarif kenar süsü", 3),
    ("KERVAN",   "İpek Yolu'nda hanlarda konaklayan tüccar kafilesi", 3),
    ("HAN",      "Tarihi ticaret yollarındaki kervan konaklama yapısı", 3),
    ("HAMAM",    "Kubbeleri ve kurnalarıyla geleneksel Türk banyosu", 3),
    ("KÜLLİYE",  "Cami etrafında medrese ve şifahaneyi toplayan yapı topluluğu", 3),
    ("SEMAZEN",  "Mevlevi töreninde beyaz tennuresiyle dönen kişi", 3),
    ("MİDYE",    "Dolması limonla yenen deniz kabuklusu", 3),
    ("KOKOREÇ",  "Kuzu bağırsağından yapılan baharatlı sokak yemeği", 3),
    ("BOYOZ",    "İzmir'de haşlanmış yumurtayla yenen hamur işi", 3),
    ("KUMRU",    "Çeşme ve İzmir'in susamlı sıcak sandviçi", 3),
    ("HAMSİ",    "Karadeniz'in buğulaması ve pilavı yapılan balığı", 3),
    ("MUHLAMA",  "Mısır unu ve uzayan kolot peyniriyle yapılan Karadeniz kahvaltılığı", 3),
    ("LEBLEBİ",  "Çorum ile özdeşleşen kavrulmuş nohut çerezi", 3),
    ("MESİR",    "Manisa'da her bahar saçılan 41 baharatlı şifa macunu", 3),
    ("CEZERYE",  "Mersin'in havuç ve cevizle yapılan tatlısı", 3),
    ("GÜLLAÇ",   "Ramazan sofralarının ince nişasta yapraklı sütlü tatlısı", 3),
    ("PEKMEZ",   "Üzüm veya dut şırasının kaynatılmasıyla elde edilen koyu tatlı", 3),
    ("TAHİN",    "Kavrulmuş susamın ezilmesiyle yapılan koyu ezme", 3),
    ("YAYLA",    "Yazın serinlemek için çıkılan yüksek ve yeşil dağ düzlüğü", 3),
    ("İSTANBUL", "İki kıtayı birleştiren yedi tepeli şehir", 3),
    ("GÖREME",   "Kapadokya'nın açık hava müzesiyle ünlü beldesi", 3),
    ("ÜRGÜP",    "Taş konakları ve Üç Güzeller'iyle bilinen Nevşehir ilçesi", 3),
    ("AMASRA",   "Fatih Sultan Mehmet'in 'Çeşm-i Cihan' dediği sahil beldesi", 3),
    ("AYVALIK",  "Tostu ve zeytinyağıyla meşhur Balıkesir ilçesi", 3),
    ("MARMARİS", "Çam ormanlarıyla çevrili Muğla tatil beldesi", 3),
    ("ALANYA",   "Kızıl Kule ve Kleopatra Plajı ile ünlü ilçe", 3),
    ("SİDE",     "Apollon Tapınağı'yla ünlü Antalya antik kenti", 3),
    ("İZNİK",    "Gölü ve dünyaca ünlü çinileriyle tarihi Bursa ilçesi", 3),
    ("BÜRYAN",   "Siirt ve Bitlis'in kuyuda pişen meşhur et yemeği", 3),
    ("İÇLİKÖF",  "Silinecek", 99),
    ("HUMUS",    "Nohut ve tahinle yapılan Tarsus ve Hatay mezesi", 3),
    ("ŞEHRİYE",  "Pilav ve çorbaya katılan ince hamur tanesi", 3),
    ("TULUMBA",  "Çıtır şerbetli sevilen sokak tatlısı", 3),
    ("REVANI",   "İrmikle hazırlanan limon aromalı şerbetli tatlı", 3),
    ("REVANİ",   "İrmikle hazırlanan limon aromalı şerbetli tatlı", 3),
]
TURKIYE_WORDS = [(w, c, t) for (w, c, t) in TURKIYE_WORDS if t != 99 and w != "REVANI"]

# ---------------------------------------------------------------------------
# 4) GENEL KÜLTÜR & BİLİM (Genişletilmiş Havuz — 175+ kelime)
# ---------------------------------------------------------------------------
GENEL_KULTUR_WORDS: List[Tuple[str, str, int]] = [
    # Tier 1
    ("GÜNEŞ",    "Sistemimizin merkezindeki ısı ve ışık kaynağımız", 1),
    ("DÜNYA",    "Yaşam barındırdığı bilinen mavi gezegen", 1),
    ("MARS",     "Kızıl Gezegen olarak bilinen komşu gezegen", 1),
    ("VENÜS",    "Güneş sisteminin en sıcak gezegeni, Çoban Yıldızı", 1),
    ("ATOM",     "Maddenin kimyasal özelliklerini taşıyan temel yapı taşı", 1),
    ("DNA",      "Canlıların genetik şifresini taşıyan çift sarmallı molekül", 1),
    ("GEN",      "Kalıtsal özellikleri nesilden nesile aktaran DNA parçası", 1),
    ("AŞI",      "Bağışıklık sistemini hastalıklara karşı eğiten biyolojik ürün", 1),
    ("PİL",      "Kimyasal enerjiyi elektriğe çeviren taşınabilir güç kaynağı", 1),
    ("KOD",      "Bilgisayarlara ne yapacağını söyleyen komut dizisi", 1),
    ("VERİ",     "İşlenerek bilgiye dönüştürülen ham kayıt veya sayı", 1),
    ("ÇİP",      "Elektronik devrelerdeki küçük silisyum yonga", 1),
    ("GOL",      "Futbolda topun kaleye girmesiyle kazanılan sayı", 1),
    ("KUPA",     "Turnuva şampiyonlarına verilen simgesel ödül", 1),
    ("BOKS",     "Ringde eldivenle yapılan dövüş sporu", 1),
    ("TENİS",    "Raket ve file ile kortta oynanan spor", 1),
    ("NOTA",     "Müzik seslerini kağıda aktaran işaretler", 1),
    ("GİTAR",    "Altı telli, akor ve solo çalınan popüler enstrüman", 1),
    ("KEMAN",    "Dört telli, omuzda yayla çalınan klasik çalgı", 1),
    ("FLÜT",     "Yan tutularak üflenen nefesli çalgı", 1),
    ("DAVUL",    "Tokmakla vurularak ritim tutulan vurmalı çalgı", 1),
    ("ŞİİR",     "Duyguları dizeler ve imgelerle anlatan edebiyat türü", 1),
    ("ROMAN",    "Geniş kurgulu, uzun edebi anlatı türü", 1),
    ("MASAL",    "Olağanüstü olaylarla dolu, 'Bir varmış bir yokmuş' anlatısı", 1),
    ("ÖYKÜ",     "Kısa ve yoğun kurgulu edebi metin, hikaye", 1),
    ("RESİM",    "Boya ve fırçayla yüzeyde oluşturulan görsel sanat", 1),
    ("MÜZE",     "Tarihi ve sanatsal eserlerin sergilendiği kurum", 1),
    ("SAHNE",    "Tiyatro ve konserlerde performansın sergilendiği alan", 1),
    ("OPERA",    "Şarkılarla sahnelenen müzikli tiyatro eseri", 1),
    ("BALE",     "Parmak ucunda yapılan klasik sahne dansı", 1),
    ("KITA",     "Asya ve Afrika gibi büyük kara parçası", 1),
    ("ADA",      "Dört tarafı sularla çevrili kara parçası", 1),
    ("ÇÖL",      "Yağışın çok az olduğu kurak iklim bölgesi", 1),
    ("ORMAN",    "Ağaçlarla kaplı geniş alan", 1),
    ("NEHİR",    "Deniz veya göle dökülen büyük akarsu", 1),
    ("ALTIN",    "Kimyasal simgesi Au olan değerli sarı metal", 1),
    ("DEMİR",    "Simgesi Fe olan, hemoglobinde bulunan metal", 1),
    ("BAKIR",    "Elektrik kablolarında kullanılan kızıl iletken metal", 1),
    ("GÜMÜŞ",    "Kimyasal simgesi Ag olan parlak beyaz metal", 1),
    ("ELMAS",    "Doğadaki en sert mineral, saf karbon", 1),
    ("KÜRE",     "Gezegenlerin ve topların geometrik şekli", 1),
    ("ÜÇGEN",    "İç açıları toplamı 180 derece olan çokgen", 1),
    ("AÇI",      "Başlangıç noktaları ortak iki ışının oluşturduğu şekil", 1),
    ("BİLİM",    "Deney ve gözleme dayalı sistemli bilgi bütünü", 1),
    ("DENEY",    "Bir hipotezi test etmek için kontrollü araştırma", 1),
    ("TARİH",    "İnsanlığın geçmişini belgelerle inceleyen bilim dalı", 1),
    ("ROMA",     "Kolezyum ve hukukuyla antik çağın büyük imparatorluğu", 1),
    ("MISIR",    "Nil Nehri ve piramitleriyle ünlü antik medeniyet", 1),
    ("ROBOT",    "Programla çalışan, insan işini yapan makine", 1),
    ("UYDU",     "Bir gezegenin yörüngesinde dönen doğal veya yapay cisim", 1),
    ("ROKET",    "Uzaya araç taşımak için itki üreten fırlatma sistemi", 1),
    ("UZAY",     "Atmosferin ötesindeki boşluk", 1),
    ("IŞIK",     "Saniyede yaklaşık 300 bin kilometre yol alan enerji", 1),
    ("KALP",     "Vücuda sürekli kan pompalayan hayati organ", 1),
    ("BEYİN",    "Düşünme, hafıza ve hareketin yönetim merkezi", 1),
    ("KEMİK",    "İskelet sistemimizi oluşturan sert doku", 1),
    ("NABIZ",    "Atardamarda hissedilen kalp vuruşu", 1),
    ("KİTAP",    "Sayfaları ciltlenmiş basılı eser", 1),
    ("KARE",     "Dört kenarı eşit ve açıları 90 derece olan şekil", 1),
    ("SAYI",     "Çokluğu belirten, rakamla yazılan kavram", 1),
    ("KALE",     "Futbolda iki direk ve üst direkle çevrili ağlı çerçeve", 1),
    ("PAS",      "Takım sporlarında topu arkadaşına aktarma hamlesi", 1),
    ("ŞUT",      "Futbolda kaleye doğru yapılan sert vuruş", 1),
    ("MAÇ",      "İki takım veya sporcu arasındaki resmi karşılaşma", 1),

    # Tier 2
    ("SATÜRN",   "Belirgin halkalarıyla ünlü gezegen", 2),
    ("JÜPİTER",  "Güneş sisteminin en büyük gaz devi gezegeni", 2),
    ("NEPTÜN",   "Güneş'e en uzak, fırtınalı mavi gezegen", 2),
    ("URANÜS",   "Eksen eğikliği nedeniyle yan yatmış dönen gezegen", 2),
    ("MERKÜR",   "Güneş'e en yakın gezegen", 2),
    ("YILDIZ",   "Kendi ışığını nükleer füzyonla üreten gök cismi", 2),
    ("METEOR",   "Atmosfere girip yanarak iz bırakan uzay taşı", 2),
    ("GALAKSİ",  "Milyarlarca yıldızdan oluşan sistem, gökada", 2),
    ("LAZER",    "Yoğunlaştırılmış tek dalga boylu ışık demeti", 2),
    ("RADAR",    "Radyo dalgalarıyla nesnelerin yerini tespit eden sistem", 2),
    ("ENERJİ",   "İş yapabilme yeteneği; kinetik veya potansiyel olabilir", 2),
    ("KARBON",   "Organik yaşamın ve elmasın temel elementi", 2),
    ("OKSİJEN",  "Solunum için vazgeçilmez, atmosferin %21'ini oluşturan gaz", 2),
    ("PROTON",   "Atom çekirdeğindeki pozitif yüklü parçacık", 2),
    ("HÜCRE",    "Tüm canlı organizmaların en küçük yapısal birimi", 2),
    ("VİRÜS",    "Sadece canlı konak içinde çoğalabilen mikroskobik etken", 2),
    ("MİKROP",   "Hastalık yapan, çıplak gözle görülmeyen canlı", 2),
    ("FOSİL",    "Milyonlarca yıl öncesinden taşlaşarak kalan canlı izi", 2),
    ("NOBEL",    "Dinamitin mucidinin vasiyetiyle verilen uluslararası ödül", 2),
    ("PLAZMA",   "Maddenin iyonlaşmış gaz hali", 2),
    ("ZEKA",     "Öğrenme, akıl yürütme ve problem çözme yetisi", 2),
    ("BULUT",    "İnternet üzerinden uzak sunucularda veri depolama modeli", 2),
    ("SENSÖR",   "Işığı veya hareketi algılayan elektronik parça", 2),
    ("PİKSEL",   "Dijital bir görüntüyü oluşturan en küçük renk noktası", 2),
    ("EKRAN",    "Telefon ve bilgisayarlarda görüntüyü sunan panel", 2),
    ("MODEM",    "Dijital veriyi hat sinyaline çevirip geri dönüştüren cihaz", 2),
    ("PİYANO",   "88 tuşlu, çekiçli telli çalgı", 2),
    ("RİTİM",    "Müzikte vuruşların düzenli ve ölçülü akışı", 2),
    ("MELODİ",   "Bir şarkının akılda kalan ezgisi", 2),
    ("DESTAN",   "Milletlerin kahramanlıklarını anlatan uzun manzum eser", 2),
    ("TİYATRO",  "Oyuncuların seyirci önünde canlı sahnelediği sanat", 2),
    ("HEYKEL",   "Taş, bronz veya kilden yapılan üç boyutlu eser", 2),
    ("MİMAR",    "Bina ve mekanları estetik ve işlevsel tasarlayan uzman", 2),
    ("ANTİK",    "İlk çağlardan kalma tarihi eser veya dönem", 2),
    ("SÜMER",    "Çivi yazısını icat eden Mezopotamya uygarlığı", 2),
    ("HİTİT",    "Anadolu'da Kadeş Antlaşması'nı imzalayan kadim uygarlık", 2),
    ("PİRAMİT",  "Mısır firavunları için inşa edilen dev anıt mezar", 2),
    ("PUSULA",   "Manyetik iğnesiyle kuzeyi gösteren yön bulma aracı", 2),
    ("HARİTA",   "Yeryüzünü belirli bir ölçekte gösteren çizim", 2),
    ("OKYANUS",  "Kıtaları birbirinden ayıran büyük su kütlesi", 2),
    ("VOLKAN",   "Magmanın yeryüzüne püskürdüğü yanardağ", 2),
    ("DEPREM",   "Yer kabuğundaki fay kırılmasıyla oluşan sarsıntı", 2),
    ("BUZUL",    "Kutuplarda ve yüksek dağlarda yavaşça akan buz kütlesi", 2),
    ("ŞELALE",   "Akarsuyun yüksek bir kayalıktan döküldüğü yer", 2),
    ("KÖRFEZ",   "Denizin karanın içine derinlemesine sokulduğu kısım", 2),
    ("FUTBOL",   "Dünyada en çok izlenen on birer kişilik takım sporu", 2),
    ("VOLEYBO",  "Silinecek", 99),
    ("BASKET",   "Topun potadan geçmesiyle kazanılan sayı", 2),
    ("SATRANÇ",  "64 karede şah mat etmek için oynanan zeka oyunu", 2),
    ("GÜREŞ",    "Minderde veya çayırda yapılan ata sporumuz", 2),
    ("YÜZME",    "Kulaç atarak suda hız yapılan olimpik spor", 2),
    ("MADALYA",  "Olimpiyatlarda ilk üçe giren sporculara takılan ödül", 2),
    ("HAKEM",    "Karşılaşmalarda kuralların uygulanmasını sağlayan görevli", 2),
    ("STADYUM",  "Binlerce seyircinin maç izlediği büyük spor arenası", 2),
    ("FELSEFE",  "Varlık, bilgi ve değer üzerine derin düşünme disiplini", 2),
    ("MANTIK",   "Doğru akıl yürütmenin kurallarını inceleyen bilim", 2),
    ("ETİK",     "Ahlaki değerler ve doğru davranış ilkeleri felsefesi", 2),
    ("TEORİ",    "Gözlem ve deneylerle güçlü biçimde desteklenen bilimsel kuram", 2),
    ("FORMÜL",   "Matematik veya kimyada ilişkileri gösteren sembolik ifade", 2),
    ("DAİRE",    "Çemberle sınırlanan düzlem parçası", 2),
    ("SİMETRİ",  "Bir eksene göre iki tarafın birebir ayna uyumu", 2),
    ("TAKVİM",   "Gün, hafta ve ayları düzenli gösteren zaman çizelgesi", 2),
    ("MÜHENDİS", "Bilimi kullanarak pratik sistem ve yapılar tasarlayan uzman", 2),
    ("RESSAM",   "Tuval üzerine renklerle eser üreten sanatçı", 2),
    ("YAZAR",    "Roman, öykü veya makale kaleme alan kişi", 2),
    ("ŞAİR",     "Duyguları dizelere döken edebiyatçı", 2),
    ("BESTECİ",  "Yeni müzik eserleri oluşturan sanatçı", 2),

    # Tier 3
    ("HİDROJEN", "Evrende en bol bulunan, atom numarası 1 olan element", 3),
    ("NÖTRON",   "Atom çekirdeğindeki elektriksel yükü sıfır olan parçacık", 3),
    ("ELEKTRON", "Atom çekirdeği etrafında dönen eksi yüklü parçacık", 3),
    ("FOTON",    "Işığı oluşturan kütlesiz enerji paketi", 3),
    ("KUANTUM",  "Atom altı dünyanın fizik yasalarını inceleyen bilim dalı", 3),
    ("GRAVİTE",  "Kütlelerin birbirini çekme kuvveti, yerçekimi", 3),
    ("SİBER",    "Dijital ağlar ve bilgi güvenliği alanını tanımlayan kavram", 3),
    ("KRİPTO",   "Şifreleme bilimiyle güvence altına alınan veri veya varlık", 3),
    ("SUNUCU",   "Ağ üzerinden istemcilere hizmet ve veri sağlayan güçlü bilgisayar", 3),
    ("YAZILIM",  "Bilgisayarda çalışan programların bütünü", 3),
    ("DONANIM",  "Bilgisayarın elle tutulabilir fiziksel bileşenleri", 3),
    ("TARAYICI", "Web sayfalarını açıp görüntülemeye yarayan uygulama", 3),
    ("ASTRONOM", "Gök cisimlerini ve evreni inceleyen bilim insanı", 3),
    ("TELESKOP", "Uzak yıldız ve galaksileri gözlemleyen optik alet", 3),
    ("KÜRESEL",  "Tüm dünyayı kapsayan, gezegen ölçeğindeki", 3),
    ("EKOLOJİ",  "Canlıların çevreleriyle ilişkisini inceleyen bilim", 3),
    ("BİYOLOJİ", "Canlı yaşamını tüm boyutlarıyla inceleyen bilim dalı", 3),
    ("JEOLOJİ",  "Yerkürenin katmanlarını ve kayaçlarını inceleyen bilim", 3),
    ("ANTİKÇAĞ", "Yazının icadından Batı Roma'nın yıkılışına dek süren dönem", 3),
    ("RÖNESANS", "Avrupa'da sanat ve bilimin yeniden doğuş çağı", 3),
    ("BAROK",    "17. yüzyılın süslü ve görkemli sanat akımı", 3),
    ("KÜBİZM",   "Picasso ile özdeşleşen geometrik resim akımı", 3),
    ("MOZAİK",   "Küçük renkli taşlarla oluşturulan kadim süsleme sanatı", 3),
    ("FRESK",    "Islak sıva üzerine yapılan kalıcı duvar resmi", 3),
    ("SENFONİ",  "Büyük orkestra için yazılmış çok bölümlü müzik eseri", 3),
    ("KORO",     "Birlikte şarkı söyleyen topluluk", 3),
    ("SOLİST",   "Orkestra veya koro önünde tek başına eser icra eden sanatçı", 3),
    ("TRAJEDİ",  "Kader ve derin çatışma işleyen klasik tiyatro türü", 3),
    ("KOMEDİ",   "İnsanı güldürürken düşündüren sahne ve sinema türü", 3),
    ("HİCİV",    "Toplumsal aksaklıkları iğneleyici dille eleştiren sanat", 3),
    ("METAFOR",  "Bir kavramı başka bir şeye benzeterek anlatma sanatı, eğretileme", 3),
    ("PARADOKS", "Kendi içinde çelişkili görünen önerme, yanıltmaca", 3),
    ("ÜTOPYA",   "Kusursuz işleyen, hayali ideal toplum tasarımı", 3),
    ("DİSTOPYA", "Baskıcı ve karanlık gelecek kurgusu", 3),
    ("OLİMPİK",  "Dört yılda bir düzenlenen dünya oyunlarıyla ilgili", 3),
    ("MARATON",  "42 kilometre 195 metrelik dayanıklılık koşusu", 3),
    ("ESKRİM",   "Kılıç ve maskeyle yapılan dövüş sporu", 3),
    ("OKÇULUK",  "Yay ve okla hedefi on ikiden vurma sporu", 3),
    ("ATLETİZM", "Koşu, atlama ve atma branşlarını kapsayan temel spor", 3),
    ("REKOR",    "Bir spor dalında şimdiye kadar ulaşılmış en iyi derece", 3),
    ("PRİZMA",   "Beyaz ışığı gökkuşağı renklerine ayıran cam cisim", 3),
    ("SPEKTRUM", "Işığın dalga boylarına göre ayrılmış renk tayfı", 3),
    ("KATALİZ",  "Tepkimenin katalizörle hızlanması", 3),
    ("OSMOZ",    "Suyun yarı geçirgen zardan geçiş olayı", 3),
    ("KRİSTAL",  "Atomları düzenli geometrik örgüde dizilmiş katı yapı", 3),
    ("ATMOSFER", "Dünya'yı saran koruyucu gaz tabakası", 3),
    ("EKVATOR",  "Dünya'yı kuzey ve güney yarım küreye bölen hayali çizgi", 3),
    ("MERİDYEN", "Kutupları birleştiren hayali boylam yayı", 3),
    ("VOLTAJ",   "Elektrik devresindeki potansiyel farkı", 3),
    ("FREKANS",  "Bir dalganın saniyedeki titreşim sayısı", 3),
    ("DİNAMO",   "Mekanik hareketi elektrik enerjisine dönüştüren araç", 3),
    ("MIKNATIS", "Demir ve nikeli çeken manyetik cisim", 3),
    ("PERİSKOP", "Denizaltılarda su yüzeyini gözlemleyen aynalı optik tüp", 3),
    ("BAROMET",  "Silinecek", 99),
    ("İKLİM",    "Bir bölgede uzun yıllar gözlenen ortalama hava koşulları", 3),
    ("MEVSİM",   "Dünya'nın eksen eğikliğiyle oluşan dört dönem", 3),
    ("TUTULMA",  "Güneş, Dünya ve Ay'ın aynı hizaya gelmesi olayı", 3),
    ("YÖRÜNGE",  "Bir gök cisminin başka bir cisim etrafındaki yolu", 3),
    ("EVRİM",    "Canlı türlerinin uzun zaman içinde değişim süreci", 3),
    ("ENZİM",    "Canlı hücrelerde biyokimyasal tepkimeleri hızlandıran protein", 3),
    ("VİTAMİN",  "Vücudun sağlıklı çalışması için gerekli organik bileşik", 3),
    ("MİNERAL",  "Doğada oluşan ve metabolizma için gerekli inorganik madde", 3),
    ("KLOROFİL", "Bitkilere yeşil rengi veren fotosentez pigmenti", 3),
    ("MİTOLOJİ", "Antik toplumların tanrı ve kahraman efsaneleri bütünü", 3),
    ("EPİLOG",   "Bir roman veya oyunun sonundaki kapanış bölümü", 3),
    ("PROLOG",   "Bir eserin başındaki giriş bölümü", 3),
]
GENEL_KULTUR_WORDS = [(w, c, t) for (w, c, t) in GENEL_KULTUR_WORDS if t != 99]


# ---------------------------------------------------------------------------
# KARE BULMACA YERLEŞTİRME MOTORU
# ---------------------------------------------------------------------------

def can_place(
    grid: List[List[str]],
    dir_grid: List[List[int]],
    word: str,
    r: int,
    c: int,
    direction: str,
    require_intersection: bool,
) -> Optional[int]:
    rows = len(grid)
    cols = len(grid[0])
    dr, dc = (0, 1) if direction == "across" else (1, 0)
    dir_bit = 1 if direction == "across" else 2
    wlen = len(word)

    end_r = r + (wlen - 1) * dr
    end_c = c + (wlen - 1) * dc
    if r < 0 or c < 0 or end_r >= rows or end_c >= cols:
        return None

    before_r, before_c = r - dr, c - dc
    if 0 <= before_r < rows and 0 <= before_c < cols and grid[before_r][before_c] != "":
        return None
    after_r, after_c = r + wlen * dr, c + wlen * dc
    if 0 <= after_r < rows and 0 <= after_c < cols and grid[after_r][after_c] != "":
        return None

    intersections = 0
    new_cells = 0

    for i, ch in enumerate(word):
        rr = r + i * dr
        cc = c + i * dc
        if dir_grid[rr][cc] & dir_bit:
            return None
        cur = grid[rr][cc]
        if cur != "":
            if cur != ch:
                return None
            intersections += 1
        else:
            new_cells += 1
            p1_r, p1_c = rr + dc, cc + dr
            p2_r, p2_c = rr - dc, cc - dr
            if 0 <= p1_r < rows and 0 <= p1_c < cols and grid[p1_r][p1_c] != "":
                return None
            if 0 <= p2_r < rows and 0 <= p2_c < cols and grid[p2_r][p2_c] != "":
                return None

    if new_cells == 0:
        return None
    if require_intersection and intersections == 0:
        return None
    return intersections


def place_word(
    grid: List[List[str]],
    dir_grid: Optional[List[List[int]]],
    word: str,
    r: int,
    c: int,
    direction: str,
) -> None:
    dr, dc = (0, 1) if direction == "across" else (1, 0)
    dir_bit = 1 if direction == "across" else 2
    for i, ch in enumerate(word):
        rr = r + i * dr
        cc = c + i * dc
        grid[rr][cc] = ch
        if dir_grid is not None:
            dir_grid[rr][cc] |= dir_bit


def center_placements(
    rows: int,
    cols: int,
    placements: List[Tuple[str, str, int, int, str]],
) -> List[Tuple[str, str, int, int, str]]:
    min_r, min_c = rows, cols
    max_r, max_c = 0, 0
    for word, _, r, c, d in placements:
        dr, dc = (0, 1) if d == "across" else (1, 0)
        for i in range(len(word)):
            rr, cc = r + i * dr, c + i * dc
            min_r = min(min_r, rr)
            min_c = min(min_c, cc)
            max_r = max(max_r, rr)
            max_c = max(max_c, cc)

    used_h = max_r - min_r + 1
    used_w = max_c - min_c + 1
    target_r = (rows - used_h) // 2
    target_c = (cols - used_w) // 2
    shift_r = target_r - min_r
    shift_c = target_c - min_c

    return [
        (word, clue, r + shift_r, c + shift_c, d)
        for (word, clue, r, c, d) in placements
    ]


# ---------------------------------------------------------------------------
# KONU / KİŞİ ÇEŞİTLİLİĞİ KONTROLÜ (Aynı kişi/film asla üst üste yığılmaz!)
# ---------------------------------------------------------------------------

TOPIC_KEYWORDS: Dict[str, Tuple[str, ...]] = {
    "adile_nasit": ("adile", "naşit", "hafize", "masalcı"),
    "kemal_sunal": ("kemal", "sunal", "şaban"),
    "hababam": ("hababam", "çamlıca lisesi", "güdük"),
    "neseli_gunler": ("neşeli günler", "turşu", "sirke", "ziya"),
    "al_yazmalim": ("yazmalım", "selvi", "cemşit"),
    "tosun_pasa": ("tosun", "tellioğlu", "seferoğlu"),
    "sener_sen": ("şener", "züğürt"),
    "munir_ozkul": ("münir", "özkul", "yaşar usta"),
    "turkan_soray": ("türkan", "şoray", "sultan"),
    "cuneyt_arkin": ("cüneyt", "arkın", "malkoç", "battal"),
    "tarik_akan": ("tarık", "akan"),
    "kadir_inanir": ("kadir", "inanır"),
    "sadri_alisik": ("sadri", "alışık", "turist ömer"),
    "hulusi_kentmen": ("hulusi", "kentmen"),
    "aysen_gruda": ("ayşen", "gruda", "domates"),
    "sut_kardesler": ("süt kardeş", "ramazan"),
    "mavi_boncuk": ("mavi boncuk", "emel", "sayın"),
    "cicek_abbas": ("çiçek abbas", "salman", "abbas"),
    "gulen_gozler": ("gülen gözler", "vecihi"),
    "eskiya": ("eşkıya",),
    "muhsin_bey": ("muhsin bey",),
    "vesikali_yarim": ("vesikalı", "manav halil"),
    "calikusu": ("çalıkuşu", "feride"),
    "kartal_tibet": ("kartal", "tibet", "tarkan"),
    "zeki_metin": ("alasya", "akpınar"),
    "mujde_ar": ("müjde", "belinda", "arabesk"),
    "ertem_egilmez": ("ertem", "eğilmez", "arzu film"),
    "yavuz_turgul": ("yavuz", "turgul"),
    "lutfi_akad": ("akad",),
    "yilmaz_guney": ("yılmaz", "güney", "altın palmiye"),
}


# 'farkından' içindeki 'arkın' bir oyuncu adı değildir.
TOPIC_PATTERNS = {
    topic: re.compile(r"\b(?:" + "|".join(map(re.escape, words)) + r")\b")
    for topic, words in TOPIC_KEYWORDS.items()
}


def extract_topics(word: str, clue: str) -> Set[str]:
    text = f"{word} {clue}".replace("İ", "i").replace("I", "ı").lower()
    return {topic for topic, pattern in TOPIC_PATTERNS.items() if pattern.search(text)}


def build_single_puzzle(
    rows: int,
    cols: int,
    min_words: int,
    max_words: int,
    primary_pool: List[Tuple[str, str]],
    fallback_pool: List[Tuple[str, str]],
    rng: random.Random,
    trials: int = 260,
    enforce_topic_uniqueness: bool = True,
) -> Tuple[List[List[str]], List[Tuple[str, str, int, int, str]]]:
    max_dim = max(rows, cols)
    primary = [(w, c) for (w, c) in primary_pool if 3 <= len(w) <= max_dim]
    fallback = [(w, c) for (w, c) in fallback_pool if 3 <= len(w) <= max_dim]
    topic_cache: Dict[str, Set[str]] = {}
    for w, c in primary + fallback:
        if w not in topic_cache:
            topic_cache[w] = extract_topics(w, c) if enforce_topic_uniqueness else set()

    best_score = -10**9
    best_result = None

    for attempt in range(trials):
        if attempt < trials * 0.65 and len(primary) >= min_words * 2:
            candidates = list(primary)
        else:
            seen = {w for w, _ in primary}
            candidates = list(primary) + [(w, c) for (w, c) in fallback if w not in seen]

        rng.shuffle(candidates)
        seed_choices = [item for item in candidates if len(item[0]) >= min(4, max_dim)]
        if not seed_choices:
            seed_choices = candidates
        seed_word, seed_clue = rng.choice(seed_choices[: max(1, min(18, len(seed_choices)))])

        grid = [["" for _ in range(cols)] for _ in range(rows)]
        dir_grid = [[0 for _ in range(cols)] for _ in range(rows)]
        placements: List[Tuple[str, str, int, int, str]] = []
        used_words: Set[str] = set()
        used_topics: Set[str] = set()

        seed_dir = rng.choice(["across", "down"])
        if seed_dir == "across" and len(seed_word) > cols:
            seed_dir = "down"
        elif seed_dir == "down" and len(seed_word) > rows:
            seed_dir = "across"

        if seed_dir == "across":
            sr = rng.randint(0, rows - 1)
            sc = rng.randint(0, max(0, cols - len(seed_word)))
        else:
            sr = rng.randint(0, max(0, rows - len(seed_word)))
            sc = rng.randint(0, cols - 1)

        if can_place(grid, dir_grid, seed_word, sr, sc, seed_dir, require_intersection=False) is None:
            continue

        place_word(grid, dir_grid, seed_word, sr, sc, seed_dir)
        placements.append((seed_word, seed_clue, sr, sc, seed_dir))
        used_words.add(seed_word)
        used_topics.update(topic_cache.get(seed_word, set()))

        primary_set = {w for w, _ in primary}
        for _ in range(max_words * 2):
            if len(placements) >= max_words:
                break

            letter_positions: Dict[str, List[Tuple[int, int]]] = {}
            for r in range(rows):
                for c in range(cols):
                    ch = grid[r][c]
                    if ch:
                        letter_positions.setdefault(ch, []).append((r, c))

            best_move = None
            best_move_score = -10**9

            across_cnt = sum(1 for p in placements if p[4] == "across")
            down_cnt = len(placements) - across_cnt

            sample_cands = [
                item for item in candidates
                if item[0] not in used_words
                and not (topic_cache.get(item[0], set()) & used_topics)
            ]
            if len(sample_cands) > 90:
                p_cands = [x for x in sample_cands if x[0] in primary_set]
                f_cands = [x for x in sample_cands if x[0] not in primary_set]
                sample_cands = p_cands[:70] + f_cands[:20]

            for word, clue in sample_cands:
                is_primary = word in primary_set
                for idx, ch in enumerate(word):
                    positions = letter_positions.get(ch)
                    if not positions:
                        continue
                    for r0, c0 in positions:
                        for d in ("across", "down"):
                            sr2 = r0 if d == "across" else r0 - idx
                            sc2 = c0 - idx if d == "across" else c0
                            inter = can_place(grid, dir_grid, word, sr2, sc2, d, require_intersection=True)
                            if inter is None:
                                continue
                            dir_bonus = 6 if (d == "across" and across_cnt < down_cnt) or (d == "down" and down_cnt < across_cnt) else 0
                            prim_bonus = 10 if is_primary else 0
                            score = inter * 18 + len(word) * 1.5 + dir_bonus + prim_bonus + rng.random() * 4.0
                            if score > best_move_score:
                                best_move_score = score
                                best_move = (word, clue, sr2, sc2, d)

            if best_move is None:
                break
            w, cl, r_p, c_p, d_p = best_move
            place_word(grid, dir_grid, w, r_p, c_p, d_p)
            placements.append(best_move)
            used_words.add(w)
            used_topics.update(topic_cache.get(w, set()))

        across_cnt = sum(1 for p in placements if p[4] == "across")
        down_cnt = len(placements) - across_cnt
        if len(placements) < min_words or across_cnt < 2 or down_cnt < 2:
            continue

        cell_use: Dict[Tuple[int, int], int] = {}
        for w, _, r_p, c_p, d_p in placements:
            dr, dc = (0, 1) if d_p == "across" else (1, 0)
            for i in range(len(w)):
                key = (r_p + i * dr, c_p + i * dc)
                cell_use[key] = cell_use.get(key, 0) + 1

        intersections = sum(1 for cnt in cell_use.values() if cnt >= 2)
        filled_cells = len(cell_use)
        primary_used = sum(1 for p in placements if p[0] in primary_set)
        balance_penalty = abs(across_cnt - down_cnt) * 5

        total_score = (
            intersections * 22
            + len(placements) * 14
            + filled_cells * 2
            + primary_used * 8
            - balance_penalty
        )

        if total_score > best_score:
            best_score = total_score
            centered = center_placements(rows, cols, placements)
            final_grid = [["" for _ in range(cols)] for _ in range(rows)]
            for w, _, r_p, c_p, d_p in centered:
                place_word(final_grid, None, w, r_p, c_p, d_p)
            best_result = (final_grid, centered)

    if best_result is None:
        raise RuntimeError(f"{rows}x{cols} için geçerli bulmaca üretilemedi!")
    return best_result


_WORKERS = None


def build_dense(
    rows, cols, min_words, max_words, pools, rng, rounds=150, must_have=None,
    use_topics=True,
):
    """[pools] sırayla denenir; en çok kelimeli yerleşim seçilir.

    Aynı tahta 8 farklı tohumla paralel kurulur, sonuç makineden bağımsızdır.
    """
    global _WORKERS
    if _WORKERS is None:
        _WORKERS = multiprocessing.Pool(min(8, max(1, multiprocessing.cpu_count() - 4)))
    best = None
    for pool in pools:
        clues = dict(pool)
        topics = {w: t for w, c in pool if use_topics and (t := extract_topics(w, c))}
        base = rng.randrange(10**9)
        jobs = [
            (rows, cols, list(clues), topics, max_words, base + i, rounds, must_have)
            for i in range(8)
        ]
        score, placed = max(_WORKERS.starmap(dense_fill, jobs, chunksize=1),
                            key=lambda result: result[0])
        if best is None or score > best[0]:
            best = score, [(w, clues[w], r, c, d) for w, r, c, d in placed]
        if score[0] >= max_words:
            break
    if best[0][0] < min_words:
        raise RuntimeError(f"{rows}x{cols}: yalnızca {best[0][0]} kelime sığdı")
    return center_placements(rows, cols, best[1])


def assign_numbers_and_format(
    puzzle_id: str,
    level: int,
    title: str,
    difficulty: str,
    rows: int,
    cols: int,
    placements: List[Tuple[str, str, int, int, str]],
    initial_reveals: int,
    rng: random.Random,
) -> dict:
    starts: Dict[Tuple[int, int], List[Tuple[str, str, int, int, str]]] = {}
    for p in placements:
        starts.setdefault((p[2], p[3]), []).append(p)

    num_map: Dict[Tuple[int, int], int] = {}
    next_num = 1
    for r in range(rows):
        for c in range(cols):
            if (r, c) in starts:
                num_map[(r, c)] = next_num
                next_num += 1

    entries = []
    for word, clue, r, c, d in placements:
        entries.append({
            "number": num_map[(r, c)],
            "direction": d,
            "row": r,
            "col": c,
            "answer": word,
            "clue": clue,
        })

    entries.sort(key=lambda e: (0 if e["direction"] == "across" else 1, e["number"]))

    revealed: List[List[int]] = []
    if initial_reveals > 0:
        cell_counts: Dict[Tuple[int, int], int] = {}
        for e in entries:
            dr, dc = (0, 1) if e["direction"] == "across" else (1, 0)
            for i in range(len(e["answer"])):
                key = (e["row"] + i * dr, e["col"] + i * dc)
                cell_counts[key] = cell_counts.get(key, 0) + 1
        inter_cells = [k for k, v in cell_counts.items() if v >= 2]
        rng.shuffle(inter_cells)
        chosen: List[Tuple[int, int]] = []
        for rc in inter_cells:
            if len(chosen) >= initial_reveals:
                break
            if all(abs(rc[0] - x[0]) + abs(rc[1] - x[1]) > 1 for x in chosen):
                chosen.append(rc)
        revealed = [[r, c] for r, c in chosen]

    puzzle_obj = {
        "id": puzzle_id,
        "level": level,
        "title": title,
        "difficulty": difficulty,
        "rows": rows,
        "cols": cols,
        "revealed": revealed,
        "entries": entries,
    }
    validate_puzzle(puzzle_obj)
    return puzzle_obj


def validate_puzzle(puzzle: dict) -> None:
    rows = puzzle["rows"]
    cols = puzzle["cols"]
    grid = [["" for _ in range(cols)] for _ in range(rows)]

    across_map: Dict[Tuple[int, int], str] = {}
    down_map: Dict[Tuple[int, int], str] = {}

    for e in puzzle["entries"]:
        r, c, ans, d = e["row"], e["col"], e["answer"], e["direction"]
        dr, dc = (0, 1) if d == "across" else (1, 0)
        if d == "across":
            assert (r, c) not in across_map, f"Çift across başlangıcı: {puzzle['id']}"
            across_map[(r, c)] = ans
        else:
            assert (r, c) not in down_map, f"Çift down başlangıcı: {puzzle['id']}"
            down_map[(r, c)] = ans

        for i, ch in enumerate(ans):
            rr, cc = r + i * dr, c + i * dc
            assert 0 <= rr < rows and 0 <= cc < cols, f"Sınır dışı: {puzzle['id']}"
            if grid[rr][cc] != "":
                assert grid[rr][cc] == ch, f"Harf çakışması ({rr},{cc}): {puzzle['id']}"
            grid[rr][cc] = ch

    found_across: Dict[Tuple[int, int], str] = {}
    for r in range(rows):
        c = 0
        while c < cols:
            if grid[r][c] != "":
                start_c = c
                chars = []
                while c < cols and grid[r][c] != "":
                    chars.append(grid[r][c])
                    c += 1
                if len(chars) >= 2:
                    found_across[(r, start_c)] = "".join(chars)
            else:
                c += 1

    found_down: Dict[Tuple[int, int], str] = {}
    for c in range(cols):
        r = 0
        while r < rows:
            if grid[r][c] != "":
                start_r = r
                chars = []
                while r < rows and grid[r][c] != "":
                    chars.append(grid[r][c])
                    r += 1
                if len(chars) >= 2:
                    found_down[(start_r, c)] = "".join(chars)
            else:
                r += 1

    assert found_across == across_map, (
        f"Yatay tutarsızlık {puzzle['id']}: bulunan={found_across} beklenen={across_map}"
    )
    assert found_down == down_map, (
        f"Dikey tutarsızlık {puzzle['id']}: bulunan={found_down} beklenen={down_map}"
    )

    active = {(r, c) for r in range(rows) for c in range(cols) if grid[r][c] != ""}
    assert active, f"Boş bulmaca: {puzzle['id']}"
    start = next(iter(active))
    visited = {start}
    q = deque([start])
    while q:
        cr, cc = q.popleft()
        for nr, nc in ((cr + 1, cc), (cr - 1, cc), (cr, cc + 1), (cr, cc - 1)):
            if (nr, nc) in active and (nr, nc) not in visited:
                visited.add((nr, nc))
                q.append((nr, nc))
    assert visited == active, f"Kopuk bileşen var: {puzzle['id']}"

    for rr, cc in puzzle["revealed"]:
        assert (rr, cc) in active, f"Geçersiz açık hücre: {puzzle['id']}"


def dedupe_pool(raw: List[Tuple[str, str, int]], lang: str) -> List[Tuple[str, str, int]]:
    seen: Set[str] = set()
    cleaned: List[Tuple[str, str, int]] = []
    for word, clue, tier in raw:
        nw = normalize_word(word, lang)
        if nw in seen:
            continue
        seen.add(nw)
        cleaned.append((nw, clue.strip(), tier))
    return cleaned


def generate_pack(
    pack_id: str,
    name: str,
    subtitle: str,
    description: str,
    lang: str,
    icon_name: str,
    primary_hex: str,
    secondary_hex: str,
    surface_hex: str,
    raw_words: List[Tuple[str, str, int]],
    level_titles: List[str],
    seed: int,
    blocked: Set[str],
    relayout: bool,
) -> dict:
    assert len(level_titles) == len(LEVEL_BLUEPRINTS), f"{pack_id} başlık sayısı 20 olmalı"
    rng = random.Random(seed)
    pool = dedupe_pool(raw_words, lang)
    # Yayımlanan tahtanın yerleşimi, kelime havuzuna yeni bir tanım
    # eklendiğinde değişmemeli. Yeni bölümler aşağıda otomatik üretilir.
    layouts = json.loads((ROOT / "tools" / "pack_layouts.json").read_text(encoding="utf-8"))
    clues = {w: c for w, c, _ in pool}
    clues.update(PACK_CLUES)
    used_in_pack: Set[str] = set()
    topic_counts: Dict[str, int] = {}
    level_topics: Dict[int, Set[str]] = {}
    max_per_topic = 2
    levels = []

    # Küçük tahtalar kısa kelimeye muhtaç olduğu için önce onlar kurulur.
    order = sorted(LEVEL_BLUEPRINTS, key=lambda plan: (plan[1], plan[0]))
    for (lvl, rows, cols, min_w, max_w, extra, rev, diff_label, tier, title_no) in order:
        neighbour_topics = level_topics.get(lvl - 1, set()) | level_topics.get(lvl + 1, set())
        puzzle_id = f"{pack_id}_{lvl:02d}"
        layout = None if relayout else layouts.get(puzzle_id)
        if layout:
            placements = [
                (word, clues[word], row, col, direction)
                for direction in ("across", "down")
                for word, row, col in layout[direction]
            ]
        else:
            # KESİN SIFIR TEKRAR + KONU/KİŞİ ÇEŞİTLİLİĞİ:
            # 1) Önceki seviyelerde kullanılan kelime asla tekrar girmez.
            # 2) Aynı kişi/film teması 20 seviyede en fazla 2 kez çıkar ve art arda gelmez.
            unused_all = [
                (w, c, t) for (w, c, t) in pool
                if w not in used_in_pack and w not in blocked
                and all(topic_counts.get(tp, 0) < max_per_topic for tp in extract_topics(w, c))
            ]
            fresh_topic_unused = [
                (w, c, t) for (w, c, t) in unused_all
                if not (extract_topics(w, c) & neighbour_topics)
            ]
            source_pool = fresh_topic_unused if len(fresh_topic_unused) >= min_w * 4 else unused_all

            tier_allowed = {1} if tier == 1 else ({1, 2} if tier == 2 else {1, 2, 3})
            tier_unused = [(w, c) for (w, c, t) in source_pool if t in tier_allowed]
            other_unused = [(w, c) for (w, c, t) in source_pool if t not in tier_allowed]

            if tier == 3:
                hard = [(w, c) for (w, c, t) in source_pool if t == 3]
                med = [(w, c) for (w, c, t) in source_pool if t == 2]
                easy = [(w, c) for (w, c, t) in source_pool if t == 1]
                primary = hard + med + easy
                fallback = [(w, c) for (w, c, _) in unused_all]
            else:
                primary = tier_unused if len(tier_unused) >= min_w * 3 else (tier_unused + other_unused)
                fallback = tier_unused + other_unused + [
                    (w, c) for (w, c, _) in unused_all if (w, c) not in tier_unused and (w, c) not in other_unused
                ]

            placements = build_dense(
                rows, cols, min_w, max_w + (extra if lang == "en" else 0),
                [primary, fallback], rng,
            )

        curr_topics: Set[str] = set()
        for w, cl, _, _, _ in placements:
            assert w not in used_in_pack, f"Tekrar tespit edildi: {pack_id} -> {w}"
            used_in_pack.add(w)
            for tp in extract_topics(w, cl):
                topic_counts[tp] = topic_counts.get(tp, 0) + 1
                curr_topics.add(tp)
        level_topics[lvl] = curr_topics

        puzzle = assign_numbers_and_format(
            puzzle_id=puzzle_id,
            level=lvl,
            title=level_titles[title_no - 1],
            difficulty=diff_label,
            rows=rows,
            cols=cols,
            placements=placements,
            initial_reveals=rev,
            rng=rng,
        )
        if layout:
            puzzle["revealed"] = layout["revealed"]
            validate_puzzle(puzzle)
        print(f"[OK] {puzzle_id} -> {rows}x{cols} | {len(placements)} kelime", flush=True)
        levels.append(puzzle)

    levels.sort(key=lambda puzzle: puzzle["level"])
    # Paket genelinde %0 kelime tekrarı matematiksel garantisi
    all_answers = [e["answer"] for lvl in levels for e in lvl["entries"]]
    assert len(all_answers) == len(set(all_answers)), (
        f"{pack_id} paketinde tekrar eden kelime bulundu!"
    )

    return {
        "id": pack_id,
        "name": name,
        "subtitle": subtitle,
        "description": description,
        "language": lang,
        "module": "ingilizce" if lang == "en" else "konsept",
        "icon": icon_name,
        "primaryColor": primary_hex,
        "secondaryColor": secondary_hex,
        "surfaceColor": surface_hex,
        "levels": levels,
    }


def generate_sprint_bank(
    tr_pools: List[Tuple[str, List[Tuple[str, str, int]]]],
    en_pool: List[Tuple[str, str, int]],
    reserved: Set[str],
    seed: int = 202655,
) -> dict:
    """90 saniyelik Mini Sprint modu için 16 adet hızlı, tekrarsız 5x5 bulmaca üretir."""
    rng = random.Random(seed)
    tr_combined: List[Tuple[str, str]] = []
    seen_tr: Set[str] = set()
    for tag, raw in tr_pools:
        for w, c, t in dedupe_pool(raw, "tr"):
            if t <= 2 and 3 <= len(w) <= 5 and w not in seen_tr:
                seen_tr.add(w)
                tr_combined.append((w, f"[{tag}] {c}"))

    en_short: List[Tuple[str, str]] = [
        (w, f"[İngilizce] {c}")
        for w, c, t in dedupe_pool(en_pool, "en")
        if t <= 2 and 3 <= len(w) <= 5
    ]

    used = set(reserved)
    items = []

    # 12 Türkçe + 4 İngilizce hızlı 5x5 Mini Sprint kartı
    for i in range(1, 17):
        is_en = i % 4 == 0
        if is_en:
            pool = [(w, c) for (w, c) in en_short if w not in used]
            lang = "en"
            p_hex, s_hex, surf_hex = "#1D4ED8", "#1E3A8A", "#EFF6FF"
        else:
            pool = [(w, c) for (w, c) in tr_combined if w not in used]
            lang = "tr"
            p_hex, s_hex, surf_hex = "#EA580C", "#9A3412", "#FFF7ED"

        _, placements = build_single_puzzle(
            rows=5,
            cols=5,
            min_words=4,
            max_words=5,
            primary_pool=pool,
            fallback_pool=pool,
            rng=rng,
            trials=240,
        )
        for w, _, _, _, _ in placements:
            used.add(w)

        puzzle = assign_numbers_and_format(
            puzzle_id=f"sprint_{i:02d}",
            level=i,
            title=f"Mini Sprint #{i}",
            difficulty="Hız Turu",
            rows=5,
            cols=5,
            placements=placements,
            initial_reveals=2,
            rng=rng,
        )
        items.append({
            "language": lang,
            "primaryColor": p_hex,
            "secondaryColor": s_hex,
            "surfaceColor": surf_hex,
            "puzzle": puzzle,
        })

    print(f"[OK] {'sprint':14s} -> {len(items)} adet tekrarsız 5x5 Mini Sprint bulmacası üretildi!")
    return {
        "id": "sprint",
        "name": "Mini Sprint (90sn)",
        "items": items,
    }


def generate_daily_bank(
    tr_pools: List[Tuple[str, List[Tuple[str, str, int]]]],
    reserved: Set[str],
    seed: int = 202611,
) -> dict:
    rng = random.Random(seed)
    combined: List[Tuple[str, str]] = []
    seen: Set[str] = set()
    for tag, raw in tr_pools:
        for w, c, _ in dedupe_pool(raw, "tr"):
            if w not in seen:
                seen.add(w)
                combined.append((w, f"[{tag}] {c}"))

    used = set(reserved)
    daily_puzzles = []

    daily_configs = [
        (7, 7, 8, 10, 1, "Kolay"),
        (8, 8, 9, 12, 1, "Orta"),
        (7, 7, 8, 11, 0, "Zorlu"),
    ]

    for i in range(1, 16):
        rows, cols, min_w, max_w, rev, diff = daily_configs[(i - 1) % len(daily_configs)]
        primary = [(w, c) for (w, c) in combined if w not in used]
        placements = build_dense(rows, cols, min_w, max_w, [primary], rng)
        for w, _, _, _, _ in placements:
            used.add(w)
        puzzle = assign_numbers_and_format(
            puzzle_id=f"daily_{i:02d}",
            level=i,
            title=f"Günün Bulmacası #{i}",
            difficulty=diff,
            rows=rows,
            cols=cols,
            placements=placements,
            initial_reveals=rev,
            rng=rng,
        )
        daily_puzzles.append(puzzle)

    return {
        "id": "daily",
        "name": "Günün Bulmacası",
        "language": "tr",
        "puzzles": daily_puzzles,
    }


def generate_sunday_bank(
    tr_pools: List[Tuple[str, List[Tuple[str, str, int]]]],
    reserved: Set[str],
    seed: int = 202707,
    count: int = 12,
) -> dict:
    """
    Pazar Eki: yalnızca pazar günleri açılan, günlükten büyük (10x10)
    bulmacalar. Pazarlar 7 gün arayla geldiği için adet 7'nin katı olmamalı
    (12 -> 12 haftalık döngü, her pazar farklı bulmaca).
    """
    rng = random.Random(seed)
    combined: List[Tuple[str, str]] = []
    seen: Set[str] = set()
    for tag, raw in tr_pools:
        for w, c, _ in dedupe_pool(raw, "tr"):
            if w not in seen:
                seen.add(w)
                combined.append((w, f"[{tag}] {c}"))

    used = set(reserved)
    puzzles = []
    for i in range(1, count + 1):
        primary = [(w, c) for (w, c) in combined if w not in used]
        placements = build_dense(10, 10, 14, 20, [primary], rng)
        for w, _, _, _, _ in placements:
            used.add(w)
        puzzle = assign_numbers_and_format(
            puzzle_id=f"sunday_{i:02d}",
            level=i,
            title=f"Pazar Eki #{i}",
            difficulty="Pazar Eki",
            rows=10,
            cols=10,
            placements=placements,
            initial_reveals=2,
            rng=rng,
        )
        puzzles.append(puzzle)
        print(f"[OK] sunday_{i:02d}     -> 10x10 | {len(puzzle['entries'])} kelime")

    return {
        "id": "sunday",
        "name": "Pazar Eki",
        "language": "tr",
        "puzzles": puzzles,
    }


def generate_mega_bank(reserved: Set[str], seed: int = 202699) -> dict:
    """
    İlerledikçe açılan 12x12, 15x15 ve 20x20 Dev Kare Bulmacaları üretir
    ve bağımsız matematiksel doğrulamadan geçirir.
    """
    rng = random.Random(seed)

    yesilcam_all = YESILCAM_WORDS + EXTRA_YESILCAM + MORE_YESILCAM
    turkiye_all = TURKIYE_WORDS + EXTRA_TURKIYE + MORE_TURKIYE
    ingilizce_all = INGILIZCE_WORDS + EXTRA_INGILIZCE
    gk_all = GENEL_KULTUR_WORDS + EXTRA_GENEL_KULTUR + MORE_GENEL

    combined_tr: List[Tuple[str, str]] = []
    seen_tr: Set[str] = set()
    for tag, raw in [
        ("Yeşilçam", yesilcam_all),
        ("Türkiye", turkiye_all),
        ("Genel Kültür", gk_all + EXTRA_SHORT),
    ]:
        for w, c, _ in dedupe_pool(raw, "tr"):
            if w not in seen_tr:
                seen_tr.add(w)
                combined_tr.append((w, f"[{tag}] {c}"))

    yesilcam_pool = [(w, c) for w, c, _ in dedupe_pool(yesilcam_all, "tr")]
    turkiye_pool = [(w, c) for w, c, _ in dedupe_pool(turkiye_all, "tr")]
    ingilizce_pool = [(w, c) for w, c, _ in dedupe_pool(ingilizce_all, "en")]
    gk_pool = [(w, c) for w, c, _ in dedupe_pool(gk_all, "tr")]

    specs = [
        (
            "mega_01", 1, "Yeşilçam Dev Gala", "Büyük Kare", 12, 12,
            18, 28, 2, "tr", "#B45309", "#7C2D12", "#FFFBEB",
            4, 80, 300, 2, yesilcam_pool,
        ),
        (
            "mega_02", 2, "Türkiye Dev Haritası", "Büyük Kare", 12, 12,
            18, 28, 2, "tr", "#0F766E", "#115E59", "#F0FDFA",
            6, 100, 400, 2, turkiye_pool,
        ),
        (
            "mega_03", 3, "İngilizce Mega Pratik", "Dev Bulmaca", 15, 15,
            26, 50, 3, "en", "#1D4ED8", "#1E3A8A", "#EFF6FF",
            8, 140, 550, 2, ingilizce_pool,
        ),
        (
            "mega_04", 4, "Bilim & Kültür Maratonu", "Dev Bulmaca", 15, 15,
            26, 45, 3, "tr", "#6D28D9", "#4C1D95", "#F5F3FF",
            10, 160, 650, 2, gk_pool,
        ),
        (
            "mega_05", 5, "Büyük Anadolu Efsanesi", "Dev Bulmaca", 15, 15,
            26, 45, 3, "tr", "#0E7490", "#155E75", "#ECFEFF",
            12, 180, 750, 3, combined_tr,
        ),
        (
            "mega_06", 6, "20×20 Büyük Şampiyona", "Efsane Dev", 20, 20,
            43, 80, 4, "tr", "#BE123C", "#881337", "#FFF1F2",
            16, 240, 1000, 3, combined_tr,
        ),
    ]

    used = set(reserved)
    mega_items = []
    for (
        pid, lvl, title, diff, rows, cols, min_w, max_w, rev,
        lang, p_hex, s_hex, surf_hex, req_solved, unlock_coins, unlock_score,
        reward_mult, pool,
    ) in specs:
        pool = [(w, c) for w, c in pool if w not in used]
        placements = build_dense(
            rows, cols, min_w, max_w,
            # Tema havuzu yetmezse Türkçe karma havuzdan tamamlanır.
            [pool] + ([[(w, c) for w, c in combined_tr if w not in used]]
                      if lang == "tr" else []),
            rng,
        )
        puzzle = assign_numbers_and_format(
            puzzle_id=pid,
            level=lvl,
            title=title,
            difficulty=diff,
            rows=rows,
            cols=cols,
            placements=placements,
            initial_reveals=rev,
            rng=rng,
        )
        used.update(e["answer"] for e in puzzle["entries"])
        mega_items.append({
            "language": lang,
            "primaryColor": p_hex,
            "secondaryColor": s_hex,
            "surfaceColor": surf_hex,
            "requiredSolved": req_solved,
            "earlyUnlockCoins": unlock_coins,
            "earlyUnlockScore": unlock_score,
            "rewardMultiplier": reward_mult,
            "puzzle": puzzle,
        })
        print(f"[OK] {pid:14s} -> {rows}x{cols} | {len(puzzle['entries'])} kelime | {title}")

    return {
        "id": "mega",
        "name": "Dev Bulmacalar",
        "items": mega_items,
    }


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    mega_only = "--mega-only" in sys.argv
    sunday_only = "--sunday-only" in sys.argv
    pack_only = None
    if "--pack-only" in sys.argv:
        idx = sys.argv.index("--pack-only")
        if idx + 1 < len(sys.argv):
            pack_only = sys.argv[idx + 1]

    yesilcam_all = YESILCAM_WORDS + EXTRA_YESILCAM + MORE_YESILCAM
    ingilizce_all = INGILIZCE_WORDS + EXTRA_INGILIZCE
    turkiye_all = TURKIYE_WORDS + EXTRA_TURKIYE + MORE_TURKIYE
    gk_all = GENEL_KULTUR_WORDS + EXTRA_GENEL_KULTUR + MORE_GENEL

    packs_spec = [
        (
            "yesilcam",
            "Yeşilçam Klasikleri",
            "Eski filmler, replikler ve oyuncular",
            "Hababam'dan Al Yazmalım'a, Tosun Paşa'dan Neşeli Günler'e eski Türk filmleri.",
            "tr",
            "movie",
            "#B45309",
            "#7C2D12",
            "#FFFBEB",
            yesilcam_all,
            [
                "İlk Perde", "Hababam Zili", "Yazlık Sinema", "Turşu Kavgası",
                "Beyaz Perde", "Çamlıca Lisesi", "Mavi Boncuk", "Süt Kardeşler",
                "Çiçek Abbas", "Yeşil Vadi", "Gülen Gözler", "Banker Bilo",
                "Kibar Feyzo", "Dört Yapraklı Yonca", "Taçsız Kral", "Turist Ömer",
                "Vesikalı Yarim", "Usta Yönetmenler", "Beyoğlu Nostaljisi", "Yeşilçam Galası",
            ],
            101,
        ),
        (
            "ingilizce",
            "İngilizce Kelime Avı",
            "Başlangıçtan orta seviyeye",
            "Günlük hayattan A1–B1 seviyesinde İngilizce kelimeler.",
            "en",
            "translate",
            "#1D4ED8",
            "#1E3A8A",
            "#EFF6FF",
            ingilizce_all,
            [
                "İlk Adımlar (A1)", "Temel Kelimeler (A1)", "Kolay Karışım (A1)", "Isınma Turu (A1)",
                "Kelime Sepeti (A1-A2)", "Günlük Kelimeler (A2)", "Renkli Karışım (A2)", "Karma Kelimeler (A2)",
                "Kelime Yolculuğu (A2)", "Geniş Sepet (A2)", "Orta Isınma (A2)", "Hız Kazan (A2)",
                "Kelime Harmanı (A2)", "Yükselen Seviye (A2-B1)", "Kelime Karması (A2-B1)", "Orta Seviye (B1)",
                "Kelime Hazinesi (B1)", "Zengin Kelimeler (B1)", "Uzmanlığa Doğru (B1)", "İngilizce Ustası (B1)",
            ],
            202,
        ),
        (
            "turkiye",
            "Türkiye & Mutfak",
            "İller, yöresel yemekler ve tarih",
            "Ege'den Karadeniz'e şehirler, yemekler ve tarihi yerler.",
            "tr",
            "explore",
            "#0F766E",
            "#115E59",
            "#F0FDFA",
            turkiye_all,
            [
                "İlk Durak", "Lezzet Yolu", "Nehirden Sofraya", "Anadolu Lezzetleri",
                "Göller ve Sofralar", "Baharat ve Bal", "Yöresel Tatlar", "Şehir Turu",
                "Tarihi İzler", "Tatlı Şehirler", "Tatlılar ve İller", "Karadeniz'den Ege'ye",
                "Saraydan Sofraya", "Zirveler ve Lezzetler", "Kıyıdan Kıyıya", "Yurt Mozaiği",
                "Meyve ve Memleket", "Tarihi Eserler", "Denizler ve Şehirler", "Büyük Türkiye Turu",
            ],
            303,
        ),
        (
            "genel_kultur",
            "Genel Kültür & Bilim",
            "Uzay, teknoloji, sanat ve spor",
            "Gezegenlerden teknolojiye, edebiyattan spora karışık sorular.",
            "tr",
            "psychology",
            "#6D28D9",
            "#4C1D95",
            "#F5F3FF",
            gk_all,
            [
                "Temel Bilgi", "Isınma Turu", "Merak Durağı", "Bilgi Yarışı",
                "Karışık Sepet", "Hızlı Sorular", "Bilgi Avı", "Meraklı Zihin",
                "Bilgi Hazinesi", "Ufuk Açıcı", "Geniş Kültür", "Zorlu Sorular",
                "Bilgi Labirenti", "Sanat ve Bilim", "Keşif Yolu", "Akıl Oyunu",
                "Bilim Köşesi", "Atomdan Okyanusa", "Uzman Turu", "Büyük Usta",
            ],
            404,
        ),
    ]

    manifest_packs = [f"assets/puzzles/{spec[0]}.json" for spec in packs_spec]
    manifest_packs.append("assets/puzzles/anagram.json")

    extras_only = "--extras-only" in sys.argv
    if pack_only and pack_only not in {spec[0] for spec in packs_spec}:
        raise ValueError(f"Bilinmeyen paket: {pack_only}")

    # Tam üretimde önce konseptleri, sonra dar havuzları yerleştir.
    # Kısmi üretimde dokunulmayan bankalardaki cevapları da rezerve et.
    tr_pools = [
        ("Yeşilçam", yesilcam_all),
        ("Türkiye", turkiye_all),
        ("Genel Kültür", gk_all + EXTRA_SHORT),
    ]
    # Anagram ve takvime yüklenmiş günlük bulmacaların cevapları ayrılmıştır.
    anagram_path = OUT_DIR / "anagram.json"
    upcoming_path = OUT_DIR / "calendar.json"
    blocked = {
        e["answer"]
        for board in [
            *json.loads(anagram_path.read_text(encoding="utf-8"))["levels"],
            *json.loads(upcoming_path.read_text(encoding="utf-8")).values(),
        ]
        for e in board["entries"]
    } | EXCLUDED
    # Mini Sprint 90 saniyeliktir; --relayout onu olduğu gibi bırakır.
    relayout = "--relayout" in sys.argv
    if relayout:
        blocked |= {
            e["answer"]
            for item in json.loads((OUT_DIR / "sprint.json").read_text(encoding="utf-8"))["items"]
            for e in item["puzzle"]["entries"]
        }
    reserved: Set[str] = set()
    pending = {}
    total = 0

    def register(bank: dict) -> None:
        nonlocal total
        puzzles = bank.get("levels") or bank.get("puzzles") or [
            item["puzzle"] for item in bank["items"]
        ]
        for puzzle in puzzles:
            validate_puzzle(puzzle)
            for entry in puzzle["entries"]:
                word = entry["answer"]
                if word in reserved:
                    raise ValueError(f"Tekrarlanan cevap: {word} ({puzzle['id']})")
                reserved.add(word)
        total += len(puzzles)

    builders = {
        spec[0]: (lambda spec=spec: generate_pack(
            *spec, blocked | reserved, relayout)) for spec in packs_spec
    }
    extras = {
        "sprint": lambda: generate_sprint_bank(tr_pools, ingilizce_all, reserved | blocked),
        "daily": lambda: generate_daily_bank(tr_pools, reserved | blocked),
        "sunday": lambda: generate_sunday_bank(tr_pools, reserved | blocked),
        # Geniş tahtalar uzun kelimeyle de dolar; kısa kelimeyi en son kullanır.
        "mega": lambda: generate_mega_bank(reserved | blocked),
    }
    builders.update(extras)
    single = "sunday" if sunday_only else "mega" if mega_only else pack_only
    targets = {single} if single else set(extras if extras_only else builders)
    if relayout:
        targets.discard("sprint")
    for name in builders:
        if name not in targets:
            register(json.loads((OUT_DIR / f"{name}.json").read_text(encoding="utf-8")))
    for name, build in builders.items():
        if name in targets:
            pending[name] = build()
            register(pending[name])
            print(f"[OK] {name}: toplam {total} bulmaca, {len(reserved)} benzersiz cevap")

    # Anagram bağımsız bir editoryal havuzdur. Diğer bankalar yeniden
    # üretilirken bu havuzla çakışma varsa yayımlamadan önce dur.
    if anagram_path.exists():
        register(json.loads(anagram_path.read_text(encoding="utf-8")))

    if relayout:
        layouts = {
            puzzle["id"]: {
                "revealed": puzzle["revealed"],
                **{
                    direction: [
                        [e["answer"], e["row"], e["col"]]
                        for e in puzzle["entries"] if e["direction"] == direction
                    ]
                    for direction in ("across", "down")
                },
            }
            for spec in packs_spec if spec[0] in pending
            for puzzle in pending[spec[0]]["levels"]
        }
        lines = [f"    {json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}" for k, v in layouts.items()]
        (ROOT / "tools" / "pack_layouts.json").write_text(
            "{\n" + ",\n".join(lines) + "\n}\n", encoding="utf-8"
        )

    # Tüm doğrulamalar bitmeden yayımlanmış dosyaların üzerine yazma.
    for name, bank in pending.items():
        (OUT_DIR / f"{name}.json").write_text(
            json.dumps(bank, ensure_ascii=False, indent=2), encoding="utf-8"
        )
    if single or extras_only:
        return

    manifest_path = OUT_DIR / "manifest.json"
    manifest_path.write_text(
        json.dumps(
            {
                "packs": manifest_packs,
                "daily": "assets/puzzles/daily.json",
                "mega": "assets/puzzles/mega.json",
                "sprint": "assets/puzzles/sprint.json",
                "previousEditions": {
                    "1": "assets/puzzles/previous.json",
                    "2": "assets/puzzles/previous_v2.json",
                },
                "sunday": "assets/puzzles/sunday.json",
                "calendar": "assets/puzzles/calendar.json",
            },
            ensure_ascii=False,
            indent=2,
        ),
        encoding="utf-8",
    )
    print(f"Toplam {total} bulmaca ve {len(reserved)} benzersiz cevap doğrulandı.")


if __name__ == "__main__":
    main()
