#!/bin/sh
# Снимает все скалы карты в assets/objects. Запуск из папки проекта:
#   sh tools/blender/render_crags.sh
# После него: Godot_Console.exe --headless --path . --import
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
render() {
	"$B" --background --python tools/blender/render_sprite.py -- --model=crag --size=$1 --seed=$2 --height=$3 --out="assets/objects/$4.png" $5 2>&1 | grep -i "error\|Traceback" | tail -5
}
# Массивы 3×3 и 2×2 клетки — из них складываются хребты.
render 3 1 2.0 crag3_0 --blend=blender/crag.blend
render 3 2 1.7 crag3_1
render 3 3 2.2 crag3_2
render 3 5 1.9 crag3_3
render 2 1 1.4 crag2_0
render 2 2 1.2 crag2_1
render 2 3 1.5 crag2_2
render 2 4 1.3 crag2_3
# Одиночные скалы и низкие уступы для крутых склонов.
render 1 1 0.9 crag1_0
render 1 2 0.75 crag1_1
render 1 3 0.95 crag1_2
render 1 4 0.8 crag1_3
render 1 11 0.5 ledge_0
render 1 12 0.58 ledge_1
render 1 13 0.46 ledge_2
render 1 14 0.62 ledge_3
