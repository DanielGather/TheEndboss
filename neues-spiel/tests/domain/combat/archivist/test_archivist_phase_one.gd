extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 5.1 bis 5.3 und 15): Runenfolge und Spiegelschild im Zustand
# des Archivars. Runenfolge in Phase 1 bei 0:30 und 1:30, Schild bei 0:20 und alle 35 s.

const GAMEPLAY: String = "res://src/config/archivist/archivist_gameplay_config.tres"
const VISUAL: String = "res://src/config/archivist/archivist_visual_config.tres"
const ARENA: Vector2 = Vector2(1824.0, 1008.0)
const START: Vector2 = Vector2(912.0, 504.0)

var player: CircleHitbox
var state: ArchivistState


class DodgeAll:
	extends PlayerHitFilter

	func filter(_mechanic: CombatMechanic.Kind, _damage: float) -> float:
		return 0.0


func before_each() -> void:
	player = CircleHitbox.create(Vector2(100.0, 100.0), 18.0)
	state = ArchivistState.create(
		load(GAMEPLAY) as ArchivistGameplayConfig,
		load(VISUAL) as ArchivistVisualConfig,
		START,
		PlayerCombatProfile.create(1.0, 100.0, 1.0, 100.0)
	)
	state.rng.seed = 3


func _run(seconds: float) -> void:
	for step in roundi(seconds * 20.0):
		state.advance(50.0, player, ARENA)


func test_the_mechanics_come_at_their_times() -> void:
	_run(19.9)
	assert_eq(state.get_mirror().get_step(), MirrorShield.Step.OFF)
	_run(0.2)
	assert_eq(state.get_mirror().get_step(), MirrorShield.Step.ANNOUNCE)
	_run(1.0)
	assert_true(state.get_mirror().is_active())
	_run(4.0)
	assert_eq(state.get_mirror().get_step(), MirrorShield.Step.OFF)
	_run(4.8)
	assert_null(state.get_runes())
	_run(0.2)
	assert_not_null(state.get_runes())
	_run(60.0)
	assert_not_null(state.get_runes(), "wieder bei 1:30")
	assert_true(state.get_rune_timer().is_spent(), "zweimal in Phase 1")


func test_the_mirror_throws_every_fireball_back() -> void:
	state.start_mirror()
	state.reflect_fireball()
	assert_eq(state.pull_mechanic_hits().size(), 0, "die Ansage wirft noch nichts zurück")
	_run(1.1)
	var hp := state.get_hp()
	state.take_damage(50.0)
	state.reflect_fireball()
	state.reflect_fireball()

	assert_eq(state.get_hp(), hp)
	var hits := state.pull_mechanic_hits()
	assert_eq(hits.size(), 2)
	assert_eq(hits[0].mechanic, CombatMechanic.Kind.MIRROR_REFLECT)
	assert_almost_eq(hits[0].percent_of_max_hp, 0.1, 0.0001)
	assert_true(hits[0].ignores_invulnerability)
	assert_eq(state.consume_reflections(), 2)


func test_a_wave_is_lethal_and_can_be_dodged() -> void:
	state.start_runes()
	_run(10.2)
	var hit := state.pull_mechanic_hits()[0]
	assert_eq(hit.kind, MechanicHit.Kind.LETHAL)
	assert_eq(hit.mechanic, CombatMechanic.Kind.RUNE_WAVE)

	state.hit_filter = DodgeAll.new()
	state.start_runes()
	_run(10.2)
	assert_eq(state.pull_mechanic_hits().size(), 0)


func test_the_boss_leaves_the_grid_before_the_fields_light_up() -> void:
	for section: ArchivistSection.Section in [
		ArchivistSection.Section.OPENING, ArchivistSection.Section.DECAY
	]:
		state.jump_to(section)
		state.start_runes()
		_run(2.1)
		assert_true(state.is_showing_runes())
		assert_eq(state.get_animation().held_state, ArchivistAnimation.State.RUNE_HOLD)
		var hitbox := state.get_hitbox()
		var grid := state.get_runes().get_grid().grow(hitbox.radius)
		assert_false(grid.has_point(hitbox.center), "neben dem Raster")


func test_the_boss_waits_beside_the_grid_and_glides_back() -> void:
	player.center = Vector2(912.0, 504.0)
	state.hit_filter = DodgeAll.new()
	state.start_runes()
	_run(4.0)
	var beside := state.get_position()
	_run(1.0)
	assert_almost_eq(state.get_position().distance_to(beside), 0.0, 2.0)
	while state.get_runes() != null:
		state.advance(50.0, player, ARENA)
	var previous := state.get_position()
	for step in 100:
		state.advance(50.0, player, ARENA)
		assert_lt(state.get_position().distance_to(previous), 15.0, "er springt nicht")
		previous = state.get_position()
	assert_lt(absf(previous.x - 912.0), 305.0, "wieder in seinem Bereich")


func test_his_touch_is_harmless_during_a_rune_sequence() -> void:
	assert_true(state.has_contact_damage())
	state.start_runes()
	assert_false(state.has_contact_damage())


func test_no_new_bolts_during_the_waves_of_phase_one() -> void:
	state.start_runes()
	_run(6.95)
	var remaining := state.get_ms_until_next_bolt()
	_run(3.5)
	assert_eq(state.get_bolts()[ArchivistPhase.Phase.OPENING].get_orbs().size(), 0)
	assert_lte(state.get_ms_until_next_bolt(), remaining)


func test_a_phase_change_or_jump_ends_everything() -> void:
	state.start_runes()
	state.start_mirror()
	state.jump_to(ArchivistSection.Section.SEALS)
	assert_null(state.get_runes())
	assert_eq(state.get_mirror().get_step(), MirrorShield.Step.OFF)
	state.start_runes()
	state.start_mirror()
	assert_null(state.get_runes(), "nicht in einer Zwischenphase")
	assert_eq(state.get_mirror().get_step(), MirrorShield.Step.OFF)

	state.jump_to(ArchivistSection.Section.DECAY)
	assert_almost_eq(state.get_rune_timer().get_remaining_ms(), 15000.0, 0.1)
	assert_almost_eq(state.get_mirror_timer().get_remaining_ms(), 20000.0, 0.1)


func test_the_shield_shows_its_clips() -> void:
	state.start_mirror()
	_run(0.1)
	assert_eq(state.get_animation().held_state, ArchivistAnimation.State.SHIELD_UP)
	_run(1.1)
	assert_eq(state.get_animation().held_state, ArchivistAnimation.State.SHIELD_LOOP)
	_run(4.1)
	assert_eq(state.get_animation().held_state, ArchivistAnimation.State.IDLE)


func test_phase_one_ends_once_the_floor_is_reached_and_the_runes_are_over() -> void:
	_run(1.0)
	state.take_damage(1000.0)
	_run(28.0)
	assert_eq(state.get_phase(), ArchivistPhase.Phase.OPENING, "noch keine Runenfolge")
	_run(2.0)
	assert_not_null(state.get_runes())
	while state.get_runes() != null:
		_run(0.05)
	_run(0.1)
	assert_eq(state.get_phase(), ArchivistPhase.Phase.SEALS)
	assert_lt(state.get_fight_ms(), 60000.0)
