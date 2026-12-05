class_name GlassCoreBonusDef
extends CorruptionBonusDef
## Glaskern (PRD Barriere/Schwarzglut/Verderben 6.4, zweischneidig): Wirkung und Preis der Rune
## zählen mehrfach (wie Kopien, `StaffLoadout`); die Figur nimmt mehr Schaden
## (`PlayerVitals.take_damage`).

@export_group("Glaskern")
## So viele Kopien der Rune wirken (mindestens 2). Beispiel: 2.
@export var copies: int = 2
## Zuschlag auf jeden Schaden an der Figur in Prozent (über 0). Beispiel: 15.
@export var damage_taken_percent: float = 15.0


func add_to(shape: CorruptionShape, _element: Element.Kind) -> void:
	shape.damage_taken_factor *= 1.0 + damage_taken_percent / 100.0


func get_copies() -> int:
	return copies


## Gebändigt: Die Figur nimmt nicht mehr Schaden.
func tamed() -> CorruptionBonusDef:
	var copy := duplicate() as GlassCoreBonusDef
	copy.damage_taken_percent = 0.0
	return copy


func get_placeholder_values() -> Dictionary[String, String]:
	return {"percent": _format(damage_taken_percent)}


func validate() -> Array[String]:
	var problems := super()
	if copies < 2:
		problems.append("copies muss mindestens 2 sein (ist %d)." % copies)
	problems.append_array(
		_find_positive_percent_problems("damage_taken_percent", damage_taken_percent)
	)
	return problems
