## Запуск: python3 tools/cut_water.py <папка с исходниками pNN.jpg> assets/water
## Исходники называются p01.jpg, p01.1.jpg … (номер файла от пользователя).
## Вырезает чёрный фон у картинок воды и кладёт PNG в assets/water/.
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
RAW, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)

def cutout(im, thr=26):
    im = im.convert("RGB")
    a = np.asarray(im).astype(np.int16)
    mx = a.max(axis=2)
    dark = mx < thr
    h, w = dark.shape
    bg = np.zeros_like(dark)
    from collections import deque
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if dark[y, x] and not bg[y, x]:
                bg[y, x] = True; q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if dark[y, x] and not bg[y, x]:
                bg[y, x] = True; q.append((y, x))
    while q:
        y, x = q.popleft()
        for yy, xx in ((y+1, x), (y-1, x), (y, x+1), (y, x-1)):
            if 0 <= yy < h and 0 <= xx < w and dark[yy, xx] and not bg[yy, xx]:
                bg[yy, xx] = True; q.append((yy, xx))
    alpha = np.where(bg, 0, 255).astype(np.float32)
    # мягкий край: полоса у фона получает прозрачность по яркости
    bgimg = Image.fromarray((bg * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))
    band = (np.asarray(bgimg) > 0) & ~bg
    soft = np.clip((mx - 14) / 50.0, 0, 1) * 255
    alpha[band] = np.minimum(alpha[band], soft[band])
    rgba = np.dstack([a.astype(np.uint8), alpha.astype(np.uint8)])
    out = Image.fromarray(rgba, "RGBA")
    # убрать тёмную кайму: в полосе слегка высветлить нечего, просто обрезать
    return out

def crop(img, pad=2):
    bb = img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    if bb:
        bb = (max(0, bb[0]-pad), max(0, bb[1]-pad), min(img.width, bb[2]+pad), min(img.height, bb[3]+pad))
        img = img.crop(bb)
    return img

def fit(img, width):
    if img.width > width:
        img = img.resize((width, round(img.height * width / img.width)), Image.LANCZOS)
    return img

def save(img, name):
    img.save(os.path.join(OUT, name + ".png"), optimize=True)
    print(name, img.size)

def one(src, name, width):
    save(fit(crop(cutout(Image.open(os.path.join(RAW, src)))), width), name)

def grid(src, cols, rows, names, width, uniform=False):
    im = cutout(Image.open(os.path.join(RAW, src)))
    cw, ch = im.width / cols, im.height / rows
    parts = []
    for r in range(rows):
        for c in range(cols):
            parts.append(im.crop((round(c*cw), round(r*ch), round((c+1)*cw), round((r+1)*ch))))
    if uniform:
        return parts
    for p, n in zip(parts, names):
        if n:
            save(fit(crop(p), width), n)
    return parts

# Колодец (промпт 1)
for src, n in [("p01.1.jpg", "well_closed"), ("p01.2.jpg", "well_open"), ("p01.3.jpg", "well_cutaway"), ("p01.jpg", "well_blocked")]:
    one(src, n, 384)
# Домашняя цистерна (промпт 2)
for src, n in [("p02.jpg", "house_cistern_closed"), ("p02.1.jpg", "house_cistern_open"), ("p02.2.jpg", "house_cistern_cutaway")]:
    one(src, n, 384)
# Общая цистерна (промпт 3)
for src, n in [("p03.jpg", "cistern_summer"), ("p03.1.jpg", "cistern_rain"), ("p03.2.jpg", "cistern_empty")]:
    one(src, n, 512)
# Разрезы (промпт 4)
for src, n in [("p04.4.jpg", "cistern_cut_full"), ("p04.jpg", "cistern_cut_half"), ("p04.5.jpg", "cistern_cut_low"),
               ("p04.1.jpg", "cistern_cut_leak"), ("p04.2.jpg", "cistern_cut_chalk"), ("p04.3.jpg", "cistern_cut_granary")]:
    one(src, n, 640)
# Водоём (файлы 06 = промпт 5)
for src, n in [("p06.2.jpg", "pool_full"), ("p06.jpg", "pool_half"), ("p06.1.jpg", "pool_dry")]:
    one(src, n, 512)
# У сухого водоёма ступени нарисованы с другой стороны: отражаем, чтобы совпал с остальными.
from PIL import ImageOps
p = os.path.join(OUT, "pool_dry.png")
ImageOps.mirror(Image.open(p)).save(p, optimize=True)
# Плитки (файл 7 = промпт 6): лист 4×4
grid("p07.jpg", 4, 4, [
    "channel_ne_dry", "channel_nw_dry", "channel_turn_dry", "channel_tee_dry",
    "channel_ne_wet", "channel_nw_wet", "channel_turn_wet", "channel_tee_wet",
    "channel_end", "catchment_dry", "catchment_wet", "settling_dry",
    "settling_wet", "settling_silted", "channel_broken", "street_gutter"], 256)
# Носильщики (файл 8 = промпт 7): 2 строки × 8 кадров, кадры одного размера
parts = grid("p08.jpg", 8, 2, [], 0, uniform=True)
for row, n in [(0, "walker_water_woman"), (1, "walker_water_donkey")]:
    frames = parts[row*8:(row+1)*8]
    fw = max(f.width for f in frames); fh = max(f.height for f in frames)
    sheet = Image.new("RGBA", (fw * 8, fh), (0, 0, 0, 0))
    for k, f in enumerate(frames):
        sheet.paste(f, (k * fw, 0))
    # обрезка по высоте общая, ширина кадра сохраняется
    bb = sheet.getchannel("A").getbbox()
    sheet = sheet.crop((0, bb[1], sheet.width, bb[3]))
    save(sheet, n)
# Значки (файл 9 = промпт 8): 4×2
icons = grid("p09.jpg", 4, 2, [], 0, uniform=True)
names = ["jar_full", "jar_half", "jar_empty", "drop", "rain", "drought", "leak", "silt"]
sheet = Image.new("RGBA", (64 * 8, 64), (0, 0, 0, 0))
for k, ic in enumerate(icons):
    ic = crop(ic)
    s = 64 / max(ic.size)
    ic = ic.resize((max(1, round(ic.width * s)), max(1, round(ic.height * s))), Image.LANCZOS)
    save(ic, "icon_" + names[k])
    sheet.paste(ic, (k * 64 + (64 - ic.width) // 2, (64 - ic.height) // 2))
save(sheet, "water_icons")
# Макет (файл 10 = промпт 9) — только для сравнения, в игру не идёт
one("p10.jpg", "water_mockup", 1280)
# Водоём Гивона (файл 11 = промпт 10) — монумент на будущее
one("p11.1.jpg", "gibeon_pool", 768)
one("p11.jpg", "gibeon_pool_cutaway", 768)
