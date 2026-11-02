class_name DirectorModifierEffect
extends ModifierEffect
## Ein Modifikator auf den Director (`target: 'director'` in PRD_Dungeon_Skalierung 8.4).

@export_group("Wirkung")
## Welcher Wert verändert wird. Beispiel: `CREDITS_PER_SEC`.
@export var key: DirectorKey = DirectorKey.CREDITS_PER_SEC
## Der Faktor (größer als 0). Beispiel: 1.4 = 40 % mehr Gegner pro Sekunde.
@export var multiply: float = 1.0


func get_director_multiplier(requested_key: DirectorKey) -> float:
	return multiply if requested_key == key else 1.0


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("multiply", multiply)
