extends DungeonWorldTestCase

# Neu (PRD Fähigkeiten-Upgrades 10.3 und 17.19/20): Geisterbrand in der Welt. Ein Schadenstreffer
# des Magier-Strahls löst es aus; HUD (Kreis, Stärke, Rand der Lebensleiste), Farbton der Figur und
# ein Hinweis beim ersten Treffer zeigen es; Regeneration und Lebensraub heilen nur zur Hälfte.

var _ghostfire: HealingReductionDef


func before_each() -> void:
	super.before_each()
	without_waves()
	_ghostfire = load("res://src/config/dungeon/geisterbrand.tres") as HealingReductionDef


func _hud_indicator(world: DungeonWorld) -> DebuffIndicator:
	return world.get_node("%Hud").get_node("%DebuffIndicator") as DebuffIndicator


func test_a_beam_hit_of_the_magician_afflicts_ghostfire() -> void:
	var mage_def := game_content.dungeon.get_enemy("cultist_mage") as MageEnemyDef
	var player_hitbox := CircleHitbox.create(Vector2(500.0, 0.0), 10.0)
	var mage := mage_def.spawn_enemy(1, Vector2.ZERO, 0.0)
	mage.has_entered_world = true
	var debuff: HealingReductionDef = null
	for frame in 400:
		var attack := mage.attack(16.0, player_hitbox)
		if attack.debuff != null:
			debuff = attack.debuff
			assert_gt(attack.damage, 0.0, "nur mit einem Schadenstreffer")
			break

	assert_eq(debuff, mage_def.on_hit_debuff)


func test_an_attack_without_damage_does_not_afflict_anything() -> void:
	var skeleton := game_content.dungeon.get_enemy("skeleton_melee")
	var enemy := skeleton.spawn_enemy(1, Vector2.ZERO, 0.0)

	var attack := enemy.attack(16.0, CircleHitbox.create(Vector2(5000.0, 0.0), 10.0))

	assert_null(attack.debuff)


func test_the_world_shows_the_debuff_in_the_hud_on_the_figure_and_on_the_life_bar() -> void:
	var world := build_world()

	world._afflict(_ghostfire)

	var indicator := _hud_indicator(world)
	assert_true(indicator.visible)
	assert_eq(indicator.get_reduction_text(), "−50 %")
	assert_eq(indicator.get_remaining_fraction(), 1.0)
	assert_eq(world.get_player().get_figure_tint(), _ghostfire.tint_color)


func test_the_indicator_runs_down_and_everything_clears_when_it_ends() -> void:
	var world := build_world()
	world._afflict(_ghostfire)

	for second in 6:
		world.run_frame(1.0)

	assert_false(_hud_indicator(world).visible)
	assert_eq(world.get_player().get_figure_tint(), Color.WHITE)
	assert_false(world.get_player_vitals().debuffs.has_active())


func test_only_the_first_hit_shows_a_hint_over_the_figure() -> void:
	var world := build_world()
	var numbers := world.get_node("World/DamageNumbers")

	world._afflict(_ghostfire)
	var after_first := numbers.get_child_count()
	world._afflict(_ghostfire)

	assert_eq(numbers.get_child_count(), after_first, "kein zweiter Hinweis")
	assert_gt(after_first, 0)


func test_regeneration_heals_half_while_ghostfire_is_active() -> void:
	var world := build_world()
	var vitals := world.get_player_vitals()
	vitals.hp = vitals.max_hp * 0.5
	var hp_before := vitals.hp
	vitals.regenerate(10.0, 1000.0, true)
	var plain_heal := vitals.hp - hp_before

	vitals.hp = hp_before
	world._afflict(_ghostfire)
	vitals.regenerate(10.0, 1000.0, true)

	assert_almost_eq(vitals.hp - hp_before, plain_heal * 0.5, 0.0001)


func test_the_lifesteal_budget_is_only_reduced_by_the_actual_heal() -> void:
	var world := build_world()
	world.run_frame(FRAME_S)
	var vitals := world.get_player_vitals()
	vitals.hp = vitals.max_hp * 0.5
	world._ability_character_stats.lifesteal = 0.5
	var enemy := spawn_enemy(world, "skeleton_melee", Vector2(1650.0, 844.0))
	enemy.hp = 1000000.0
	world._afflict(_ghostfire)
	var budget_before := world._lifesteal_budget.get_budget()

	world._apply_hits([AbilityHit.create(str(enemy.id), 10.0)] as Array[AbilityHit])

	var healed := vitals.hp - vitals.max_hp * 0.5
	assert_almost_eq(healed, budget_before * 0.5, 0.0001, "das Budget begrenzt, dann halbiert")
	assert_almost_eq(
		budget_before - world._lifesteal_budget.get_budget(),
		healed,
		0.0001,
		"nur die tatsächliche Heilung"
	)


func test_the_phoenix_revival_ends_ghostfire() -> void:
	var world := build_world()
	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
	world.choose_upgrade("phoenix_ash")
	world._afflict(_ghostfire)

	world._damage_player(world.get_player_vitals().max_hp * 10.0)

	assert_false(world.get_player_vitals().debuffs.has_active())
	assert_false(_hud_indicator(world).visible)


func test_a_reduced_heal_number_is_shown_in_the_muted_color() -> void:
	var config := DamageNumberConfig.new()

	assert_ne(
		config.get_style(DamageNumberKind.Kind.HEAL_REDUCED).color,
		config.get_style(DamageNumberKind.Kind.HEAL).color
	)
