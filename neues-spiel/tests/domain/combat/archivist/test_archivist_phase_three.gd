extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 5.6 und 5.12): Phase 3 im Zustand des Archivars.

const GAMEPLAY: String = "res://src/config/archivist/archivist_gameplay_config.tres"
const VISUAL: String = "res://src/config/archivist/archivist_visual_config.tres"
const ARENA: Vector2 = Vector2(1824.0, 1008.0)

var player: CircleHitbox
var state: ArchivistState


func before_each() -> void:
	player = CircleHitbox.create(Vector2(912.0, 800.0), 18.0)
	state = ArchivistState.create(
		load(GAMEPLAY) as ArchivistGameplayConfig,
		load(VISUAL) as ArchivistVisualConfig,
		ARENA / 2.0,
		PlayerCombatProfile.create(1.0, 100.0, 1.0, 100.0)
	)
	state.rng.seed = 3
	state.jump_to(ArchivistSection.Section.DARKNESS)


func _lantern_targets() -> int:
	var count := 0
	for target in state.get_object_targets():
		if target.kind == CombatTarget.Kind.LANTERN:
			count += 1
	return count


func test_the_lanterns_are_only_there_in_phase_three() -> void:
	assert_eq(state.get_lights().get_count(), 6)
	assert_eq(state.get_lights().get_center(0), Vector2(216.0, 168.0))
	assert_eq(_lantern_targets(), 6)
	assert_true(state.light_lantern(2))
	assert_eq(_lantern_targets(), 5)
	for step in 200:
		state.advance(50.0, player, ARENA)
	assert_false(state.get_lights().is_burning(2), "nach 10 s aus")
	state.light_all_lanterns()
	assert_eq(_lantern_targets(), 0)
	state.jump_to(ArchivistSection.Section.DARKNESS)
	assert_eq(_lantern_targets(), 6, "nach dem Sprung sind alle aus")
	state.jump_to(ArchivistSection.Section.DECAY)
	assert_null(state.get_lights())
	assert_false(state.light_lantern(0))


func test_all_mechanics_come_and_the_big_ones_keep_five_seconds() -> void:
	for seed_value in 4:
		before_each()
		state.rng.seed = seed_value
		var windows: Array[Vector2] = []
		var open_since := [-1.0, -1.0]
		var has_mirror := false
		for step in 3000:
			state.advance(50.0, player, ARENA)
			has_mirror = has_mirror or state.get_mirror().is_active()
			var runes := state.get_runes()
			var sigil := state.get_sigil()
			var is_open := [
				runes != null and runes.get_step() == RuneSequence.Step.WAVES,
				sigil != null and sigil.get_step() == SigilMemory.Step.CRYSTALS,
			]
			for kind in 2:
				if is_open[kind] and open_since[kind] < 0.0:
					open_since[kind] = step * 0.05
				elif not is_open[kind] and open_since[kind] >= 0.0:
					windows.append(Vector2(open_since[kind], step * 0.05))
					open_since[kind] = -1.0
			if state.is_enraged():
				break
		assert_true(has_mirror)
		assert_gte(windows.size(), 4)
		windows.sort()
		for index in range(1, windows.size()):
			assert_gte(windows[index].x - windows[index - 1].y, 4.8)


func test_crystals_grow_away_from_the_lanterns() -> void:
	for seed_value in 10:
		state.rng.seed = seed_value
		state.start_sigil()
		while state.get_sigil().get_step() != SigilMemory.Step.CRYSTALS:
			state.advance(50.0, player, ARENA)
		for crystal in state.get_sigil().get_crystal_count():
			var center := state.get_sigil().get_crystal_center(crystal)
			for lantern in state.get_lights().get_count():
				assert_gte(center.distance_to(state.get_lights().get_center(lantern)), 130.0)
		state.jump_to(ArchivistSection.Section.DARKNESS)


func test_the_boss_can_be_defeated_and_the_enrage_still_kills() -> void:
	state.take_damage(1000.0)
	assert_true(state.is_defeated(), "keine Grenze mehr")
	before_each()
	state.jump_to(ArchivistSection.Section.ENRAGE_TEST)
	assert_not_null(state.get_lights())
	for step in 201:
		state.advance(50.0, player, ARENA)
	assert_eq(state.pull_mechanic_hits()[-1].kind, MechanicHit.Kind.LETHAL)
