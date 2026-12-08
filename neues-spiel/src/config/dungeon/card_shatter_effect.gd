class_name CardShatterEffect
extends ShatterEffect
## Mechanik-Karte Prallsplitter (PRD Karten, Builds und Entwicklungen 7): Geschosse zerfallen beim
## Aufprall in Splitter, wie beim Feuerball-Talent Splitterglut, nur schwächer. Hat der Zauber
## Splitterglut schon, gilt das Talent (die Karte ersetzt keine Gestalt, Regel 9.1); wird das
## Talent später gewählt, ersetzt es die Karte.


func accumulate_into(tally: AbilityEffectTally) -> void:
	if tally.fireball_talents.shatter == null:
		tally.fireball_talents.shatter = self


func get_needed_tags() -> int:
	return AbilityTag.Tag.PROJECTILE
