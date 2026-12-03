"""Portal Forever logosu, TranslateForever logosuyla aynı aileden: üstte PORTAL, ortada mavi parlayan amblem
içinde altın çerçeveli, kemerli bir büyü kapısı (içinde dönen mor-mavi girdap), altta FOREVER. Tamamen kodla
çizilir; başka bir görsel kullanılmaz. TranslateForever\\docs\\logo\\make_logo.py'nin yöntemi ve ölçüleri.

    python tools/make_logo.py

Çıktılar:
    media/PortalForever_logo.png       800x800, başlıklı logo
    media/PortalForever_logo-400.png   400x400
    PortalForever/Media/Logo.tga       128x128 oyun simgesi (sadece amblem): pencere, addon listesi, boştaki çubuk
    media/icon_preview.png             simgenin 2 kat büyütülmüş önizlemesi
"""
import math
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, "media")
S = 4                       # 400'lük tasarım 1600'de çizilir
W = 400 * S
FONTS = os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts")
CX, CY, R = 200, 206, 104   # amblem merkezi ve yarıçapı (400'lük ölçekte)


def P(v):
    return v * S


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), P(size))


def solid(color):
    return Image.new("RGB", (W, W), color)


def vgrad(stops, top, bottom):
    """top..bottom arasında dikey renk geçişi; dışı uç renklerle dolu."""
    img = Image.new("RGB", (1, W))
    for y in range(W):
        t = 0.0 if y <= top else 1.0 if y >= bottom else (y - top) / (bottom - top)
        for i in range(len(stops) - 1):
            p0, c0 = stops[i]
            p1, c1 = stops[i + 1]
            if p0 <= t <= p1:
                k = (t - p0) / (p1 - p0) if p1 > p0 else 0
                img.putpixel((0, y), tuple(round(a + (b - a) * k) for a, b in zip(c0, c1)))
                break
    return img.resize((W, W), Image.NEAREST)


def radial(center, radius, inner, outer, power=1.0):
    small = 256
    img = Image.new("RGB", (small, small))
    px = img.load()
    cx, cy, rr = center[0] / 400 * small, center[1] / 400 * small, radius / 400 * small
    for y in range(small):
        for x in range(small):
            t = min(1.0, math.hypot(x - cx, y - cy) / rr) ** power
            px[x, y] = tuple(round(a + (b - a) * t) for a, b in zip(inner, outer))
    return img.resize((W, W), Image.BICUBIC)


def circle(r, cx=CX, cy=CY):
    m = Image.new("L", (W, W), 0)
    ImageDraw.Draw(m).ellipse((P(cx - r), P(cy - r), P(cx + r), P(cy + r)), fill=255)
    return m


def ring(r_out, r_in, cx=CX, cy=CY):
    return ImageChops.subtract(circle(r_out, cx, cy), circle(r_in, cx, cy))


def grow(mask, px):
    return mask.filter(ImageFilter.GaussianBlur(P(px) / 2)).point(lambda v: 255 if v > 24 else 0) \
        .filter(ImageFilter.GaussianBlur(S / 2))


def blur(mask, px):
    return mask.filter(ImageFilter.GaussianBlur(P(px)))


def put(base, mask, fill, opacity=255):
    if opacity < 255:
        mask = mask.point(lambda v: v * opacity // 255)
    base.paste(fill if isinstance(fill, Image.Image) else solid(fill), (0, 0), mask)


def glow(base, mask, color, strength=1.0):
    """Ekran (screen) karışımıyla parlama ekler."""
    layer = Image.new("RGB", (W, W), (0, 0, 0))
    layer.paste(solid(color), (0, 0), mask.point(lambda v: min(255, int(v * strength))))
    return ImageChops.screen(base, layer)


def drop_shadow(base, mask, dy=4, size=5, opacity=190):
    sh = ImageChops.offset(blur(mask, size), 0, round(P(dy)))
    put(base, sh, (0, 0, 0), opacity)


# ---------------- arka plan ----------------
img = radial((200, 190), 300, (40, 36, 48), (6, 6, 9), power=1.2)
img = glow(img, blur(circle(R + 30), 26), (20, 70, 150), 0.55)          # amblemin arkasında hafif mavi ışık

# ---------------- amblem (TranslateForever ile aynı madalyon) ----------------
drop_shadow(img, circle(R + 2), dy=6, size=8, opacity=200)
img = glow(img, blur(ring(R + 6, R - 8), 7), (80, 180, 255), 1.0)          # dış parlama halkası
put(img, circle(R + 1), (10, 18, 34))
put(img, ring(R + 1, R - 2), vgrad([(0, (255, 238, 176)), (1, (140, 92, 26))], P(CY - R), P(CY + R)))
put(img, ring(R - 2, R - 15), vgrad([(0, (200, 236, 255)), (0.4, (92, 160, 236)), (1, (22, 52, 118))],
                                    P(CY - R), P(CY + R)))
img = glow(img, blur(ring(R - 4, R - 13), 2), (90, 190, 255), 0.6)
dots = Image.new("L", (W, W), 0)                                           # halkadaki altın baklava süsleri
dd = ImageDraw.Draw(dots)
for i in range(16):
    a = math.radians(i * 22.5)
    x, y = CX + (R - 8.5) * math.cos(a), CY + (R - 8.5) * math.sin(a)
    big = 3.4 if i % 4 == 0 else 2.2
    dd.polygon([(P(x + big * math.cos(a)), P(y + big * math.sin(a))),
                (P(x - big * 0.6 * math.sin(a)), P(y + big * 0.6 * math.cos(a))),
                (P(x - big * math.cos(a)), P(y - big * math.sin(a))),
                (P(x + big * 0.6 * math.sin(a)), P(y - big * 0.6 * math.cos(a)))], fill=255)
put(img, grow(dots, 1), (40, 24, 6))
put(img, dots, vgrad([(0, (255, 240, 180)), (1, (196, 140, 50))], P(CY - R), P(CY + R)))
put(img, ring(R - 15, R - 19), vgrad([(0, (255, 236, 170)), (1, (150, 100, 30))], P(CY - R), P(CY + R)))
put(img, circle(R - 19), radial((CX, CY - 18), R - 10, (70, 160, 255), (8, 28, 84), power=0.9))
img = glow(img, blur(ring(R - 19, R - 27), 3), (110, 200, 255), 0.75)      # iç kenar ışığı


# ---------------- büyü kapısı ----------------
# Kemerli kapı: alt kısmı dikdörtgen, üstü yarım daire. Konuşma balonları gibi diskten biraz taşar.
AX, AW = 200, 50            # kapının ortası ve yarı genişliği
ATOP, ABOT = 130, 284       # kemerin tepesi ve kapının altı
ARC_CY = ATOP + AW          # üst yarım dairenin merkezi


def arch(grow_by=0.0):
    m = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(m)
    w, top, bot = AW + grow_by, ATOP - grow_by, ABOT + grow_by
    d.ellipse((P(AX - w), P(top), P(AX + w), P(top + 2 * w)), fill=255)
    d.rectangle((P(AX - w), P(top + w), P(AX + w), P(bot)), fill=255)
    return m


def swirl():
    """Kapının içindeki girdap: logaritmik sarmal kollar; mor kenar, mavi gövde, camgöbeği kollar, beyaz göz."""
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / S
    cx, cy = AX, ARC_CY + 22
    nx, ny = (xx - cx) / (AW * 1.05), (yy - cy) / (AW * 1.75)
    r = np.clip(np.hypot(nx, ny), 0.0, 1.0)
    th = np.arctan2(ny, nx)
    lr = np.log(np.maximum(r, 0.02))
    arm1 = (0.5 + 0.5 * np.sin(3 * th - 4.4 * lr + 0.4)) ** 3
    arm2 = (0.5 + 0.5 * np.sin(5 * th - 7.0 * lr - 0.6)) ** 8

    def mix(a, b, t):
        t = t[..., None]
        return a * (1 - t) + b * t

    violet, blue = np.array([88, 22, 158], np.float32), np.array([48, 110, 255], np.float32)
    cyan, lilac = np.array([150, 240, 255], np.float32), np.array([196, 132, 255], np.float32)
    white, deep = np.array([255, 255, 255], np.float32), np.array([18, 4, 40], np.float32)
    body = np.clip((1 - r) / 0.95, 0, 1)
    c = mix(violet, blue, body * body * (3 - 2 * body))
    c = mix(c, cyan, arm1 * (0.45 + 0.55 * (1 - r)))
    c = mix(c, lilac, arm2 * 0.3 * r)
    c = mix(c, white, np.exp(-(r / 0.26) ** 2))
    edge = np.clip((r - 0.78) / 0.22, 0, 1)
    c = mix(c, deep, edge * edge * (3 - 2 * edge) * 0.65)
    return Image.fromarray(np.clip(c, 0, 255).astype(np.uint8), "RGB")


gold_rim = vgrad([(0, (255, 234, 160)), (1, (140, 92, 26))], P(ATOP), P(ABOT))
door = arch()
img = glow(img, blur(arch(6), 10), (150, 90, 255), 0.85)                   # kapının çevresine mor ışık
drop_shadow(img, arch(4), dy=4, size=5, opacity=220)
put(img, grow(door, 7.5), (40, 24, 6))                                     # koyu dış kenar
put(img, grow(door, 6), gold_rim)                                          # altın çerçeve
# çerçevenin üstünde taş bloklarını ayıran ince koyu çizgiler (kemerde ışınsal, yanlarda yatay)
seams = Image.new("L", (W, W), 0)
sd = ImageDraw.Draw(seams)
for k in range(1, 8):
    if k == 4:
        continue                                                           # tepede kilit taşı var
    a = math.pi + k * math.pi / 8
    sd.line([(P(AX + AW * math.cos(a)), P(ARC_CY + AW * math.sin(a))),
             (P(AX + (AW + 6) * math.cos(a)), P(ARC_CY + (AW + 6) * math.sin(a)))], fill=255, width=round(P(1.1)))
for y in range(ARC_CY + 24, ABOT, 26):
    for side in (-1, 1):
        sd.line([(P(AX + side * AW), P(y)), (P(AX + side * (AW + 6)), P(y))], fill=255, width=round(P(1.1)))
put(img, ImageChops.multiply(seams, grow(door, 6)), (70, 44, 12), 200)
put(img, door, (14, 4, 30))
put(img, door, swirl())
img = glow(img, blur(ImageChops.subtract(door, grow(arch(-4), 0.1)), 2), (170, 120, 255), 0.7)  # iç kenar ışığı

# kilit taşı: tepede altın baklava
key = Image.new("L", (W, W), 0)
kx, ky = AX, ATOP - 3
ImageDraw.Draw(key).polygon([(P(kx), P(ky - 9)), (P(kx + 7), P(ky)), (P(kx), P(ky + 9)), (P(kx - 7), P(ky))], fill=255)
drop_shadow(img, key, dy=2, size=2, opacity=200)
put(img, grow(key, 1.6), (40, 24, 6))
put(img, key, vgrad([(0, (255, 248, 200)), (0.5, (250, 206, 96)), (1, (160, 100, 26))], P(ky - 9), P(ky + 9)))

# eşik: kapının altında altın basamak
step = Image.new("L", (W, W), 0)
ImageDraw.Draw(step).rounded_rectangle((P(AX - AW - 13), P(ABOT + 2), P(AX + AW + 13), P(ABOT + 12)),
                                       radius=P(4), fill=255)
drop_shadow(img, step, dy=3, size=3, opacity=220)
put(img, grow(step, 1.6), (40, 24, 6))
put(img, step, vgrad([(0, (255, 238, 176)), (1, (140, 92, 26))], P(ABOT + 2), P(ABOT + 12)))
shine = ImageChops.subtract(step, ImageChops.offset(step, 0, round(P(1.6))))
put(img, shine, (255, 255, 240), 160)

# büyü parıltıları
spark = Image.new("L", (W, W), 0)
sd = ImageDraw.Draw(spark)
for (x, y, r) in [(146, 150, 1.6), (262, 160, 1.3), (138, 252, 1.2), (266, 258, 1.6), (232, 196, 1.2), (176, 236, 1.0)]:
    sd.ellipse((P(x - r), P(y - r), P(x + r), P(y + r)), fill=255)
img = glow(img, blur(spark, 1.5), (190, 230, 255), 1.6)
img = glow(img, spark, (255, 255, 255), 1.0)
# girdabın gözünde dört kollu parıltı
star = Image.new("L", (W, W), 0)
st = ImageDraw.Draw(star)
sx, sy = AX, ARC_CY + 22
st.polygon([(P(sx), P(sy - 16)), (P(sx + 2), P(sy)), (P(sx), P(sy + 16)), (P(sx - 2), P(sy))], fill=255)
st.polygon([(P(sx - 16), P(sy)), (P(sx), P(sy - 2)), (P(sx + 16), P(sy)), (P(sx), P(sy + 2))], fill=255)
img = glow(img, blur(star, 2), (200, 220, 255), 1.0)
img = glow(img, star, (255, 255, 255), 0.9)

emblem = img.copy()          # oyun simgesi için başlıksız hali


# ---------------- başlık yazıları (TranslateForever ile aynı) ----------------
TITLE_FONT = "FELIXTI.TTF"  # Felix Titling: klasik Roma büyük harfleri
WEIGHT = 1.2                # ince yazı tipini kalınlaştırma (400'lük px)
SPACING = 3                 # harf aralığı (400'lük px)


def title(base, word, baseline, big, small, max_width=372):
    """İlk harfi biraz büyük büyük harfler; altın renk, koyu kenar ve gölge."""
    stroke = round(P(WEIGHT))
    while True:
        fb, fs = font(TITLE_FONT, big), font(TITLE_FONT, small)
        width = fb.getlength(word[0]) + fs.getlength(word[1:]) + P(SPACING) * (len(word) - 1) + 2 * stroke
        if width <= P(max_width):
            break
        big, small = big * 0.97, small * 0.97
    m = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(m)
    x = (W - width) / 2 + stroke
    for i, ch in enumerate(word):
        f = fb if i == 0 else fs
        d.text((x, P(baseline)), ch, font=f, fill=255, anchor="ls", stroke_width=stroke, stroke_fill=255)
        x += f.getlength(ch) + P(SPACING)
    cap_top = P(baseline) + fb.getbbox(word[0], anchor="ls")[1]
    outer = grow(m, 5)
    drop_shadow(base, outer, dy=4, size=4, opacity=230)
    put(base, outer, (26, 14, 4))
    put(base, grow(m, 2.2), vgrad([(0, (255, 226, 140)), (1, (120, 74, 18))], cap_top, P(baseline)))
    fill = vgrad([(0, (255, 252, 226)), (0.42, (250, 214, 110)), (0.55, (214, 156, 52)), (1, (150, 90, 22))],
                 cap_top, P(baseline))
    put(base, m, fill)
    shine = ImageChops.subtract(m, ImageChops.offset(m, 0, round(P(1.6))))   # üst kenarda ince parlaklık
    put(base, shine, (255, 255, 240), 150)


title(img, "PORTAL", 112, 58, 50)
title(img, "FOREVER", 362, 62, 54)

os.makedirs(MEDIA, exist_ok=True)
img.resize((800, 800), Image.LANCZOS).save(os.path.join(MEDIA, "PortalForever_logo.png"), optimize=True)
img.resize((400, 400), Image.LANCZOS).save(os.path.join(MEDIA, "PortalForever_logo-400.png"), optimize=True)


# ---------------- oyun simgesi ----------------
def write_tga(path, image):
    """32 bit, sıkıştırmasız, sol üstten başlayan (0x28) BGRA: oyunun okuduğu biçim."""
    rgba = image.convert("RGBA")
    w, h = rgba.size
    header = bytearray(18)
    header[2] = 2
    header[12:14] = w.to_bytes(2, "little")
    header[14:16] = h.to_bytes(2, "little")
    header[16] = 32
    header[17] = 0x28
    r, g, b, a = rgba.split()
    with open(path, "wb") as f:
        f.write(bytes(header) + Image.merge("RGBA", (b, g, r, a)).tobytes())


half = R + 16                # amblem ve ışığı kareyi doldursun
box = tuple(round(P(v)) for v in (CX - half, CY - half - 4, CX + half, CY + half - 4))
icon = emblem.crop(box).resize((128, 128), Image.LANCZOS)
write_tga(os.path.join(ROOT, "PortalForever", "Media", "Logo.tga"), icon)
icon.resize((256, 256), Image.NEAREST).save(os.path.join(MEDIA, "icon_preview.png"))
print("ok")
