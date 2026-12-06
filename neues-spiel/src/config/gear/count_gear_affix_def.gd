class_name CountGearAffixDef
extends GearAffixDef
## Ein Affix mit fester Stückzahl: ein Durchschlag mehr (`PiercingEffect`), ein Kettensprung mehr
## (`ExtraJumpsEffect`) oder ein Geschoss mehr (`AdditionalProjectilesEffect`). Er hat keine Tiers;
## Qualität ändert ihn nicht. Wo er fallen kann, bestimmt die Quelle (`GearSourceDef`).

## Was es mehr gibt.
enum Kind { PIERCE, CHAIN_JUMP, PROJECTILE }

@export_group("Stückzahl")
## Was dieser Affix mehr gibt.
@export var kind: Kind = Kind.PIERCE
## Um wie viel (mindestens 1).
@export var count: int = 1
## Zeile für mehr als eins (summiert über mehrere Stücke); `{w}` wird durch die Zahl ersetzt, z. B.
## "+{w} Geschosse". `description` gilt für genau eins.
@export var description_plural: String = ""

@export_group("Zusätzliches Geschoss")
## Nur bei `PROJECTILE`: So viel von seinem Schaden macht das zusätzliche Geschoss, in Prozent
## (über 0, höchstens 100). Beispiel: 50.
@export var extra_projectile_damage_percent: float = 100.0
## Nur bei `PROJECTILE`: Winkel-Versatz in Grad (über 0), symmetrisch angewendet.
@export var angle_offset_deg: float = 0.0


func has_tiers() -> bool:
	return false


func validate() -> Array[String]:
	var problems := super.validate()
	if not tier_min_values.is_empty() or not tier_max_values.is_empty():
		problems.append("Ein Stückzahl-Affix hat keine Tiers.")
	problems.append_array(
		ConfigChecks.find_template_problems("description_plural", description_plural, ["w"])
	)
	if count < 1:
		problems.append("count muss mindestens 1 sein (ist %d)." % count)
	if kind != Kind.PROJECTILE:
		return problems
	problems.append_array(
		ConfigChecks.find_range_problems(
			"extra_projectile_damage_percent", extra_projectile_damage_percent, 1.0, 100.0
		)
	)
	problems.append_array(ConfigChecks.find_positive_problems("angle_offset_deg", angle_offset_deg))
	return problems
