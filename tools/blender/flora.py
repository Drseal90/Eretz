"""Питомник ERETZ: выращивает в Blender настоящие модели деревьев и кустов.

Запуск (из папки проекта):
    blender -b -P tools/blender/flora.py
    blender -b -P tools/blender/flora.py -- --only=olive --shot=C:/tmp/olive.png
(--only=<порода> — только посмотреть породу, файлы не трогаются; --shot=<файл> —
снимок моделей, --far-shot=<файл> — снимок облегчённых копий, --gap=<клеток> — шаг
между моделями на снимке.)

Что получается:
    assets/flora/<порода>.glb — модели для игры: в каждом файле четыре разных
        дерева породы (<порода>_1 … <порода>_4), у каждого две части: «kora»
        (ствол, сучья, ветки) и «listva» (листья); и к каждому — облегчённая
        копия для дальнего вида (<порода>_1_far …): то же дерево, но без мелких
        веток и с листвой покрупнее;
    blender/flora.blend — все модели рядом, с краской и листвой: открыть, смотреть,
        править.

Как растёт дерево. Ствол и главные сучья ставятся по рецепту породы; дальше ветви
сами тянутся к свету — к точкам, рассыпанным по форме кроны (так растут настоящие
деревья: ветка идёт туда, где свободно). Толщина ветки складывается из толщин тех
веток, что из неё растут. На концах веток — листья: изогнутые листы с картинкой
веточки этой породы; черенок веточки (низ картинки) сидит на конце ветки. Картинка —
blender/flora_leaves.png: лист веточек руководителя, его сохраняет
tools/dump_leaves.gd. У сосны и тамариска четыре дерева — четыре возраста и облика
(FORMS), по листам форм руководителя. Пальма собирается отдельно: ствол в кольцах, венец перистых
листьев, сухая «юбка» и гроздья фиников.

Размеры в рецептах — в долях высоты дерева; модель выходит в клетках карты
(1 единица Blender = 1 клетка). Краска вершин: цвет — оттенок коры или листвы,
прозрачность — насколько часть дрожит на ветру (0 — древесина).

После правки моделей: в игре выполнить импорт (Godot_Console.exe --headless --path .
--import).
"""
import math
import os
import random
import sys

import bpy
import numpy as np
from mathutils import Vector

TAU = math.pi * 2.0
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
# Порядок пород — порядок рядов на картинке листвы (как SPECIES в view/flora.gd).
ROWS = ["olive", "oak", "pine", "cypress", "fig", "pomegranate", "acacia", "tamarisk", "palm",
        "sage", "burnet", "broom", "oleander"]
CLUMPS = 4
SHAPES = 4
UP = Vector((0.0, 0.0, 1.0))

# Рецепты пород.
# tall — высота модели в клетках; fork — где ствол расходится; leader — докуда ствол
# идёт сквозь крону (0 — кончается в развилке); thick — толщина ствола у земли;
# gnarl — кривизна ствола; lean — наклон; flute — желобчатость ствола; flare — комель;
# crown, low, wide — форма кроны, откуда начинается, радиус; limbs — главные сучья;
# stems — стволики куста от земли; seeds — сколько точек света в кроне;
# step, reach, kill — шаг роста, откуда ветка «видит» свет, когда свет «занят»;
# rise — тяга вверх (минус — вниз); wander — извилистость; power — закон толщины;
# cards — сколько пучков листвы, card — размер пучка; stance — как пучок сидит:
# spray — веером вдоль ветки, up — стоймя, droop — свисает; bark — цвет коры.
SPECIES = {
    "olive": dict(tall=1.22, fork=0.22, leader=0.0, thick=0.072, gnarl=0.060, lean=0.10, flute=0.22, flare=1.8,
                  crown="lumps", low=0.30, wide=0.50, limbs=4, stems=0, seeds=210, step=0.050, reach=0.30, kill=0.082,
                  rise=0.05, wander=0.38, power=2.0, cards=130, card=0.215, stance="spray",
                  bark=(0.47, 0.42, 0.35)),
    "oak": dict(tall=2.05, fork=0.26, leader=0.0, thick=0.058, gnarl=0.030, lean=0.05, flute=0.08, flare=1.6,
                crown="dome", low=0.29, wide=0.50, limbs=5, stems=0, seeds=260, step=0.048, reach=0.28, kill=0.075,
                rise=0.10, wander=0.25, power=2.0, cards=185, card=0.185, stance="spray",
                bark=(0.40, 0.34, 0.28)),
    "pine": dict(tall=2.30, fork=0.44, leader=0.78, thick=0.042, gnarl=0.035, lean=0.12, flute=0.0, flare=1.45,
                 crown="cloud", low=0.46, wide=0.40, limbs=5, stems=0, seeds=170, step=0.046, reach=0.26, kill=0.080,
                 rise=0.16, wander=0.22, power=2.15, cards=115, card=0.170, stance="spray",
                 bark=(0.50, 0.37, 0.30)),
    "cypress": dict(tall=2.65, fork=0.08, leader=0.95, thick=0.036, gnarl=0.0, lean=0.02, flute=0.0, flare=1.35,
                    crown="cone", low=0.07, wide=0.135, limbs=0, stems=0, seeds=230, step=0.032, reach=0.14, kill=0.045,
                    rise=0.85, wander=0.10, power=2.5, cards=190, card=0.130, stance="up",
                    bark=(0.42, 0.35, 0.29)),
    "fig": dict(tall=1.15, fork=0.15, leader=0.0, thick=0.056, gnarl=0.050, lean=0.08, flute=0.05, flare=1.5,
                crown="dome", low=0.20, wide=0.62, limbs=5, stems=0, seeds=170, step=0.055, reach=0.32, kill=0.095,
                rise=0.04, wander=0.30, power=2.0, cards=95, card=0.250, stance="spray",
                bark=(0.52, 0.49, 0.44)),
    "pomegranate": dict(tall=0.85, fork=0.11, leader=0.0, thick=0.048, gnarl=0.050, lean=0.08, flute=0.10, flare=1.4,
                        crown="ball", low=0.22, wide=0.46, limbs=5, stems=0, seeds=150, step=0.055, reach=0.30, kill=0.090,
                        rise=0.10, wander=0.35, power=2.0, cards=85, card=0.225, stance="spray",
                        bark=(0.48, 0.40, 0.33), fruit=(0.78, 0.17, 0.10), fruits=11),
    "acacia": dict(tall=1.35, fork=0.36, leader=0.0, thick=0.052, gnarl=0.060, lean=0.18, flute=0.06, flare=1.5,
                   crown="umbrella", low=0.74, wide=0.66, limbs=5, stems=0, seeds=220, step=0.052, reach=0.30, kill=0.080,
                   rise=-0.02, wander=0.30, power=2.0, cards=120, card=0.230, stance="flat",
                   bark=(0.42, 0.35, 0.29)),
    "tamarisk": dict(tall=1.25, fork=0.18, leader=0.0, thick=0.058, gnarl=0.060, lean=0.14, flute=0.10, flare=1.5,
                     crown="ball", low=0.26, wide=0.46, limbs=4, stems=0, seeds=170, step=0.052, reach=0.30, kill=0.085,
                     rise=0.06, wander=0.34, power=2.0, cards=110, card=0.215, stance="droop",
                     bark=(0.45, 0.37, 0.32)),
    "palm": dict(tall=2.85, fork=0.84, thick=0.026, lean=0.10, wide=0.44, fronds=24, crown="fronds",
                 bark=(0.50, 0.42, 0.32), fruit=(0.86, 0.52, 0.16)),
    "sage": dict(tall=0.38, fork=0.0, leader=0.0, thick=0.030, gnarl=0.0, lean=0.0, flute=0.0, flare=1.0,
                 crown="mound", low=0.0, wide=0.80, limbs=0, stems=7, seeds=70, step=0.085, reach=0.40, kill=0.14,
                 rise=0.10, wander=0.30, power=2.2, cards=30, card=0.50, stance="spray",
                 bark=(0.36, 0.31, 0.25)),
    "burnet": dict(tall=0.28, fork=0.0, leader=0.0, thick=0.034, gnarl=0.0, lean=0.0, flute=0.0, flare=1.0,
                   crown="mound", low=0.0, wide=0.95, limbs=0, stems=8, seeds=90, step=0.085, reach=0.40, kill=0.13,
                   rise=0.0, wander=0.45, power=2.0, cards=28, card=0.55, stance="spray",
                   bark=(0.36, 0.31, 0.25)),
    "broom": dict(tall=0.51, fork=0.0, leader=0.0, thick=0.022, gnarl=0.0, lean=0.0, flute=0.0, flare=1.0,
                  crown="mound", low=0.0, wide=0.70, limbs=0, stems=11, seeds=70, step=0.090, reach=0.40, kill=0.14,
                  rise=0.30, wander=0.15, power=2.6, cards=34, card=0.46, stance="up",
                  bark=(0.40, 0.42, 0.30)),
    "oleander": dict(tall=0.62, fork=0.0, leader=0.0, thick=0.026, gnarl=0.0, lean=0.0, flute=0.0, flare=1.0,
                     crown="mound", low=0.0, wide=0.62, limbs=0, stems=9, seeds=70, step=0.085, reach=0.40, kill=0.14,
                     rise=0.25, wander=0.20, power=2.4, cards=34, card=0.44, stance="up",
                     bark=(0.36, 0.31, 0.25)),
}

# Возрасты и облики: поправки к рецепту породы для дерева с этим номером. size — рост
# рядом с самым высоким деревом породы; sweep — ствол заметно наклонён (ветер), carry —
# насколько крона уходит за наклоном ствола. Сосна и тамариск — по листам форм
# руководителя: молодое дерево, зрелое, наклонённое ветром, старое.
FORMS = {
    # Сосна: молодая — пирамидкой до земли; зрелая — голый ствол и крона облаком;
    # наклонённая ветром; старая — высокий ствол и плоский зонт.
    "pine": [
        dict(size=0.62, crown="cone", fork=0.12, leader=0.96, low=0.12, wide=0.27, limbs=0, lean=0.03, gnarl=0.01,
             seeds=190, reach=0.18, kill=0.060, step=0.040, cards=120, card=0.150, rise=0.25, thick=0.036),
        dict(size=0.86, crown="cloud", fork=0.50, leader=0.80, low=0.50, wide=0.36, lean=0.08, gnarl=0.05),
        dict(size=0.90, crown="cloud", fork=0.50, leader=0.72, low=0.52, wide=0.40, lean=0.34, sweep=True, carry=1.25,
             gnarl=0.03, thick=0.044),
        dict(size=1.0, crown="umbrella", fork=0.64, leader=0.0, low=0.72, wide=0.54, lean=0.07, gnarl=0.04, limbs=5,
             thick=0.046, seeds=210, cards=130, card=0.180, rise=0.04),
    ],
    # Тамариск: молодой — куст в несколько стволиков; зрелый — короткий толстый ствол и
    # широкая плакучая крона; наклонённый; старый — в несколько стволов, ветви до земли.
    "tamarisk": [
        dict(size=0.62, stems=5, crown="ball", fork=0.0, low=0.10, wide=0.30, thick=0.030, cards=70, card=0.240,
             seeds=110, rise=0.20),
        dict(size=0.86, crown="weep", fork=0.20, low=0.22, wide=0.50, thick=0.066, limbs=4, rise=-0.02),
        dict(size=0.84, crown="weep", fork=0.24, low=0.24, wide=0.46, thick=0.070, lean=0.30, sweep=True, carry=1.0,
             limbs=4, rise=-0.02, gnarl=0.04),
        dict(size=1.0, crown="weep", fork=0.11, low=0.14, wide=0.62, thick=0.078, limbs=3, seeds=230, cards=150,
             card=0.230, rise=-0.05, flute=0.18, flare=1.9),
    ],
}


def lerp(a, b, t):
    return a + (b - a) * t


def clamp(x, lo, hi):
    return max(lo, min(hi, x))


class Parts:
    """Сырые части модели: вершины, грани и краска, отдельно кора и листва."""

    def __init__(self):
        self.verts = []
        self.normals = []
        self.colors = []
        self.uvs = []
        self.faces = []
        self.kinds = []

    def vert(self, at, normal, color, uv=(0.0, 0.0)):
        self.verts.append(tuple(at))
        self.normals.append(tuple(normal))
        self.colors.append(color)
        self.uvs.append(uv)
        return len(self.verts) - 1

    def face(self, a, b, c, kind):
        self.faces.append((a, b, c))
        self.kinds.append(kind)


# --- Форма кроны ---

def crown_point(spec, rng, lumps, inner):
    """Точка света в кроне по её форме; inner — в глубине кроны."""
    wide = spec["wide"]
    low = spec["low"]
    a = rng.uniform(0.0, TAU)
    shell = rng.uniform(0.20, 0.60) if inner else rng.uniform(0.70, 1.0)
    kind = spec["crown"]
    if kind == "cone":
        # Кипарис: шире всего на трети высоты, кверху сходит в остриё.
        t = rng.random()
        r = wide * (lerp(0.55, 1.0, t / 0.3) if t < 0.3 else pow(1.0 - (t - 0.3) / 0.7, 0.8))
        return Vector((math.cos(a) * r * shell, math.sin(a) * r * shell, lerp(low, 0.97, t)))
    if kind == "umbrella":
        # Акация: плоский зонт, края чуть свисают.
        r = wide * math.sqrt(rng.random()) * (0.6 if inner else 1.0)
        return Vector((math.cos(a) * r, math.sin(a) * r, lerp(low, 0.95, rng.random()) - 0.12 * (r / wide) ** 2))
    if kind == "mound":
        # Куст: приземистая подушка.
        lift = rng.uniform(0.0, 1.0)
        r = wide * 0.5 * math.sqrt(1.0 - lift * lift * 0.8) * shell
        return Vector((math.cos(a) * r, math.sin(a) * r, 0.16 + lift * 0.56))
    if kind == "lumps":
        # Маслина: крона из трёх неровных куп.
        c = lumps[rng.randrange(len(lumps))]
        lift = rng.uniform(-0.5, 1.0)
        r = wide * 0.56 * math.sqrt(max(1.0 - lift * lift, 0.05)) * shell
        return Vector((c.x + math.cos(a) * r, c.y + math.sin(a) * r, clamp(c.z + lift * (1.0 - low) * 0.42, low, 0.97)))
    if kind == "cloud":
        # Сосна: крона облаком, плоская снизу.
        lift = rng.uniform(-0.15, 1.0)
        r = wide * math.sqrt(max(1.0 - lift * lift, 0.05)) * shell
        return Vector((math.cos(a) * r, math.sin(a) * r, lerp(low + 0.10, 0.96, (lift + 0.15) / 1.15)))
    if kind == "weep":
        # Тамариск: широкий купол, края свисают к земле.
        lift = rng.uniform(-0.2, 1.0)
        r = wide * math.sqrt(max(1.0 - lift * lift, 0.05)) * shell
        base = low + (1.0 - low) * 0.40
        z = base + lift * (0.96 - base) - 0.34 * (1.0 - low) * (r / wide) ** 2
        return Vector((math.cos(a) * r, math.sin(a) * r, max(z, 0.10)))
    if kind == "ball":
        lift = rng.uniform(-0.8, 1.0)
        r = wide * math.sqrt(max(1.0 - lift * lift, 0.05)) * shell
        mid = (low + 1.0) * 0.5
        return Vector((math.cos(a) * r, math.sin(a) * r, mid + lift * (1.0 - mid) * 0.93))
    # Купол: дуб, смоковница.
    lift = rng.uniform(-0.25, 1.0)
    r = wide * math.sqrt(max(1.0 - lift * lift, 0.05)) * shell
    base = low + (1.0 - low) * 0.30
    return Vector((math.cos(a) * r, math.sin(a) * r, base + lift * (0.96 - base)))


# --- Остов: ствол, сучья и ветви, что тянутся к свету ---

class Skeleton:
    def __init__(self):
        self.at = []
        self.parent = []

    def add(self, at, parent):
        self.at.append(Vector(at))
        self.parent.append(parent)
        return len(self.at) - 1

    def line(self, points, parent):
        """Цепочка узлов по точкам; возвращает номер последнего."""
        for p in points:
            parent = self.add(p, parent)
        return parent


def curve(a, b, c, step):
    """Точки по дуге от a через изгиб b к c с шагом step (без самой a)."""
    count = max(2, int(round(((b - a).length + (c - b).length) / step)))
    out = []
    for k in range(1, count + 1):
        t = k / count
        out.append(a * (1 - t) ** 2 + b * (2 * t * (1 - t)) + c * (t * t))
    return out


def start_tree(spec, rng, seeds):
    """Ствол и главные сучья дерева."""
    sk = Skeleton()
    step = spec["step"]
    lean = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0.0)) * spec["lean"]
    if spec.get("sweep"):
        # Дерево, наклонённое ветром: наклон в полную силу, крона уходит за стволом.
        lean = lean.normalized() * spec["lean"] if lean.length > 1e-6 else Vector((spec["lean"], 0.0, 0.0))
    carry = spec.get("carry", 0.0)
    if carry:
        for p in seeds:
            p.x += lean.x * carry
            p.y += lean.y * carry
    top_z = max(spec["fork"], spec["leader"])
    # Ствол: от земли до развилки (или до вершины, если ствол идёт сквозь крону).
    knots = [Vector((0.0, 0.0, 0.0))]
    count = max(2, int(round(top_z / 0.15)))
    for k in range(1, count + 1):
        f = k / count
        wobble = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0.0)) * spec["gnarl"] * (1.0 if k < count else 0.3)
        knots.append(Vector((lean.x * f, lean.y * f, top_z * f)) + wobble)
    trunk = []
    per = max(2, int(round(top_z / count / step)))
    for i in range(len(knots) - 1):
        p0 = knots[max(i - 1, 0)]
        p1 = knots[i]
        p2 = knots[i + 1]
        p3 = knots[min(i + 2, len(knots) - 1)]
        for s in range(1, per + 1):
            t = s / per
            trunk.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    root = sk.add((0.0, 0.0, 0.0), -1)
    ids = [root]
    for p in trunk:
        ids.append(sk.add(p, ids[-1]))
    # Главные сучья: каждый тянется к своей доле кроны.
    limbs = spec["limbs"]
    for k in range(limbs):
        a = TAU * (k + rng.uniform(0.2, 0.8)) / limbs
        if spec["leader"] > spec["fork"]:
            # Сучья отходят от ствола на разной высоте.
            f = lerp(spec["fork"], spec["leader"] * 0.92, (k + rng.uniform(0.0, 0.6)) / limbs) / top_z
        else:
            f = 1.0 - rng.uniform(0.0, 0.10)
        base = ids[clamp(int(round(f * (len(ids) - 1))), 1, len(ids) - 1)]
        start = sk.at[base]
        total = Vector((0.0, 0.0, 0.0))
        n = 0
        for p in seeds:
            turn = math.atan2(p.y - start.y, p.x - start.x) - a
            turn = (turn + math.pi) % TAU - math.pi
            if abs(turn) < math.pi / limbs and (spec["leader"] <= spec["fork"] or abs(p.z - start.z - 0.08) < 0.16):
                total += p
                n += 1
        if n > 0:
            to = total / n
        else:
            to = start + Vector((math.cos(a), math.sin(a), 0.5)) * spec["wide"] * 0.5
        to = start.lerp(to, 0.62)
        out = Vector((math.cos(a), math.sin(a), 0.0))
        bend = start.lerp(to, 0.5) + out * spec["wide"] * 0.10 + UP * rng.uniform(-0.02, 0.06)
        sk.line(curve(start, bend, to, step), base)
    return sk


def start_bush(spec, rng):
    """Стволики куста: веером от земли."""
    sk = Skeleton()
    root = sk.add((0.0, 0.0, -0.01), -1)
    stems = spec["stems"]
    for k in range(stems):
        a = TAU * (k + rng.uniform(-0.3, 0.3)) / stems
        tilt = rng.uniform(0.35, 1.15)
        long = rng.uniform(0.16, 0.26)
        out = Vector((math.cos(a) * math.cos(tilt), math.sin(a) * math.cos(tilt), math.sin(tilt)))
        foot = Vector((math.cos(a), math.sin(a), 0.0)) * rng.uniform(0.0, 0.05)
        sk.line([foot + out * long * 0.5, foot + out * long + UP * 0.02], root)
    return sk


def colonise(sk, seeds, spec, rng):
    """Ветви растут к точкам света: каждая точка тянет к себе ближайшую ветку."""
    step = spec["step"]
    reach = spec["reach"]
    kill = spec["kill"]
    light = np.array([tuple(p) for p in seeds], dtype=np.float64)
    alive = np.ones(len(light), dtype=bool)
    nodes = np.array([tuple(p) for p in sk.at], dtype=np.float64)
    # Свет рядом со стволом и сучьями уже «занят».
    dist = np.linalg.norm(light[:, None, :] - nodes[None, :, :], axis=2)
    alive &= dist.min(axis=1) > kill
    for _ in range(140):
        idx = np.nonzero(alive)[0]
        if len(idx) == 0:
            break
        diff = light[idx][:, None, :] - nodes[None, :, :]
        dist = np.linalg.norm(diff, axis=2)
        near = dist.argmin(axis=1)
        how_far = dist[np.arange(len(idx)), near]
        seen = how_far < reach
        if not seen.any():
            # До света далеко: ближайшая ветка всё равно идёт к нему.
            seen = how_far <= how_far.min() + step
        pull = {}
        for k in np.nonzero(seen)[0]:
            n = int(near[k])
            v = diff[k, n] / max(how_far[k], 1e-6)
            pull[n] = pull.get(n, 0.0) + v
        fresh = []
        for n, v in pull.items():
            v = v / (np.linalg.norm(v) + 1e-9)
            v = v + np.array([rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)]) * spec["wander"]
            v[2] += spec["rise"]
            v = v / (np.linalg.norm(v) + 1e-9)
            q = nodes[n] + v * step
            if q[2] < 0.03:
                continue
            if np.linalg.norm(nodes - q, axis=1).min() < step * 0.55:
                continue
            if any(np.linalg.norm(f[1] - q) < step * 0.55 for f in fresh):
                continue
            fresh.append((n, q))
        if not fresh:
            break
        for n, q in fresh:
            sk.add(q, n)
        nodes = np.vstack([nodes, np.array([q for _, q in fresh])])
        idx = np.nonzero(alive)[0]
        last = np.array([q for _, q in fresh])
        dist = np.linalg.norm(light[idx][:, None, :] - last[None, :, :], axis=2)
        alive[idx[dist.min(axis=1) < kill]] = False


def radii(sk, spec, bush):
    """Толщина веток: ветка толста настолько, сколько веток она несёт."""
    count = len(sk.at)
    kids = [[] for _ in range(count)]
    for i in range(1, count):
        kids[sk.parent[i]].append(i)
    power = spec["power"]
    r = [0.0] * count
    for i in range(count - 1, -1, -1):
        if not kids[i]:
            r[i] = 1.0
        else:
            r[i] = sum(r[k] ** power for k in kids[i]) ** (1.0 / power)
    top = max(r[k] for k in kids[0]) if bush else r[0]
    scale = spec["thick"] / max(top, 1e-6)
    tip = scale
    r = [min(x * scale, spec["thick"]) for x in r]
    return r, kids, tip


def tube(parts, points, rads, sides, bark, spec, trunk):
    """Трубка по точкам: ствол, сук или ветка."""
    first = len(parts.verts)
    rings = len(points)
    phase = [points[0].x * 37.0 + k * 1.7 for k in range(3)]
    for k in range(rings):
        p = points[k]
        along = (points[min(k + 1, rings - 1)] - points[max(k - 1, 0)]).normalized()
        side = along.cross(Vector((0.31, 0.93, 0.2)))
        if side.length < 0.05:
            side = along.cross(Vector((1.0, 0.0, 0.0)))
        side.normalize()
        other = along.cross(side)
        for s in range(sides):
            a = TAU * s / sides
            out = side * math.cos(a) + other * math.sin(a)
            rr = rads[k]
            if trunk:
                # Комель расширяется к земле; старый ствол в желобах и наплывах.
                rr *= 1.0 + (spec["flare"] - 1.0) * math.exp(-p.z * 16.0)
                rr *= 1.0 + spec["flute"] * (math.sin(a * 3.0 + phase[0] + p.z * 9.0) * 0.6 + math.sin(a * 5.0 + phase[1] - p.z * 13.0) * 0.4)
            v = (0.93 if s % 2 == 0 else 1.05) * lerp(0.84, 1.0, clamp(p.z * 3.0, 0.0, 1.0)) * (1.0 if rads[k] > spec["thick"] * 0.2 else 0.90)
            parts.vert(p + out * rr, out, (bark[0] * v, bark[1] * v, bark[2] * v, 0.0))
    for k in range(rings - 1):
        for s in range(sides):
            a = first + k * sides + s
            b = first + k * sides + (s + 1) % sides
            parts.face(a, b, b + sides, 0)
            parts.face(a, b + sides, a + sides, 0)


def wood(parts, sk, r, kids, spec, bush, far=False):
    """Остов — в трубки. Ветка идёт вдоль самого толстого продолжения.
    far — для дальнего вида: только ствол и сучья, трубки попроще."""
    thick = spec["thick"]
    least = thick * 0.22 if far else 0.0

    def sides_for(rad):
        if far:
            return 5 if rad > thick * 0.55 else 3
        if rad > thick * 0.55:
            return 10
        if rad > thick * 0.28:
            return 6
        if rad > thick * 0.13:
            return 4
        return 3

    starts = [(k, 0) for k in kids[0]] if bush else [(0, -1)]
    while starts:
        node, before = starts.pop()
        chain = [node] if before < 0 else [before, node]
        sides = sides_for(r[node])
        trunk = before < 0 and not bush
        cur = node
        while kids[cur]:
            best = max(kids[cur], key=lambda k: r[k])
            for k in kids[cur]:
                if k != best and r[k] > least:
                    starts.append((k, cur))
            if r[best] <= least:
                break
            if not trunk and sides_for(r[best]) < sides and len(chain) > 2:
                # Ветка стала тоньше — дальше трубка попроще. Толстую дотягиваем до
                # следующего узла, чтобы на стыке не торчал открытый срез.
                chain.append(best)
                starts.append((best, cur))
                break
            chain.append(best)
            cur = best
        if len(chain) < 2:
            continue
        # Тонкие ветки — через узел: глаз разницы не видит, а модель легче.
        if (sides <= 4 or far) and len(chain) > 3:
            chain = chain[:-1:2] + [chain[-1]]
        points = [sk.at[i] for i in chain]
        rads = [r[i] for i in chain]
        if before >= 0:
            rads[0] = min(r[before], r[node] * 1.15)
        if not kids[chain[-1]]:
            rads[-1] *= 0.55
        elif far and r[chain[-1]] > least and max(r[k] for k in kids[chain[-1]]) <= least:
            # Издали мелких веток нет: сук сходит на нет, а не обрывается срезом.
            rads[-1] *= 0.35
        tube(parts, points, rads, sides, spec["bark"], spec, trunk)


# --- Листва ---

def leaf_uv(row, clump, u, v, mirror):
    """Место точки пучка на картинке листвы (счёт сверху, как в игре)."""
    inset = 0.012
    u = lerp(inset, 1.0 - inset, (1.0 - u) if mirror else u)
    v = lerp(inset, 1.0 - inset, v)
    return ((clump + u) / CLUMPS, 1.0 - (row + v) / len(ROWS))


def card(parts, center, right, upward, normal, size, cup, row, clump, mirror, tint, flutter, heart, fine=True):
    """Пучок листвы: изогнутый лист 3×3 точки с картинкой (fine) или плоский лист
    в четыре точки. upward — верх картинки."""
    first = len(parts.verts)
    if not fine:
        for x, y in ((-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)):
            at = center + right * (x * size * 0.5) + upward * (y * size * 0.5)
            out = (at - heart)
            if out.length > 1e-6:
                out.normalize()
            n = out * 0.75 + UP * 0.40 + normal * 0.30
            n.normalize()
            parts.vert(at, n, (tint[0], tint[1], tint[2], flutter), leaf_uv(row, clump, x * 0.5 + 0.5, 0.5 - y * 0.5, mirror))
        parts.face(first, first + 1, first + 2, 1)
        parts.face(first, first + 2, first + 3, 1)
        return
    for j in range(3):
        for i in range(3):
            x = i - 1.0
            y = j - 1.0
            rim = (x * x + y * y) * 0.5
            at = center + right * (x * size * 0.5) + upward * (y * size * 0.5) + normal * (size * cup * (0.6 - rim))
            out = (at - heart)
            if out.length > 1e-6:
                out.normalize()
            n = out * 0.75 + UP * 0.40 + normal * 0.30
            n.normalize()
            # Листья у ветки дрожат меньше, чем на краю пучка.
            parts.vert(at, n, (tint[0], tint[1], tint[2], flutter * lerp(0.7, 1.0, rim)), leaf_uv(row, clump, i * 0.5, 1.0 - j * 0.5, mirror))
    for j in range(2):
        for i in range(2):
            a = first + j * 3 + i
            parts.face(a, a + 1, a + 4, 1)
            parts.face(a, a + 4, a + 3, 1)


def leaves(parts, sk, r, kids, tip, spec, rng, row, bush, far=False):
    """Листва на концах веток. far — для дальнего вида: пучков втрое меньше, зато
    они крупнее."""
    sites = [i for i in range(1, len(sk.at)) if not kids[i]]
    more = [i for i in range(1, len(sk.at)) if kids[i] and r[i] < tip * 1.9 and sk.at[i].z > spec["low"] * 0.8 + 0.05]
    rng.shuffle(more)
    want = spec["cards"]
    if len(sites) > want:
        rng.shuffle(sites)
        sites = sites[:want]
    else:
        sites += more[:want - len(sites)]
    # Мало веток — пучки крупнее, чтобы крона не просвечивала.
    grow = clamp(math.sqrt(want / max(len(sites), 1)), 1.0, 1.35)
    low = spec["low"]
    heart = Vector((0.0, 0.0, 0.10 if bush else lerp(low, 1.0, 0.42)))
    if spec.get("carry") and sites:
        # Крона ушла за наклонённым стволом — её середина там, где листва.
        heart.x = sum(sk.at[i].x for i in sites) / len(sites)
        heart.y = sum(sk.at[i].y for i in sites) / len(sites)
    stance = spec["stance"]
    for index, i in enumerate(sites):
        p = sk.at[i]
        d = p - sk.at[sk.parent[i]]
        if d.length < 1e-6:
            d = Vector((0.0, 0.0, 1.0))
        d.normalize()
        out = p - heart
        deep = clamp(out.length / max(spec["wide"], 0.01), 0.0, 1.0)
        up = clamp((p.z - low) / max(1.0 - low, 0.01), 0.0, 1.0)
        v = lerp(0.54, 1.0, clamp(up * 0.75 + deep * 0.30, 0.0, 1.0)) * rng.uniform(0.93, 1.06)
        tint = (v * rng.uniform(0.96, 1.05), v, v * rng.uniform(0.90, 1.04))
        flutter = lerp(0.5, 1.0, deep)
        size = spec["card"] * rng.uniform(0.85, 1.15) * grow
        if spec["crown"] == "cone":
            size *= lerp(1.15, 0.55, up)
        flat = Vector((out.x, out.y, 0.0))
        if flat.length < 1e-4:
            flat = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0.0))
        flat.normalize()
        clump = rng.randrange(CLUMPS)
        if far:
            if index % 3 != 0:
                continue
            size *= 1.9
        if stance in ("up", "droop"):
            # Пучок стоит (или висит) вдоль ветки, лицом наружу.
            hang = -1.0 if stance == "droop" else 1.0
            upward = (UP * hang * 0.80 + d * 0.45 + flat * 0.18 * hang)
            upward.normalize()
            right = upward.cross(flat)
            right.normalize()
            face = right.cross(upward)
            turn = rng.uniform(-0.5, 0.5)
            right, face = right * math.cos(turn) + face * math.sin(turn), face * math.cos(turn) - right * math.sin(turn)
            # Черенок веточки (низ картинки) — у конца ветки.
            center = p + upward * size * 0.44
            card(parts, center, right, upward, face, size, 0.16, row, clump, rng.random() < 0.5, tint, flutter, heart, not far)
            if not far:
                dim = (tint[0] * 0.90, tint[1] * 0.90, tint[2] * 0.90)
                card(parts, center, face, upward, right, size * 0.92, 0.10, row, rng.randrange(CLUMPS), rng.random() < 0.5, dim, flutter, heart, False)
            continue
        # Веер вдоль ветки: один лист лежит лицом вверх и наружу, второй стоит поперёк.
        side = d.cross(UP)
        if side.length < 0.15:
            side = d.cross(flat)
        side.normalize()
        face = side.cross(d)
        if face.z < 0.0:
            face = -face
        lim = 0.22 if stance == "flat" else 0.60
        turn = rng.uniform(-lim, lim)
        side, face = side * math.cos(turn) + face * math.sin(turn), face * math.cos(turn) - side * math.sin(turn)
        if stance == "flat":
            # Акация: листва лежит ярусами, как крыша зонта.
            ahead = Vector((d.x, d.y, d.z * 0.25))
            ahead.normalize()
            side = ahead.cross(UP)
            side.normalize()
            face = side.cross(ahead)
            d = ahead
        # Веточка растёт из конца ветки наружу: черенок (низ картинки) — у ветки.
        spin = rng.uniform(-0.45, 0.45)
        ay = d * math.cos(spin) + side * math.sin(spin)
        ax = side * math.cos(spin) - d * math.sin(spin)
        center = p + ay * size * 0.42 + face * size * 0.05
        card(parts, center, ax, ay, face, size, 0.20, row, clump, rng.random() < 0.5, tint, flutter, heart, not far)
        if far:
            continue
        # Вторая веточка стоит над веткой — крона пышная и сбоку.
        dim = (tint[0] * 0.90, tint[1] * 0.90, tint[2] * 0.90)
        tall = 0.55 if stance == "flat" else 0.90
        lift = face * tall + d * 0.35
        card(parts, p + d * size * 0.10 + lift * size * 0.42, side, lift, d, size * 0.92, 0.10, row, rng.randrange(CLUMPS), rng.random() < 0.5, dim, flutter, heart, False)
    return sites


def fruit(parts, at, size, color, rng):
    """Плод: маленький гранёный шарик."""
    first = len(parts.verts)
    shade = rng.uniform(0.85, 1.1)
    # Краска древесины в игре светлеет в 1,35 раза — здесь заранее темнее.
    c = (color[0] * shade / 1.35, color[1] * shade / 1.35, color[2] * shade / 1.35, 0.0)
    for axis in (Vector((1, 0, 0)), Vector((-1, 0, 0)), Vector((0, 1, 0)), Vector((0, -1, 0)), Vector((0, 0, 1)), Vector((0, 0, -1))):
        parts.vert(at + axis * size, axis, c)
    for a, b, c3 in ((0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)):
        parts.face(first + a, first + b, first + c3, 0)


# --- Пальма ---

def palm(parts, spec, rng, row, far=False):
    lean = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0.0))
    lean.normalize()
    lean *= spec["lean"] * rng.uniform(0.5, 1.3)
    top = Vector((lean.x, lean.y, spec["fork"]))
    bark = spec["bark"]
    thick = spec["thick"]
    # Ствол: рубцы от старых черешков — ступеньками, комель толще, под венцом утолщение.
    rings = 8 if far else 30
    sides = 5 if far else 8
    first = len(parts.verts)
    for k in range(rings + 1):
        f = k / rings
        p = Vector((lean.x * f * f, lean.y * f * f, top.z * f))
        step = 1.0 if k % 2 == 0 or far else 0.84
        rr = thick * lerp(1.30, 0.95, f) * (1.0 + 0.5 * math.exp(-f * 14.0)) * (1.0 + 0.35 * math.exp(-(1.0 - f) * 16.0)) * step
        shade = (1.06 if k % 2 == 0 else 0.80) * lerp(0.86, 1.0, f)
        for s in range(sides):
            a = TAU * (s + (0.5 if (k // 2) % 2 else 0.0)) / sides
            out = Vector((math.cos(a), math.sin(a), 0.0))
            parts.vert(p + out * rr, out, (bark[0] * shade, bark[1] * shade, bark[2] * shade, 0.0))
    for k in range(rings):
        for s in range(sides):
            a = first + k * sides + s
            b = first + k * sides + (s + 1) % sides
            parts.face(a, b, b + sides, 0)
            parts.face(a, b + sides, a + sides, 0)
    # Венец: молодые листья торчат вверх, взрослые расходятся дугой, старые свисают.
    fronds = spec["fronds"]
    golden = TAU * 0.381966
    for k in range(fronds + 7):
        dead = k >= fronds
        if far and dead and k % 2:
            continue
        a = golden * k + rng.uniform(-0.15, 0.15)
        age = (k % fronds) / (fronds - 1.0) if not dead else 1.0
        rise = lerp(1.25, -0.30, age ** 0.8) + rng.uniform(-0.08, 0.08)
        long = spec["wide"] * rng.uniform(0.88, 1.12) * (lerp(0.75, 1.0, min(age * 3.0, 1.0)))
        droop = long * lerp(0.35, 0.95, age) * rng.uniform(0.85, 1.15)
        if dead:
            rise = rng.uniform(-1.25, -0.85)
            long *= 0.72
            droop = long * 0.25
        out = Vector((math.cos(a), math.sin(a), 0.0))
        side = Vector((-math.sin(a), math.cos(a), 0.0))
        v = rng.uniform(0.84, 1.05) * lerp(1.0, 0.76, age)
        tint = (v, v, v * 0.95)
        if dead:
            # Сухой лист: выцвел до соломы.
            tint = (1.25 * v, 0.95 * v, 0.50 * v)
        steps = 4 if far else 8
        wings = ((-1.0, 0.0), (1.0, 1.0)) if far else ((-1.0, 0.0), (0.0, 0.5), (1.0, 1.0))
        base = len(parts.verts)
        start = top + out * thick * 0.6 + UP * (0.02 if not dead else -0.03)
        for s in range(steps + 1):
            f = s / steps
            p = start + out * (long * f * math.cos(rise * 0.8)) + UP * (long * f * math.sin(rise) - droop * f * f)
            # Касательная листа: по ней считаем, куда смотрит его «спина».
            slope = Vector((out.x * math.cos(rise * 0.8), out.y * math.cos(rise * 0.8), math.sin(rise) - 2.0 * droop * f / max(long, 1e-6)))
            slope.normalize()
            back = side.cross(slope)
            if back.z < 0.0 and not dead:
                back = -back
            back.normalize()
            half = long * 0.19 * pow(math.sin(math.pi * (0.06 + 0.94 * f)), 0.6)
            fl = 0.25 + 0.75 * f
            # Лист сложен вдоль жилки: перья смотрят в стороны и чуть вниз.
            for sg, vv in wings:
                at = p + side * half * sg - back * half * (0.0 if far else 0.42) * abs(sg)
                n = back + side * sg * 0.45
                n.normalize()
                parts.vert(at, n, (tint[0], tint[1], tint[2], fl), (f, 1.0 - (row + lerp(0.01, 0.99, vv)) / len(ROWS)))
        for s in range(steps):
            if far:
                q = base + s * 2
                parts.face(q, q + 1, q + 3, 1)
                parts.face(q, q + 3, q + 2, 1)
                continue
            q = base + s * 3
            parts.face(q, q + 1, q + 4, 1)
            parts.face(q, q + 4, q + 3, 1)
            parts.face(q + 1, q + 2, q + 5, 1)
            parts.face(q + 1, q + 5, q + 4, 1)
    if far:
        return
    # Гроздья фиников под венцом.
    for k in range(rng.randrange(3, 6)):
        a = rng.uniform(0.0, TAU)
        out = Vector((math.cos(a), math.sin(a), 0.0))
        stalk = [top + out * thick * 0.5, top + out * 0.07 + UP * 0.012, top + out * 0.115 - UP * 0.035]
        tube(parts, stalk, [0.0035, 0.003, 0.003], 3, (0.62, 0.50, 0.24), spec, False)
        for _ in range(7):
            at = stalk[-1] + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-2.2, 0.2))) * 0.016
            fruit(parts, at, 0.011, spec["fruit"], rng)


# --- Одно растение ---

def grow(species, shape, far=False):
    """Одно растение; far — его облегчённая копия для дальнего вида."""
    spec = dict(SPECIES[species])
    forms = FORMS.get(species)
    if forms:
        spec.update(forms[shape % len(forms)])
    row = ROWS.index(species)
    rng = random.Random("%s/%d" % (species, shape))
    parts = Parts()
    if spec["crown"] == "fronds":
        palm(parts, spec, rng, row, far)
        return parts
    bush = spec["stems"] > 0
    lumps = []
    for k in range(3):
        a = TAU * (k + rng.random()) / 3.0
        lumps.append(Vector((math.cos(a) * spec["wide"] * 0.42, math.sin(a) * spec["wide"] * 0.42,
                             lerp(spec["low"], 1.0, 0.45 + 0.12 * k))))
    seeds = [crown_point(spec, rng, lumps, k % 3 == 0) for k in range(spec["seeds"])]
    sk = start_bush(spec, rng) if bush else start_tree(spec, rng, seeds)
    colonise(sk, seeds, spec, rng)
    r, kids, tip = radii(sk, spec, bush)
    wood(parts, sk, r, kids, spec, bush, far)
    sites = leaves(parts, sk, r, kids, tip, spec, rng, row, bush, far)
    if "fruits" in spec and not far:
        rng.shuffle(sites)
        for i in sites[:spec["fruits"]]:
            at = sk.at[i] + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1.5, 0.2))) * 0.04
            fruit(parts, at, 0.030, spec["fruit"], rng)
    size = spec.get("size", 1.0)
    if size != 1.0:
        parts.verts = [(v[0] * size, v[1] * size, v[2] * size) for v in parts.verts]
    return parts


# --- Blender: сетки, краска, файлы ---

def materials():
    """Краска для показа в Blender: кора по краске вершин, листва — картинкой."""
    image = None
    path = os.path.join(ROOT, "blender", "flora_leaves.png")
    if os.path.exists(path):
        image = bpy.data.images.load(path)
    made = []
    for name, leafy in (("kora", False), ("listva", True)):
        mat = bpy.data.materials.new(name)
        try:
            mat.use_nodes = True
        except Exception:
            pass
        tree = mat.node_tree
        bsdf = next(n for n in tree.nodes if n.type == 'BSDF_PRINCIPLED')
        bsdf.inputs['Roughness'].default_value = 0.85
        paint = tree.nodes.new('ShaderNodeVertexColor')
        paint.layer_name = "Col"
        # В игре числа краски — готовый цвет экрана; здесь переводим, чтобы выглядело так же.
        gamma = tree.nodes.new('ShaderNodeGamma')
        gamma.inputs[1].default_value = 2.2
        tree.links.new(paint.outputs['Color'], gamma.inputs[0])
        if leafy and image is not None:
            tex = tree.nodes.new('ShaderNodeTexImage')
            tex.image = image
            mix = tree.nodes.new('ShaderNodeMix')
            mix.data_type = 'RGBA'
            mix.blend_type = 'MULTIPLY'
            mix.inputs[0].default_value = 1.0
            tree.links.new(gamma.outputs[0], mix.inputs[6])
            tree.links.new(tex.outputs['Color'], mix.inputs[7])
            tree.links.new(mix.outputs[2], bsdf.inputs['Base Color'])
            # Край листа — резкий: либо лист, либо пусто.
            cut = tree.nodes.new('ShaderNodeMath')
            cut.operation = 'GREATER_THAN'
            cut.inputs[1].default_value = 0.40
            tree.links.new(tex.outputs['Alpha'], cut.inputs[0])
            tree.links.new(cut.outputs[0], bsdf.inputs['Alpha'])
            mat.use_backface_culling = False
            try:
                mat.surface_render_method = 'DITHERED'
            except Exception:
                pass
        else:
            bright = tree.nodes.new('ShaderNodeMix')
            bright.data_type = 'RGBA'
            bright.blend_type = 'MULTIPLY'
            bright.inputs[0].default_value = 1.0
            bright.inputs[7].default_value = (1.35, 1.35, 1.35, 1.0)
            tree.links.new(gamma.outputs[0], bright.inputs[6])
            tree.links.new(bright.outputs[2], bsdf.inputs['Base Color'])
        made.append(mat)
    return made


def to_object(name, parts, scale, mats, collection):
    mesh = bpy.data.meshes.new(name)
    verts = [(v[0] * scale, v[1] * scale, v[2] * scale) for v in parts.verts]
    mesh.from_pydata(verts, [], parts.faces)
    mesh.polygons.foreach_set("material_index", parts.kinds)
    mesh.polygons.foreach_set("use_smooth", [True] * len(parts.faces))
    uv = mesh.uv_layers.new(name="UVMap")
    corners = [v for face in parts.faces for v in face]
    uv.data.foreach_set("uv", [c for v in corners for c in parts.uvs[v]])
    paint = mesh.color_attributes.new("Col", 'FLOAT_COLOR', 'POINT')
    paint.data.foreach_set("color", [c for color in parts.colors for c in color])
    mesh.color_attributes.active_color = paint
    try:
        mesh.color_attributes.render_color_index = 0
    except Exception:
        pass
    mesh.update()
    mesh.normals_split_custom_set_from_vertices(parts.normals)
    for mat in mats:
        mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    return obj


def export(species, objects):
    folder = os.path.join(ROOT, "assets", "flora")
    os.makedirs(folder, exist_ok=True)
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(folder, species + ".glb"), export_format='GLB', use_selection=True,
        export_yup=True, export_apply=False, export_normals=True, export_tangents=False,
        export_materials='EXPORT', export_image_format='NONE',
        export_vertex_color='ACTIVE', export_all_vertex_colors=False,
        export_active_vertex_color_when_no_material=True, export_animations=False)


def shot(path, span, deep):
    """Снимок всего питомника — для проверки глазами."""
    scene = bpy.context.scene
    for engine in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT'):
        try:
            scene.render.engine = engine
            break
        except Exception:
            pass
    scene.render.resolution_x = 2400
    scene.render.resolution_y = 1350
    world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.86, 0.84, 0.80, 1.0)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", 'SUN'))
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(52), 0.0, math.radians(-35))
    scene.collection.objects.link(sun)
    bpy.ops.mesh.primitive_plane_add(size=1.0, location=(span * 0.5, -deep * 0.5, 0.0))
    ground = bpy.context.active_object
    ground.scale = (span + 8.0, deep + 8.0, 1.0)
    ground.name = "zemlya"
    earth = bpy.data.materials.new("zemlya")
    earth.use_nodes = True
    next(n for n in earth.node_tree.nodes if n.type == 'BSDF_PRINCIPLED').inputs['Base Color'].default_value = (0.55, 0.45, 0.30, 1.0)
    ground.data.materials.append(earth)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = 40
    cam.data.clip_end = 500
    scene.collection.objects.link(cam)
    scene.camera = cam
    try:
        scene.view_settings.view_transform = 'Standard'
    except Exception:
        pass
    to = Vector((span * 0.5, -deep * 0.5, 0.8))
    far = max(span * 0.62, deep) + 7.0
    cam.location = to + Vector((far * 0.10, -far * 0.95, far * 0.55))
    cam.rotation_euler = (to - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = [a.split("=", 1)[1] for a in args if a.startswith("--only=")]
    picture = next((a.split("=", 1)[1] for a in args if a.startswith("--shot=")), "")
    # --far-shot=<файл> — снимок облегчённых копий вместо полных моделей.
    far_shot = next((a.split("=", 1)[1] for a in args if a.startswith("--far-shot=")), "")
    picture = picture or far_shot
    names = only if only else ROWS
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = materials()
    gap = float(next((a.split("=", 1)[1] for a in args if a.startswith("--gap=")), 3.2))
    total = 0
    for column, species in enumerate(names):
        spec = SPECIES[species]
        collection = bpy.data.collections.new(species)
        bpy.context.scene.collection.children.link(collection)
        objects = []
        light = []
        distant = bpy.data.collections.new(species + "_far")
        collection.children.link(distant)
        for shape in range(SHAPES):
            parts = grow(species, shape)
            obj = to_object("%s_%d" % (species, shape + 1), parts, spec["tall"], mats, collection)
            objects.append(obj)
            total += len(parts.faces)
            less = grow(species, shape, True)
            light.append(to_object("%s_%d_far" % (species, shape + 1), less, spec["tall"], mats, distant))
            print("FLORA %s_%d: %d точек, %d граней (кора %d, листва %d); издали — %d граней" % (
                species, shape + 1, len(parts.verts), len(parts.faces), parts.kinds.count(0), parts.kinds.count(1), len(less.faces)))
        if not only:
            export(species, objects + light)
        # В общем файле модели стоят рядами: порода — столбец, четыре дерева — вглубь.
        # Облегчённые копии стоят там же, но скрыты (включаются «глазом» в списке).
        for shape, obj in enumerate(objects):
            obj.location = (column * gap, -shape * gap, 0.0)
            light[shape].location = obj.location
            light[shape].hide_viewport = far_shot == ""
            light[shape].hide_render = far_shot == ""
            if far_shot != "":
                obj.hide_render = True
    print("FLORA всего граней: %d" % total)
    if picture:
        shot(picture, (len(names) - 1) * gap, (SHAPES - 1) * gap)
    if not only:
        folder = os.path.join(ROOT, "blender")
        try:
            bpy.ops.file.pack_all()
        except Exception as error:
            print("FLORA картинка листвы не вложена:", error)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(folder, "flora.blend"), compress=True)
        print("FLORA сохранено: blender/flora.blend и assets/flora/*.glb")


main()
