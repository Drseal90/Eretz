# ERETZ Project

ERETZ — экосистема историко-археологической цифровой реконструкции, научных инструментов и исторических игр.

| Направление | Каталог | Состояние |
|---|---|---|
| ERETZ Games | [game/](game/README.md) | «Знакомство-116»: действующий проект Godot перенесён целиком |
| ERETZ Science | [science/](science/README.md) | существующие карты/экспорт; выделение автономного научного приложения предстоит |
| AI ERETZ | [ai/](ai/README.md) | проект научного агента; отдельный сервис предстоит |
| ERETZ Engines | [engines/](engines/README.md) | каталог общих природных/графических технологий, код пока в game/ |
| ERETZ Technology | [technology/](technology/README.md) | каталог инструментов подготовки данных и ассетов |
| Shared | [shared/](shared/README.md) | будущие независимые контракты |
| Документы | [docs/](docs/README.md) | инвентаризация, архитектура, поэтапная миграция |

## Запуск игры

На Windows с Godot 4.7.2 в `C:\Godot\` используйте прежние команды в корне:
- [GIVA-116.cmd](GIVA-116.cmd) — новая Гива; [GIVA-LOAD.cmd](GIVA-LOAD.cmd) — продолжить.
- [MEGIDDO-116.cmd](MEGIDDO-116.cmd) — Мегиддо.
- [PLAY-Znakomstvo.cmd](PLAY-Znakomstvo.cmd), [CONTINUE-115.cmd](CONTINUE-115.cmd), [CLASSIC-90.cmd](CLASSIC-90.cmd), [WORLD-115.cmd](WORLD-115.cmd).
- Все исходные команды, ресурсы, карты, тесты, прежние документы и старые версии находятся в [game/](game/README.md). В редакторе открывайте `game/project.godot`.

**Статус:** кандидат реструктуризации, не подтверждённая игровая сборка. База — [116](https://github.com/Drseal90/Eretz/commit/cfd0e9781a67554d9fe8a988296d66454ad4328b). До проверки на Windows не объединять с main. Правила и настройки проекта не изменены, но перенос рабочего каталога требует тестов. Не используйте настоящий профиль сохранений для проверки.

Начать с [архитектуры](docs/ARCHITECTURE.md), [описи](docs/inventory/README.md) и [плана миграции](docs/MIGRATION.md).
