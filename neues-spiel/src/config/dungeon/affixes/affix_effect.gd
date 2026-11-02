class_name AffixEffect
extends Resource
## Basis aller Wirkungen eines Affixes (`effect` der `AffixDef` in PRD_Dungeon_Skalierung 8.2).
## Jede Art ist eine eigene Klasse mit ihren Pflichtfeldern (Regel 4); bisher gibt es nur
## `DeathExplosionEffect`. Eine Wirkung entscheidet nichts selbst, sie sagt nur, was beim Ereignis
## entsteht.


## Was beim Tod eines Elites mit diesem Affix entsteht, oder `null`, wenn die Wirkung beim Tod
## nichts tut. `damage_multiplier` ist der Schaden-Multiplikator des Gegners (Stufe, Zeit, Elite),
## `affix_color` die Farbe des Affixes.
func create_death_explosion(
	_position: Vector2, _damage_multiplier: float, _affix_color: Color
) -> DeathExplosion:
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	return []
