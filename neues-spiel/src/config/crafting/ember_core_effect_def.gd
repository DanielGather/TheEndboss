class_name EmberCoreEffectDef
extends ArtworkEffectDef
## Glutkern (PRD Crafting-Qualität 5.2): Jeder n-te Feuerball ist ein Glutkern-Feuerball und
## explodiert beim Einschlag mit Flächenschaden.
## Platzhalter: {every_nth_shot}, {radius}, {damage_percent}.

@export_group("Auslöser")
## Jeder wievielte Feuerball ein Glutkern ist. 10 = jeder zehnte.
@export var every_nth_shot: int = 10

@export_group("Explosion")
## Radius der Explosion in Einheiten.
@export var radius: float = 90.0
## Schaden der Explosion relativ zum Treffer. 1.0 = so viel wie der Treffer. Kein eigener Krit.
@export var damage_factor: float = 1.0

@export_group("Aussehen")
## Wie viel größer der Glutkern-Feuerball aussieht als ein normaler (1 = gleich groß). Der
## Trefferkreis bleibt unabhängig davon.
@export var visual_scale: float = 1.6
## Wie viel heller der Glutkern-Feuerball aussieht (1 = gleich hell).
@export var visual_brightness: float = 1.5

@export_group("Lebensraub")
## Anteil des Lebensraubs der Spielfigur, der auf den Schaden der Explosion wirkt (0 bis 1).
## 0.3 = 30 %.
@export var lifesteal_coefficient: float = 0.3


## Hängt am Geschoss: wirkt nur mit dem Feuerball (PRD Kettenblitz/Pulsschlag 4.4).
func needs_projectile() -> bool:
	return true


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"every_nth_shot": str(every_nth_shot),
		"radius": UpgradeStrengthTexts.format_number(radius),
		"damage_percent": UpgradeStrengthTexts.format_number(damage_factor * 100.0),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["every_nth_shot"])


func validate() -> Array[String]:
	var problems := validate_base()
	if every_nth_shot < 2:
		problems.append("every_nth_shot muss mindestens 2 sein (ist %d)." % every_nth_shot)
	problems.append_array(ConfigChecks.find_positive_problems("radius", radius))
	problems.append_array(ConfigChecks.find_positive_problems("damage_factor", damage_factor))
	problems.append_array(ConfigChecks.find_positive_problems("visual_scale", visual_scale))
	problems.append_array(
		ConfigChecks.find_positive_problems("visual_brightness", visual_brightness)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems
