extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitt 5.7): die Siegel im Zustand des Archivars (2:00 bis 2:40).

const GAMEPLAY: String = "res://src/config/archivist/archivist_gameplay_config.tres"
const VISUAL: String = "res://src/config/archivist/archivist_visual_config.tres"
const ARENA: Vector2 = Vector2(1824.0, 1008.0)
const START: Vector2 = Vector2(912.0, 504.0)

var player: CircleHitbox
var state: ArchivistState


func before_each() -> void:
	player = CircleHitbox.create(Vector2(60.0, 60.0), 18.0)
	state = ArchivistState.create(
		load(GAMEPLAY) as ArchivistGameplayConfig,
		load(VISUAL) as ArchivistVisualConfig,
		START,
		PlayerCombatProfile.create(1.0, 100.0, 1.0, 100.0)
	)
	state.rng.seed = 3
	state.jump_to(ArchivistSection.Section.SEALS)


func _run(seconds: float) -> void:
	for step in roundi(seconds * 20.0):
		state.advance(50.0, player, ARENA)


func _break_all() -> void:
	for hit in 32:
		state.hit_seal(state.get_seals().get_next_seal())


func test_the_seals_exist_only_in_their_phase() -> void:
	assert_eq(state.get_seals().get_count(), 4)
	assert_eq(state.get_seals().get_center(0), Vector2(6.5 * 48.0, 4.5 * 48.0))
	state.jump_to(ArchivistSection.Section.OPENING)
	assert_null(state.get_seals())
	assert_eq(state.hit_seal(0), SealOrder.HitResult.IGNORED)


func test_the_last_seal_starts_phase_two_at_once() -> void:
	_run(10.0)
	_break_all()
	_run(0.05)
	assert_eq(state.get_phase(), ArchivistPhase.Phase.DECAY)
	assert_null(state.get_seals())
	assert_almost_eq(state.get_fight_ms(), 130050.0, 0.1, "die Kampfzeit läuft einfach weiter")
	assert_almost_eq(state.get_phase_remaining_ms(), 120000.0, 0.1)
	assert_eq(state.pull_mechanic_hits().size(), 0)


func test_the_time_limit_kills() -> void:
	_run(39.9)
	assert_eq(state.pull_mechanic_hits().size(), 0)
	_run(0.2)
	var hits := state.pull_mechanic_hits()
	assert_eq(hits.size(), 1)
	assert_eq(hits[0].kind, MechanicHit.Kind.LETHAL)
	assert_eq(state.get_phase(), ArchivistPhase.Phase.DECAY)


func test_a_wrong_seal_costs_thirty_percent() -> void:
	_run(4.0)
	state.hit_seal((state.get_seals().get_next_seal() + 1) % 4)
	var hit := state.pull_mechanic_hits()[0]
	assert_eq(hit.mechanic, CombatMechanic.Kind.SEAL_BACKLASH)
	assert_almost_eq(hit.percent_of_max_hp, 0.3, 0.0001)
	assert_false(hit.ignores_invulnerability)


func test_there_is_no_healing_between_the_phases() -> void:
	assert_eq(state.get_player_healing_multiplier(), 0.0)
	state.jump_to(ArchivistSection.Section.DECAY)
	assert_eq(state.get_player_healing_multiplier(), 1.0)


func test_he_floats_to_the_middle_and_holds_the_book_up() -> void:
	state.jump_to(ArchivistSection.Section.OPENING)
	_run(10.0)
	assert_ne(state.get_position(), START)
	_run(110.2)
	assert_eq(state.get_phase(), ArchivistPhase.Phase.SEALS)
	assert_eq(state.get_animation().held_state, ArchivistAnimation.State.ATTACK02)
	_run(1.5)
	assert_eq(state.get_animation().held_state, ArchivistAnimation.State.CHANNEL)
	_run(8.0)
	assert_almost_eq(state.get_position().distance_to(START), 0.0, 2.0)
	assert_eq(state.get_animation().held_state, ArchivistAnimation.State.IDLE)


func test_the_simulated_figure_breaks_the_seals_in_order() -> void:
	var boss := SimulatedArchivist.create(
		load(GAMEPLAY) as ArchivistGameplayConfig,
		load(VISUAL) as ArchivistVisualConfig,
		START,
		PlayerCombatProfile.create(1.0, 100.0, 1.0, 100.0),
		BossTierModifiers.new()
	)
	assert_eq(boss.choose_aim_target().kind, CombatTarget.Kind.BOSS)
	boss._state.jump_to(ArchivistSection.Section.SEALS)
	boss._state.advance(3600.0, player, ARENA)
	for hit in 32:
		var aimed := boss.choose_aim_target()
		assert_eq(aimed.kind, CombatTarget.Kind.SEAL)
		assert_false(boss.deflects_hit(aimed.target_id))
		boss.take_damage_on(aimed.target_id, 1.0)
	assert_true(boss._state.get_seals().is_done())
