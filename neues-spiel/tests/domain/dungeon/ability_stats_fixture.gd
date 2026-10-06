class_name AbilityStatsFixture
extends RefCounted
## Test-Hilfe für die Berechnungen der Fähigkeiten (computeEffectiveAbilityStats.test.ts und die
## Tests der drei freischaltbaren Fähigkeiten in TheIdle). Die Referenz-Tests rechnen mit
## `STAT_RANGES.attackDamage.default` als Basiswert; hier ist er ein fester Wert (100), damit die
## Tests nicht von der Abstimmung abhängen (Daniel stellt `character_config.tres` um). Der
## Feuerball der Tests hat den Grundschaden 10 (Faktor 0,1 mal Basiswert 100), wie `FIREBALL` in
## der Referenz.

const BASELINE_ATTACK_DAMAGE: float = 100.0


static func build_fireball() -> AbilityDef:
	var ability_def := AbilityDef.new()
	ability_def.display_name = "Feuerball"
	ability_def.description = "Test"
	ability_def.icon = "🔥"
	ability_def.base_damage_factor = 0.1
	ability_def.base_cooldown_ms = 500.0
	ability_def.base_range_px = 500.0
	ability_def.projectile_speed_px = 700.0
	return ability_def


## Ein Charakter mit dem Basiswert als Angriffsschaden, ohne Krit-Chance (Krit-Schaden 2), ohne
## Abklingzeit-Verringerung und ohne Lebensraub (`BASELINE_STATS` der Referenz).
static func build_baseline_stats() -> AbilityCharacterStats:
	return build_stats(BASELINE_ATTACK_DAMAGE, 0.0, 2.0, 0.0, 0.0)


static func build_stats(
	attack_damage: float,
	crit_chance: float,
	crit_damage: float,
	cooldown_reduction: float,
	lifesteal: float
) -> AbilityCharacterStats:
	return AbilityCharacterStats.create(
		attack_damage,
		crit_chance,
		crit_damage,
		cooldown_reduction,
		lifesteal,
		BASELINE_ATTACK_DAMAGE
	)


static func build_stats_with_attack(attack_damage: float) -> AbilityCharacterStats:
	return build_stats(attack_damage, 0.0, 2.0, 0.0, 0.0)


static func build_stats_with_reduction(cooldown_reduction: float) -> AbilityCharacterStats:
	return build_stats(BASELINE_ATTACK_DAMAGE, 0.0, 2.0, cooldown_reduction, 0.0)


## Doppelschuss: 2 zusätzliche Projektile bei 30 Grad, gleicher Schaden.
static func build_double_shot() -> AdditionalProjectilesEffect:
	var effect := AdditionalProjectilesEffect.new()
	effect.count = 2
	effect.angle_offset_deg = 30.0
	effect.damage_multiplier = 1.0
	return effect


## "Schnellere Zauber" der Tests: 50 % kürzere Abklingzeit.
static func build_cooldown_upgrade() -> CooldownReductionEffect:
	var effect := CooldownReductionEffect.new()
	effect.percent = 50.0
	return effect


static func build_damage_upgrade() -> DamageBonusEffect:
	var effect := DamageBonusEffect.new()
	effect.percent = 5.0
	return effect


static func build_flat_damage_upgrade() -> FlatDamageBonusEffect:
	var effect := FlatDamageBonusEffect.new()
	effect.amount = 0.5
	return effect


## Feuerring mit den vier Stufen der Referenz: ±45, ±90, ±135, 180.
static func build_ring() -> DirectionalRingEffect:
	var effect := DirectionalRingEffect.new()
	var tiers: Array[PackedFloat64Array] = [
		PackedFloat64Array([45.0, -45.0]),
		PackedFloat64Array([90.0, -90.0]),
		PackedFloat64Array([135.0, -135.0]),
		PackedFloat64Array([180.0]),
	]
	effect.tier_angles_deg = tiers
	effect.damage_multiplier = 1.0
	return effect


static func build_piercing() -> PiercingEffect:
	var effect := PiercingEffect.new()
	effect.additional_hits = 1
	return effect


static func build_explosion() -> ExplosionOnImpactEffect:
	var effect := ExplosionOnImpactEffect.new()
	effect.radius_px = 80.0
	effect.damage_multiplier = 0.6
	return effect


## Die Winkel aller Projektile, aufsteigend sortiert.
static func sorted_angles(stats: EffectiveAbilityStats) -> Array[float]:
	var angles: Array[float] = []
	for projectile in stats.projectiles:
		angles.append(projectile.angle_offset_deg)
	angles.sort()
	return angles


## Eine Option für die Auswahl-Tests (Fähigkeit, Effekt, Grenzen).
static func build_option(
	option_id: String,
	option_scope: AbilityUpgradeOption.Scope,
	option_effect: AbilityUpgradeEffect,
	max_picks: int = 0,
	required_id: String = ""
) -> AbilityUpgradeOption:
	var option := AbilityUpgradeOption.new()
	option.id = option_id
	option.label = option_id
	option.description = option_id
	option.scope = option_scope
	option.effect = option_effect
	option.max_picks_per_run = max_picks
	option.requires_upgrade_id = required_id
	return option
