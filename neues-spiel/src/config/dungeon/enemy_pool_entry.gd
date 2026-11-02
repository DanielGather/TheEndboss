class_name EnemyPoolEntry
extends Resource
## Ein Gegner im Pool eines Dungeons (`EnemyPoolEntry` in PRD_Dungeon_Skalierung 7.2): Der Director
## wählt aus den verfügbaren Einträgen nach Gewicht und kauft sie mit Credits.

@export_group("Gegner")
## ID des Gegners (siehe `EnemyDef.id`, z. B. "skeleton_melee"). Pflicht; ob es ihn gibt, prüft
## `DungeonContent`.
@export var enemy_id: String = ""

@export_group("Auswahl")
## Grundgewicht bei der Zufallsauswahl (größer als 0). Beispiel: 10 = zehnmal so oft wie 1.
@export var weight: float = 1.0
## Verändert das Gewicht mit der Laufzeit (Eingabe: Minuten; optional, leer = gleichbleibend).
## Beispiel: Linear mit 0.3 = Magier werden je Minute um 30 % häufiger.
@export var weight_per_minute: ScalingCurve
## Credits pro Exemplar in diesem Dungeon. 0 = der Wert des Gegners (`EnemyDef.spawn_cost`).
@export var cost: float = 0.0

@export_group("Pack")
## Kleinste Zahl Exemplare pro Kauf (mindestens 1).
@export var pack_min: int = 1
## Größte Zahl Exemplare pro Kauf (mindestens `pack_min`).
@export var pack_max: int = 1

@export_group("Verfügbarkeit")
## Erst ab dieser Laufzeit im Pool, in Sekunden (mindestens 0). Beispiel: 30.
@export var available_from_sec: float = 0.0
## Nur bis zu dieser Laufzeit im Pool, in Sekunden. INF = bis zum Ende.
@export var available_until_sec: float = INF
## Erst ab dieser Stufe im Pool (mindestens 1).
@export var min_tier: int = 1
## Höchstens so viele gleichzeitig lebende Exemplare dieses Gegners. 0 = unbegrenzt.
@export var max_alive: int = 0


## Die Credits pro Exemplar bei dieser Basis-Config des Gegners.
func get_cost(enemy_def: EnemyDef) -> float:
	return cost if cost > 0.0 else enemy_def.spawn_cost


## Ist der Eintrag zu dieser Laufzeit und Stufe im Pool?
func is_available(elapsed_seconds: float, tier: int) -> bool:
	return (
		elapsed_seconds >= available_from_sec
		and elapsed_seconds <= available_until_sec
		and tier >= min_tier
	)


## Das Gewicht nach `minutes` Minuten Laufzeit, nie unter 0.
func get_weight(minutes: float) -> float:
	if weight_per_minute == null:
		return weight
	return maxf(0.0, weight * weight_per_minute.evaluate(minutes))


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob der Gegner existiert, prüft
## `DungeonContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if enemy_id.is_empty():
		problems.append("enemy_id fehlt.")
	problems.append_array(ConfigChecks.find_positive_problems("weight", weight))
	problems.append_array(ConfigChecks.find_non_negative_problems("cost", cost))
	if pack_min < 1:
		problems.append("pack_min muss mindestens 1 sein (ist %d)." % pack_min)
	if pack_max < pack_min:
		problems.append(
			"pack_max (%d) darf nicht unter pack_min (%d) liegen." % [pack_max, pack_min]
		)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("available_from_sec", available_from_sec)
	)
	if is_nan(available_until_sec) or available_until_sec < available_from_sec:
		problems.append(
			(
				"available_until_sec (%s) darf nicht vor available_from_sec (%s) liegen."
				% [available_until_sec, available_from_sec]
			)
		)
	if min_tier < 1:
		problems.append("min_tier muss mindestens 1 sein (ist %d)." % min_tier)
	if max_alive < 0:
		problems.append("max_alive darf nicht negativ sein (ist %d)." % max_alive)
	if weight_per_minute != null:
		for curve_problem in weight_per_minute.validate():
			problems.append("weight_per_minute: %s" % curve_problem)
	return problems
