class_name PulseStartSpell
extends InstantStartSpell
## Der Pulsschlag als Start-Zauber im Dungeon (PRD Kettenblitz/Pulsschlag 5.2): Er pulst von selbst
## um die Figur, sobald ein Gegner in seinem Radius ist, im Takt der Basisklasse (Abklingzeit,
## Salve). Ein Puls würfelt EINEN Schaden mit Krit und trifft jeden Gegner im Kreis, in der Mitte
## voll, zum Rand hin weniger (`PulseWave`); alle Treffer tragen das Krit-Flag des Pulses.
## Blinkfeuer und Seelenernte zählt `InstantStartSpell`.
##
## Flächen-Runen (Etappe 8): Mit Verweilen bleibt jeder Puls als brennender Boden liegen (so groß
## wie der Puls, Takte mit dem Schaden der Mitte); mit Strudel zieht er jeden getroffenen Gegner
## zur Mitte (`AbilityHit.push`, die Welt verschiebt ihn nach dem Treffer). Zustand eines Laufs.

## Meisterschaften „Flächen“ (innere Hälfte, Gedränge); `null` = keine.
var specialization: AreaSpecializationRule = null

var _config: PulseConfig
## Der letzte Puls (Mitte, Radius, Treffer), für die Anzeige; `null` vor dem ersten.
var _last_pulse: AreaPulse = null
## Der liegende Boden der Rune Verweilen.
var _ground: EmberPuddleField = EmberPuddleField.new()


## `crit_shots_after_blink` aus den Schlüsselknoten (`AbilityEffectTally`, 0 = ohne Blinkfeuer).
static func create(config: PulseConfig, crit_shots_after_blink: int) -> PulseStartSpell:
	var spell := PulseStartSpell.new()
	spell._config = config
	spell._blink_crits = BlinkCritShots.create(crit_shots_after_blink)
	return spell


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.PULSE


func get_source_id() -> StringName:
	return AbilityHit.SOURCE_PULSE


func get_ability_def(abilities: DungeonAbilitiesConfig) -> AbilityDef:
	return abilities.pulse


func build_info(stats: EffectiveAbilityStats) -> AbilityInfo:
	return AbilityInfo.from_pulse(stats, get_cooldown(), get_radius(stats))


## Der Radius mit diesen Werten: der der Config mal Wirkungsbereich und Flächen-Zuschlägen.
func get_radius(stats: EffectiveAbilityStats) -> float:
	return _config.base_radius_px * stats.area_factor


## Wirkt nur, wenn ein Gegner im Kreis ist (derselbe Test wie der Treffer: sein Trefferkreis ragt
## hinein). Abklingzeit und Salve wie bei jedem Start-Zauber.
func plan_cast(
	delta_ms: float,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	while_no_target: DungeonConfig.NoTargetCooldown
) -> TargetCandidate:
	var reached := _find_reached(origin, enemies, get_radius(stats))
	return auto_cast.advance(delta_ms, origin, reached, stats.with_range(INF), while_no_target)


## Ein Puls um die Figur `origin` (das Ziel des Wurfs zählt nicht: er trifft jeden im Kreis). Ohne
## Gegner im Kreis leer, ohne einen Wurf des Blinkfeuers zu verbrauchen.
func strike(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	_first_target_id: String,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var radius := get_radius(stats)
	var hits: Array[AbilityHit] = []
	var reached := _find_reached(origin, enemies, radius)
	if not reached.is_empty():
		var roll := FireballDamage.roll_fireball_damage(_take_roll_stats(stats), rng)
		var shape := stats.area_shape
		for enemy in reached:
			var gap := PulseWave.get_gap(origin, enemy.position, enemy.radius)
			var factor := PulseWave.get_damage_factor(gap, radius, _config.edge_damage_percent)
			if specialization != null:
				factor *= specialization.get_factor(gap, radius, reached.size())
			factor *= stats.rune_words.get_maelstrom_factor(gap, radius)
			var hit := AbilityHit.create(enemy.id, roll.damage * factor, roll.is_crit)
			var to_center := origin - enemy.position
			if not to_center.is_zero_approx():
				hit.push = to_center.normalized() * shape.get_pull_distance(gap)
			hits.append(hit)
		if shape.ground != null:
			_ground.spawn_sized(
				origin,
				radius,
				roll.damage,
				shape.ground,
				stats.element,
				stats.rune_words.ground_growth_percent_per_s
			)
	_last_pulse = AreaPulse.create(origin, radius, hits)
	return _attribute(hits, stats)


## Ein Bild des liegenden Bodens: die fälligen Takte (`is_burn`, mit dem Element, das der Boden
## beim Puls bekam), dem Pulsschlag zugeordnet.
func advance_ground(delta_ms: float, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	return AbilityHit.attribute_all(_ground.advance(delta_ms, enemies), get_source_id())


func get_ground() -> Array[EmberPuddle]:
	return _ground.get_puddles()


## Der letzte Puls (Mitte, Radius, Treffer); `null` vor dem ersten.
func get_last_pulse() -> AreaPulse:
	return _last_pulse


## Die Gegner, deren Trefferkreis in den Kreis ragt, in der Reihenfolge der Liste.
static func _find_reached(
	origin: Vector2, enemies: Array[TargetCandidate], radius: float
) -> Array[TargetCandidate]:
	var reached: Array[TargetCandidate] = []
	for enemy in enemies:
		if PulseWave.get_gap(origin, enemy.position, enemy.radius) <= radius:
			reached.append(enemy)
	return reached
