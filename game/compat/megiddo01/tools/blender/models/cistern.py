"""Цистерна железного века: вырубленная в скале ёмкость с каменным оголовком.

Что известно: колоколообразные цистерны, обмазанные известью, с узким устьем,
закрытым каменной плитой; воду собирали с двора по желобу. Что додумано: размеры
оголовка и раскладка камней.
"""
import math

import kit

SIZE = 1
SCALE = 1.3


def build():
    lime = kit.material('lime_plaster', (0.74, 0.62, 0.42), bump=0.25, scale=18.0, spots=0.35)
    rock = kit.material('limestone', (0.66, 0.53, 0.34), bump=0.6, scale=9.0, spots=0.5)
    dark = kit.material('shaft', (0.03, 0.04, 0.05), rough=0.4)
    water = kit.material('water', (0.10, 0.22, 0.26), rough=0.15)
    clay = kit.material('terracotta', (0.55, 0.24, 0.12), rough=0.7, spots=0.3, scale=20.0)
    wood = kit.material('wood', (0.28, 0.17, 0.08), bump=0.4, scale=30.0)

    # Обмазанная известью площадка-водосбор с лёгким уклоном к устью.
    kit.cylinder('apron', 0.44, 0.04, (0.0, 0.0, 0.02), lime, sides=28, top_radius=0.40)
    # Устье: тёмная шахта и вода в глубине.
    kit.cylinder('shaft', 0.19, 0.02, (0.0, 0.0, 0.07), dark, sides=20)
    kit.cylinder('water', 0.13, 0.01, (0.0, 0.0, 0.078), water, sides=20)
    # Оголовок из грубых камней.
    kit.stone_ring('curb', 0.24, 9, (0.13, 0.15, 0.15), 0.04, rock, seed=7)
    # Плита-крышка, сдвинутая в сторону и опёртая на оголовок.
    kit.stone('lid', (0.36, 0.30, 0.06), (-0.20, 0.14, 0.22), rock, seed=3, rot_z=math.radians(25))
    # Желоб, по которому вода со двора стекает в устье.
    for i in range(3):
        kit.stone('gutter_l%d' % i, (0.11, 0.04, 0.05), (0.33 + i * 0.07, 0.035, 0.065), rock, seed=20 + i)
        kit.stone('gutter_r%d' % i, (0.11, 0.04, 0.05), (0.33 + i * 0.07, -0.035, 0.065), rock, seed=30 + i)
    # Кувшин и черпак с верёвкой у оголовка.
    kit.jar('jar', (0.14, -0.36, 0.04), 0.26, clay)
    kit.cylinder('dipper', 0.035, 0.05, (-0.10, -0.31, 0.065), wood, sides=12)
    kit.cylinder('rope', 0.006, 0.26, (-0.02, -0.26, 0.05), wood, sides=6, rot=(math.radians(90), 0.0, math.radians(55)))
