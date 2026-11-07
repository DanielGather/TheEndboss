class_name MeltingPointEffectDef
extends ArtworkEffectDef
## Schmelzpunkt (PRD Crafting-Qualität 5.2): Jeder Treffer auf dasselbe Ziel erhöht den Schaden
## aller Fähigkeiten an diesem Ziel; die Stapel verfallen, wenn das Ziel lange nicht getroffen wird.
## Platzhalter: {bonus_percent}, {max_stacks}, {decay_after_s}.

@export_group("Stapel")
## Mehrschaden je Stapel. 0.03 = +3 % je Stapel.
@export var bonus_per_stack: float = 0.03
## Höchste Zahl der Stapel auf einem Ziel.
@export var max_stacks: int = 10
## Die Stapel verfallen, wenn das Ziel so viele Sekunden nicht getroffen wird.
@export var decay_after_s: float = 3.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"bonus_percent": UpgradeStrengthTexts.format_number(bonus_per_stack * 100.0),
		"max_stacks": str(max_stacks),
		"decay_after_s": UpgradeStrengthTexts.format_number(decay_after_s),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["bonus_percent", "max_stacks"])


func validate() -> Array[String]:
	var problems := validate_base()
	problems.append_array(ConfigChecks.find_positive_problems("bonus_per_stack", bonus_per_stack))
	if max_stacks < 1:
		problems.append("max_stacks muss mindestens 1 sein (ist %d)." % max_stacks)
	problems.append_array(ConfigChecks.find_positive_problems("decay_after_s", decay_after_s))
	return problems
