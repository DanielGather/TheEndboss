extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 6.3, Etappe 13): die Zusatzregeln der Runenwörter
# Gewitterzelle, Kugelblitz, Mahlstrom und Weltenherz, je im Dungeon und im Boss-Kampf. Die Runen
# stecken in einem Stab (`StaffLoadout`, derselbe Weg wie im Spiel); erwartete Werte aus dem
# Wort-Katalog und den Configs nachgerechnet.

const BOSS_ID: int = 0

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _word(word_id: StringName) -> RuneWordDef:
	return _content.runes.words.get_word(word_id)


func _loadout(word_id: StringName, skill_id: StringName, forward: bool = true) -> StaffLoadout:
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	staff.support_slot_count = 3
	var runes := _word(word_id).rune_ids.duplicate()
	if not forward:
		runes.reverse()
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(runes[slot_index], 1)
	var outcome := StaffLoadout.build(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(skill_id, supports), _content
	)
	assert_true(outcome.is_ok, outcome.message)
	var loadout := outcome as StaffLoadout
	assert_eq(loadout.rune_words.size(), 1 if forward else 0, String(word_id))
	return loadout


func _dungeon_stats(
	ability: AbilityDef, word_id: StringName, skill_id: StringName, forward: bool = true
) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		ability,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect],
		_content.dungeon.dungeon_config.upgrade_limits,
		_loadout(word_id, skill_id, forward).effects
	)


func _boost(
	word_id: StringName, skill_id: StringName, element: Element.Kind, forward: bool = true
) -> BossFireballBoost:
	return BossFireballBoost.from_effects(
		_loadout(word_id, skill_id, forward).effects,
		_content.dungeon.dungeon_config.upgrade_limits,
		0.0,
		element
	)


func _arena_stats() -> SpellCombatStats:
	return SpellCombatStats.create(100.0, 0.0, 2.0, 0.0)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return rng


func _death(at: Vector2, was_shocked: bool, damage: float) -> EnemyDeath:
	var death := EnemyDeath.create(at, null)
	death.source_ability_id = AbilityHit.SOURCE_FIREBALL
	death.was_shocked = was_shocked
	death.last_hit_damage = damage
	return death


func test_storm_cell_bolt_jumps_from_a_shocked_dead_enemy_in_the_dungeon() -> void:
	var effect := _word(&"storm_cell").get_effect(1) as StormCellWordEffect
	var stats := _dungeon_stats(_content.dungeon.abilities.fireball, &"storm_cell", &"fireball")
	assert_eq(stats.element, Element.Kind.LIGHTNING)
	var triggers := DungeonTriggers.create(null, null)
	var near := TargetCandidate.create("near", Vector2(150.0, 0.0), 10.0)
	var far := TargetCandidate.create("far", Vector2(900.0, 0.0), 10.0)
	var targets: Array[TargetCandidate] = [far, near]

	triggers.on_deaths(
		[_death(Vector2.ZERO, false, 40.0)] as Array[EnemyDeath], AbilityHit.SOURCE_FIREBALL, stats
	)
	assert_true(triggers.on_main_hits([] as Array[AbilityHit], targets, stats).is_empty())
	triggers.on_deaths(
		[_death(Vector2.ZERO, true, 40.0)] as Array[EnemyDeath], AbilityHit.SOURCE_FIREBALL, stats
	)
	var bolts := triggers.on_main_hits([] as Array[AbilityHit], targets, stats)

	assert_eq(bolts.size(), 1)
	assert_eq(bolts[0].target_id, "near")
	assert_almost_eq(bolts[0].amount, 40.0 * effect.damage_percent / 100.0, 0.0001)
	assert_eq(bolts[0].element, Element.Kind.LIGHTNING)
	assert_eq(bolts[0].source_ability_id, AbilityHit.SOURCE_STORM_CELL)
	assert_false(bolts[0].is_crit)


func test_storm_cell_has_at_most_four_bolts_a_second_and_bolts_do_not_chain() -> void:
	var stats := _dungeon_stats(_content.dungeon.abilities.fireball, &"storm_cell", &"fireball")
	var triggers := DungeonTriggers.create(null, null)
	var targets: Array[TargetCandidate] = [TargetCandidate.create("near", Vector2(50, 0), 10.0)]
	var deaths: Array[EnemyDeath] = []
	for _kill in 6:
		deaths.append(_death(Vector2.ZERO, true, 10.0))
	var bolt_kill := _death(Vector2.ZERO, true, 10.0)
	bolt_kill.source_ability_id = AbilityHit.SOURCE_STORM_CELL
	deaths.append(bolt_kill)

	triggers.on_deaths(deaths, AbilityHit.SOURCE_FIREBALL, stats)

	assert_eq(triggers.on_main_hits([] as Array[AbilityHit], targets, stats).size(), 4)


func test_a_dying_enemy_reports_shock_and_its_last_hit() -> void:
	var enemy := MeleeDungeonEnemy.new()
	enemy.hp = 30.0
	enemy.take_damage(12.0, AbilityHit.SOURCE_FIREBALL)
	assert_almost_eq(enemy.last_hit_damage, 12.0, 0.0001)
	enemy.take_damage(25.0, AbilityHit.SOURCE_FIREBALL)
	assert_almost_eq(enemy.last_hit_damage, 25.0, 0.0001)


func test_a_lightning_hit_that_kills_leaves_a_shocked_death_with_its_damage() -> void:
	var content := load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent
	var horde := EnemyHorde.new()
	var applier := DungeonHitApplier.create(
		horde, HitNumberDisplay.new(), LifestealBudget.new(), content
	)
	var rng := RandomNumberGenerator.new()
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = 50.0
	var enemy := horde.spawn(enemy_def, Vector2(500.0, 500.0), rng)
	enemy.has_entered_world = true
	var hit := AbilityHit.create(str(enemy.id), 80.0)
	hit.element = Element.Kind.LIGHTNING
	hit.source_ability_id = AbilityHit.SOURCE_FIREBALL
	var run := DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	applier.apply(
		[hit] as Array[AbilityHit],
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		UnlockedAbilities.create(content.abilities, UpgradeLimits.new()),
		run
	)

	var step := horde.update(
		16.0,
		CircleHitbox.create(Vector2(2500.0, 1500.0), 10.0),
		DungeonConfigFixture.build_config(),
		rng
	)

	assert_eq(step.deaths.size(), 1)
	assert_true(step.deaths[0].was_shocked, "der tödliche Blitz schockt noch")
	assert_almost_eq(step.deaths[0].last_hit_damage, 80.0, 0.0001)


func test_a_forced_crit_keeps_the_chill_fill() -> void:
	var pool := (
		load("res://src/config/crafting/forge_artwork_effect_pool.tres") as ArtworkEffectPool
	)
	var offense := ArtworkOffense.create(ArtworkEffectSet.new())
	offense._last_spark = LastSpark.create(pool.get_effect("last_spark") as LastSparkEffectDef)
	offense.on_player_damaged(0.0)
	var roll := DamageRoll.create(10.0, false)
	roll.chill_fill = 6.0

	var forced := offense.force_crit(roll, 2.0)

	assert_true(forced.is_crit)
	assert_almost_eq(forced.chill_fill, 6.0, 0.0001)


func test_storm_cell_bolt_in_the_arena() -> void:
	var effect := _word(&"storm_cell").get_effect(1) as StormCellWordEffect
	var words := _boost(&"storm_cell", &"fireball", Element.Kind.FIRE).rune_words
	var targets: Array[CombatTarget] = [
		CombatTarget.create(5, CircleHitbox.create(Vector2(100, 0), 10.0), CombatTarget.Kind.SEAL),
		CombatTarget.create(6, CircleHitbox.create(Vector2(200, 0), 10.0), CombatTarget.Kind.ADD),
		CombatTarget.create(7, CircleHitbox.create(Vector2(2000, 0), 10.0), CombatTarget.Kind.ADD),
	]
	var bolts := ArenaTriggers.new()._storm_bolt_at(Vector2.ZERO, 80.0, words, targets)
	assert_eq(bolts.size(), 1)
	assert_eq(bolts[0].target_id, 6, "nie ein Siegel, nicht zu weit")
	assert_almost_eq(bolts[0].damage_roll.damage, 80.0 * effect.damage_percent / 100.0, 0.0001)
	var casting := RuneWordCasting.new()
	var allowed := 0
	for _kill in 6:
		if casting.take_storm_bolt(words, 0.0):
			allowed += 1
	assert_eq(allowed, effect.max_per_second)
	assert_true(casting.take_storm_bolt(words, 1001.0), "eine Sekunde später wieder")


func test_ball_lightning_explodes_at_the_end_of_each_branch_in_the_dungeon() -> void:
	var effect := _word(&"ball_lightning").get_effect(1) as BallLightningWordEffect
	var config := _content.dungeon.abilities.chain_lightning
	var stats := _dungeon_stats(config, &"ball_lightning", &"chain_lightning")
	var plain := _dungeon_stats(config, &"ball_lightning", &"chain_lightning", false)
	var enemies: Array[TargetCandidate] = []
	for index in 4:
		enemies.append(TargetCandidate.create("e%d" % index, Vector2(100.0 + index * 60.0, 0.0)))
	enemies.append(TargetCandidate.create("side", Vector2(310.0, 50.0)))

	var spell := ChainLightningStartSpell.create(config, 0)
	var hits := spell.strike(stats, Vector2.ZERO, "e0", enemies, _rng())
	var links := spell.get_last_links()
	var plain_hits := ChainLightningStartSpell.create(config, 0).strike(
		plain, Vector2.ZERO, "e0", enemies, _rng()
	)
	var extra: Array[AbilityHit] = hits.slice(links.size())
	assert_gt(extra.size(), 0)
	assert_eq(plain_hits.size(), links.size(), "ohne Wort nur die Glieder")
	var ends := _ends(links)
	var expected := 0
	for end in ends:
		var center := enemies[end.target_index].position
		expected += Targeting.find_enemies_in_radius(center, enemies, effect.radius_px).size()
	assert_eq(extra.size(), expected)
	var last := links[links.size() - 1]
	assert_almost_eq(
		extra[extra.size() - 1].amount,
		last.damage_roll.damage * effect.damage_percent / 100.0,
		0.0001
	)
	for hit in extra:
		assert_false(hit.is_crit)
		assert_eq(hit.element, stats.element)
		assert_eq(hit.source_ability_id, AbilityHit.SOURCE_CHAIN_LIGHTNING)


func test_ball_lightning_explodes_at_the_end_of_the_chain_in_the_arena() -> void:
	var effect := _word(&"ball_lightning").get_effect(1) as BallLightningWordEffect
	var config := _content.dungeon.abilities.chain_lightning
	var boost := _boost(&"ball_lightning", &"chain_lightning", Element.Kind.LIGHTNING)
	var spell := ChainLightningArenaSpell.create(config, boost)
	var boss := CombatTarget.create(
		BOSS_ID, CircleHitbox.create(Vector2(500.0, 0.0), 40.0), CombatTarget.Kind.BOSS
	)
	var add := CombatTarget.create(
		1, CircleHitbox.create(Vector2(500.0, 70.0), 10.0), CombatTarget.Kind.ADD
	)
	var cage := CombatTarget.create(
		2, CircleHitbox.create(Vector2(560.0, 0.0), 10.0), CombatTarget.Kind.SEAL
	)
	var targets: Array[CombatTarget] = [boss, add, cage]
	var impacts := spell.strike(Vector2.ZERO, Vector2(900.0, 0.0), targets, _arena_stats(), _rng())
	var plain_spell := ChainLightningArenaSpell.create(
		config, _boost(&"ball_lightning", &"chain_lightning", Element.Kind.LIGHTNING, false)
	)
	var plain := plain_spell.strike(
		Vector2.ZERO, Vector2(900.0, 0.0), targets, _arena_stats(), _rng()
	)
	var blasts: Array[SpellImpact] = impacts.slice(plain.size())
	assert_gt(blasts.size(), 0)
	var hit_indices: Array[int] = []
	for blast in blasts:
		assert_true(blast.is_repeat, "Effekt-Treffer")
		assert_false(blast.damage_roll.is_crit)
		hit_indices.append(blast.target_index)
	assert_false(hit_indices.has(2), "nie ein Siegel")
	assert_gt(effect.radius_px, 0.0)


func test_branch_ends_include_every_fork() -> void:
	var words := RuneWordShape.new()
	words.set_ball_lightning(50.0, 50.0)
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("a", Vector2(0, 0)),
		TargetCandidate.create("b", Vector2(1000, 0)),
		TargetCandidate.create("c", Vector2(0, 1000)),
	]
	var first := SpellImpact.create(0, Vector2(0, 0), DamageRoll.create(10.0, false))
	var jump := SpellImpact.create(1, Vector2(1000, 0), DamageRoll.create(8.0, false))
	var fork := SpellImpact.create(2, Vector2(0, 1000), DamageRoll.create(10.0, false))
	fork.from_first = true
	var hits := RuneWordHits.ball_lightning_in_crowd(
		[first, jump, fork] as Array[SpellImpact], enemies, words
	)
	assert_eq(hits.size(), 2, "am Sprung und an der Gabel, nicht am ersten Einschlag")
	assert_eq(hits[0].target_id, "b")
	assert_almost_eq(hits[0].amount, 4.0, 0.0001)
	assert_eq(hits[1].target_id, "c")


func test_maelstrom_hits_harder_in_the_inner_half_of_the_pulse_in_the_dungeon() -> void:
	var effect := _word(&"maelstrom").get_effect(1) as MaelstromWordEffect
	var config := _content.dungeon.abilities.pulse
	var stats := _dungeon_stats(config, &"maelstrom", &"pulse")
	var plain := _dungeon_stats(config, &"maelstrom", &"pulse", false)
	var spell := PulseStartSpell.create(config, 0)
	var radius := spell.get_radius(stats)
	assert_almost_eq(radius, spell.get_radius(plain), 0.001)
	var inner := TargetCandidate.create("inner", Vector2(radius * 0.4, 0.0))
	var outer := TargetCandidate.create("outer", Vector2(-radius * 0.8, 0.0))
	var enemies: Array[TargetCandidate] = [inner, outer]
	var hits := spell.strike(stats, Vector2.ZERO, "inner", enemies, _rng())
	var plain_hits := PulseStartSpell.create(config, 0).strike(
		plain, Vector2.ZERO, "inner", enemies, _rng()
	)
	var bonus := 1.0 + effect.damage_bonus_percent / 100.0
	assert_almost_eq(hits[0].amount, plain_hits[0].amount * bonus, 0.0001, "innen mehr")
	assert_almost_eq(hits[1].amount, plain_hits[1].amount, 0.0001, "außen gleich")


func test_maelstrom_hits_harder_in_the_inner_half_of_the_pulse_in_the_arena() -> void:
	var effect := _word(&"maelstrom").get_effect(1) as MaelstromWordEffect
	var config := _content.dungeon.abilities.pulse
	var spell := PulseArenaSpell.create(config, _boost(&"maelstrom", &"pulse", Element.Kind.FIRE))
	var plain_spell := PulseArenaSpell.create(
		config, _boost(&"maelstrom", &"pulse", Element.Kind.FIRE, false)
	)
	var radius := spell.get_radius()
	for distance: float in [radius * 0.3, radius * 0.9]:
		var targets: Array[CombatTarget] = [
			CombatTarget.create(
				BOSS_ID, CircleHitbox.create(Vector2(distance, 0.0), 1.0), CombatTarget.Kind.BOSS
			)
		]
		var impacts := spell.strike(Vector2.ZERO, Vector2.ZERO, targets, _arena_stats(), _rng())
		var plain := plain_spell.strike(Vector2.ZERO, Vector2.ZERO, targets, _arena_stats(), _rng())
		var gap := distance - 1.0
		var pulled := (
			gap
			- _boost(&"maelstrom", &"pulse", Element.Kind.FIRE).area_shape.get_pull_distance(gap)
		)
		var expected := plain[0].damage_roll.damage
		if pulled <= radius * effect.inner_share:
			expected *= 1.0 + effect.damage_bonus_percent / 100.0
		assert_almost_eq(impacts[0].damage_roll.damage, expected, 0.0001, str(distance))


func test_maelstrom_factor_of_the_shape() -> void:
	var words := RuneWordShape.new()
	assert_eq(words.get_maelstrom_factor(0.0, 100.0), 1.0, "ohne Wort nichts")
	words.set_maelstrom(0.5, 30.0)
	assert_almost_eq(words.get_maelstrom_factor(50.0, 100.0), 1.3, 0.0001)
	assert_eq(words.get_maelstrom_factor(50.1, 100.0), 1.0)


func test_world_heart_grows_the_lingering_ground_in_the_dungeon() -> void:
	var effect := _word(&"world_heart").get_effect(1) as WorldHeartWordEffect
	var config := _content.dungeon.abilities.pulse
	var stats := _dungeon_stats(config, &"world_heart", &"pulse")
	assert_not_null(stats.area_shape.ground, "Verweilen legt Boden")
	var spell := PulseStartSpell.create(config, 0)
	var enemies: Array[TargetCandidate] = [TargetCandidate.create("e", Vector2(10.0, 0.0))]
	spell.strike(stats, Vector2.ZERO, "e", enemies, _rng())
	var puddle := spell.get_ground()[0]
	var start := puddle.radius_px
	spell.advance_ground(500.0, [] as Array[TargetCandidate])
	assert_almost_eq(
		puddle.radius_px, start * (1.0 + effect.growth_percent_per_s / 100.0 * 0.5), 0.001
	)


func test_world_heart_grows_the_lingering_ground_in_the_arena() -> void:
	var effect := _word(&"world_heart").get_effect(1) as WorldHeartWordEffect
	var config := _content.dungeon.abilities.pulse
	var spell := PulseArenaSpell.create(config, _boost(&"world_heart", &"pulse", Element.Kind.FIRE))
	var targets: Array[CombatTarget] = [
		CombatTarget.create(
			BOSS_ID, CircleHitbox.create(Vector2(10, 0), 10.0), CombatTarget.Kind.BOSS
		)
	]
	spell.strike(Vector2.ZERO, Vector2.ZERO, targets, _arena_stats(), _rng())
	var puddle := spell.get_ground()[0]
	var start := puddle.radius_px
	spell.advance_ground(1000.0, [] as Array[CombatTarget])
	assert_almost_eq(puddle.radius_px, start * (1.0 + effect.growth_percent_per_s / 100.0), 0.001)


func test_ground_without_world_heart_keeps_its_size() -> void:
	var field := EmberPuddleField.new()
	field.spawn_sized(Vector2.ZERO, 80.0, 50.0, FirePuddleParams.new())
	field.advance(1000.0, [] as Array[TargetCandidate])
	assert_eq(field.get_puddles().size(), 1)
	assert_almost_eq(field.get_puddles()[0].radius_px, 80.0, 0.0001)


func _ends(links: Array[SpellImpact]) -> Array[SpellImpact]:
	var ends: Array[SpellImpact] = []
	for index in links.size():
		if index == links.size() - 1 or links[index + 1].from_first:
			ends.append(links[index])
	return ends
