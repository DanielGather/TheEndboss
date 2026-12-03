extends GutTest

# Neu (PRD Elemente und Zustände 7, Etappe 6): Wechsel-Runen. `ElementConversionEffect` gibt der
# Fertigkeit ein anderes Element und ab Stufe 2 einen Zuschlag auf die Zustandsstärke; der Weg geht
# über `AbilityStats.compute` → `FireballVolley` → `FireballFlight` → `AbilityHit` →
# `DungeonHitApplier`. Stecken zwei im Stab, wirkt nur die vordere. Die Runen werden hier gebaut
# (unabhängig vom Katalog); erwartete Werte aus der `StatusEffectConfig`.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const ENEMY_HP: float = 10000.0
const TOLERANCE: float = 0.0001

var _content: GameContent
var _dungeon: DungeonContent
var _horde_for_apply: EnemyHorde = null


func before_all() -> void:
	_content = SaveFixture.load_content()
	_dungeon = load(CONTENT_PATH) as DungeonContent


## Eine Wechsel-Rune mit Zuschlag 0 / 15 / 30 je Stufe.
func _conversion_rune(rune_id: StringName, element: Element.Kind) -> SupportRuneDef:
	var rune := SupportRuneDef.new()
	rune.id = rune_id
	rune.display_name = String(rune_id)
	rune.description = "Test"
	rune.effects_by_level = (
		[
			ElementConversionEffect.create(element, 0.0),
			ElementConversionEffect.create(element, 15.0),
			ElementConversionEffect.create(element, 30.0),
		]
		as Array[AbilityUpgradeEffect]
	)
	return rune


## Der Inhalt mit zwei Test-Wechsel-Runen im Katalog.
func _content_with_conversions() -> GameContent:
	var catalog := _content.runes.duplicate() as RuneCatalog
	var supports := catalog.support_runes.duplicate()
	supports.append(_conversion_rune(&"test_frost", Element.Kind.FROST))
	supports.append(_conversion_rune(&"test_lightning", Element.Kind.LIGHTNING))
	catalog.support_runes = supports
	var content := _content.duplicate() as GameContent
	content.runes = catalog
	return content


func _loadout(runes: Array) -> StaffLoadout:
	var content := _content_with_conversions()
	var staff := content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	staff.support_slot_count = 3
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(
			StringName(runes[slot_index][0]), runes[slot_index][1]
		)
	var outcome := StaffLoadout.build(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(&"fireball", supports), content
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


func _stats(effects: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	var fireball := AbilityStatsFixture.build_fireball()
	fireball.traits = AbilityTraits.new()
	fireball.traits.tags = AbilityTag.Tag.PROJECTILE | AbilityTag.Tag.FIRE
	return AbilityStats.compute(
		fireball,
		AbilityStatsFixture.build_baseline_stats(),
		[] as Array[AbilityUpgradeEffect],
		null,
		effects
	)


func _conversion(element: Element.Kind, bonus: float = 0.0) -> Array[AbilityUpgradeEffect]:
	return [ElementConversionEffect.create(element, bonus)] as Array[AbilityUpgradeEffect]


func test_the_effect_checks_itself() -> void:
	assert_eq(
		ElementConversionEffect.create(Element.Kind.FROST, 15.0).validate(), [] as Array[String]
	)
	assert_false(ElementConversionEffect.create(Element.Kind.NONE).validate().is_empty())
	assert_false(ElementConversionEffect.create(Element.Kind.FROST, -1.0).validate().is_empty())


func test_without_a_conversion_the_fireball_stays_fire() -> void:
	var stats := _stats([] as Array[AbilityUpgradeEffect])

	assert_eq(stats.element, Element.Kind.FIRE)
	assert_eq(stats.status_power_bonus, 0.0)


func test_a_converted_fireball_has_the_new_element_and_the_bonus() -> void:
	var frost := _stats(_conversion(Element.Kind.FROST))
	var lightning := _stats(_conversion(Element.Kind.LIGHTNING, 30.0))

	assert_eq(frost.element, Element.Kind.FROST)
	assert_eq(frost.status_power_bonus, 0.0, "Stufe 1 ohne Zuschlag")
	assert_eq(lightning.element, Element.Kind.LIGHTNING)
	assert_almost_eq(lightning.status_power_bonus, 0.3, TOLERANCE)


func test_the_element_it_already_has_keeps_only_the_bonus() -> void:
	var stats := _stats(_conversion(Element.Kind.FIRE, 15.0))

	assert_eq(stats.element, Element.Kind.FIRE)
	assert_almost_eq(stats.status_power_bonus, 0.15, TOLERANCE)


func test_the_first_conversion_in_the_sum_wins() -> void:
	var effects: Array[AbilityUpgradeEffect] = [
		ElementConversionEffect.create(Element.Kind.LIGHTNING, 15.0),
		ElementConversionEffect.create(Element.Kind.FROST, 30.0),
	]

	var tally := AbilityEffectTally.from_effects(effects)

	assert_eq(tally.converted_element, Element.Kind.LIGHTNING)
	assert_eq(tally.status_power_bonus_percent, 15.0)


func test_adapted_stats_keep_element_and_bonus() -> void:
	var stats := _stats(_conversion(Element.Kind.FROST, 15.0))

	var all_adapted: Array[EffectiveAbilityStats] = [
		stats.with_damage_factor(0.5), stats.with_cooldown_factor(2.0)
	]
	for adapted in all_adapted:
		assert_eq(adapted.element, Element.Kind.FROST)
		assert_almost_eq(adapted.status_power_bonus, 0.15, TOLERANCE)


func test_every_hit_of_a_converted_volley_carries_element_and_bonus() -> void:
	var effects := _conversion(Element.Kind.LIGHTNING, 15.0)
	var explosion := ExplosionOnImpactEffect.new()
	explosion.radius_px = 100.0
	explosion.damage_multiplier = 0.5
	effects.append(explosion)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var flights := FireballVolley.launch(_stats(effects), 0.0, Vector2.ZERO, rng)
	var targets: Array[TargetCandidate] = [
		TargetCandidate.create("1", Vector2(10.0, 0.0), 24.0),
		TargetCandidate.create("2", Vector2(40.0, 0.0), 24.0),
	]

	var strike := flights[0].strike_crowd(targets, 22.5)

	assert_eq(strike.hits.size(), 2, "Haupttreffer und Explosion")
	for hit in strike.hits:
		assert_eq(hit.element, Element.Kind.LIGHTNING)
		assert_almost_eq(hit.status_power_bonus, 0.15, TOLERANCE)


func test_shards_inherit_element_and_bonus() -> void:
	var parent := FireballFlight.launch(Vector2.ZERO, 0.0, 700.0, DamageRoll.create(10.0, false))
	parent.element = Element.Kind.FROST
	parent.status_power_bonus = 0.3
	parent.talents = (
		AbilityEffectTally
		. from_effects([ShatterEffect.new()] as Array[AbilityUpgradeEffect])
		. fireball_talents
	)

	var shards := FireballShatter.split(parent, 10.0)

	assert_false(shards.is_empty())
	for shard in shards:
		assert_eq(shard.element, Element.Kind.FROST)
		assert_almost_eq(shard.status_power_bonus, 0.3, TOLERANCE)


func test_a_frost_converted_hit_chills_with_its_bonus_and_does_not_burn() -> void:
	var enemy := _spawn()
	var hit := AbilityHit.create(str(enemy.id), 100.0)
	hit.element = Element.Kind.FROST
	hit.status_power_bonus = 0.3

	_apply(hit, 0.2)

	var expected := 100.0 / ENEMY_HP * _dungeon.status_effects.chill_buildup_factor * 1.5
	assert_almost_eq(enemy.conditions.chill.chill, expected, TOLERANCE)
	assert_eq(enemy.conditions.burn.damage_per_tick, 0.0, "kein Brand")


func test_a_lightning_converted_hit_shocks_and_does_not_burn() -> void:
	var enemy := _spawn()
	var hit := AbilityHit.create(str(enemy.id), 100.0)
	hit.element = Element.Kind.LIGHTNING
	hit.status_power_bonus = 0.15

	_apply(hit, 0.0)

	var bonus := _dungeon.status_effects.shock_crit_damage_bonus_percent * 1.15
	assert_almost_eq(
		enemy.conditions.shock.get_crit_damage_factor(true), 1.0 + bonus / 100.0, TOLERANCE
	)
	assert_eq(enemy.conditions.burn.damage_per_tick, 0.0, "kein Brand")


func test_of_two_conversion_runes_only_the_front_one_works() -> void:
	var loadout := _loadout([["test_lightning", 2], ["pierce", 1], ["test_frost", 3]])

	assert_eq(loadout.converted_element, Element.Kind.LIGHTNING)
	assert_true(loadout.runes[0].is_active)
	assert_false(loadout.runes[0].is_overridden)
	assert_true(loadout.runes[1].is_active)
	assert_false(loadout.runes[2].is_active)
	assert_true(loadout.runes[2].is_overridden)
	var stats := _stats(loadout.effects)
	assert_eq(stats.element, Element.Kind.LIGHTNING)
	assert_almost_eq(stats.status_power_bonus, 0.15, TOLERANCE, "nur der Zuschlag der vorderen")


func test_the_same_conversion_rune_twice_does_not_stack() -> void:
	var loadout := _loadout([["test_frost", 3], ["test_frost", 3]])

	assert_false(loadout.runes[1].is_active)
	assert_almost_eq(_stats(loadout.effects).status_power_bonus, 0.3, TOLERANCE)


func test_the_skill_tags_swap_their_element() -> void:
	var fireball_tags: int = AbilityTag.Tag.PROJECTILE | AbilityTag.Tag.FIRE

	assert_eq(_loadout([]).get_skill_tags(fireball_tags), fireball_tags)
	assert_eq(
		_loadout([["test_frost", 1]]).get_skill_tags(fireball_tags),
		AbilityTag.Tag.PROJECTILE | AbilityTag.Tag.FROST
	)


func test_the_boss_fight_changes_only_the_element_and_the_status_power() -> void:
	# Etappe 6a: Im Boss-Kampf wechselt die Rune das Element der Treffer (Zustand am Boss) und gibt
	# ihren Zuschlag auf die Zustandsstärke; der Schaden bleibt, Bosse haben keine Resistenzen.
	var limits := _content.dungeon.dungeon_config.upgrade_limits
	var plain := BossFireballBoost.from_effects(_loadout([["pierce", 1]]).effects, limits)
	var converted := BossFireballBoost.from_effects(
		_loadout([["test_frost", 3], ["pierce", 1]]).effects, limits
	)

	assert_eq(plain.element, Element.Kind.FIRE)
	assert_eq(plain.status_power_bonus, 0.0)
	assert_eq(converted.element, Element.Kind.FROST)
	assert_almost_eq(converted.status_power_bonus, 0.3, TOLERANCE)
	assert_eq(converted.damage_factor, plain.damage_factor)
	assert_eq(converted.cooldown_multiplier, plain.cooldown_multiplier)
	assert_eq(converted.projectile_plans.size(), plain.projectile_plans.size())
	assert_eq(converted.pierce_hits, plain.pierce_hits)


func test_the_conversion_describes_itself() -> void:
	var texts := UpgradeStrengthTexts.new()

	assert_eq(texts.validate(), [] as Array[String])
	var without_frost := UpgradeStrengthTexts.new()
	without_frost.element_names.erase(Element.Kind.FROST)
	assert_false(without_frost.validate().is_empty(), "jedes Element braucht einen Namen")
	assert_eq(
		ElementConversionEffect.create(Element.Kind.FROST).describe_strength(texts),
		"Frostschaden statt des eigenen Elements"
	)
	assert_eq(
		ElementConversionEffect.create(Element.Kind.LIGHTNING, 15.0).describe_strength(texts),
		"Blitzschaden statt des eigenen Elements, +15 % Zustandsstärke"
	)


func _spawn() -> DungeonEnemy:
	var horde := EnemyHorde.new()
	_horde_for_apply = horde
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var enemy := horde.spawn(enemy_def, Vector2(500.0, 500.0), rng)
	enemy.has_entered_world = true
	return enemy


func _apply(hit: AbilityHit, status_power: float) -> void:
	var applier := DungeonHitApplier.create(
		_horde_for_apply, HitNumberDisplay.new(), LifestealBudget.new(), _dungeon
	)
	var run := DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	var unlocked := UnlockedAbilities.create(_dungeon.abilities, UpgradeLimits.new())
	var character := AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0)
	character.status_power = status_power
	applier.apply([hit] as Array[AbilityHit], Vector2(2500.0, 1500.0), character, unlocked, run)
