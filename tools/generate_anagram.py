#!/usr/bin/env python3
"""Kareli'nin Türkçe, kesişmeli anagram seviyelerini üretir."""
import json
import random
from pathlib import Path

from generate_puzzles import build_single_puzzle, assign_numbers_and_format

ROOT = Path(__file__).resolve().parent.parent
OUT_PATH = ROOT / "assets/puzzles/anagram.json"
ALPHABET = set("ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ")
# Her satırda ortak harf havuzu ve editör tarafından seçilmiş Türkçe sözcükler.
# Fiil çekimleri ve özel isimler yerine sözlükte bağımsız karşılığı olan
# yaygın kelimeler tercih edilir. Aynı harf bir kelimede havuzdaki adedi kadar kullanılabilir.
GROUPS = {
    "TAKOZ": "KAT TAK TOK ZAT TOKA TAKOZ KOZ OTAK KAZ",
    "BİLET": "BİL BEL İLE BİT ELİT BİLE BİLET",
    "KALEM": "KEL KEM MAL KAL ALEM LAKE ELA KALEM",
    "KALİTE": "KALE LAKE KATİL ETİK ETKİ ALET KEL KAT TEK TEL İLK TAK KİL LİKE KİTLE KALİTE TEKLİ TAKİ İLKE KAL ELA KİLE",
    "ÇIRAK": "ÇARIK ÇAKI AÇIK KIR ÇAK ÇIK ÇIRAK",
    "ZURNA": "ARZ NAZ NUR ZAR ZURNA",
    "ÇUVAL": "LAV ÇUL AVLU ÇUVAL ÇAL ULAÇ",
    "MAKİNE": "KEM MEN NAM İMA MAKİNE İMAN EMİN MİNE MİKA AKNE",
    "TERMOS": "MOR RET SER TER METRO TERMOS MET SERT REST TERS",
    "PEŞKİR": "ERK KİP KİR PEK PİR EKİP EKŞİ EŞİK PEŞKİR ŞER ŞİRK",
    "FİSTAN": "TAN SAN TAS AST ANT FİSTAN SİT FİT FAS İNAT FAN",
    "PARMAK": "KAP PAK AKAR ARKA ARMA PARMAK KARA PARA",
    "YAZLIK": "YAL YAK KIL AKIL YALI AZIK YAZLIK",
    "SAĞLIK": "SAĞ ALGI AKIL KIL SAL SAĞLIK KAL AĞIL",
    "KIRBAÇ": "KIR AÇIK ÇAKI ÇARIK ÇIRAK KIRBAÇ BAK BAR ÇAK",
    "GAYRET": "RET TER YER GAYRET GAYE YAT RAY TAY",
    "MERDANE": "DAM DAR MEN NAM EDER RENDE MERDANE DERMAN DEM DANE MADEN",
    "KUTLAMA": "KAT KUL MAL MAT MUT TAK TAM ULAK KUTLAMA ALT KUT KAL KAM KUMA",
    "YAMALIK": "KIL MAL YAK YAL AKIL ALAY YAKA YALI KIYMA YAMALIK KAL YIL YAMA AYLIK KALAY",
    "KUMBARA": "AKAR ARKA ARMA BURMA KUMBARA KUR KAMU KARA KURAM BAR",
    "KAPIŞMA": "KAP PAK ŞIK ŞAKA KAPIŞMA KAMA ŞAP AŞK AŞMA AKMA",
    "SAVUNMA": "NAM SAN MAVNA SAMAN SAVUNMA ANA AVAM ASMA MANA SANA",
    "FOKURTU": "KOF KOR TOK TUR UFUK FOKURTU KUR KURT KUT FOK",
    "RULMAN": "MAL NAM NUR MARUL RULMAN",
    "YÜKSELTİ": "KEL KÜT SEK TEK TÜL TÜY ÜST İLK ETKİ KİTLE YETKİ İSTEK YÜKSELTİ",
    "PASLANMA": "ALP MAL NAM SAL SAN SAP SALAM SAMAN SAPAN PASLANMA ANLAM LAPA",
    "DEMİRBAŞ": "ABİ DAM DAR İMA DEBİ İBRE İDARE DEMİRBAŞ İBARE İRADE ŞER BEŞ BİR ŞAD ŞİAR",
    "MERDİVEN": "DEV MEN EDER EVRE DERİN RENDE MİNDER MERDİVEN EMİR DİN DEVRİM EREN",
    "PEHLİVAN": "ALP HAL LAV EVLİ İHALE İLAVE PEHLİVAN İLAN VELİ LEVHA",
    "SONBAHAR": "BOR HAS SAN SON SABAN SAHAN SONBAHAR BAHAR HOR SOR ORAN SABAH BAR HAR HASAR",
    "TEKERLEK": "ERK KEL RET TEK TER TEKERLEK TEKER TEKEL TEREK KERE KELEK",
    "SANDALYE": "SAL SAN YAL YAN YAS ALAY YASA SANDAL SANDALYE YALAN SELA ANA",
    "LACİVERT": "LAV RET TAV TER ACİL EVLİ VARİL İLAVE LACİVERT İCRA VELİ İRAT",
    "SALINCAK": "AKS KIL SAL SAN AKIL CANLI ISLAK KANCA SAKAL SANCI SALINCAK KAL CAN KINA",
    "SARDUNYA": "DAR NUR SAN SUR YAN YAS DARA YASA SARDUNYA YAR DUR",
    "SARIMSAK": "AKS KIR AKAR ARKA ARMA ASIR SAKSI SARIMSAK SAKAR ARSA",
    "KARANFİL": "KİR LİF İLK AKAR ARKA KARANFİL KİRA KARA ARİ NAKİL FAL FİLAN",
    "KURAKLIK": "KIL KIR KUL AKIL ULAK KULAK KURAKLIK KUR KAL KURAK KURA KILIK",
}

# Havuzlardan türetilebilen ama tahtalarda kullanılmayan yaygın sözcükler.
# Oyuncu bunları bulduğunda "tahtada yok" yerine "ek kelime" yanıtı alır.
EXTRA_WORDS = """
KOT TOZ KOZA AZOT TEL BET KAR ARK ÇARK RAKI KARI IRAK ÇAR AKI ÇIRA KIRAÇ AÇKI
ARI AÇI KAÇ IRK KELAM EMLAK AMEL KALE ELMA GAR AYET REY KAS ASIL SIĞ AĞI LIĞ
KISA SIK ASKI SALIK SILA ARPA PARK KARMA KRAMP AMA RAMAK MARKA RAP STOR ROM SOM
TOS MEST MERT SEMT ROT KİN NEM ANİ AKİM EKİM MANİ ANEMİ MAKİ İNEK KEMAN AMİN
ENİK MEKAN İNME İKNA EKİN NAME OKUR KURU TORK KORU KUTU KUTUR KAŞ KIŞ ŞAPKA
KAPI MAŞA KAŞIMA APAK PAŞA AŞIK AKIM AŞI KAMIŞ KAPMA DERE MERA ERDEM NAR
SAV MASA SAUNA SAVMA SUNA NAMUS MASUN AMAN AVANS SUNMA MALT KALMA ATAK TAKA
MUTLAK LATA TALAK TAKMA ATMA ALMA KATMA MALA AKUT LAMA MAKTUL MAKUL MAKAT
FAKİR KAFA LİRA KRAL FRANK KANAL LAKİN ALAN LAF RAF NAL KAN KİL FİNAL İRFAN
KALAN FARK NARA FALAN NİFAK İVME VERİM DEVİR VERME DEMİR EDİM DENİM VERİ EVREN
DİRENME DEVE ERİME DEVİNME DEVİRME ACI KASA ANI KALAS SICAK ISKA NASIL SAKIN
AKIN KIN ALIN KALIN ASLAN NACAK AKSAN ANCAK KISACA KEK ETEK KERTE KETE TERK
KELER ERKEK ELEK ERKE LEKE KEKRE ETER TELEK HELVA HAİN PLAN HİLE PİL PİLAV HANE
VALİ HELA ALEV HALE PENA LİVA ADA DAL SEDA SAYE SADE AYNA DANA YASAL SALYA YEL
SEL NEY DALYA SAYA EDA ESNA
""".split()

# Yalnızca ek kelime olarak tanınır, tahtada sorulmaz: seyrek, eski, argo ya da
# çekimli görünen sözcükler oyuncuya haksız gelir.
BONUS_ONLY = set("""
KEKRE LİVA NACAK TELEK KELER DALYA SAYE KETE KERTE ERKE TEREK ULAÇ MASUN İRAT ŞAD ŞİAR
KOF KUT AMEL ZAT OTAK LATA MAKTUL MAKAT TALAK ENİK NİFAK EDİM DEVİNME LAPA YAL
APAK MİKA SER TOS ROM ESNA PENA HOR SUNMA AVAM KUMA LIĞ AĞI AKS STOR KIRAÇ SAYA
SELA REY KELEK KEM ISKA TABA KİLE TAKİ ARİ MUT KAMA KAŞIMA KAPMA ŞER ERK MAVNA
AVANS LAKE ARMA KAM NAM
""".split())

# Seviye başına (harf havuzu, tahta sınırı, kelime sayısı, zorluk).
# Hiçbir seviye 7 kelimenin altına inmez; sayı düzenli olarak artar.
LEVEL_PLAN = [
    ("BİLET", 9, 7, "Başlangıç"), ("TAKOZ", 9, 7, "Başlangıç"),
    ("ÇIRAK", 9, 8, "Kolay"), ("GAYRET", 9, 8, "Kolay"),
    ("KALİTE", 10, 9, "Kolay"), ("TERMOS", 10, 9, "Kolay"),
    ("SAĞLIK", 10, 9, "Orta"), ("PARMAK", 10, 9, "Orta"),
    ("MAKİNE", 10, 10, "Orta"),
    ("FOKURTU", 11, 10, "Orta"), ("MERDANE", 11, 10, "Orta"),
    ("SAVUNMA", 11, 11, "Zorlu"), ("KAPIŞMA", 11, 11, "Zorlu"),
    ("KUTLAMA", 11, 12, "Zorlu"),
    ("DEMİRBAŞ", 12, 12, "Zorlu"), ("SANDALYE", 12, 13, "Usta"),
    ("PEHLİVAN", 12, 13, "Usta"), ("MERDİVEN", 12, 14, "Usta"),
    ("KARANFİL", 12, 15, "Usta"), ("SALINCAK", 12, 16, "Usta"),
]


def reserved_answers():
    directory = OUT_PATH.parent
    words = set()
    for name in ("yesilcam", "turkiye", "genel_kultur", "ingilizce",
                 "daily", "sunday", "mega", "sprint"):
        data = json.loads((directory / f"{name}.json").read_text(encoding="utf-8"))
        boards = data.get("levels") or data.get("puzzles") or [
            item["puzzle"] for item in data["items"]
        ]
        words.update(e["answer"] for board in boards for e in board["entries"])
    for name in ("firebase_daily_puzzles", "next_daily_puzzles"):
        data = json.loads((ROOT / "tools" / f"{name}.json").read_text(encoding="utf-8"))
        words.update(e["answer"] for board in data.values() for e in board["entries"])
    return words


def fits(word, letters):
    from collections import Counter
    return not (Counter(word) - Counter(letters))


def assign_words(lexicon, reserved):
    """Her sözcüğü en fazla bir seviyeye verir: 149 bulmacada cevap tekrarı olmaz."""
    pools = {name: [] for name, *_ in LEVEL_PLAN}
    target = {name: count for name, _, count, _ in LEVEL_PLAN}
    options = []
    for word in lexicon:
        if word in reserved or word in BONUS_ONLY:
            continue
        homes = [name for name in pools if fits(word, name)]
        if homes:
            options.append((len(homes), word, homes))
    # Önce tek yere uyanlar, sonra paylaşılanlar en çok ihtiyacı olan seviyeye.
    for _, word, homes in sorted(options):
        home = min(homes, key=lambda name: len(pools[name]) / target[name])
        pools[home].append(word)
    return pools


def build_level(name, size, count, words, rng):
    candidates = [(word, "") for word in words]
    for _ in range(12):
        try:
            _, placements = build_single_puzzle(
                size, size, count, count, candidates, candidates, rng,
                trials=250, enforce_topic_uniqueness=False,
            )
        except RuntimeError:
            continue
        # Bütün harfleri kullanan sözcük her tahtada bulunmalı.
        if any(placement[0] == name for placement in placements):
            return placements
    raise RuntimeError(f"{name}: {len(words)} adayla {count} kelime yerleşmedi")


def main():
    rng = random.Random(20261222)
    lexicon = sorted({w for raw in GROUPS.values() for w in raw.split()}
                     | set(EXTRA_WORDS))
    lexicon = [w for w in lexicon if len(w) >= 3 and set(w) <= ALPHABET]
    pools = assign_words(lexicon, reserved_answers())
    levels = []
    for level, (name, size, count, difficulty) in enumerate(LEVEL_PLAN, 1):
        placements = build_level(name, size, count, pools[name], rng)
        puzzle = assign_numbers_and_format(
            # Tahtalar değişince kimlik de değişir; eski kayıtlı harfler
            # yeni tahtaya yanlış yerleşmez.
            f"anagram_v2_{level:02d}", level, f"{count} kelime", difficulty,
            size, size, placements, 0, rng,
        )
        answers = {e["answer"] for e in puzzle["entries"]}
        letters = list(name)
        while "".join(letters) in lexicon:
            rng.shuffle(letters)
        puzzle["letterPool"] = "".join(letters)
        # Tahtada olmayan geçerli kelimeler oyunda ek kelime olarak kabul edilir.
        puzzle["bonusWords"] = [w for w in lexicon
                                if fits(w, name) and w not in answers]
        levels.append(puzzle)
        print(level, size, name, len(pools[name]), sorted(answers), flush=True)
    data = {
        "id": "anagram", "name": "Türkçe Anagram", "module": "anagram",
        "subtitle": "Tek harf havuzundan kelimeler türet",
        "description": "Ortak harf havuzundan kelime türet, boş kareleri doldur.",
        "language": "tr", "icon": "anagram",
        "primaryColor": "#765488", "secondaryColor": "#C8AAD9",
        "surfaceColor": "#F4EDF8", "levels": levels,
    }
    OUT_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"[OK] {len(levels)} seviye, {sum(len(p['entries']) for p in levels)} kelime")


if __name__ == "__main__":
    main()
