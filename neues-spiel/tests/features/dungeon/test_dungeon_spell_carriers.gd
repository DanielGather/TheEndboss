extends DungeonWorldTestCase

# Neu (PRD Karten, Builds und Entwicklungen 9.4, Etappe A4): Die Träger der Entwicklungen in der
# echten Welt, über den `DungeonSpellcaster`: Feuerkranz wirft mit jedem Wurf mit, die Leiterbahn
# springt aus einem Getroffenen, der stirbt, auf einen Gegner, den die Kette selbst nicht erreicht.

const STAFF: String = "staff-carriers"
const MAX_FRAMES: int = 240


func before_each() -> void:
	super.before_each()
	without_waves()


## Startet mit diesem Start-Zauber (Fertigkeits-Rune im Stab) ohne Stützrunen.
func _start_with(main: StringName) -> void:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var no_supports: Dictionary[int, SocketedRune] = {}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(main, no_supports)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


func _choose(world: DungeonWorld, option_id: String) -> void:
	var option := world._content.abilities.get_upgrade(option_id)
	world.get_run().get_leveling().get_upgrades().apply(option)


func test_the_fire_ring_throws_with_every_own_throw() -> void:
	var world := build_world()
	_choose(world, "fireball_fire_ring")
	spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(300.0, 0.0))
	var most_carriers := 0

	for _frame in MAX_FRAMES:
		world.run_frame(FRAME_S)
		var carriers := world._fireball.get_shots().get_flights().filter(
			func(flight: FireballFlight) -> bool: return flight.is_carrier
		)
		most_carriers = maxi(most_carriers, carriers.size())

	assert_eq(most_carriers, 2, "zwei Glutkugeln werfen je einen Feuerball")


func test_the_conductor_strikes_from_a_dying_target_to_one_the_chain_cannot_reach() -> void:
	_start_with(AbilityHit.SOURCE_CHAIN_LIGHTNING)
	var world := build_world()
	_choose(world, "chain_conductor")
	var player := world.get_player().position
	var victim := spawn_enemy(world, "skeleton_melee", player + Vector2(150.0, 0.0))
	victim.hp = 0.01
	var jump_radius := world._content.abilities.chain_lightning.jump_radius_px
	var beyond := spawn_enemy(
		world, "skeleton_melee", victim.position + Vector2(jump_radius + 60.0, 0.0)
	)
	var full_hp := beyond.hp
	var frame := 0
	while frame < MAX_FRAMES and not victim.is_dying():
		world.run_frame(FRAME_S)
		frame += 1
	assert_true(victim.is_dying(), "die Kette trifft und tötet das erste Ziel")
	assert_eq(beyond.hp, full_hp, "die Kette selbst springt nicht so weit")

	# Wenige Bilder nach dem Tod, lange vor dem nächsten eigenen Wurf.
	play_frames(world, 5)

	assert_lt(beyond.hp, full_hp)
