"""Скала: известняковый останец или кусок горного хребта.

Одна модель на все скалы карты; вид задаётся ключами после `--`:
  --size=<1|2|3>     сторона участка в клетках;
  --seed=<число>     какой именно камень (у каждого числа своя форма);
  --height=<число>   высота самой высокой вершины в клетках.

Что известно: холмы Иудеи и Вениамина сложены слоистым известняком, склоны идут
уступами, на гребнях торчат серо-жёлтые останцы. Что додумано: сами формы.

Как сделано: земля участка поднимается «полем высот» — несколько крутых вершин,
поверх них гребни и уступы-слои; край неровный.
"""
import math
import os
import random
import sys

import bpy
from mathutils import Vector, noise

import kit


def _opt(name, default):
    tail = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    for item in tail:
        if item.startswith('--' + name + '='):
            return item.split('=', 1)[1]
    return default


SIZE = int(_opt('size', 1))
SEED = int(_opt('seed', 1))
HEIGHT = float(_opt('height', 0.8))
SCALE = 1.0
# Тень на землю не снимаем: в расщелинах у подножия она выходит чёрными «норами».
SHADOW = False
# Скале нужен резкий свет: солнце ярче, небо темнее, чем у построек.
SUN = 3.3
SKY = 0.16

GRID = 44          # делений сетки на клетку
STRATA = 0.17      # толщина слоя известняка, клеток


def _rock_material():
    """Камень: текстура скалы со всех сторон, тёмные трещины, светлые рёбра."""
    mat = kit.material('limestone_crag', (0.62, 0.55, 0.44), rough=0.95)
    tree = mat.node_tree
    bsdf = next(n for n in tree.nodes if n.type == 'BSDF_PRINCIPLED')
    coord = tree.nodes.new('ShaderNodeTexCoord')
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'assets', 'source', 'rock.png')
    color_out = None
    if os.path.exists(path):
        image = tree.nodes.new('ShaderNodeTexImage')
        image.image = bpy.data.images.load(os.path.abspath(path))
        image.projection = 'BOX'
        image.projection_blend = 0.35
        mapping = tree.nodes.new('ShaderNodeMapping')
        mapping.inputs['Scale'].default_value = (0.55, 0.55, 0.55)
        tree.links.new(coord.outputs['Object'], mapping.inputs['Vector'])
        tree.links.new(mapping.outputs['Vector'], image.inputs['Vector'])
        color_out = image.outputs['Color']
    # Выпуклые рёбра светлее, впадины темнее — камень читается объёмнее.
    geo = tree.nodes.new('ShaderNodeNewGeometry')
    ramp = tree.nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].position = 0.40
    ramp.color_ramp.elements[0].color = (0.55, 0.50, 0.46, 1.0)
    ramp.color_ramp.elements[1].position = 0.60
    ramp.color_ramp.elements[1].color = (1.12, 1.10, 1.04, 1.0)
    tree.links.new(geo.outputs['Pointiness'], ramp.inputs['Fac'])
    mix = tree.nodes.new('ShaderNodeMix')
    mix.data_type = 'RGBA'
    mix.blend_type = 'MULTIPLY'
    mix.inputs[0].default_value = 1.0
    if color_out is not None:
        tree.links.new(color_out, mix.inputs[6])
    else:
        mix.inputs[6].default_value = (0.62, 0.55, 0.44, 1.0)
    tree.links.new(ramp.outputs['Color'], mix.inputs[7])
    # Известняк серо-жёлтый, а не рыжий: приглушаем цвет текстуры.
    gray = tree.nodes.new('ShaderNodeHueSaturation')
    gray.inputs['Saturation'].default_value = 0.62
    gray.inputs['Value'].default_value = 1.12
    tree.links.new(mix.outputs[2], gray.inputs['Color'])
    tree.links.new(gray.outputs['Color'], bsdf.inputs['Base Color'])
    bump_noise = tree.nodes.new('ShaderNodeTexNoise')
    bump_noise.inputs['Scale'].default_value = 14.0
    bump_noise.inputs['Detail'].default_value = 8.0
    tree.links.new(coord.outputs['Object'], bump_noise.inputs['Vector'])
    bump = tree.nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value = 0.25
    tree.links.new(bump_noise.outputs[0], bump.inputs['Height'])
    tree.links.new(bump.outputs[0], bsdf.inputs['Normal'])
    return mat


def _smooth(a, b, t):
    k = min(1.0, max(0.0, (t - a) / (b - a)))
    return k * k * (3.0 - 2.0 * k)


def _height_field(rnd):
    """Возвращает функцию высоты h(x, y) для участка SIZE×SIZE с серединой в нуле."""
    half = SIZE * 0.5
    shift = Vector((rnd.uniform(0, 100), rnd.uniform(0, 100), rnd.uniform(0, 100)))
    peaks = []
    for i in range(1 + SIZE * 2 + rnd.randint(0, SIZE)):
        reach = half * 0.62
        at = (rnd.uniform(-reach, reach), rnd.uniform(-reach, reach))
        tall = HEIGHT * (1.0 if i == 0 else rnd.uniform(0.45, 0.9))
        wide = half * rnd.uniform(0.55, 0.95)
        peaks.append((at, tall, wide))

    def h(x, y):
        p = Vector((x, y, 0.0))
        # Неровный край: чуть не доходя до границы участка, с выступами и вырезами.
        # (квадрат со скруглёнными углами)
        edge = 1.0 - (x ** 4 + y ** 4) ** 0.25 / half
        edge += noise.noise(p * 2.3 + shift) * 0.13 + noise.noise(p * 6.1 + shift) * 0.04
        if edge <= 0.0:
            return 0.0
        # У подножия — пологая осыпь, стены начинаются глубже.
        apron = HEIGHT * 0.07 * _smooth(0.0, 0.10, edge) * (0.7 + 0.6 * noise.noise(p * 7.0 + shift))
        base = _smooth(0.07, 0.26, edge)
        top = 0.0
        for at, tall, wide in peaks:
            d = math.hypot(x - at[0], y - at[1]) / wide
            if d < 1.0:
                # Крутые стены и покатая макушка — утёс, а не куча песка.
                top = max(top, tall * (1.0 - d ** 2.6) ** 0.8)
        # Плечи вокруг вершин, чтобы скала занимала весь участок, а не торчала иглами.
        top = max(top, HEIGHT * 0.10)
        # Гребни и расщелины.
        ridges = noise.ridged_multi_fractal(p * 1.7 + shift, 1.0, 2.1, 4, 1.0, 2.0)
        top *= 0.60 + 0.40 * min(1.5, ridges)
        # Слои известняка: высота «прилипает» к уступам.
        layer = top / STRATA
        stepped = (math.floor(layer) + min(1.0, (layer - math.floor(layer)) * 5.0)) * STRATA
        top = top * 0.25 + stepped * 0.75
        return max(0.0, apron + top * base)

    return h, shift


def build():
    rnd = random.Random(SEED * 977 + SIZE * 31)
    rock = _rock_material()
    h, shift = _height_field(rnd)
    cuts = SIZE * GRID
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=cuts, y_subdivisions=cuts, size=SIZE)
    obj = bpy.context.active_object
    obj.name = 'crag'
    mesh = obj.data
    low = []
    for v in mesh.vertices:
        z = h(v.co.x, v.co.y)
        if z <= 0.0:
            low.append(v.index)
            continue
        # Небольшой сдвиг вбок — чтобы стены были не как по линейке.
        p = Vector((v.co.x, v.co.y, z)) * 3.1 + shift
        v.co.x += noise.noise(p) * 0.035 * min(1.0, z * 4.0)
        v.co.y += noise.noise(p + Vector((7.3, 1.1, 4.7))) * 0.035 * min(1.0, z * 4.0)
        v.co.z = z
    # Убираем плоскую землю вокруг: остаётся только камень.
    flat = set(low)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='DESELECT')
    bpy.ops.object.mode_set(mode='OBJECT')
    for poly in mesh.polygons:
        if all(i in flat for i in poly.vertices):
            poly.select = True
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.delete(type='FACE')
    bpy.ops.object.mode_set(mode='OBJECT')
    mesh.materials.append(rock)
    # Гладкие грани с острыми рёбрами: видны плоскости света и тени, а не рябь.
    try:
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38.0))
    except Exception as error:
        print('shade_smooth_by_angle недоступно:', error)

