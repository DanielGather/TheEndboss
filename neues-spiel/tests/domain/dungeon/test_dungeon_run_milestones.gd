extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 10.5, Etappe A7): Ein Lauf zählt seine
# Meilensteine: Kills an Geschockten und Eingefrorenen, kritische Treffer, seinen Start-Zauber und
# jede Option, die am Ende auf ihrer Maximalstufe steht, und die gewählten Wegmarken. Das Ergebnis
# trägt sie zur Buchung.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"


func _run() -> DungeonRun:
	var run := DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	run.start()
	return run


func _death(is_shocked: bool, is_frozen: bool) -> EnemyDeath:
	var death := EnemyDeath.create(Vector2.ZERO, null, [], false)
	death.was_shocked = is_shocked
	death.was_frozen = is_frozen
	return death


func test_the_run_counts_kills_at_shocked_and_frozen_enemies_and_crits() -> void:
	var run := _run()
	run.record_deaths(
		[_death(true, false), _death(true, true), _death(false, false)] as Array[EnemyDeath]
	)
	run.record_crit()
	run.record_crit()

	var milestones := run.build_result().milestones

	assert_eq([milestones.shocked_kills, milestones.frozen_kills], [2, 1])
	assert_eq(milestones.crit_hits, 2)


func test_the_run_counts_for_its_start_spell_and_its_maxed_options() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	var run := _run()
	var upgrades := run.get_leveling().get_upgrades()
	upgrades.configure(abilities.upgrades, abilities.get_ability_tags())
	var cloak := abilities.get_upgrade("flame_cloak")
	while not upgrades.is_maxed(cloak.id):
		upgrades.apply(cloak)
	upgrades.apply(abilities.get_upgrade("fire_wave"))

	var milestones := run.build_result().milestones

	assert_eq(milestones.start_spell_runs, {"fireball": 1} as Dictionary[String, int])
	assert_eq(milestones.maxed_option_runs, {"flame_cloak": 1} as Dictionary[String, int])


func test_the_run_counts_its_chosen_waypoint_options() -> void:
	var waypoints := load("res://src/config/dungeon/waypoint_config.tres") as WaypointConfig
	var run := _run()
	var leveling := run.get_leveling()
	leveling.choose_upgrade(waypoints.filler)

	var milestones := run.build_result().milestones

	assert_eq(milestones.waypoint_picks, {waypoints.filler.id: 1} as Dictionary[String, int])


func test_a_landed_crit_counts_through_the_hit_applier() -> void:
	var content := load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent
	var horde := EnemyHorde.new()
	var applier := DungeonHitApplier.create(
		horde, HitNumberDisplay.new(), LifestealBudget.new(), content
	)
	var run := _run()
	var rng := RandomNumberGenerator.new()
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = 100000.0
	var enemy := horde.spawn(enemy_def, Vector2(500.0, 500.0), rng)
	enemy.has_entered_world = true
	var hits: Array[AbilityHit] = [
		AbilityHit.create(str(enemy.id), 10.0, true),
		AbilityHit.create(str(enemy.id), 10.0, false),
		AbilityHit.create("missing", 10.0, true),
	]

	applier.apply(
		hits,
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		UnlockedAbilities.create(content.abilities, UpgradeLimits.new()),
		run
	)

	assert_eq(run.build_result().milestones.crit_hits, 1, "nur der gelandete Krit")
