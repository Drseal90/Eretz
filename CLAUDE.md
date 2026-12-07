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
  `--climate=<hills|shephelah|negev|aravah>` — включить
  движок воды `sim/water.gd`).
- Числа баланса — только в `data/balance.gd`; месячный расчёт — в `sim/month.gd`.
- Руководитель проекта — не программист: объяснять простыми словами, свои
  предложения помечать как предложения.
- Картинки воды: исходники в `assets/source/water/` (все 59 от руководителя — в
  `assets/from_chatgpt/water/`, в git не хранятся); после замены выполнить
  `Godot_Console.exe --headless --path . --script res://tools/prepare_water_art.gd`
  и `--import`. Имя с `_empty` — хранилище без воды, с `_work` — постройка за работой.
- На карте с климатом воду разносят водоносы от постройки «Источник» (`_water_carriers`
  в `sim/month.gd`); на карте без климата — прежние правила (`_water`).
