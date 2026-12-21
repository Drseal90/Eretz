# ERETZ Engine — архив исходников 116

Источник: cfd0e9781a67554d9fe8a988296d66454ad4328b (main, «Знакомство-116», 21.12.2026). Исходные директории и Git-объекты копируются без изменения содержимого. Это архив-кандидат для будущего выделения SDK, а не проверенная самостоятельная сборка.

## Каталог реально присутствующих модулей

| Подсистема | Основные исходники | Связанные проверки / материалы |
|---|---|---|
| Общий интерфейс природы | view/nature_engine.gd, view/nature_lab.gd, view/land3d.gd | tests/engines.gd, tests/nature_views.gd |
| Рельеф и горы | view/strata_engine.gd, view/mountain.gd, view/mountain3d.gd, view/relief.gd, sim/terrain.gd, sim/rock_gen.gd | tools/mountain_lab.gd, tools/mountain_photo.gd, MOUNTAIN_ENGINE_REPORT_FOR_CHATGPT.md |
| Вода и берега | view/sea.gd, view/sea3d.gd, view/freshwater.gd, view/riverbanks.gd, view/water3d.gd, view/water_reflection.gd | tests/freshwater.gd, tests/water84.gd, developer kit |
| Водоснабжение/гидрология | sim/water.gd, sim/water108.gd, sim/rain_network.gd, sim/rain89.gd | tests/rain.gd, tests/rain89.gd, tests/hydro85.gd |
| Растительность | view/canopy_engine.gd, view/flora.gd, view/grass.gd, view/botany.gd, view/riparian.gd | tests/grass_views.gd, tests/leaf_views.gd |
| Фауна и движение | view/motion_engine.gd, view/fauna.gd, view/herds.gd, view/waterlife.gd | tests/wild.gd, tests/waterlife.gd, tests/hunt.gd |
| Погода, ветер, освещение | view/wind.gd, view/sandstorm.gd, view/weather_view.gd, view/daylight.gd, view/env.gd | tests/light_cycle.gd, tests/wind_preview.gd, tests/weather81.gd |
| Рендеринг | view/land3d.gd, view/iso.gd, view/terrain_rays.gd, view/live_rt.gd, rtx/ | rtx/README.md, tests/rays.gd, tests/rtx.gd |
| Карты и геоданные | sim/map_gen.gd, sim/map_edit.gd, sim/map_file.gd, sim/map_check.gd, view/map_view.gd, tools/dem_map.gd | sim/, tools/relief/ |
| Ассеты, модели, экспорт | view/model_export.gd, view/mountain_assets.gd, view/sea_assets.gd, assets/, tools/, blender/ | tests/export_homes.gd, tests/inventory.gd |
| Универсальная симуляция (кандидат) | sim/world.gd, sim/calendar.gd, sim/clock.gd, sim/month.gd, sim/save_game.gd | tests/run_tests.gd, tests/bridge116.gd |

## Условия повторного использования

1. Копия содержит и общие, и игровые вспомогательные файлы: их зависимости ещё предстоит разделить. Не считать всё содержимое sim/ универсальным API.
2. Исходные относительные пути внутри движка сохранены. Конфигурация и точки интеграции игры лежат в integration-reference/ только как образцы, поэтому не запускать этот каталог как готовый Godot-проект.
3. Для полного рабочего контекста используйте исходный коммит. Не переносить игровые данные/баланс в научную модель без отдельной валидации.
4. Проверить совместимость Godot, внешние библиотеки, бинарники RTX, текстуры и права на распространение до выпуска Studio. Наличие тестов не означает, что они выполнены при архивировании.
5. Перед следующим срезом сравнить исходный коммит и перечень модулей; сохранять Git SHA, изменения, зависимости и статус независимых проверок. Не модифицировать main ради архивирования.
