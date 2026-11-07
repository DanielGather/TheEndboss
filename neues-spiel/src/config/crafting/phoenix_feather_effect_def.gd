class_name PhoenixFeatherEffectDef
extends ArtworkEffectDef
## Phönixfeder (PRD Crafting-Qualität 5.2): Einmal pro Lauf überlebt die Spielfigur tödlichen
## Schaden mit einem Teil ihres Lebens; eine Feuer-Explosion trifft Gegner in der Nähe.
## Platzhalter: {revive_percent}, {invulnerability_s}, {explosion_radius}, {explosion_percent}.

@export_group("Wiederbelebung")
## Anteil der maximalen Leben nach der Wiederbelebung (größer 0, höchstens 1). 0.3 = 30 %.
@export var revive_hp_fraction: float = 0.3
## So viele Millisekunden ist die Spielfigur danach unverwundbar.
@export var invulnerability_ms: int = 2000

@export_group("Explosion")
## Radius der Feuer-Explosion in Einheiten.
@export var explosion_radius: float = 150.0
## Schaden der Explosion als Vielfaches des Angriffsschadens. 2.0 = doppelter Angriffsschaden.
@export var explosion_damage_factor: float = 2.0

@export_group("Lebensraub")
## Anteil des Lebensraubs der Spielfigur, der auf den Schaden der Explosion wirkt (0 bis 1).
## 0.3 = 30 %.
@export var lifesteal_coefficient: float = 0.3


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"revive_percent": UpgradeStrengthTexts.format_number(revive_hp_fraction * 100.0),
		"invulnerability_s": UpgradeStrengthTexts.format_number(invulnerability_ms / 1000.0),
		"explosion_radius": UpgradeStrengthTexts.format_number(explosion_radius),
		"explosion_percent": UpgradeStrengthTexts.format_number(explosion_damage_factor * 100.0),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["revive_percent"])


func validate() -> Array[String]:
	var problems := validate_base()
	problems.append_array(
		ConfigChecks.find_range_problems("revive_hp_fraction", revive_hp_fraction, 0.0, 1.0)
	)
	if revive_hp_fraction <= 0.0:
		problems.append("revive_hp_fraction muss größer als 0 sein (ist %s)." % revive_hp_fraction)
	if invulnerability_ms < 0:
		problems.append("invulnerability_ms darf nicht negativ sein (ist %d)." % invulnerability_ms)
	problems.append_array(ConfigChecks.find_positive_problems("explosion_radius", explosion_radius))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("explosion_damage_factor", explosion_damage_factor)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems
