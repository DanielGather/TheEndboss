class_name SocketedRune
extends RefCounted
## Eine Unterstützungs-Rune in einem Runenplatz eines Stabs: welche Rune auf welcher Stufe. Nach
## `create` nie verändert.

## Kennung der Rune (`SupportRuneDef.id`).
var rune_id: StringName
## Ihre Stufe (ab 1).
var level: int


static func create(socketed_rune_id: StringName, rune_level: int) -> SocketedRune:
	assert(rune_level >= 1, "Eine Rune hat mindestens Stufe 1: %d" % rune_level)
	var rune := SocketedRune.new()
	rune.rune_id = socketed_rune_id
	rune.level = rune_level
	return rune
