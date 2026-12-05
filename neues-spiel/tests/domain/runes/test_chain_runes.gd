extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 6, Etappe 7): die Ketten-Runen Verzweigung, Gabelblitz und
# Überspannung, je Stufe im Dungeon und im Boss-Kampf. Die Runen stecken in einem Stab mit dem
# Kettenblitz (`StaffLoadout`, derselbe Weg wie im Spiel); erwartete Werte aus der Runen-Config und
# der Kettenblitz-Config nachgerechnet.

const BOSS_ID: int = 0

var _content: GameContent
var _config: ChainLightningConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_config = _content.dungeon.abilities.chain_lightning


func _rune(rune_id: StringName) -> SupportRuneDef:
	return _content.runes.get_support_rune(rune_id)


## Der Aufbau des Knochenzepters (3 Plätze, ohne Eigenschaft) mit dieser Fertigkeit und den Runen
## ([Kennung, Stufe] je Platz).
func _loadout(runes: Array, skill_id: StringName = &"chain_lightning") -> StaffLoadout:
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	staff.support_slot_count = 3
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(
			StringName(runes[slot_index][0]), runes[slot_index][1]
		)
	var outcome := StaffLoadout.build(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(skill_id, supports), _content
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


## Die Werte des Kettenblitzes im Dungeon: Angriffsschaden 10 bei Basiswert 10, ohne Krit.
func _dungeon_stats(runes: Array) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect],
		_content.dungeon.dungeon_config.upgrade_limits,
		_loadout(runes).effects
	)


func _arena_spell(runes: Array) -> ChainLightningArenaSpell:
	var boost := BossFireballBoost.from_effects(
		_loadout(runes).effects,
		_content.dungeon.dungeon_config.upgrade_limits,
		0.0,
		Element.Kind.LIGHTNING
	)
	return ChainLightningArenaSpell.create(_config, boost)


func _arena_stats() -> SpellCombatStats:
	return SpellCombatStats.create(100.0, 0.0, 2.0, 0.0)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return rng


## Gegner in einer Reihe nach rechts, `gap` voneinander.
func _row(count: int, gap: float) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in count:
		enemies.append(TargetCandidate.create("e%d" % index, Vector2(100.0 + index * gap, 0.0)))
	return enemies


## Eine dichte Menge: `count` Gegner auf einem Raster, jeder nah an vielen anderen.
func _crowd(count: int) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	var spacing := _config.jump_radius_px * 0.2
	for index in count:
		var cell := Vector2(index % 6, index / 6)
		enemies.append(TargetCandidate.create("e%d" % index, Vector2(100.0, 0.0) + cell * spacing))
	return enemies


func _boss() -> CombatTarget:
	return CombatTarget.create(
		BOSS_ID, CircleHitbox.create(Vector2(500.0, 0.0), 40.0), CombatTarget.Kind.BOSS
	)


func _add(target_id: int, center: Vector2) -> CombatTarget:
	return CombatTarget.create(target_id, CircleHitbox.create(center, 10.0), CombatTarget.Kind.ADD)


func _strike_lone_boss(runes: Array) -> Array[SpellImpact]:
	var targets: Array[CombatTarget] = [_boss()]
	return _arena_spell(runes).strike(
		Vector2.ZERO, Vector2(900.0, 0.0), targets, _arena_stats(), _rng()
	)


func test_the_chain_runes_only_work_with_a_chain() -> void:
	for rune_id: StringName in [&"branching", &"fork_strike", &"surge"]:
		assert_eq(_rune(rune_id).required_tags, AbilityTag.Tag.CHAIN, rune_id)
		assert_eq(_loadout([[rune_id, 1]]).get_active_runes().size(), 1, rune_id)
		assert_eq(_loadout([[rune_id, 1]], &"fireball").get_active_runes().size(), 0, rune_id)
		assert_eq(_loadout([[rune_id, 1]], &"pulse").get_active_runes().size(), 0, rune_id)


func test_branching_adds_jumps_and_costs_damage_on_every_hit_in_the_dungeon() -> void:
	var share := _config.jump_damage_percent / 100.0
	for level: int in [1, 2, 3]:
		var extra := (_rune(&"branching").get_effect(level) as ExtraJumpsEffect).extra_jumps
		var cost := _rune(&"branching").get_damage_cost_percent(level)
		var spell := ChainLightningStartSpell.create(_config, 0)
		var stats := _dungeon_stats([[&"branching", level]])

		var hits := spell.strike(stats, Vector2.ZERO, "e0", _row(12, 40.0), _rng())

		assert_eq(extra, level, "Stufe %d: +%d Sprünge" % [level, level])
		assert_eq(hits.size(), 1 + _config.jump_count + extra, "Stufe %d" % level)
		var first := 10.0 * _config.base_damage_factor * (1.0 - cost / 100.0)
		for index in hits.size():
			assert_almost_eq(hits[index].amount, first * pow(share, index), 0.0001)
		assert_eq(spell.build_info(stats).jump_count, _config.jump_count + extra)


func test_branching_strikes_a_lone_boss_again_for_every_jump() -> void:
	for level: int in [1, 2, 3]:
		var cost := _rune(&"branching").get_damage_cost_percent(level)

		var links := _strike_lone_boss([[&"branching", level]])

		assert_eq(links.size(), 1 + _config.jump_count + level, "Stufe %d" % level)
		var first := 100.0 * _config.base_damage_factor * (1.0 - cost / 100.0)
		assert_almost_eq(links[0].damage_roll.damage, first, 0.0001)
		for link: SpellImpact in links.slice(1):
			assert_true(link.is_repeat)
			var repeat := first * _config.repeat_damage_percent / 100.0
			assert_almost_eq(link.damage_roll.damage, repeat, 0.0001)


func test_fork_strike_forks_to_the_nearest_neighbour_which_jumps_on_its_own() -> void:
	var spell := ChainLightningStartSpell.create(_config, 0)
	var gap := _config.jump_radius_px * 0.24
	var stats := _dungeon_stats([[&"fork_strike", 1]])

	var hits := spell.strike(stats, Vector2.ZERO, "e0", _row(8, gap), _rng())

	# Die Gabel nimmt den nächsten Nachbarn (e1); die Hauptkette springt e2, e3, e4; die Gabel springt
	# danach von e1 aus weiter, nur zu noch nicht getroffenen (e5, e6, e7).
	var ids: Array[String] = []
	for hit in hits:
		ids.append(hit.target_id)
	assert_eq(ids, ["e0", "e2", "e3", "e4", "e1", "e5", "e6", "e7"] as Array[String])
	var links := spell.get_last_links()
	assert_true(links[4].from_first, "die Gabel kommt vom ersten Einschlag")
	var first := 10.0 * _config.base_damage_factor
	assert_almost_eq(hits[4].amount, first, 0.0001, "die Gabel trifft wie der erste Einschlag")
	assert_almost_eq(hits[5].amount, first * _config.jump_damage_percent / 100.0, 0.0001)


func test_fork_strike_hits_each_enemy_once_and_costs_cooldown_on_every_level() -> void:
	for level: int in [1, 2, 3]:
		var forks := (_rune(&"fork_strike").get_effect(level) as ForkStrikeEffect).fork_count
		var cost := _rune(&"fork_strike").get_cooldown_cost_percent(level)
		var spell := ChainLightningStartSpell.create(_config, 0)
		var stats := _dungeon_stats([[&"fork_strike", level]])

		var hits := spell.strike(stats, Vector2.ZERO, "e0", _crowd(36), _rng())

		assert_eq(forks, 2 if level == 3 else 1, "Stufe %d" % level)
		assert_eq(hits.size(), (1 + forks) * (1 + _config.jump_count), "Stufe %d" % level)
		var seen: Dictionary[String, bool] = {}
		for hit in hits:
			assert_false(seen.has(hit.target_id), "kein Gegner zweimal je Wurf")
			seen[hit.target_id] = true
		var from_first := 0
		for link in spell.get_last_links():
			from_first += 1 if link.from_first else 0
		assert_eq(from_first, forks)
		assert_almost_eq(stats.cooldown_ms, _config.base_cooldown_ms * (1.0 + cost / 100.0), 0.001)


func test_fork_strike_hits_adds_in_the_arena_and_strikes_a_lone_boss_again() -> void:
	var targets: Array[CombatTarget] = [
		_boss(), _add(7, Vector2(500.0, 100.0)), _add(8, Vector2(500.0, -100.0))
	]
	var links := _arena_spell([[&"fork_strike", 1]]).strike(
		Vector2.ZERO, Vector2(900.0, 0.0), targets, _arena_stats(), _rng()
	)

	var first := 100.0 * _config.base_damage_factor
	var fork_links: Array[SpellImpact] = []
	for link in links:
		if link.from_first:
			fork_links.append(link)
	assert_eq(fork_links.size(), 1)
	assert_ne(fork_links[0].target_index, 0, "die Gabel trifft ein Add")
	assert_almost_eq(fork_links[0].damage_roll.damage, first, 0.0001)
	assert_eq(
		links.size(), 2 * (1 + _config.jump_count), "jeder Zweig springt oder schlägt erneut ein"
	)

	for level: int in [1, 2, 3]:
		var forks := (_rune(&"fork_strike").get_effect(level) as ForkStrikeEffect).fork_count
		var alone := _strike_lone_boss([[&"fork_strike", level]])
		assert_eq(alone.size(), 1 + _config.jump_count + forks, "Stufe %d" % level)
		var repeat := first * _config.repeat_damage_percent / 100.0
		assert_almost_eq(alone[alone.size() - 1].damage_roll.damage, repeat, 0.0001)
		assert_true(alone[alone.size() - 1].is_repeat)


func test_jumps_and_forks_never_go_to_seals_or_crystals_of_the_archivist() -> void:
	var targets: Array[CombatTarget] = [
		_boss(),
		CombatTarget.create(
			5, CircleHitbox.create(Vector2(500.0, 90.0), 15.0), CombatTarget.Kind.SEAL
		),
		CombatTarget.create(
			6, CircleHitbox.create(Vector2(500.0, -90.0), 15.0), CombatTarget.Kind.CRYSTAL
		),
	]

	var links := _arena_spell([[&"fork_strike", 3], [&"branching", 3]]).strike(
		Vector2.ZERO, Vector2(900.0, 0.0), targets, _arena_stats(), _rng()
	)

	for link in links:
		assert_eq(link.target_index, 0, "nur der Boss, erneut")


func test_surge_makes_jumps_stronger_and_costs_the_first_hit_in_the_dungeon() -> void:
	for level: int in [1, 2, 3]:
		var effect := _rune(&"surge").get_effect(level) as JumpGrowthEffect
		var spell := ChainLightningStartSpell.create(_config, 0)

		var hits := spell.strike(
			_dungeon_stats([[&"surge", level]]), Vector2.ZERO, "e0", _row(8, 40.0), _rng()
		)

		assert_eq(effect.growth_percent, 5.0 * level)
		assert_eq(effect.first_hit_price_percent, 30.0)
		var base := 10.0 * _config.base_damage_factor
		assert_almost_eq(
			hits[0].amount, base * (1.0 - effect.first_hit_price_percent / 100.0), 0.0001
		)
		for index in range(1, hits.size()):
			var expected := base * pow(1.0 + effect.growth_percent / 100.0, index)
			assert_almost_eq(hits[index].amount, expected, 0.0001, "Stufe %d" % level)


func test_surge_also_grows_the_repeated_strikes_on_a_lone_boss() -> void:
	for level: int in [1, 2, 3]:
		var effect := _rune(&"surge").get_effect(level) as JumpGrowthEffect

		var links := _strike_lone_boss([[&"surge", level]])

		var first := (
			100.0 * _config.base_damage_factor * (1.0 - effect.first_hit_price_percent / 100.0)
		)
		assert_almost_eq(links[0].damage_roll.damage, first, 0.0001)
		for index in range(1, links.size()):
			var expected := (
				first
				* _config.repeat_damage_percent
				/ 100.0
				* pow(1.0 + effect.growth_percent / 100.0, index)
			)
			assert_almost_eq(links[index].damage_roll.damage, expected, 0.0001)


func test_surge_jumps_to_adds_in_the_arena_with_growing_damage() -> void:
	var effect := _rune(&"surge").get_effect(2) as JumpGrowthEffect
	var targets: Array[CombatTarget] = [_boss(), _add(7, Vector2(500.0, 100.0))]

	var links := _arena_spell([[&"surge", 2]]).strike(
		Vector2.ZERO, Vector2(900.0, 0.0), targets, _arena_stats(), _rng()
	)

	assert_eq(links[1].target_index, 1)
	var base := 100.0 * _config.base_damage_factor
	assert_almost_eq(
		links[1].damage_roll.damage, base * (1.0 + effect.growth_percent / 100.0), 0.0001
	)


func test_a_fork_is_drawn_from_the_first_impact() -> void:
	var roll := DamageRoll.create(1.0, false)
	var impacts: Array[SpellImpact] = [
		SpellImpact.create(0, Vector2(100.0, 0.0), roll),
		SpellImpact.create(1, Vector2(200.0, 0.0), roll),
		SpellImpact.create(2, Vector2(100.0, 80.0), roll),
	]
	impacts[2].from_first = true

	var links := ChainLightningFx.build_links(
		Vector2.ZERO, Vector2.ZERO, impacts, _config.look, _config.arena_range_px, _rng()
	)

	assert_eq(links[1].from, Vector2(100.0, 0.0))
	assert_eq(links[2].from, Vector2(100.0, 0.0), "die Gabel beginnt am ersten Einschlag")
	assert_eq(links[2].to, Vector2(100.0, 80.0))


func test_the_chain_runes_describe_their_strength() -> void:
	var texts := UpgradeStrengthTexts.new()
	assert_eq(texts.validate(), [] as Array[String])
	assert_eq(_rune(&"branching").get_effect(2).describe_strength(texts), "+2 Sprünge")
	assert_eq(
		_rune(&"fork_strike").get_effect(1).describe_strength(texts),
		"Erster Einschlag trifft 1 Gegner daneben mit"
	)
	assert_eq(
		_rune(&"surge").get_effect(3).describe_strength(texts),
		"Sprünge je +15 % stärker, erster Treffer −30 % Schaden"
	)
