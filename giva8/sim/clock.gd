extends RefCounted
## Игровые часы: пауза и три скорости. Переводят секунды в прошедшие месяцы.

const Balance = preload("res://giva8/data/balance.gd")

## Номер скорости в Balance.SPEEDS: 0 — пауза.
var speed := 1
## Какая часть текущего месяца уже прошла, от 0 до 1.
var progress := 0.0


func set_speed(index: int) -> void:
	speed = clampi(index, 0, Balance.SPEEDS.size() - 1)


func multiplier() -> float:
	return Balance.SPEEDS[speed]


## Возвращает, сколько месяцев закончилось за delta секунд.
func tick(delta: float) -> int:
	progress += delta * multiplier() / Balance.SECONDS_PER_MONTH
	var months := floori(progress)
	progress -= months
	return months
