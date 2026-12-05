class_name VoraciousBonusDef
extends CorruptionBonusDef
## Gefräßig (PRD Barriere/Schwarzglut/Verderben 6.4, zweischneidig): Die Rune belegt mehrere Plätze
## (ihren und die rechts daneben, `VoraciousSlots`) und wirkt wie mehrere Kopien (Wirkung und Preis,
## `StaffLoadout`).

@export_group("Gefräßig")
## So viele Kopien der Rune wirken (mindestens 2). Beispiel: 2.
@export var copies: int = 2
## So viele Plätze belegt sie, ab ihrem nach rechts (mindestens 2). Beispiel: 2.
@export var slot_span: int = 2


func get_copies() -> int:
	return copies


func get_slot_span() -> int:
	return slot_span


## Gebändigt: Sie belegt nur ihren eigenen Platz (die Kopien bleiben).
func tamed() -> CorruptionBonusDef:
	var copy := duplicate() as VoraciousBonusDef
	copy.slot_span = 1
	return copy


func get_placeholder_values() -> Dictionary[String, String]:
	return {"copies": str(copies), "slots": str(slot_span)}


func validate() -> Array[String]:
	var problems := super()
	if copies < 2:
		problems.append("copies muss mindestens 2 sein (ist %d)." % copies)
	if slot_span < 2:
		problems.append("slot_span muss mindestens 2 sein (ist %d)." % slot_span)
	return problems
