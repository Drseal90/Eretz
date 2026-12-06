"""Колодец в низине: каменный оголовок, поперечина на двух столбах, кувшины.

Что известно: колодцы копали до подземной воды и обкладывали камнем; воду
поднимали кувшином на верёвке. Что додумано: высота оголовка и ворот-поперечина.
"""
import math

import kit

SIZE = 1
SCALE = 1.3


def build():
    rock = kit.material('fieldstone', (0.64, 0.52, 0.34), bump=0.6, scale=9.0, spots=0.5)
    dark = kit.material('shaft', (0.03, 0.04, 0.05), rough=0.4)
    water = kit.material('water', (0.08, 0.20, 0.28), rough=0.12)
    wood = kit.material('wood', (0.28, 0.17, 0.08), bump=0.4, scale=30.0)
    clay = kit.material('terracotta', (0.55, 0.24, 0.12), rough=0.7, spots=0.3, scale=20.0)
    earth = kit.material('trodden_earth', (0.45, 0.34, 0.21), bump=0.3, scale=25.0, spots=0.3)

    kit.cylinder('ground', 0.42, 0.02, (0.0, 0.0, 0.01), earth, sides=28)
    # Оголовок в три ряда камней.
    for row in range(3):
        kit.stone_ring('curb%d' % row, 0.24, 10, (0.11, 0.14, 0.09), 0.02 + row * 0.085, rock, seed=11 + row)
    kit.cylinder('shaft', 0.19, 0.02, (0.0, 0.0, 0.20), dark, sides=20)
    kit.cylinder('water', 0.15, 0.01, (0.0, 0.0, 0.212), water, sides=20)
    # Два столба и поперечина с верёвкой.
    for side in (-1.0, 1.0):
        kit.box('post', (0.05, 0.05, 0.62), (0.0, side * 0.33, 0.31), wood, rot=(0.0, 0.0, math.radians(8 * side)), bevel=0.008)
    kit.cylinder('beam', 0.028, 0.80, (0.0, 0.0, 0.60), wood, sides=10, rot=(math.radians(90), 0.0, 0.0))
    kit.cylinder('rope', 0.007, 0.34, (0.0, 0.0, 0.43), wood, sides=6)
    kit.jar('bucket', (0.0, 0.0, 0.20), 0.13, clay)
    kit.jar('jar', (0.32, -0.24, 0.02), 0.25, clay)
