# Мегиддо 01 · Дорога к рынку

[Итоги и ограничения](../audit-2026-12-14/SUMMARY.md) · [Исходный художественный замысел](brief.md)

![Квартал в игре](https://github.com/Drseal90/Eretz/blob/d3f37d3a46e2feec9f5b7c5187fbb9a7b4965e7a/docs/megiddo/market.png)

Этот прототип показывает дома III и IV уровней на пустых участках и десять демонстрационных прохожих. Движение по двум улицам не меняет население и экономику. Отдельный профиль ERETZ_MEGIDDO_01. Без аргументов открывается обычная стартовая сцена.

## Запуск из корня проекта

Используйте Godot 4.7.2. После импорта выберите одну из двух команд просмотра. Первая открывает изометрию, вторая — перспективу улицы.

```sh
godot --headless --path . --import
godot --path . -- --map=megiddo --settle --quarter --view --cam=48,50 --dist=9 --yaw=0 --tilt=30 --classic --wind=30,35
godot --path . -- --map=megiddo --settle --quarter --view --cam=48,50 --dist=9 --yaw=15 --tilt=25 --sun=screen --wind=30,35
```

Tab переключает оформление квартала. G показывает каналы, пробел ставит прохожих на паузу, F10 меняет проекцию, M возвращает камеру к рынку.

## Проверка

```sh
godot --path . --script res://tests/quarter_smoke.gd -- --map=megiddo --settle --quarter --view --cam=48,50 --dist=9 --yaw=0 --tilt=30 --classic --wind=30,35
```
