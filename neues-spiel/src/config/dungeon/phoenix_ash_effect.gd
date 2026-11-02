class_name PhoenixAshEffect
extends AbilityUpgradeEffect
## Phönixasche (`PhoenixParams` in PRD Fähigkeiten-Upgrades 8.1): Fällt das Leben auf 0, stirbt die
## Figur einmal nicht. Zeitlupe, eine Explosion um die Figur, Leben auf einen Anteil des Maximums
## und kurze Unverwundbarkeit. Danach ist das Upgrade verbraucht. Die Wiederbelebung ist keine
## Heilung: Geisterbrand mindert sie nicht und endet dadurch.

@export_group("Wiederbelebung")
## Leben nach der Wiederbelebung als Anteil des maximalen Lebens (größer als 0, höchstens 1).
## Beispiel: 0,5.
@export_range(0.01, 1.0, 0.01) var revive_hp_ratio: float = 0.5
## Unverwundbarkeit nach der Wiederbelebung in Sekunden (mindestens 0). Beispiel: 1,5.
@export var invulnerable_sec: float = 1.5

@export_group("Explosion")
## Radius der Explosion um die Figur in Einheiten (größer als 0). Beispiel: 250.
@export var explosion_radius_px: float = 250.0
## Schaden der Explosion als Anteil des effektiven Schadens der Start-Fähigkeit (größer als 0).
## Beispiel: 3 = 300 %. Kein Lebensraub.
@export var explosion_damage_ratio: float = 3.0
## Farbe des Rings und des Glühens.
@export var explosion_color: Color = Color("ffb84a")
## Dauer der Explosions-Animation in Millisekunden (größer als 0). Beispiel: 600.
@export var explosion_duration_ms: float = 600.0
## Dicke des Rings in Einheiten (größer als 0). Beispiel: 10.
@export var ring_thickness_px: float = 10.0

## Wie stark die Explosion Lebensraub auslöst, von 0 bis 1. Beispiel: 0 = gar nicht.
@export_range(0.0, 1.0, 0.05) var lifesteal_coefficient: float = 0.0

@export_group("Zeitlupe")
## Tempo des Spiels während der Wiederbelebung (größer als 0, höchstens 1; 1 = keine Zeitlupe).
## Beispiel: 0,4.
@export_range(0.05, 1.0, 0.01) var slowmo_time_scale: float = 0.4
## Dauer der Zeitlupe in echten Sekunden (mindestens 0). Beispiel: 0,6.
@export var slowmo_duration_sec: float = 0.6


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.phoenix_ash = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_phoenix_ash(revive_hp_ratio)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.IMPROVEMENT


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_range_problems("revive_hp_ratio", revive_hp_ratio, 0.01, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("invulnerable_sec", invulnerable_sec)
	)
	for property_name: String in [
		"explosion_radius_px",
		"explosion_damage_ratio",
		"explosion_duration_ms",
		"ring_thickness_px"
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, get(property_name))
		)
	problems.append_array(
		ConfigChecks.find_range_problems("slowmo_time_scale", slowmo_time_scale, 0.05, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("slowmo_duration_sec", slowmo_duration_sec)
	)
	return problems
