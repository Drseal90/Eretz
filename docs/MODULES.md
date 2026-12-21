# Каталог модулей

Наличие файлов означает наличие компонентов, не доказательство полной готовности или независимой сборки. Результаты тестирования 116 — исторические, см. [отчёт](../game/docs/integration-116/RESULT.md).

| Модуль | Состояние |
|---|---|
| [Water / Hydro Engine](../engines/water/README.md) | код интегрирован, самостоятельной сборки не подтверждено |
| [Terrain & Mountain Engine](../engines/terrain-mountains/README.md) | v1.x в проекте; Mountain 2.0 — ТЗ |
| [Vegetation Engine](../engines/vegetation/README.md) | модели и визуализация присутствуют, полнота нового ТЗ не доказана |
| [Environment / Weather / Wind Engine](../engines/environment/README.md) | компоненты присутствуют |
| [Fauna & Motion Engine](../engines/fauna/README.md) | компоненты присутствуют |
| [Rendering / Style / RTX](../engines/rendering/README.md) | текущий OpenGL, альтернативные режимы и RTX worker; Dual Style и Mega Geometry как развитие |
| [Scene Geometry & Camera](../engines/geometry-scene/README.md) | код присутствует |
| [Photo2Vegetation](../technology/photo2vegetation/README.md) | существует Blender-питомник, полная технология фото→модель в ТЗ |
| [Sprite ↔ Model](../technology/sprite-model/README.md) | направление разработки, полная двусторонняя технология не подтверждена |
| [Materials / Texture Pipeline](../technology/materials/README.md) | инструменты существуют; дальнейшее сглаживание — отдельная задача |
| [GIS ingestion / GLB Export](../technology/gis-export/README.md) | код встраивается в текущий Godot-проект |
| [Development & QA tools](../technology/developer-tools/README.md) | код/стенды есть |
| [Экономика, производство, торговля](../game/mechanics/economy-trade/README.md) | реализации базовых правил и отдельных сцен присутствуют; полная Living Economy — ТЗ |
| [Строительство, дороги, логистика](../game/mechanics/construction-infrastructure/README.md) | скрипты присутствуют |
| [Водоснабжение поселения](../game/mechanics/water/README.md) | правила v7 и v8 интегрированы; разные размеры и ёмкости цистерн |
| [Население, здоровье, социальная жизнь и культура](../game/mechanics/population-culture/README.md) | частичные системы присутствуют |
| [Оборона и дипломатия](../game/mechanics/military-diplomacy/README.md) | полноценный самостоятельный движок не подтверждён, есть проект ТЗ |
| [Мир, календарь, сценарии и UI](../game/mechanics/world-scenarios/README.md) | текущая игровая база |
| [Сохранения и совместимость](../game/mechanics/save-compatibility/README.md) | версия 116, исторические проверки задокументированы |
| [Science](../science/README.md) | DEM/экспорт есть в игре; независимый продукт предстоит |
| [AI ERETZ](../ai/README.md) | спецификация, автономный сервис предстоит |
| [Shared](../shared/README.md) | контракты запланированы |

Внешние ТЗ (не публикуем их текст в публичном Git): Mountain Engine 2.0, AI Agent v1.0, Living Economy, Military & Diplomacy, Photo2Vegetation, RTX Mega Geometry, Dual Renderer/Live Style, Social & Culture (сверить отдельно), Trade (сверить отдельно). Перед реализацией сверить с HEAD 116 и проверить уже работающие функции.
