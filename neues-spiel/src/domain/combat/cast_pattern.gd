class_name CastPattern
extends RefCounted
## Der Schussrhythmus eines Stabs (PRD Stäbe/Runen/Passivbaum 4.4, Stabeigenschaft Salve), für den
## Dungeon (`FireballAutoCast`) und die Boss-Arena (`BossFireballVolley`): gleichmäßig, oder
## mehrere Schüsse in schneller Folge und danach eine Pause für die ganze Salve. Über eine Salve
## vergeht genau so viel Zeit wie für dieselben Schüsse im gleichmäßigen Rhythmus; im Mittel bleibt
## die Zahl der Schüsse gleich. Zustand eines Laufs oder Kampfs.

var _shots_in_volley: int = 0
var _last_shot_index: int = 0


## Die Abklingzeit nach dem Schuss, der gerade abgegeben wird. `base_cooldown_ms` ist die
## Abklingzeit der Fertigkeit, `shots_per_volley` die Schüsse je Salve (1 = gleichmäßig) und
## `shot_interval_ms` der Abstand zwischen zwei Schüssen einer Salve. Der Abstand ist nie länger
## als die Abklingzeit: Eine Salve ist nie langsamer als der gleichmäßige Rhythmus.
func next_cooldown_ms(
	base_cooldown_ms: float, shots_per_volley: int, shot_interval_ms: float
) -> float:
	_last_shot_index = _shots_in_volley
	if shots_per_volley <= 1:
		_shots_in_volley = 0
		_last_shot_index = 0
		return base_cooldown_ms
	var interval_ms := minf(shot_interval_ms, base_cooldown_ms)
	_shots_in_volley += 1
	if _shots_in_volley < shots_per_volley:
		return interval_ms
	_shots_in_volley = 0
	return base_cooldown_ms * shots_per_volley - interval_ms * (shots_per_volley - 1)


## Der wievielte Schuss seiner Salve der zuletzt geplante war (0 = der erste; gleichmäßig immer 0).
## Trommelfeuer macht jeden Schuss einer Salve stärker (PRD Karten, Builds und Entwicklungen 9.4).
func get_last_shot_index() -> int:
	return _last_shot_index
