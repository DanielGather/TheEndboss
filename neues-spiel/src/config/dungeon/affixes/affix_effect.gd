class_name AffixEffect
extends Resource
## Basis aller Wirkungen eines Affixes (`effect` der `AffixDef` in PRD_Dungeon_Skalierung 8.2).
## Jede Art ist eine eigene Klasse mit ihren Pflichtfeldern (Regel 4): `StatMultiplierEffect`
## (Flink), `DeathExplosionEffect` (Explosiv), `ShieldEffect` (Geschützt), `SplitEffect` (Teilend)
## und `TeleportEffect` (Teleportierend). Eine Wirkung ist reine Config; sie sagt nur, was beim
## Ereignis entsteht, der Zustand lebt im Lauf (`AffixRuntime`). Die Basis tut nichts.


## Verändert die Multiplikatoren der Werte eines Elites mit diesem Affix (beim Spawnen).
func modify_multipliers(_multipliers: EnemyStatMultipliers) -> void:
	pass


## Der Zustand dieses Affixes am neuen Gegner (z. B. das Schild), oder `null`, wenn er keinen
## braucht. `enemy_hp` ist das Leben des Gegners beim Spawnen.
func create_runtime(_enemy_hp: float, _affix_color: Color) -> AffixRuntime:
	return null


## Was beim Tod eines Elites mit diesem Affix entsteht, oder `null`, wenn die Wirkung beim Tod
## nichts tut. `damage_multiplier` ist der Schaden-Multiplikator des Gegners (Stufe, Zeit, Elite),
## `affix_color` die Farbe des Affixes.
func create_death_explosion(
	_position: Vector2, _damage_multiplier: float, _affix_color: Color
) -> DeathExplosion:
	return null


## Die Gegner, die beim Tod entstehen (Teilung); leer, wenn die Wirkung nichts abspaltet.
func create_splits(
	_position: Vector2, _dead_def: EnemyDef, _has_entered_world: bool
) -> Array[SplitSpawn]:
	return [] as Array[SplitSpawn]


## Mit welchem Faktor dieser Affix die Größe des Elites zusätzlich ändert (Standard 1 = gar nicht).
func get_elite_size_multiplier() -> float:
	return 1.0


## Die Werte für die Platzhalter der Beschreibung (`AffixDef.description`), z. B. `{radius}`.
func get_description_values() -> Dictionary[String, String]:
	return {}


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	return []
