extends DungeonWorldTestCase

# Neu (PRD Berufungen und Passivbaum 5.2, Etappe 6): Mit Kaltem Blut tötet ein großer Treffer nicht
# sofort, sondern über die verteilten Takte; die Welt merkt den Tod im Bild, in dem er kommt, und
# das Leben in der Leiste sinkt mit den Takten. Zauberecho wirft denselben Wurf nach der Wartezeit
# noch einmal; Reine Lehre zählt über `GameState` die freien Plätze des Stabs im aktiven Raster.

const TREE_PATH: String = "res://src/config/meta/passive_tree.tres"
## Höchstens so viele Bilder bis zum Tod (die Verteilung dauert 4 s).
const MAX_FRAMES: int = 400


func _keystone(keystone_id: StringName) -> CharacterRules:
	var tree := load(TREE_PATH) as PassiveTreeConfig
	for keystone in tree.keystones:
		if keystone.id == keystone_id:
			return CharacterRules.create(keystone.bonus.rules)
	return CharacterRules.create_empty()


func test_cold_blood_kills_through_its_ticks_and_the_world_notices() -> void:
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	var world := build_world()
	var vitals := world.get_player_vitals()
	vitals._rules = _keystone(&"kaltes_blut")
	watch_signals(world)

	world._damage_player(vitals.max_hp * 10.0)
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING, "nicht sofort")
	var frames := 0
	while world.get_run().get_phase() == DungeonRun.Phase.RUNNING and frames < MAX_FRAMES:
		world.run_frame(0.05)
		frames += 1

	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.DYING)
	assert_gt(frames, 1, "über mehrere Bilder")
	assert_signal_emitted(world, "player_hp_changed")


func test_spell_echo_releases_the_same_cast_again_after_its_delay() -> void:
	without_waves()
	var world := build_world()
	var vitals := world.get_player_vitals()
	vitals._rules = _keystone(&"zauberecho")
	var caster := world._caster
	caster._vitals = vitals
	var stats := caster.compute_stats(world._ability_character_stats)
	var aim := TargetCandidate.create(
		"echo-ziel", world.get_player().position + Vector2(300.0, 0.0)
	)
	var shots := caster._view.get_shots()
	var hp_before := vitals.hp

	caster._release(stats, world.get_player().position, aim)
	var after_cast := shots.get_flights().size()
	caster._echoes.advance(vitals.get_rules().get_spell_echo().echo_delay_ms - 1.0)
	var before_echo := shots.get_flights().size()
	caster._echoes.advance(1.0)

	assert_gt(after_cast, 0)
	assert_eq(before_echo, after_cast, "noch nicht")
	assert_eq(shots.get_flights().size(), after_cast * 2, "das Echo")
	assert_eq(vitals.hp, hp_before, "das Echo kostet nichts")


func test_pure_doctrine_counts_the_free_slots_of_the_staff_in_the_active_grid() -> void:
	assert_eq(GameState.get_character_rules()._empty_support_slots, 0, "ohne Stab")
	var staff_def := game_content.get_item("novice_staff") as StaffItemDef
	var staff := GridItemEntry.create("staff-pure", "novice_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"pierce", 1)}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		"staff-pure": StaffRuneSet.create(&"fireball", supports)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)

	assert_eq(
		GameState.get_character_rules()._empty_support_slots, staff_def.support_slot_count - 1
	)
