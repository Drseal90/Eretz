# ERETZ — памятка для ИИ

- Перед работой прочитать `STATUS.md` (где мы) и нужный раздел `TZ.md` (что делаем).
- Один этап в работе; ТЗ меняется только между этапами; новые идеи — в `IDEAS.md`.
- Движок: Godot 4.7, исполняемые файлы в `C:\Godot\`. Язык GDScript.
- `sim/` — правила без графики (RefCounted, без узлов); `view/` — отрисовка; `ui/` — панели.
  Скрипты подключаются через `preload`, без `class_name`.
- Строки интерфейса — ключи в `locale/strings.csv`; после правки CSV выполнить
  `Godot_Console.exe --headless --path . --import`.
- Проверки: `Godot_Console.exe --headless --path . --script res://tests/run_tests.gd`.
  Каждое новое правило игры получает проверку.
- Снимок экрана работающей игры: `Godot_Console.exe --path . -- --demo --shot=<файл.png>`
  (ещё есть `--town` — готовый пробный город, `--layer=<water|bread|services|troubles>`,
  `--grid`, `--zoom=`, `--save`, `--load`, `--paint-test`, `--months=<N>`, `--weather=<rain|storm|dust|calm>` — погода для снимка,
  `--map=<имя>` — карта из `missions/<имя>`, `--cam=<x,y>`, `--no-hud`,
  `--turn=<1|2|3>` — повернуть карту на четверти оборота (ставить до `--cam`),
  `--yaw=<градусы>`, `--tilt=<градусы>`, `--dist=<клеток>` — вид объёмной карты (она
  главная), `--flat` — прежняя плоская карта (к ней `--turn`, `--zoom`),
  `--climate=<hills|shephelah|negev|aravah>` — включить
  движок воды `sim/water.gd`).
- Числа баланса — только в `data/balance.gd`; месячный расчёт — в `sim/month.gd`.
- Руководитель проекта — не программист: объяснять простыми словами, свои
  предложения помечать как предложения.
- Оформление игры — по макету экрана руководителя: `design/maket_ekrana.jpg`, разбор
  на части и порядок работ — `design/MAKET.md`, промпты для картинок — `design/PROMPTS.md`.
- Карта: высоты для картинки считает `view/relief.gd` (правила знают только уровни
  0–4). Камень на ровном месте — гора, на склоне холма — подпорная стена террасы.
  Перевод клетки в точку экрана — только через `relief.project/ground/center/pick`
  (они учитывают поворот карты `relief.turn`), не через `Iso` напрямую.
- Карта миссии собирается командой
  `Godot_Console.exe --headless --path . --script res://tools/draw_to_map.gd -- --mission=<имя>`
  по настройкам `missions/<имя>/source/draw.json` (`two_grounds`, `green_zones`,
  `no_water`, `terraces`, `climate`, `model`).
- Объёмная карта — главный вид (F6 — плоская): `view/land3d.gd` — земля, деревья,
  постройки, люди на улицах; `view/orbit.gd` — камера (плавный поворот, наклон,
  приближение, указатель); `view/build3d.gd` — постройки и фигурки из простых тел.
  Высоты те же — из `view/relief.gd`. Слои и погода — прежние плоские картинки
  (`view/overlay_view.gd`, `view/weather_view.gd`), на экран их ставит объёмная камера
  (`relief.lens`).
- Террасные горы: `sim/terrace_gen.gd` — стены по уступам, проезды, почва за стеной,
  отчёт по ярусам (стройка, поля, цистерны, колодцы, шаги от входа). В `draw.json`
  это настройка `farm_terraces` (`{"soil": доля}`); новую гору с террасами делает
  `Godot_Console.exe --headless --path . --script res://tools/make_hill.gd -- --mission=<имя>`.
- Горы: где камень — `sim/rock_gen.gd` (карту с горами делает
  `Godot_Console.exe --headless --path . --script res://tools/make_rocks.gd -- --mission=<имя>`),
  форму горы (осыпь, пласты, гребни, промоины) — `rock_rise` в `view/relief.gd`.
- Оформление панелей (цвета, рамки, шрифт) — только в `ui/style.gd`.
- Картинки местности: исходники в `assets/source/`, готовит их `tools/prepare_art.gd`
  (лист объектов — несколько предметов в ряд на прозрачном фоне), затем `--import`.
- Картинки воды: исходники в `assets/source/water/` (все 59 от руководителя — в
  `assets/from_chatgpt/water/`, в git не хранятся); после замены выполнить
  `Godot_Console.exe --headless --path . --script res://tools/prepare_water_art.gd`
  и `--import`. Имя с `_empty` — хранилище без воды, с `_work` — постройка за работой.
- На карте с климатом воду разносят водоносы от постройки «Источник» (`_water_carriers`
  в `sim/month.gd`); на карте без климата — прежние правила (`_water`).
