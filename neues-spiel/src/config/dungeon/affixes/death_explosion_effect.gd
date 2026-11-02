class_name DeathExplosionEffect
extends AffixEffect
## Der Affix "Explosiv" (`deathExplosion`, PRD_Dungeon_Skalierung 8.2): Stirbt der Elite, erscheint
## an seiner Stelle ein sichtbarer Kreis (Vorwarnung), nach `telegraph_ms` explodiert er und
## verursacht allen Schaden, die im Radius stehen.

@export_group("Vorwarnung")
## Wie lange der Kreis vor der Explosion zu sehen ist, in Millisekunden (größer als 0). Beispiel:
## 600.
@export var telegraph_ms: float = 600.0

@export_group("Explosion")
## Radius der Explosion in Einheiten (größer als 0). Die Figur wird getroffen, wenn ihr Kreis den
## Radius berührt. Beispiel: 90.
@export var radius_px: float = 90.0
## Schaden an der Figur (größer als 0). Beispiel: 15.
@export var damage: float = 15.0
## Wächst der Schaden mit dem Schaden-Multiplikator des Gegners (Stufe, Zeit, Elite)?
@export var scales_with_damage: bool = true

@export_group("Darstellung")
## Wie lange der Blitz nach der Explosion zu sehen ist, in Millisekunden (mindestens 0). Beispiel:
## 200.
@export var flash_ms: float = 200.0
## Deckkraft der Füllung des Warnkreises am Ende der Vorwarnung, von 0 bis 1. Beispiel: 0.35.
@export_range(0.0, 1.0, 0.01) var warning_fill_alpha: float = 0.35
## Deckkraft des Rands des Warnkreises, von 0 bis 1. Beispiel: 0.9.
@export_range(0.0, 1.0, 0.01) var warning_outline_alpha: float = 0.9
## Deckkraft des Blitzes zu Beginn, von 0 bis 1. Beispiel: 0.8.
@export_range(0.0, 1.0, 0.01) var flash_alpha: float = 0.8
## Breite des Rands des Warnkreises in Einheiten (größer als 0). Beispiel: 3.
@export var outline_width_px: float = 3.0
## Wie viele Segmente der Rand hat (mindestens 8). Beispiel: 48.
@export var arc_points: int = 48


func create_death_explosion(
	position: Vector2, damage_multiplier: float, affix_color: Color
) -> DeathExplosion:
	var blast_damage := damage * damage_multiplier if scales_with_damage else damage
	return DeathExplosion.create(position, blast_damage, self, affix_color)


func get_description_values() -> Dictionary[String, String]:
	return {
		"radius": UpgradeStrengthTexts.format_number(radius_px),
		"schaden": UpgradeStrengthTexts.format_number(damage),
	}


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("telegraph_ms", telegraph_ms))
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	problems.append_array(ConfigChecks.find_positive_problems("damage", damage))
	problems.append_array(ConfigChecks.find_non_negative_problems("flash_ms", flash_ms))
	problems.append_array(ConfigChecks.find_positive_problems("outline_width_px", outline_width_px))
	for alpha_name: String in ["warning_fill_alpha", "warning_outline_alpha", "flash_alpha"]:
		var alpha: float = get(alpha_name)
		problems.append_array(ConfigChecks.find_range_problems(alpha_name, alpha, 0.0, 1.0))
	if arc_points < 8:
		problems.append("arc_points muss mindestens 8 sein (ist %d)." % arc_points)
	return problems
