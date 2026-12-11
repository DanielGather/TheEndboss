extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 8.2 und 8.3, Etappe B4): die übrigen Wandelkarten
# (Kalte Glut, Tauwetter, Frostfunke, Eisiges Feuer) und die Reaktionen Thermoschock und
# Supraleiter. Je Reaktion ein Build, der sie auslösen kann: Frostlanze mit Tauwetter für den
# Thermoschock (die Lanzen bleiben Frost, zählen aber als Feuertreffer), Kettenblitz mit Eisigem
# Feuer für den Supraleiter (ohne Kette kommt er nicht).

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"

var _content: DungeonContent
var _abilities: DungeonAbilitiesConfig
var _pool: UpgradePoolConfig
var _horde: EnemyHorde
var _applier: DungeonHitApplier
var _run: DungeonRun
var _unlocked: UnlockedAbilities
var _rng: RandomNumberGenerator


func before_all() -> void:
	_content = load(CONTENT_PATH) as DungeonContent
	_abilities = _content.abilities
	_pool = load(POOL_PATH) as UpgradePoolConfig


func before_each() -> void:
	_horde = EnemyHorde.new()
	_applier = DungeonHitApplier.create(
		_horde, HitNumberDisplay.new(), LifestealBudget.new(), _content
	)
	_run = DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	_unlocked = UnlockedAbilities.create(_abilities, UpgradeLimits.new())
	_rng = RandomNumberGenerator.new()
	_rng.seed = 11


func _state(start_spell: DungeonAbility.Id) -> RunUpgradeState:
	var state := RunUpgradeState.new()
	state.configure(
		_abilities.upgrades,
		_abilities.get_ability_tags(),
		start_spell,
		Element.Kind.NONE,
		_abilities.get_ability_stat_keys()
	)
	state.player_level = 30
	return state


func _drawable(option_id: String, state: RunUpgradeState) -> bool:
	return UpgradeRoller.is_drawable(_abilities.get_upgrade(option_id), state, _pool)


func _rules(option_ids: Array[String]) -> AbilityEffectTally:
	var effects: Array[AbilityUpgradeEffect] = []
	for option_id in option_ids:
		effects.append(_abilities.get_upgrade(option_id).effect)
	return AbilityEffectTally.from_effects(effects)


func _spawn(position: Vector2, hp: float = 10000.0) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = hp
	var enemy := _horde.spawn(enemy_def, position, _rng)
	enemy.has_entered_world = true
	return enemy


func _hit(enemy: DungeonEnemy, amount: float, kind: Element.Kind, source: StringName) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), amount)
	hit.element = kind
	hit.source_ability_id = source
	return hit


func _apply(hits: Array[AbilityHit]) -> void:
	_applier.apply(
		hits,
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)


func _freeze(enemy: DungeonEnemy) -> void:
	enemy.conditions.chill.freeze_now(
		StatusParams.create_chill(_content.status_effects, 1.0), false
	)


func test_each_new_shift_card_comes_only_for_its_start_element() -> void:
	var cases: Dictionary[String, DungeonAbility.Id] = {
		"cold_ember": DungeonAbility.Id.FIREBALL,
		"thaw": DungeonAbility.Id.FROST_LANCE,
		"frost_spark": DungeonAbility.Id.FROST_LANCE,
		"icy_fire": DungeonAbility.Id.CHAIN_LIGHTNING,
	}
	for option_id in cases:
		for start_spell: DungeonAbility.Id in [
			DungeonAbility.Id.FIREBALL,
			DungeonAbility.Id.FROST_LANCE,
			DungeonAbility.Id.CHAIN_LIGHTNING,
		]:
			var expected := start_spell == cases[option_id]
			assert_eq(_drawable(option_id, _state(start_spell)), expected, option_id)
		var option := _abilities.get_upgrade(option_id)
		assert_eq(option.rarity, UpgradeRarity.Rarity.EPIC, option_id)
		assert_eq(option.stat_family, "element_shift", "höchstens eine Wandelkarte je Lauf")


func test_thaw_makes_a_frost_run_ready_for_thermal_shock_but_not_for_superconductor() -> void:
	var state := _state(DungeonAbility.Id.FROST_LANCE)
	assert_false(_drawable("thermal_shock", state), "ein Element")

	state.apply(_abilities.get_upgrade("thaw"))

	assert_eq(state.build.get_start_element(), Element.Kind.FROST)
	assert_true(_drawable("thermal_shock", state))
	assert_false(_drawable("superconductor", state), "Frost und Feuer, keine Kette")
	assert_false(_drawable("cold_ember", state), "höchstens eine Wandelkarte")


func test_icy_fire_makes_a_chain_run_ready_for_superconductor() -> void:
	var state := _state(DungeonAbility.Id.CHAIN_LIGHTNING)
	assert_false(_drawable("superconductor", state))

	state.apply(_abilities.get_upgrade("icy_fire"))

	assert_true(_drawable("superconductor", state))
	assert_false(_drawable("thermal_shock", state))


func test_a_frost_lance_with_frost_spark_has_two_elements_but_no_superconductor() -> void:
	var state := _state(DungeonAbility.Id.FROST_LANCE)

	state.apply(_abilities.get_upgrade("frost_spark"))

	assert_eq(state.build.get_element_count(), 2)
	assert_false(_drawable("superconductor", state), "ohne Kette nicht im Angebot")


func test_cold_ember_lets_fireball_hits_also_chill() -> void:
	var tally := _rules(["cold_ember"] as Array[String])
	var effects := CardElementEffects.create(null)
	effects.configure(tally.card_element_rules, AbilityHit.SOURCE_FIREBALL)
	var hit := AbilityHit.create("e1", 100.0)
	hit.element = Element.Kind.FIRE
	hit.source_ability_id = AbilityHit.SOURCE_FIREBALL

	var second := effects.get_second_status(hit, _content.status_effects, 0.0)

	assert_eq(second.element, Element.Kind.FROST)
	var full := StatusParams.for_element(_content.status_effects, Element.Kind.FROST, 0.0)
	assert_almost_eq(second.chill_buildup_factor, full.chill_buildup_factor * 0.4, 0.001)


func test_thermal_shock_shatters_a_frozen_enemy_and_burns_the_area() -> void:
	var card := _abilities.get_upgrade("thermal_shock").effect as CardElementEffect
	_applier.element_effects.configure(
		_rules(["thermal_shock"] as Array[String]).card_element_rules
	)
	var frozen := _spawn(Vector2(500.0, 500.0))
	var near := _spawn(Vector2(560.0, 500.0))
	var far := _spawn(Vector2(500.0 + card.radius_px + 80.0, 500.0))
	_freeze(frozen)

	_apply(
		[_hit(frozen, 100.0, Element.Kind.FIRE, AbilityHit.SOURCE_FIREBALL)] as Array[AbilityHit]
	)

	assert_false(frozen.conditions.chill.is_frozen(), "das Einfrieren endet")
	assert_almost_eq(near.hp, 10000.0 - 100.0 * card.amount / 100.0, 1.0)
	assert_lt(frozen.hp, 10000.0 - 100.0 * card.amount / 100.0, "er selbst steht in der Fläche")
	assert_eq(far.hp, 10000.0)


func test_thermal_shock_needs_a_frozen_target_and_a_fire_strike() -> void:
	_applier.element_effects.configure(
		_rules(["thermal_shock"] as Array[String]).card_element_rules
	)
	var warm := _spawn(Vector2(500.0, 500.0))
	var warm_near := _spawn(Vector2(560.0, 500.0))
	var frozen := _spawn(Vector2(1500.0, 500.0))
	var frozen_near := _spawn(Vector2(1560.0, 500.0))
	_freeze(frozen)

	_apply([_hit(warm, 100.0, Element.Kind.FIRE, AbilityHit.SOURCE_FIREBALL)] as Array[AbilityHit])
	_apply([_hit(frozen, 100.0, Element.Kind.FROST, &"frost_lance")] as Array[AbilityHit])
	var tick := _hit(frozen, 100.0, Element.Kind.FIRE, AbilityHit.SOURCE_FIREBALL)
	tick.is_burn = true
	_apply([tick] as Array[AbilityHit])

	assert_eq(warm_near.hp, 10000.0, "nicht eingefroren")
	assert_eq(frozen_near.hp, 10000.0, "Frost-Treffer und Brand-Takte zählen nicht")


func test_with_thaw_the_frost_lance_counts_as_a_fire_strike() -> void:
	_applier.element_effects.configure(
		_rules(["thaw", "thermal_shock"] as Array[String]).card_element_rules,
		AbilityHit.SOURCE_FROST_LANCE
	)
	var frozen := _spawn(Vector2(500.0, 500.0))
	var near := _spawn(Vector2(560.0, 500.0))
	_freeze(frozen)

	_apply(
		(
			[_hit(frozen, 100.0, Element.Kind.FROST, AbilityHit.SOURCE_FROST_LANCE)]
			as Array[AbilityHit]
		)
	)

	assert_lt(near.hp, 10000.0, "Tauwetter macht die Lanze zum Feuertreffer")


func _chain(frozen: Array[bool], superconducts: bool) -> Array[SpellImpact]:
	var centers: Array[Vector2] = [
		Vector2(0, 0), Vector2(1500, 0), Vector2(3000, 0), Vector2(60, 0)
	]
	var radii := PackedFloat32Array([10.0, 10.0, 10.0, 10.0])
	var jumpable: Array[bool] = [true, true, true, true]
	var config := (
		load("res://src/config/dungeon/chain_lightning_config.tres") as ChainLightningConfig
	)
	var shape := ChainShape.new()
	shape.superconducts = superconducts
	var shaped := shape.with_talents(null, [] as Array[bool], 0, frozen)
	return ChainLightningPath.link_chain(
		0,
		centers,
		radii,
		jumpable,
		100.0,
		config,
		false,
		SpellCombatStats.create(100.0, 0.0, 1.5, 0.0),
		_rng,
		shaped
	)


func test_superconductor_jumps_between_frozen_enemies_without_range_and_loss() -> void:
	var frozen: Array[bool] = [true, true, true, false]

	var links := _chain(frozen, true)

	assert_gt(links.size(), 2)
	assert_eq(links[1].target_index, 1, "zum nächsten Eingefrorenen, 1500 px weit")
	assert_eq(links[2].target_index, 2)
	assert_almost_eq(links[1].damage_roll.damage, 100.0, 0.01, "ohne Abzug")
	assert_almost_eq(links[2].damage_roll.damage, 100.0, 0.01)


func test_without_superconductor_the_chain_jumps_as_before() -> void:
	var frozen: Array[bool] = [true, true, true, false]

	var links := _chain(frozen, false)

	assert_eq(links[1].target_index, 3, "der nahe, nicht eingefrorene Nachbar")
	assert_lt(links[1].damage_roll.damage, 100.0)
