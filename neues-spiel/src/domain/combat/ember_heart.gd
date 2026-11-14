class_name EmberHeart
extends RefCounted
## Glutherz im Lauf (PRD Schmiede-Kunstwerke 3, Runde 2): Ein Kill lässt mit `drop_chance` einen
## Funken an der Stelle des Gegners entstehen. Er fliegt zur Figur; kommt er an, heilt er sie um
## `heal_percent` ihres vollen Lebens. Reine Entscheidung (Regel 5): der Wurf kommt als Parameter.
## Zustand eines Laufs.

var _def: EmberHeartEffectDef
var _sparks: PackedVector2Array = PackedVector2Array()


static func create(def: EmberHeartEffectDef) -> EmberHeart:
	var heart := EmberHeart.new()
	heart._def = def
	return heart


## Ein Kill bei `position`; `roll` (0 bis 1) unter der Chance lässt einen Funken entstehen. Gibt
## zurück, ob einer entstanden ist.
func on_kill(position: Vector2, roll: float) -> bool:
	if roll >= _def.drop_chance:
		return false
	_sparks.append(position)
	return true


## Ein Bild: Die Funken fliegen zur Figur. Gibt den Anteil des vollen Lebens zurück, den die
## angekommenen Funken heilen (0 ohne Ankunft).
func advance(delta_ms: float, player_position: Vector2) -> float:
	var step := _def.spark_speed * delta_ms / 1000.0
	var flying := PackedVector2Array()
	var arrived := 0
	for spark in _sparks:
		var moved := spark.move_toward(player_position, step)
		if moved.distance_to(player_position) <= _def.catch_radius:
			arrived += 1
		else:
			flying.append(moved)
	_sparks = flying
	return arrived * _def.heal_percent / 100.0


## Wo die Funken gerade fliegen (für das Bild).
func get_sparks() -> PackedVector2Array:
	return _sparks
