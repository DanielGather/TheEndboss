class_name FirestormStats
extends RefCounted
## Die effektiven Werte des Feuersturms (PRD Fähigkeiten-Upgrades 9): Charakterwerte und Upgrades
## auf die Config angewendet, eine reine Rechnung (Regel 5). Der Schaden ist ein Anteil des Schadens
## der Vorgänger auf Stufe 5: Flammenmantel für den Wirbel, Feuerwelle für den Puls. Deren Stufen
## kommen als Effekte herein (`cloak_stage_effects`, `wave_stage_effects`); die Upgrades des
## Feuersturms selbst (Schaden, Fläche, Abklingzeit) in `effects`. Nach `compute` nie verändert.

## Der Radius des Wirbels ist mindestens der gewachsene Radius der Vorgänger (`inherited_radius_px`,
## der größere von Flammenmantel und Feuerwelle mit allen ihren Boni), damit die Verschmelzung
## nicht kleiner ist als das, woraus sie entstand.

## Schaden eines Ticks des Wirbels (vor Krit).
var damage_per_tick: float
## Zeit zwischen zwei Ticks in Millisekunden, nie unter 0.
var tick_interval_ms: float
## Radius des Wirbels in Einheiten.
var radius_px: float
## Gegner im Wirbel nehmen so viel Prozent mehr Schaden von allem.
var vulnerability_percent: float
## Schaden des Pulses (vor Krit).
var pulse_damage: float
## Zeit zwischen zwei Pulsen in Millisekunden, nie unter 0.
var pulse_interval_ms: float
## Faktor, auf den sich der Radius beim Puls ausdehnt.
var pulse_scale: float
## Dauer des Ausdehnens in Millisekunden.
var pulse_out_ms: float
## Dauer des Zurückziehens in Millisekunden.
var pulse_back_ms: float
## Wie weit Gegner beim Zurückziehen zur Figur gezogen werden, in Einheiten.
var pull_px: float
## Chance auf einen kritischen Treffer.
var crit_chance: float
## Faktor eines kritischen Treffers.
var crit_damage: float


static func compute(
	config: FirestormConfig,
	abilities: DungeonAbilitiesConfig,
	character_stats: AbilityCharacterStats,
	cloak_stage_effects: Array[AbilityUpgradeEffect],
	wave_stage_effects: Array[AbilityUpgradeEffect],
	effects: Array[AbilityUpgradeEffect],
	limits: UpgradeLimits = null,
	inherited_radius_px: float = 0.0
) -> FirestormStats:
	var cloak_reference := FlameCloakStats.compute(
		abilities.flame_cloak, character_stats, cloak_stage_effects, limits
	)
	var wave_reference := FirewaveStats.compute(
		abilities.firewave, character_stats, wave_stage_effects, limits
	)
	var tally := AbilityEffectTally.from_effects(effects, limits)
	var damage_factor := (
		(1.0 + tally.damage_bonus_percent / 100.0)
		* tally.more_damage_factor
		* tally.trade_shape.get_crit_focus_factor(character_stats.crit_chance)
	)

	var stats := FirestormStats.new()
	stats.damage_per_tick = (
		cloak_reference.damage_per_tick * config.tick_damage_ratio * damage_factor
	)
	stats.pulse_damage = wave_reference.damage_per_pulse * config.pulse_damage_ratio * damage_factor
	stats.radius_px = maxf(
		config.radius_px * character_stats.get_area_factor(tally.area_bonus_percent),
		inherited_radius_px
	)
	stats.tick_interval_ms = _apply_cooldown(config.tick_interval_sec, character_stats, tally)
	stats.pulse_interval_ms = _apply_cooldown(config.pulse_interval_sec, character_stats, tally)
	stats.vulnerability_percent = config.vulnerability_percent
	stats.pulse_scale = config.pulse_scale
	stats.pulse_out_ms = config.pulse_out_sec * 1000.0
	stats.pulse_back_ms = config.pulse_back_sec * 1000.0
	stats.pull_px = config.pull_px
	stats.crit_chance = tally.trade_shape.get_focused_crit_chance(character_stats.crit_chance)
	stats.crit_damage = character_stats.crit_damage
	return stats


static func _apply_cooldown(
	base_seconds: float, character_stats: AbilityCharacterStats, tally: AbilityEffectTally
) -> float:
	var cooldown_ms := (
		Cooldown.calculate_cooldown_ms(base_seconds, character_stats.cooldown_reduction)
		* tally.cooldown_multiplier
	)
	return maxf(0.0, cooldown_ms)
