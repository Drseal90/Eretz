# Картинки земли

Текстуры земли от ChatGPT. Исходные картинки — `assets/source/`, бесшовные текстуры
и вырезанные предметы готовит `tools/prepare_art.gd`
(`Godot_Console.exe --headless --path . --script res://tools/prepare_art.gd`).
Игра читает их с диска (`view/terrain_art.gd`); если файла нет, клетка рисуется
цветным ромбом.

- `<вид>.png` — бесшовная земля сверху на 8×8 клеток: plain, fertile, pasture, rock,
  forest, scrub, sand, wadi, water, road; `cliff.png` — слоистый камень обрыва.
- `assets/objects/` — дуб, маслина, куст, валун, родник, по 4 варианта.

Прежний вариант земли, снятый в Blender, можно пересобрать скриптом
`tools/relief/terrain_tiles.py`.

`fertile.png` (пашня) по просьбе руководителя сделана спокойнее (2026-12-06): вместо
ярко-красной земли в полоску — смесь лесной земли от ChatGPT, тона прежней пашни и
пастбища. Исходная картинка в полоску — `assets/source/fertile.png`.
