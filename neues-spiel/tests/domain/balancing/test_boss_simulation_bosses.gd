extends GutTest

# Neu (PRD Balancing-Simulation, Etappe 3): Auch `DeathknightState` und `SoulShepherdState` laufen
# headless, mit festem Seed reproduzierbar. Der Seelenhirte meldet seine Mechaniken an den Filter,
# ist in der Ernte immun und lenkt das Zielen auf Anker, dann Seelen und Schildträger.

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()
	_content.simulation = _content.simulation.duplicate() as SimulationAssumptionsConfig


func _fighter(attack_damage: float = 1.0) -> SimulatedFighter:
	var stats := CharacterStats.compute_final_stats([], {}, _content)
	stats.attack_damage.total = attack_damage
	return SimulatedFighter.create(stats)


func _target(target_id: int, kind: CombatTarget.Kind) -> CombatTarget:
	return CombatTarget.create(target_id, CircleHitbox.create(Vector2.ZERO, 10.0), kind)


func test_the_deathknight_fight_is_reproducible() -> void:
	# Seit PRD Boss2 (19.11.2026) greift er an und hat Schild 120 gegen 25 s Zauber: Die Figur
	# braucht genug Schaden und weicht hier allem aus.
	for kind: CombatMechanic.Kind in CombatMechanic.Kind.values():
		_content.simulation.set(CombatMechanic.Kind.keys()[kind].to_lower() + "_dodge_chance", 1.0)
	var first := BossSimulationRunner.run_boss("deathknight", 1, _fighter(6.0), _content, 3)
	var second := BossSimulationRunner.run_boss("deathknight", 1, _fighter(6.0), _content, 3)

	assert_true(first.is_victory)
	assert_eq(first.fight_time_s, second.fight_time_s)
	assert_eq(first.remaining_hp_fraction, second.remaining_hp_fraction)


func test_too_little_damage_dies_to_the_area_cast_of_the_deathknight() -> void:
	# Ohne genug Schaden bricht das Schild nicht rechtzeitig: Der Flächenzauber ist tödlich, und dem
	# Schadens-Check weicht niemand aus.
	for kind: CombatMechanic.Kind in CombatMechanic.Kind.values():
		_content.simulation.set(CombatMechanic.Kind.keys()[kind].to_lower() + "_dodge_chance", 1.0)

	var result := BossSimulationRunner.run_boss("deathknight", 1, _fighter(0.05), _content, 1)

	assert_false(result.is_victory)
	assert_false(result.is_timed_out)
	assert_eq(result.remaining_hp_fraction, 0.0)


func test_the_soul_shepherd_fight_is_reproducible_and_reports_his_mechanics() -> void:
	var first := BossSimulationRunner.run_boss("soul_shepherd", 1, _fighter(), _content, 5)
	var second := BossSimulationRunner.run_boss("soul_shepherd", 1, _fighter(), _content, 5)

	assert_false(first.is_victory)
	assert_eq(first.fight_time_s, second.fight_time_s)
	assert_eq(first.hits_taken, second.hits_taken)
	var reported := first.hits_taken.keys() + first.dodges.keys()
	assert_true(reported.has(CombatMechanic.Kind.BONE_SPEAR), "Speere")
	assert_true(reported.has(CombatMechanic.Kind.GRAVE_FIELD), "Grabfelder")


func test_the_soul_shepherd_never_heals_on_a_miss() -> void:
	var assumptions := _content.simulation
	var boss := BossSimulationRunner.create_boss(
		"soul_shepherd", BossTierModifiers.neutral(), _fighter(), _content
	)

	assert_false(boss.heals_on_player_miss())
	assert_eq(boss.get_targets()[0].kind, CombatTarget.Kind.BOSS)
	assert_eq(boss.get_hitbox().center, assumptions.arena_config.get_boss_start_position())


func test_the_aim_prefers_anchors_then_souls_and_bearers_then_the_boss() -> void:
	var targets: Array[CombatTarget] = [
		_target(0, CombatTarget.Kind.BOSS),
		_target(4, CombatTarget.Kind.ADD),
		_target(7, CombatTarget.Kind.ANCHOR),
	]

	assert_eq(_choose(targets).target_id, 7)
	assert_eq(_choose(targets.slice(0, 2)).target_id, 4)
	assert_eq(_choose(targets.slice(0, 1)).target_id, 0)
	assert_null(_choose([] as Array[CombatTarget]))


## Die Zielwahl des Seelenhirten mit diesen Zielen.
func _choose(targets: Array[CombatTarget]) -> CombatTarget:
	return FixedTargetsShepherd.with(targets).choose_aim_target()


## Ein Seelenhirte der Simulation mit festen Zielen (nur für die Zielwahl).
class FixedTargetsShepherd:
	extends SimulatedSoulShepherd
	var _fixed: Array[CombatTarget] = []

	static func with(targets: Array[CombatTarget]) -> FixedTargetsShepherd:
		var shepherd := FixedTargetsShepherd.new()
		shepherd._fixed = targets
		return shepherd

	func get_targets() -> Array[CombatTarget]:
		return _fixed


# Daniel (19.11.2026): „Die Figur soll sich bewegen.“ In der Seelenernte tritt sie von einem Anker
# zurück, der näher als ihre Stabspitze erscheint, und geht um den immunen Boss herum, wenn er die
# Linie zu einem Anker verdeckt. Mit 100 % Ausweichen verliert Endgear die Ernte deshalb nicht mehr
# (Seed 2: Anker direkt neben der Figur, Seed 8: Anker hinter dem Boss).
func test_with_perfect_dodging_the_endgear_wins_the_soul_harvest() -> void:
	for kind: CombatMechanic.Kind in CombatMechanic.Kind.values():
		_content.simulation.set(CombatMechanic.Kind.keys()[kind].to_lower() + "_dodge_chance", 1.0)
	var endgear := _content.balancing.get_reference_character("Endgear")
	var fighter := SimulatedFighter.from_figure(endgear, _content)

	for run_seed: int in [2, 8]:
		var result := BossSimulationRunner.run_boss("soul_shepherd", 1, fighter, _content, run_seed)
		assert_true(result.is_victory, "Seed %d" % run_seed)
