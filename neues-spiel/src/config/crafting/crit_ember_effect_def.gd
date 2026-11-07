class_name CritEmberEffectDef
extends ArtworkEffectDef
## Krit-Glut (PRD Crafting-Qualität 5.2): Jeder kritische Treffer verkürzt die laufenden
## Abklingzeiten der Fähigkeiten.
## Platzhalter: {cooldown_reduction_ms}, {internal_cooldown_ms}.

@export_group("Verkürzung")
## Um so viele Millisekunden verkürzt ein kritischer Treffer die laufenden Abklingzeiten.
@export var cooldown_reduction_ms: int = 150
## Der Effekt löst höchstens alle so viele Millisekunden aus.
@export var internal_cooldown_ms: int = 100


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"cooldown_reduction_ms": str(cooldown_reduction_ms),
		"internal_cooldown_ms": str(internal_cooldown_ms),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["cooldown_reduction_ms"])


func validate() -> Array[String]:
	var problems := validate_base()
	if cooldown_reduction_ms < 1:
		problems.append(
			"cooldown_reduction_ms muss mindestens 1 sein (ist %d)." % cooldown_reduction_ms
		)
	if internal_cooldown_ms < 0:
		problems.append(
			"internal_cooldown_ms darf nicht negativ sein (ist %d)." % internal_cooldown_ms
		)
	return problems
