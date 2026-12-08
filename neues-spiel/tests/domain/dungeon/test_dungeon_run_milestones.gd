extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 10.5, Etappe A7): Ein Lauf zählt seine
# Meilensteine: Kills an Geschockten und Eingefrorenen, kritische Treffer, seinen Start-Zauber und
# jede Option, die am Ende auf ihrer Maximalstufe steht. Das Ergebnis trägt sie zur Buchung.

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
