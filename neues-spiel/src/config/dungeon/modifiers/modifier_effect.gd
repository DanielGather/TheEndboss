class_name ModifierEffect
extends Resource
## Basis aller Wirkungen eines Dungeon-Modifikators (`ModifierEffect` in PRD_Dungeon_Skalierung
## 8.4). Jede Art hat ihr Ziel und ist eine eigene Klasse (Regel 4): `EnemyModifierEffect` (Gegner),
## `DirectorModifierEffect` (Director, Elite-Chance, Gegnergrenze), `PlayerModifierEffect` (Figur,
## nur im Lauf). Die Basis tut nichts.

## Welchen Wert des Directors ein `DirectorModifierEffect` verändert.
enum DirectorKey {
	## Die Credit-Rate pro Sekunde.
	CREDITS_PER_SEC,
	## Die Elite-Chance.
	ELITE_CHANCE,
	## Die Obergrenze gleichzeitig lebender Gegner.
	MAX_TOTAL_ALIVE_ENEMIES,
}


## Verändert die Multiplikatoren dieses Gegners (nur `EnemyModifierEffect`).
func modify_enemy(_enemy_def: EnemyDef, _multipliers: EnemyStatMultipliers) -> void:
	pass


## Der Faktor dieser Wirkung für diesen Wert des Directors; 1, wenn sie ihn nicht ändert.
func get_director_multiplier(_key: DirectorKey) -> float:
	return 1.0


## Der Faktor dieser Wirkung für diesen Charakterwert der Figur im Lauf; 1, wenn sie ihn nicht
## ändert.
func get_player_multiplier(_stat_key: Stats.StatKey) -> float:
	return 1.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	return []
