# ERETZ Engines

Общие технологии для Science и Games. Настоящий runtime пока расположен в game/; этот каталог задаёт границы, не означает, что код уже стал независимой библиотекой. Каждый модуль имеет собственный индекс и будущий контракт.

- [water](water/README.md)
- [terrain & mountains](terrain-mountains/README.md)
- [vegetation](vegetation/README.md)
- [environment](environment/README.md)
- [fauna](fauna/README.md)
- [rendering](rendering/README.md)
- [geometry & scene](geometry-scene/README.md)

Правило: физическая модель и каноническое состояние не зависят от графического стиля; научные измерения отдельно от художественных эффектов. Игровой спрос воды и цистерны — game/mechanics/water/. Никаких дублирующих рендереров, пока не установлена необходимость и контракт.
