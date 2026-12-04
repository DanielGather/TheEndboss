extends DungeonWorldTestCase

# Neu (PRD Berufungen und Passivbaum 5.2, Etappe 6): Mit Kaltem Blut tötet ein großer Treffer nicht
# sofort, sondern über die verteilten Takte; die Welt merkt den Tod im Bild, in dem er kommt, und
# das Leben in der Leiste sinkt mit den Takten.

const TREE_PATH: String = "res://src/config/meta/passive_tree.tres"
## Höchstens so viele Bilder bis zum Tod (die Verteilung dauert 4 s).
const MAX_FRAMES: int = 400


func _cold_blood() -> CharacterRules:
	var tree := load(TREE_PATH) as PassiveTreeConfig
	for keystone in tree.keystones:
		if keystone.id == &"kaltes_blut":
			return CharacterRules.create(keystone.bonus.rules)
	return CharacterRules.create_empty()


func test_cold_blood_kills_through_its_ticks_and_the_world_notices() -> void:
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	var world := build_world()
	var vitals := world.get_player_vitals()
	vitals._rules = _cold_blood()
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
