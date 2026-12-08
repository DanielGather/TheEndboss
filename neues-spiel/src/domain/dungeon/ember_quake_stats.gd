class_name EmberQuakeStats
extends RefCounted
## Die effektiven Werte des Glutbebens (PRD Fähigkeiten-Wandlung 5.1): die Meteore wie der
## Meteorschauer auf Stufe 5 und die Welle je Einschlag als Anteil der Feuerwelle auf Stufe 5, mit
## den Charakterwerten und den allgemeinen Karten (Regel 9). Reine Rechnung; nach `compute` nie
## verändert.

## Die Meteore (Takt, Anzahl, Radius, Schaden, Vorwarnung).
var meteors: MeteorShowerStats
## Schaden der Welle je Einschlag (vor Krit).
var ring_damage: float
## Radius der Welle je Einschlag in Einheiten.
var ring_radius_px: float


static func compute(
	config: EmberQuakeConfig,
	abilities: DungeonAbilitiesConfig,
	character_stats: AbilityCharacterStats,
	meteor_stage_effects: Array[AbilityUpgradeEffect],
	wave_stage_effects: Array[AbilityUpgradeEffect],
	effects: Array[AbilityUpgradeEffect],
	limits: UpgradeLimits = null
) -> EmberQuakeStats:
	var meteor_effects: Array[AbilityUpgradeEffect] = []
	meteor_effects.append_array(meteor_stage_effects)
	meteor_effects.append_array(effects)
	var stats := EmberQuakeStats.new()
	stats.meteors = MeteorShowerStats.compute(
		abilities.meteor_shower, character_stats, meteor_effects, limits
	)
	stats.meteors.damage_per_strike *= config.meteor_damage_ratio
	var wave := FirewaveStats.compute(
		abilities.firewave, character_stats, wave_stage_effects, limits
	)
	var tally := AbilityEffectTally.from_effects(effects, limits)
	stats.ring_damage = (
		wave.damage_per_pulse
		* config.ring_damage_ratio
		* (1.0 + tally.damage_bonus_percent / 100.0)
		* tally.more_damage_factor
	)
	# Der Wirkungsbereich steckt schon im Radius der Welle (`FirewaveStats`), nicht ein zweites Mal.
	stats.ring_radius_px = (
		wave.radius_px * config.ring_radius_ratio * (1.0 + tally.area_bonus_percent / 100.0)
	)
	return stats
