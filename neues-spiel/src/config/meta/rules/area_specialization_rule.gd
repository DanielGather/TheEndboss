class_name AreaSpecializationRule
extends PassiveRuleDef
## Meisterschaften „Flächen“ an den Flächen des Start-Zaubers (PRD Berufungen und Passivbaum 5.4):
## Explosionen der Geschosse und Pulsschlag. Gegner in der inneren Hälfte nehmen mehr Schaden, und
## je Gegner in der Fläche über einer Zahl gibt es mehr Schaden. Im Dungeon und im Boss-Kampf.
## Jede Meisterschaft setzt nur ihre Zahl.

@export_group("Innere Hälfte")
## So viel Prozent mehr Schaden nehmen Gegner, deren Mitte in der inneren Hälfte des Radius liegt.
## Beispiel: 15.
@export var inner_damage_percent: float = 0.0

@export_group("Gedränge")
## Erst Gegner über dieser Zahl in der Fläche zählen. Beispiel: 3.
@export var crowd_threshold: int = 3
## So viel Prozent mehr Schaden je weiterem Gegner in der Fläche. Beispiel: 3.
@export var crowd_damage_percent_per_enemy: float = 0.0
## Höchstens so viel Prozent mehr Schaden durch das Gedränge. Beispiel: 30.
@export var crowd_max_percent: float = 0.0


## Zählt die Zahlen von `other` zu diesen (nur für eine neue Summe, nie an einer Config).
func add_from(other: AreaSpecializationRule) -> void:
	inner_damage_percent += other.inner_damage_percent
	if other.crowd_damage_percent_per_enemy > 0.0:
		crowd_threshold = other.crowd_threshold
	crowd_damage_percent_per_enemy += other.crowd_damage_percent_per_enemy
	crowd_max_percent += other.crowd_max_percent


## Faktor auf den Treffer einer Fläche an einem Gegner, dessen Mitte `distance` von der Mitte der
## Fläche mit `radius` liegt, wenn `crowd_count` Gegner in der Fläche sind.
func get_factor(distance: float, radius: float, crowd_count: int) -> float:
	var percent := inner_damage_percent if distance <= radius / 2.0 else 0.0
	percent += minf(
		crowd_damage_percent_per_enemy * maxi(0, crowd_count - crowd_threshold), crowd_max_percent
	)
	return 1.0 + percent / 100.0


## Ändert diese Regel überhaupt etwas?
func is_active() -> bool:
	return inner_damage_percent > 0.0 or crowd_damage_percent_per_enemy > 0.0


func validate() -> Array[String]:
	var problems: Array[String] = []
	if crowd_threshold < 0:
		problems.append("crowd_threshold darf nicht negativ sein (ist %d)." % crowd_threshold)
	for value_name: String in [
		"inner_damage_percent", "crowd_damage_percent_per_enemy", "crowd_max_percent"
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(value_name, value))
	return problems
