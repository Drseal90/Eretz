"""Общие кирпичики для моделей ERETZ в Blender: материалы и простые формы.

Единицы: 1 единица Blender = 1 клетка карты. Модель стоит на земле (z = 0),
середина её участка — в начале координат. Игровая ось x — это +X, ось y — это -Y.
"""
import math
import random

import bpy
from mathutils import Vector


def material(name, color, rough=0.9, bump=0.0, scale=12.0, spots=0.0):
    """Матовый материал заданного цвета; bump — неровность, spots — пятнистость цвета."""
    mat = bpy.data.materials.new(name)
    try:
        mat.use_nodes = True
    except Exception:
        pass
    tree = mat.node_tree
    bsdf = next((n for n in tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is None:
        bsdf = tree.nodes.new('ShaderNodeBsdfPrincipled')
        out = next((n for n in tree.nodes if n.type == 'OUTPUT_MATERIAL'), None) or tree.nodes.new('ShaderNodeOutputMaterial')
        tree.links.new(bsdf.outputs[0], out.inputs[0])
    rgba = (color[0], color[1], color[2], 1.0)
    bsdf.inputs['Base Color'].default_value = rgba
    bsdf.inputs['Roughness'].default_value = rough
    if bump > 0.0 or spots > 0.0:
        noise = tree.nodes.new('ShaderNodeTexNoise')
        noise.inputs['Scale'].default_value = scale
        noise.inputs['Detail'].default_value = 6.0
        if spots > 0.0:
            mix = tree.nodes.new('ShaderNodeMix')
            mix.data_type = 'RGBA'
            mix.blend_type = 'MULTIPLY'
            mix.inputs[0].default_value = spots
            mix.inputs[6].default_value = rgba
            tree.links.new(noise.outputs[0], mix.inputs[7])
            tree.links.new(mix.outputs[2], bsdf.inputs['Base Color'])
        if bump > 0.0:
            node = tree.nodes.new('ShaderNodeBump')
            node.inputs['Strength'].default_value = bump
            tree.links.new(noise.outputs[0], node.inputs['Height'])
            tree.links.new(node.outputs[0], bsdf.inputs['Normal'])
    return mat


def _finish(obj, mat, smooth=False):
    if mat is not None:
        obj.data.materials.append(mat)
    if smooth:
        for poly in obj.data.polygons:
            poly.use_smooth = True
    return obj


def box(name, size, at, mat, rot=(0.0, 0.0, 0.0), bevel=0.0):
    """Брусок size = (x, y, z) с центром в точке at; bevel — скругление рёбер."""
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=at, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0.0:
        mod = obj.modifiers.new('bevel', 'BEVEL')
        mod.width = bevel
        mod.segments = 2
    return _finish(obj, mat)


def cylinder(name, radius, height, at, mat, sides=24, rot=(0.0, 0.0, 0.0), top_radius=None):
    """Цилиндр или усечённый конус; at — центр по высоте."""
    if top_radius is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=radius, depth=height, location=at, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=radius, radius2=top_radius, depth=height, location=at, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    return _finish(obj, mat, smooth=sides >= 12)


def ball(name, size, at, mat, rot=(0.0, 0.0, 0.0)):
    """Шар, растянутый до size = (x, y, z)."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.5, location=at, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finish(obj, mat, smooth=True)


def stone(name, size, at, mat, seed, rot_z=0.0):
    """Грубо отёсанный камень: брусок со сбитыми углами и чуть разными гранями."""
    rnd = random.Random(seed)
    obj = box(name, size, at, None, rot=(rnd.uniform(-0.06, 0.06), rnd.uniform(-0.06, 0.06), rot_z), bevel=min(size) * 0.22)
    for v in obj.data.vertices:
        v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * min(size) * 0.08
    obj.data.materials.append(mat)
    return obj


def stone_ring(name, radius, count, stone_size, z, mat, seed, gap_at=None):
    """Кольцо из камней — оголовок колодца или цистерны. gap_at — номер пропущенного камня."""
    rnd = random.Random(seed)
    for i in range(count):
        if gap_at is not None and i == gap_at:
            continue
        angle = 2.0 * math.pi * i / count
        size = (stone_size[0] * rnd.uniform(0.9, 1.1), stone_size[1] * rnd.uniform(0.85, 1.15), stone_size[2] * rnd.uniform(0.85, 1.15))
        at = (radius * math.cos(angle), radius * math.sin(angle), z + size[2] * 0.5)
        stone('%s_%d' % (name, i), size, at, mat, seed * 100 + i, rot_z=angle)


def jar(name, at, height, mat):
    """Кувшин для воды: пузатое тело, горло и венчик."""
    x, y, z = at
    ball(name + '_body', (height * 0.62, height * 0.62, height * 0.72), (x, y, z + height * 0.36), mat)
    cylinder(name + '_neck', height * 0.13, height * 0.3, (x, y, z + height * 0.8), mat, sides=16)
    cylinder(name + '_rim', height * 0.17, height * 0.05, (x, y, z + height * 0.96), mat, sides=16)
