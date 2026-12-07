# Картинки воды («Год цистерн»)

Картинки от ChatGPT по промптам `art-prompts/water-system.md` (файлы проекта),
чёрный фон убран скриптом, лежат PNG с прозрачным фоном. Игра читает их прямо с
диска (`view/water_art.gd`), открывать редактор Godot не нужно. Пока файла нет,
игра рисует заглушку.

Номера присланных файлов с 06 на один больше номера промпта (05 не было):
06 — водоём (промпт 5), 7 — плитки желобов (6), 8 — носильщики (7), 9 — значки (8),
10 — макет квартала (9), 11 — водоём Гивона (10).

| Файл | Откуда | Где в игре |
|---|---|---|
| `well_closed/open/cutaway/blocked.png` | 01.1, 01.2, 01.3, 01 | колодец на карте (`well_open`); остальные — на потом (осада) |
| `house_cistern_closed/open/cutaway.png` | 02, 02.1, 02.2 | на потом (окно дома) |
| `cistern_summer/rain/empty.png` | 03, 03.1, 03.2 | общая цистерна: есть вода / идёт дождь и вода течёт / пусто |
| `cistern_cut_full/half/low/leak/chalk/granary.png` | 04.4, 04, 04.5, 04.1, 04.2, 04.3 | на потом (окно цистерны, трещины, мел) |
| `pool_full/half/dry.png` | 06.2, 06, 06.1 | водоём по запасу воды |
| `channel_ne/nw_dry/wet.png`, `settling_*`, `catchment_*` | лист 7 | желоба, отстойник, водосбор |
| `channel_turn_*`, `channel_tee_*`, `channel_end`, `channel_broken`, `street_gutter` | лист 7 | пока не используются: повороты и развилки рисуются линиями |
| `walker_water_woman.png` | лист 8, строка 1 | жительницы с кувшинами, 8 направлений |
| `walker_water_donkey.png` | лист 8, строка 2 | на потом (ослик для крепости) |
| `icon_*.png`, `water_icons.png` | лист 9 | кувшин и ил над цистерной на слое «вода» (F1) |
| `water_mockup.png` | 10 | только для сравнения |
| `gibeon_pool.png`, `gibeon_pool_cutaway.png` | 11.1, 11 | монумент на будущее |

Скрипт вырезки фона (Python + Pillow + numpy) лежит в `tools/cut_water.py`:
`python3 tools/cut_water.py <папка с pNN.jpg> assets/water`.
