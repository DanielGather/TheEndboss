class_name PlayerModifierEffect
extends ModifierEffect
## Ein Modifikator auf die Figur (`target: 'player'` in PRD_Dungeon_Skalierung 8.4): Ein Endwert des
## Charakters wird im Lauf mit einem Faktor multipliziert. Er gilt nur im Lauf; gespeichert wird
## nichts.

@export_group("Wirkung")
## Welcher Charakterwert verändert wird. Beispiel: `MAX_HP`.
@export var stat: Stats.StatKey = Stats.StatKey.MAX_HP
## Der Faktor (größer als 0). Beispiel: 0.8 = 20 % weniger.
@export var multiply: float = 1.0


func get_player_multiplier(stat_key: Stats.StatKey) -> float:
	return multiply if stat_key == stat else 1.0


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("multiply", multiply)
