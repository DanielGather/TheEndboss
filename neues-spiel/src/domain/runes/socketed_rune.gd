class_name SocketedRune
extends RefCounted
## Eine Unterstützungs-Rune in einem Runenplatz eines Stabs: welche Rune auf welcher Stufe, und bei
## einer verderbten Rune (Einzelstück, PRD Barriere/Schwarzglut/Verderben 6.6) ihre Instanz-ID. Nach
## `create` nie verändert.

## Kennung der Rune (`SupportRuneDef.id`).
var rune_id: StringName
## Ihre Stufe (ab 1).
var level: int
## Die Instanz-ID der verderbten Rune (`CorruptedRunes`); leer = eine gewöhnliche Rune vom Stapel.
## Rune und Stufe stehen dann zusätzlich hier, damit Stufe und Kopien ohne Nachschlagen gehen.
var instance_id: String = ""


static func create(
	socketed_rune_id: StringName, rune_level: int, corrupted_instance_id: String = ""
) -> SocketedRune:
	assert(rune_level >= 1, "Eine Rune hat mindestens Stufe 1: %d" % rune_level)
	var rune := SocketedRune.new()
	rune.rune_id = socketed_rune_id
	rune.level = rune_level
	rune.instance_id = corrupted_instance_id
	return rune


## Ist es eine verderbte Rune (ein Einzelstück)?
func is_corrupted() -> bool:
	return not instance_id.is_empty()


## Die Item-ID, unter der die Rune im Lager liegt: der Stapel oder das verderbte Stück.
func get_item_id() -> String:
	if is_corrupted():
		return CorruptedRuneItemDef.item_id_for(rune_id, level)
	return RuneItemDef.support_item_id(rune_id, level)
