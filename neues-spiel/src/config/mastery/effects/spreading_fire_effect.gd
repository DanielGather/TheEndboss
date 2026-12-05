class_name SpreadingFireEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Lauffeuer" (Talentbaum-Umbau, 25.11.2026):
## Stirbt ein brennender Gegner, springt sein Brand auf nahe Gegner. Ein übergesprungener
## Brand springt
## nicht noch einmal.

@export_group("Lauffeuer")
## Auf so viele Nachbarn (größer als 0).
@export var target_count: int = 2
## So weit springt er höchstens, in Einheiten (größer als 0).
@export var radius_px: float = 160.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.spreading_fire = self


## Verstärkt den Brand eines Feuerballs: wirkt nur, solange er Feuer ist.
func get_required_element() -> Element.Kind:
	return Element.Kind.FIRE


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_spreading_fire(target_count)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("target_count", target_count))
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	return problems
