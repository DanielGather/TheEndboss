extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 5.2, Etappe 4): der Pulsschlag im Boss-Kampf. Er pulst um die
# Mitte der Figur; der Boss muss in den Kreis ragen. In der Mitte voller Schaden, am Rand
# `edge_damage_percent`; ein Krit-Wurf je Puls; im Käfig nur die Wand. Werte aus der echten Config
# nachgerechnet.

const CONFIG_PATH: String = "res://src/config/dungeon/pulse_config.tres"
const BOSS_ID: int = 0
const BOSS_RADIUS: float = 40.0
const DAMAGE: float = 100.0

var _config: PulseConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as PulseConfig


func _spell(area_of_effect: float = 0.0) -> PulseArenaSpell:
	return PulseArenaSpell.create(
		_config, BossFireballBoost.from_effects([], null, area_of_effect, Element.Kind.FIRE)
	)


func _stats(crit_chance: float = 0.0) -> SpellCombatStats:
	return SpellCombatStats.create(DAMAGE, crit_chance, 2.0, 0.0)


func _rng(seed_value: int = 5) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _boss_at(center: Vector2) -> CombatTarget:
	return CombatTarget.create(
		BOSS_ID, CircleHitbox.create(center, BOSS_RADIUS), CombatTarget.Kind.BOSS
	)


func _add_at(target_id: int, center: Vector2) -> CombatTarget:
	return CombatTarget.create(target_id, CircleHitbox.create(center, 10.0), CombatTarget.Kind.ADD)


func _strike(spell: PulseArenaSpell, targets: Array[CombatTarget]) -> Array[SpellImpact]:
	return spell.strike(Vector2.ZERO, Vector2(900.0, 0.0), targets, _stats(), _rng())


func test_the_boss_must_reach_into_the_circle() -> void:
	var radius := _config.base_radius_px
	var spell := _spell()
	spell.start_cooldown(0.0)

	var outside: Array[CombatTarget] = [_boss_at(Vector2(radius + BOSS_RADIUS + 5.0, 0.0))]
	assert_true(_strike(spell, outside).is_empty())
	assert_false(spell.can_cast(), "die Abklingzeit läuft trotzdem")

	var reaching: Array[CombatTarget] = [_boss_at(Vector2(radius + BOSS_RADIUS - 15.0, 0.0))]
	var impacts := _strike(spell, reaching)
	assert_eq(impacts.size(), 1)
	var factor := lerpf(1.0, _config.edge_damage_percent / 100.0, (radius - 15.0) / radius)
	assert_almost_eq(
		impacts[0].damage_roll.damage, DAMAGE * _config.base_damage_factor * factor, 0.0001
	)
	assert_almost_eq(impacts[0].position.x, radius - 15.0, 0.001, "auf dem Rand zur Figur hin")


func test_a_boss_touching_the_figure_takes_the_full_damage_adds_too() -> void:
	var targets: Array[CombatTarget] = [
		_boss_at(Vector2(30.0, 0.0)), _add_at(7, Vector2(0.0, _config.base_radius_px + 10.0))
	]

	var impacts := _strike(_spell(), targets)

	assert_eq(impacts.size(), 2)
	var full := DAMAGE * _config.base_damage_factor
	assert_almost_eq(impacts[0].damage_roll.damage, full, 0.0001)
	assert_eq(impacts[1].target_index, 1)
	assert_almost_eq(
		impacts[1].damage_roll.damage, full * _config.edge_damage_percent / 100.0, 0.0001
	)
	for impact in impacts:
		assert_false(impact.is_repeat)


func test_a_pulse_rolls_its_crit_once_for_all_its_impacts() -> void:
	var targets: Array[CombatTarget] = [
		_boss_at(Vector2(60.0, 0.0)), _add_at(7, Vector2(-50.0, 0.0)), _add_at(8, Vector2(0, 90.0))
	]
	var spell := _spell()
	var rng := _rng(9)
	var crit_pulses := 0

	for pulse in 40:
		var impacts := spell.strike(Vector2.ZERO, Vector2.ZERO, targets, _stats(0.5), rng)
		for impact in impacts:
			assert_eq(impact.damage_roll.is_crit, impacts[0].damage_roll.is_crit)
		if impacts[0].damage_roll.is_crit:
			crit_pulses += 1

	assert_gt(crit_pulses, 0)
	assert_lt(crit_pulses, 40)


func test_it_pulses_from_the_body_not_from_the_muzzle() -> void:
	assert_eq(_spell().get_origin(Vector2(30.0, -20.0), Vector2(1.0, 2.0)), Vector2(1.0, 2.0))


func test_the_radius_grows_with_the_area_of_effect_and_area_bonuses() -> void:
	var bonus := AreaBonusEffect.new()
	bonus.percent = 20.0
	var effects: Array[AbilityUpgradeEffect] = [bonus]
	var boost := BossFireballBoost.from_effects(effects, null, 0.1, Element.Kind.FIRE)

	var radius := PulseArenaSpell.create(_config, boost).get_radius()

	assert_almost_eq(radius, _config.base_radius_px * 1.3, 0.001)
	var gap := _config.base_radius_px * 1.25
	var targets: Array[CombatTarget] = [_boss_at(Vector2(gap + BOSS_RADIUS, 0.0))]
	assert_true(_strike(_spell(), targets).is_empty())
	assert_eq(_strike(PulseArenaSpell.create(_config, boost), targets).size(), 1)


func test_inside_a_cage_it_strikes_only_the_wall_when_it_reaches_it() -> void:
	var near_wall := CombatTarget.create(
		9, CircleHitbox.create(Vector2.ZERO, _config.base_radius_px - 20.0), CombatTarget.Kind.CAGE
	)
	var targets: Array[CombatTarget] = [near_wall, _boss_at(Vector2(60.0, 0.0))]

	var impacts := _strike(_spell(), targets)

	assert_eq(impacts.size(), 1)
	assert_eq(impacts[0].target_index, 0)
	var far_wall := CombatTarget.create(
		9, CircleHitbox.create(Vector2.ZERO, _config.base_radius_px + 20.0), CombatTarget.Kind.CAGE
	)
	assert_true(_strike(_spell(), [far_wall, _boss_at(Vector2(60.0, 0.0))]).is_empty())


func test_the_cooldown_comes_from_the_config_and_the_final_stats() -> void:
	var spell := _spell()

	spell.start_cooldown(0.2)

	var expected := _config.base_cooldown_ms * 0.8
	assert_almost_eq(spell.get_cooldown().get_remaining_ms(), expected, 0.001)
	spell.advance(expected)
	assert_true(spell.can_cast())


func test_its_element_is_fire() -> void:
	assert_eq(_spell().get_boost().element, Element.Kind.FIRE)


func test_after_a_blink_the_next_pulse_is_critical() -> void:
	var boost := BossFireballBoost.new()
	boost.crit_shots_after_blink = 1
	var spell := PulseArenaSpell.create(_config, boost)
	var targets: Array[CombatTarget] = [_boss_at(Vector2(60.0, 0.0))]
	spell.on_blink()

	assert_true(_strike(spell, [] as Array[CombatTarget]).is_empty())
	assert_true(_strike(spell, targets)[0].damage_roll.is_crit)
	assert_false(_strike(spell, targets)[0].damage_roll.is_crit)


# Siegel und Kristalle des Archivars müssen in einer Reihenfolge getroffen werden; ein Treffer auf
# ein falsches bestraft. Ein Puls trifft von ihnen nur das nächste, alles andere wie sonst.
func test_of_seals_and_crystals_a_pulse_hits_only_the_nearest() -> void:
	var seal_near := CombatTarget.create(
		5, CircleHitbox.create(Vector2(50.0, 0.0), 20.0), CombatTarget.Kind.SEAL
	)
	var seal_far := CombatTarget.create(
		6, CircleHitbox.create(Vector2(-100.0, 0.0), 20.0), CombatTarget.Kind.SEAL
	)
	var crystal := CombatTarget.create(
		7, CircleHitbox.create(Vector2(0.0, 110.0), 20.0), CombatTarget.Kind.CRYSTAL
	)
	var targets: Array[CombatTarget] = [seal_far, crystal, _boss_at(Vector2(0.0, -90.0)), seal_near]

	var struck: Array[int] = []
	for impact in _strike(_spell(), targets):
		struck.append(impact.target_index)

	assert_eq(struck, [2, 3] as Array[int])
