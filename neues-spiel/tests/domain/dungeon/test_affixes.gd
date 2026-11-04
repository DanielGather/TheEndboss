extends GutTest

# Neu (PRD_Dungeon_Skalierung 8.2 und Akzeptanzkriterium 17): die Affixe Flink, Geschützt, Teilend
# und Teleportierend: Werte, Zustand im Lauf (Schild, Teleport-Takt, Teilung) und die echten
# `.tres` (Werte des PRD und von Daniel gewählte Werte des Teleports).

const TOLERANCE: float = 0.001

var _content: DungeonContent


func before_all() -> void:
	_content = load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent


func _elite_with(affix_id: String, damage_multiplier: float = 1.0) -> EliteInfo:
	var affixes: Array[AffixDef] = [_content.get_affix(affix_id)]
	return EliteInfo.create(affixes, _content.elite, damage_multiplier)


func _spawn(elite: EliteInfo, enemy_def: EnemyDef = null) -> DungeonEnemy:
	var def := enemy_def if enemy_def != null else EnemyFixture.build_melee()
	return EnemyHorde.new().spawn(def, Vector2(500.0, 500.0), DirectorFixture.seeded(1), elite)


func test_all_real_affixes_are_valid_and_have_distinct_ids_and_colors() -> void:
	var colors: Array[Color] = []
	for affix_id: String in ["explosive", "swift", "shielded", "splitting", "teleporting"]:
		var affix := _content.get_affix(affix_id)

		assert_not_null(affix, affix_id)
		assert_eq(affix.validate(), [] as Array[String], affix_id)
		assert_false(colors.has(affix.color), "eigene Farbe: %s" % affix_id)
		colors.append(affix.color)
	assert_eq(_content.validate(), [] as Array[String])


# Flink


func test_swift_multiplies_only_the_move_speed_by_1_4() -> void:
	var swift := _content.get_affix("swift")
	var multipliers := EnemyStatMultipliers.new()

	swift.effect.modify_multipliers(multipliers)

	assert_almost_eq(multipliers.move_speed, 1.4, TOLERANCE)
	assert_eq(multipliers.hp, 1.0)
	assert_eq(multipliers.damage, 1.0)
	assert_eq(multipliers.attack_speed, 1.0)


func test_a_stat_multiplier_can_target_every_stat() -> void:
	var effect := StatMultiplierEffect.new()
	effect.multiply = 2.0
	for stat: StatMultiplierEffect.Stat in StatMultiplierEffect.Stat.values():
		effect.stat = stat
		var multipliers := EnemyStatMultipliers.new()

		effect.modify_multipliers(multipliers)

		var changed := [
			multipliers.hp, multipliers.damage, multipliers.move_speed, multipliers.attack_speed
		]
		assert_eq(changed.count(2.0), 1, "genau ein Wert, Stat %d" % stat)


func test_a_swift_elite_runs_faster_but_not_beyond_the_limit() -> void:
	var run_scaling := RunEnemyScaling.create(
		_content.create_resolver(), DungeonConfigFixture.build_dungeon(), _content.enemies, 1
	)
	var base_speed := _content.get_enemy("skeleton_melee").move_speed_px
	var swift: Array[AffixDef] = [_content.get_affix("swift")]

	var elite_def := run_scaling.scale("skeleton_melee", 0.0, true, swift)

	assert_almost_eq(elite_def.move_speed_px, minf(base_speed * 1.4, 320.0), TOLERANCE)
	assert_lte(elite_def.move_speed_px, 320.0, "das Tempo-Maximum")
	assert_eq(run_scaling.scale("skeleton_melee", 0.0, true).move_speed_px, base_speed)


# Geschützt


func test_the_shield_is_half_the_hp_and_absorbs_damage_before_the_life() -> void:
	var enemy := _spawn(_elite_with("shielded"))
	var shield := enemy.get_affix_runtimes()[0] as ShieldRuntime

	assert_almost_eq(shield.max_shield, enemy.hp * 0.5, TOLERANCE)
	assert_eq(shield.get_fraction(), 1.0)

	var hp_before := enemy.hp
	enemy.take_damage(shield.max_shield - 1.0)
	assert_eq(enemy.hp, hp_before, "das Schild fängt es ganz ab")
	enemy.take_damage(6.0)
	assert_almost_eq(enemy.hp, hp_before - 5.0, TOLERANCE, "der Rest trifft das Leben")
	assert_eq(shield.shield, 0.0)


func test_the_shield_does_not_regenerate_before_the_delay_and_regenerates_after_it() -> void:
	var enemy := _spawn(_elite_with("shielded"))
	var shield := enemy.get_affix_runtimes()[0] as ShieldRuntime
	enemy.take_damage(shield.max_shield)
	var world := Vector2(3000.0, 1688.0)
	var rng := DirectorFixture.seeded(1)

	enemy.advance_affixes(2900.0, Vector2.ZERO, world, rng)
	assert_eq(shield.shield, 0.0, "3 s Pause ohne Treffer sind noch nicht um")

	enemy.advance_affixes(200.0, Vector2.ZERO, world, rng)
	enemy.advance_affixes(1000.0, Vector2.ZERO, world, rng)
	# Pause bei 3000 ms vorbei: 100 ms + 1000 ms Regeneration mit 20 % pro Sekunde = 22 %.
	assert_almost_eq(shield.get_fraction(), 0.22, 0.001)


func test_a_hit_restarts_the_regeneration_pause() -> void:
	var enemy := _spawn(_elite_with("shielded"))
	var shield := enemy.get_affix_runtimes()[0] as ShieldRuntime
	var world := Vector2(3000.0, 1688.0)
	var rng := DirectorFixture.seeded(1)
	enemy.take_damage(shield.max_shield / 2.0)
	enemy.advance_affixes(3500.0, Vector2.ZERO, world, rng)
	var after_regen := shield.shield

	enemy.take_damage(1.0)
	enemy.advance_affixes(2000.0, Vector2.ZERO, world, rng)

	assert_almost_eq(
		shield.shield, after_regen - 1.0, TOLERANCE, "keine Regeneration nach dem Treffer"
	)


func test_the_shield_never_exceeds_its_maximum() -> void:
	var enemy := _spawn(_elite_with("shielded"))
	var shield := enemy.get_affix_runtimes()[0] as ShieldRuntime

	enemy.take_damage(1.0)
	enemy.advance_affixes(60000.0, Vector2.ZERO, Vector2(3000.0, 1688.0), DirectorFixture.seeded(1))

	assert_eq(shield.shield, shield.max_shield)


# Teilend


func test_a_splitting_elite_leaves_two_smaller_copies_with_40_percent_hp() -> void:
	var def := EnemyFixture.build_melee("skeleton_melee")
	def.hp = 100.0

	var splits := _elite_with("splitting").create_splits(Vector2(200.0, 200.0), def, true)

	assert_eq(splits.size(), 2)
	for split in splits:
		assert_eq(split.enemy_id, "skeleton_melee")
		assert_almost_eq(split.hp, 120.0, TOLERANCE)
		assert_almost_eq(split.size_scale, 0.9, TOLERANCE)
		assert_true(split.has_entered_world)
		assert_almost_eq(split.position.distance_to(Vector2(200.0, 200.0)), 30.0, TOLERANCE)
	assert_ne(splits[0].position, splits[1].position, "an verschiedenen Stellen")


func test_the_death_of_a_splitting_elite_reports_the_splits_and_a_normal_death_none() -> void:
	var horde := EnemyHorde.new()
	var rng := DirectorFixture.seeded(1)
	var config := DungeonConfigFixture.build_config()
	var player := CircleHitbox.create(Vector2(2000.0, 0.0), 24.0)
	var elite := horde.spawn(
		EnemyFixture.build_melee(), Vector2(100.0, 100.0), rng, _elite_with("splitting")
	)
	var normal := horde.spawn(EnemyFixture.build_melee(), Vector2(900.0, 900.0), rng)
	elite.hp = 0.0
	normal.hp = 0.0

	var deaths := horde.update(16.0, player, config, rng).deaths

	assert_eq(deaths.size(), 2)
	var split_counts: Array[int] = [deaths[0].splits.size(), deaths[1].splits.size()]
	split_counts.sort()
	assert_eq(split_counts, [0, 2] as Array[int])


func test_a_splitting_elite_is_bigger_than_other_elites() -> void:
	var base_size := _content.elite.multipliers.size_scale

	assert_almost_eq(_elite_with("splitting").size_scale, base_size * 1.4, TOLERANCE)
	assert_almost_eq(_elite_with("swift").size_scale, base_size, TOLERANCE)


func test_the_copies_inherit_the_ring_color_but_have_no_affixes() -> void:
	var elite := _elite_with("splitting")

	var splits := elite.create_splits(Vector2.ZERO, EnemyFixture.build_melee(), true)

	for split in splits:
		assert_eq(split.look.get_outline_color(), elite.get_outline_color())
		assert_eq(split.look.affixes.size(), 0)
		assert_eq(split.look.size_scale, split.size_scale)
		assert_eq(
			split.look.create_splits(Vector2.ZERO, EnemyFixture.build_melee(), true).size(), 0
		)


func test_a_split_copy_is_a_normal_enemy_that_cannot_split_again() -> void:
	var horde := EnemyHorde.new()
	var rng := DirectorFixture.seeded(1)
	var child := horde.spawn(EnemyFixture.build_melee(), Vector2.ZERO, rng)
	child.size_scale = 0.7
	child.hp = 4.0
	child.hp = 0.0

	var deaths := (
		horde
		. update(
			16.0,
			CircleHitbox.create(Vector2(2000.0, 0.0), 24.0),
			DungeonConfigFixture.build_config(),
			rng
		)
		. deaths
	)

	assert_null(child.elite)
	assert_eq(deaths[0].splits.size(), 0, "keine Kettenteilung")
	assert_almost_eq(
		child.get_hitbox_radius(),
		child.get_def().get_sprite().hitbox_radius_px * child.get_def().get_sprite().scale * 0.7,
		TOLERANCE
	)


# Teleportierend


func test_the_teleport_waits_warns_and_then_lands_near_the_player() -> void:
	var enemy := _spawn(_elite_with("teleporting"))
	var teleport := enemy.get_affix_runtimes()[0] as TeleportRuntime
	var player := Vector2(1500.0, 800.0)
	var world := Vector2(3000.0, 1688.0)
	var rng := DirectorFixture.seeded(3)
	var start := enemy.position

	enemy.advance_affixes(5900.0, player, world, rng)
	assert_false(teleport.is_telegraphing())
	assert_eq(enemy.position, start)

	enemy.advance_affixes(200.0, player, world, rng)
	assert_true(teleport.is_telegraphing(), "nach 6 s warnt er")
	assert_almost_eq(teleport.get_target().distance_to(player), 150.0, 0.01)
	assert_eq(enemy.position, start, "noch am alten Ort")

	enemy.advance_affixes(700.0, player, world, rng)
	assert_false(teleport.is_telegraphing())
	assert_almost_eq(enemy.position.distance_to(player), 150.0, 0.01, "gelandet")


func test_the_teleport_target_stays_inside_the_world() -> void:
	var enemy := _spawn(_elite_with("teleporting"))
	var teleport := enemy.get_affix_runtimes()[0] as TeleportRuntime
	var world := Vector2(3000.0, 1688.0)

	for seed_value in 30:
		enemy.advance_affixes(
			6001.0, Vector2(10.0, 10.0), world, DirectorFixture.seeded(seed_value)
		)
		assert_true(Rect2(Vector2.ZERO, world).has_point(teleport.get_target()))
		enemy.advance_affixes(700.0, Vector2(10.0, 10.0), world, DirectorFixture.seeded(seed_value))


func test_a_channeling_mage_does_not_teleport() -> void:
	var mage := _spawn(_elite_with("teleporting"), EnemyFixture.build_mage()) as MageDungeonEnemy
	var teleport := mage.get_affix_runtimes()[0] as TeleportRuntime
	mage.get_laser().advance(
		1600.0, mage.position, CircleHitbox.create(Vector2(900.0, 500.0), 24.0)
	)
	assert_true(mage.is_fixed(), "er zielt")

	mage.advance_affixes(
		7000.0, Vector2(900.0, 500.0), Vector2(3000.0, 1688.0), DirectorFixture.seeded(1)
	)

	assert_false(teleport.is_telegraphing())


func test_the_teleport_repeats() -> void:
	var enemy := _spawn(_elite_with("teleporting"))
	var teleport := enemy.get_affix_runtimes()[0] as TeleportRuntime
	var world := Vector2(3000.0, 1688.0)
	var rng := DirectorFixture.seeded(3)

	enemy.advance_affixes(6001.0, Vector2(1500.0, 800.0), world, rng)
	enemy.advance_affixes(700.0, Vector2(1500.0, 800.0), world, rng)
	enemy.advance_affixes(5900.0, Vector2(1500.0, 800.0), world, rng)
	assert_false(teleport.is_telegraphing())
	enemy.advance_affixes(200.0, Vector2(1500.0, 800.0), world, rng)

	assert_true(teleport.is_telegraphing(), "der nächste Sprung nach 6 s")


# Werte und Prüfungen


func test_the_real_affixes_have_the_values_of_the_prd_and_the_teleport_defaults() -> void:
	var shield := _content.get_affix("shielded").effect as ShieldEffect
	assert_eq(
		[shield.shield_percent_of_hp, shield.regen_delay_ms, shield.regen_percent_per_sec],
		[0.5, 3000.0, 0.2]
	)
	var split := _content.get_affix("splitting").effect as SplitEffect
	assert_eq([split.count, split.child_hp_multiplier, split.child_size_scale], [2, 1.2, 0.9])
	var teleport := _content.get_affix("teleporting").effect as TeleportEffect
	assert_eq(
		[teleport.interval_sec, teleport.telegraph_ms, teleport.landing_distance_px],
		[6.0, 600.0, 150.0]
	)
	var swift := _content.get_affix("swift").effect as StatMultiplierEffect
	assert_eq([swift.stat, swift.multiply], [StatMultiplierEffect.Stat.MOVE_SPEED, 1.4])


func test_the_effects_check_their_values() -> void:
	var shield := ShieldEffect.new()
	shield.shield_percent_of_hp = 0.0
	shield.bar_width_px = 0.0
	assert_string_contains(" ".join(shield.validate()), "shield_percent_of_hp")
	assert_string_contains(" ".join(shield.validate()), "bar_width_px")

	var split := SplitEffect.new()
	split.count = 0
	split.child_hp_multiplier = 0.0
	assert_string_contains(" ".join(split.validate()), "count")
	assert_string_contains(" ".join(split.validate()), "child_hp_multiplier")

	var teleport := TeleportEffect.new()
	teleport.interval_sec = 0.0
	teleport.marker_fill_alpha = 2.0
	assert_string_contains(" ".join(teleport.validate()), "interval_sec")
	assert_string_contains(" ".join(teleport.validate()), "marker_fill_alpha")

	var swift := StatMultiplierEffect.new()
	swift.multiply = 0.0
	assert_string_contains(" ".join(swift.validate()), "multiply")
