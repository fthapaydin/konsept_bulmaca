"""Google Play görsellerini hazırlar: ekran görüntüleri ve öne çıkan görsel.

    flutter test tools/capture_store_screenshots_test.dart
    python tools/compose_store_images.py

Play kuralları (support.google.com/googleplay/android-developer/answer/9866151):
- Ekran görüntüsü 9:16, en az 1080x1920, PNG'de saydamlık yok, 8 MB altı.
- Başlık görselin en çok %20'si. Telefon çerçevesi, "yeni / en iyi / ücretsiz",
  indirme çağrısı ve tarihe bağlı metin kullanılmaz.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "build" / "store_raw"
STORE = ROOT / "store_listing"
FONTS = Path("C:/src/flutter/bin/cache/artifacts/material_fonts")

PAPER, INK = (244, 239, 228), (29, 25, 22)
INK_SOFT, HAIRLINE = (92, 83, 73), (215, 204, 185)
BRASS, GOLD, GOLD_SOFT = (168, 85, 19), (229, 168, 59), (214, 203, 186)

W, H = 1440, 2560
SCREEN_H, SCREEN_TOP, RADIUS = 2048, 420, 44

# (dosya, ham ekran, başlık, alt satır, koyu zemin)
SHOTS = [
    ("01_kare_bulmaca", "bulmaca", "Gazete bulmacası keyfi", "Yeşilçam, Türkiye ve genel kültür", False),
    ("02_gunun_bulmacasi", "ana_ekran", "Her güne bir bulmaca", "Pazar günleri büyük Pazar Eki", False),
    ("03_dev_bulmaca", "dev_bulmaca", "20×20 dev bulmacalar", "Yakınlaştır, kaydır, rahatça çöz", True),
    ("04_anagram", "anagram", "Harflerden kelime türet", "Bulduğun kelimeler tahtaya yerleşir", False),
    ("05_kelime_defteri", "kelime_defteri", "Çözerken İngilizce öğren", "Kelimeler deftere kendiliğinden eklenir", False),
    ("06_mini_sprint", "mini_sprint", "90 saniyelik Mini Sprint", "Her doğru kelime süre kazandırır", True),
    ("07_koyu_tema", "koyu_tema", "Gözü yormayan koyu tema", "Yazı boyutunu da büyütebilirsin", True),
    ("08_arka_planlar", "arka_planlar", "10 farklı arka plan", "İznik çinisinden Kapadokya'ya", False),
]
DEVICES = {"phone": "screenshots", "tablet_7": "tablet_7_inch", "tablet_10": "tablet_10_inch"}


def font(weight, size):
    return ImageFont.truetype(str(FONTS / f"roboto-{weight}.ttf"), size)


def paper(size, dark, cell):
    """Çok hafif bulmaca ızgarası olan düz zemin."""
    image = Image.new("RGB", size, INK if dark else PAPER)
    draw = ImageDraw.Draw(image)
    line = (40, 35, 31) if dark else (236, 230, 217)
    for x in range(0, size[0], cell):
        draw.line([(x, 0), (x, size[1])], fill=line, width=2)
    for y in range(0, size[1], cell):
        draw.line([(0, y), (size[0], y)], fill=line, width=2)
    return image


def centered(draw, y, text, face, fill):
    width = draw.textlength(text, font=face)
    assert width <= W - 120, f"Başlık sığmıyor: {text}"
    draw.text(((W - width) / 2, y), text, font=face, fill=fill)


def compose(raw, title, subtitle, dark):
    image = paper((W, H), dark, 96)
    draw = ImageDraw.Draw(image)
    centered(draw, 118, title, font("black", 104), PAPER if dark else INK)
    centered(draw, 262, subtitle, font("medium", 54), GOLD_SOFT if dark else INK_SOFT)

    screen = Image.open(raw).convert("RGB")
    assert abs(screen.height - SCREEN_H) <= 2, (raw, screen.size)
    left = (W - screen.width) // 2
    box = (left, SCREEN_TOP, left + screen.width, SCREEN_TOP + screen.height)

    shadow = Image.new("L", image.size, 0)
    ImageDraw.Draw(shadow).rounded_rectangle(
        (box[0], box[1] + 18, box[2], box[3] + 18), RADIUS, fill=120 if dark else 70)
    image.paste((0, 0, 0), mask=shadow.filter(ImageFilter.GaussianBlur(26)))

    mask = Image.new("L", (screen.width * 2, screen.height * 2), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, mask.width - 1, mask.height - 1), RADIUS * 2, fill=255)
    image.paste(screen, box[:2], mask.resize(screen.size, Image.LANCZOS))
    ImageDraw.Draw(image).rounded_rectangle(
        box, RADIUS, outline=(74, 65, 57) if dark else HAIRLINE, width=3)
    return image


# Öne çıkan görseldeki küçük bulmaca: (satır, sütun, yön, kelime)
WORDS = [
    (0, 2, "A", "KARE"), (0, 2, "D", "KELİME"), (2, 0, "A", "BULMACA"),
    (1, 6, "D", "GAZETE"), (5, 1, "A", "ZEKA"),
]


def feature_graphic():
    k = 3  # büyük çizip küçültmek kenarları yumuşatır
    image = paper((1024 * k, 500 * k), False, 34 * k)
    draw = ImageDraw.Draw(image)

    letters = {}
    for row, col, direction, word in WORDS:
        for i, char in enumerate(word):
            key = (row, col + i) if direction == "A" else (row + i, col)
            assert letters.get(key, char) == char, f"Kesişim uymuyor: {word} {key}"
            letters[key] = char
    numbers = {key: i + 1 for i, key in enumerate(sorted({(r, c) for r, c, _, _ in WORDS}))}
    highlight = {(2, c) for c in range(7)}

    size, gap, x0, y0 = 62 * k, 4 * k, 556 * k, 24 * k
    draw.rounded_rectangle((x0 - 10 * k, y0 - 10 * k, 1100 * k, y0 + 7 * size + 6 * k), 16 * k, fill=INK)
    face, small = font("bold", 36 * k), font("bold", 12 * k)
    for row in range(7):
        for col in range(8):
            x, y = x0 + col * size, y0 + row * size
            cell = (x, y, x + size - gap, y + size - gap)
            char = letters.get((row, col))
            if char is None:
                draw.rounded_rectangle(cell, 7 * k, fill=(42, 36, 32))
                continue
            hot = (row, col) in highlight
            draw.rounded_rectangle(cell, 7 * k, fill=GOLD if hot else (255, 253, 249))
            draw.text(((cell[0] + cell[2]) / 2, (cell[1] + cell[3]) / 2 + 2 * k), char,
                      font=face, fill=INK, anchor="mm")
            if (row, col) in numbers:
                draw.text((x + 5 * k, y + 4 * k), str(numbers[(row, col)]), font=small, fill=INK_SOFT)

    draw.text((56 * k, 112 * k), "Kareli", font=font("black", 92 * k), fill=INK)
    draw.rectangle((60 * k, 226 * k, 132 * k, 231 * k), fill=BRASS)
    draw.text((58 * k, 252 * k), "Gazete bulmacası keyfi", font=font("bold", 36 * k), fill=INK)
    draw.text((58 * k, 306 * k), "Yeşilçam, Türkiye, genel kültür", font=font("medium", 26 * k), fill=INK_SOFT)
    draw.text((58 * k, 342 * k), "ve İngilizce kelimeler", font=font("medium", 26 * k), fill=INK_SOFT)
    return image.resize((1024, 500), Image.LANCZOS)


def main():
    for device, folder in DEVICES.items():
        target = STORE / folder
        for old in target.glob("*.png"):
            old.unlink()
        for name, raw, title, subtitle, dark in SHOTS:
            path = target / f"{name}.png"
            compose(RAW / device / f"{raw}.png", title, subtitle, dark).save(path, optimize=True)
            assert path.stat().st_size < 8_000_000, path
    graphic = feature_graphic()
    for path in (STORE / "feature_graphic_1024x500.png", ROOT / "docs/assets/feature_graphic_1024x500.png"):
        graphic.save(path, optimize=True)
    print(f"{len(DEVICES) * len(SHOTS)} ekran görüntüsü ve öne çıkan görsel hazır: {STORE}")


if __name__ == "__main__":
    main()
