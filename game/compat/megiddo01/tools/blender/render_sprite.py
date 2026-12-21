"""Снимает модель в изометрии игры и пишет картинку для игры.

Запуск (из папки проекта):
  blender --background --python tools/blender/render_sprite.py -- --model=cistern --out=<файл.png> [--blend=<файл.blend>]

--model  имя файла из tools/blender/models (в нём функция build() и число SIZE —
         сторона участка в клетках);
--out    куда писать картинку;
--blend  куда сохранить саму модель, чтобы её можно было открыть в Blender.

Картинка квадратная, со стороной (SIZE + 1) * 128 точек; середина участка модели —
в середине картинки. Клетка на картинке — ромб 128×64 (вдвое крупнее игровой).
"""
import importlib
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'models'))

PX_PER_CELL = 128


def args():
    result = {}
    tail = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    for item in tail:
        if item.startswith('--') and '=' in item:
            key, value = item[2:].split('=', 1)
            result[key] = value
    return result


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def rig(size, shadow=True, sun_power=2.4, sky_power=0.30):
    """Камера, солнце и небо: одинаковые для всех моделей, чтобы картинки были в одном свете."""
    scene = bpy.context.scene
    canvas = (size + 1) * PX_PER_CELL
    cam_data = bpy.data.cameras.new('iso')
    cam_data.type = 'ORTHO'
    cam_data.ortho_scale = canvas / PX_PER_CELL * math.sqrt(2.0)
    cam = bpy.data.objects.new('iso', cam_data)
    scene.collection.objects.link(cam)
    # 60° от вертикали и 45° вокруг оси — клетка выходит ромбом 2:1, как в игре.
    cam.rotation_euler = (math.radians(60.0), 0.0, math.radians(45.0))
    cam.location = Vector((1.0, -1.0, math.sqrt(2.0) / math.tan(math.radians(60.0)))) * 20.0
    scene.camera = cam

    sun_data = bpy.data.lights.new('sun', 'SUN')
    sun_data.energy = sun_power
    sun_data.color = (1.0, 0.93, 0.80)
    sun_data.angle = math.radians(4.0)
    sun = bpy.data.objects.new('sun', sun_data)
    scene.collection.objects.link(sun)
    from_sun = Vector((-0.30, 1.0, -1.25))
    sun.rotation_euler = from_sun.to_track_quat('-Z', 'Y').to_euler()

    world = bpy.data.worlds.new('sky')
    try:
        world.use_nodes = True
    except Exception:
        pass
    back = next((n for n in world.node_tree.nodes if n.type == 'BACKGROUND'), None)
    if back is not None:
        back.inputs[0].default_value = (1.0, 0.92, 0.80, 1.0)
        back.inputs[1].default_value = sky_power
    scene.world = world

    scene.render.resolution_x = canvas
    scene.render.resolution_y = canvas
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    try:
        scene.view_settings.view_transform = 'Standard'
    except Exception:
        pass
    engine = 'BLENDER_EEVEE'
    try:
        bpy.ops.preferences.addon_enable(module='cycles')
        scene.render.engine = 'CYCLES'
        scene.cycles.device = 'CPU'
        scene.cycles.samples = 64
        scene.cycles.use_denoising = False
        engine = 'CYCLES'
    except Exception as error:
        print('CYCLES недоступен, снимаю в EEVEE:', error)
        scene.render.engine = 'BLENDER_EEVEE'
    if engine == 'CYCLES' and shadow:
        # Невидимая земля, которая только ловит тень модели.
        bpy.ops.mesh.primitive_plane_add(size=size + 3.0, location=(0.0, 0.0, 0.0))
        bpy.context.active_object.name = 'shadow_catcher'
        bpy.context.active_object.is_shadow_catcher = True
    print('ENGINE', engine, 'CANVAS', canvas)


def main():
    opts = args()
    clear()
    model = importlib.import_module(opts['model'])
    model.build()
    # Общий масштаб модели (SCALE в файле модели): чтобы постройка читалась на клетке.
    k = float(getattr(model, "SCALE", 1.0))
    for obj in bpy.context.scene.objects:
        obj.location = obj.location * k
        obj.scale = obj.scale * k
    # SHADOW = False в файле модели — не снимать тень модели на землю.
    # SUN и SKY — сила солнца и неба, если модели нужен свой свет.
    rig(int(getattr(model, 'SIZE', 1)), bool(getattr(model, 'SHADOW', True)),
        float(getattr(model, 'SUN', 2.4)), float(getattr(model, 'SKY', 0.30)))
    if 'blend' in opts:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(opts['blend']))
    bpy.context.scene.render.filepath = os.path.abspath(opts['out'])
    bpy.ops.render.render(write_still=True)
    print('DONE', opts['out'])


main()
