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
  `--grid`, `--zoom=`, `--save`, `--load`, `--paint-test`, `--months=<N>`, `--open-house`).
- Числа баланса — только в `data/balance.gd`; месячный расчёт — в `sim/month.gd`.
- Руководитель проекта — не программист: объяснять простыми словами, свои
  предложения помечать как предложения.
