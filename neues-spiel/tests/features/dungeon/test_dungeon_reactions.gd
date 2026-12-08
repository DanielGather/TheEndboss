extends DungeonWorldTestCase

# Neu (PRD Karten, Builds und Entwicklungen 8.2 und 8.3, Etappe A6): In der echten Welt schocken
# die Feuerbälle mit Glühendem Draht zusätzlich, und mit Plasma fängt Feuer, wer einen brennenden
# Geschockten berührt.

const STAFF: String = "staff-reactions"
const FRAMES: int = 120


func before_each() -> void:
	super.before_each()
	without_waves()


func _start_with_chain_lightning() -> void:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var no_supports: Dictionary[int, SocketedRune] = {}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(AbilityHit.SOURCE_CHAIN_LIGHTNING, no_supports)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


func _choose(world: DungeonWorld, option_id: String) -> void:
	world._apply_chosen_option(world._content.abilities.get_upgrade(option_id))


func _tough_enemy(world: DungeonWorld, offset: Vector2) -> DungeonEnemy:
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + offset)
	enemy.hp = 1000000.0
	return enemy


func test_glowing_wire_lets_the_fireball_shock_too() -> void:
	var world := build_world()
	_choose(world, "glowing_wire")
	var enemy := _tough_enemy(world, Vector2(200.0, 0.0))

	play_frames(world, FRAMES)

	assert_true(enemy.conditions.burn.is_burning())
	assert_true(enemy.conditions.shock.is_shocked())


func test_without_glowing_wire_the_fireball_does_not_shock() -> void:
	var world := build_world()
	var enemy := _tough_enemy(world, Vector2(200.0, 0.0))

	play_frames(world, FRAMES)

	assert_false(enemy.conditions.shock.is_shocked())


## Zwei Gegner Seite an Seite; der erste brennt und ist geschockt. Der Kettenblitz schockt beide,
## brennt aber nicht.
func _burning_pair(world: DungeonWorld) -> Array[DungeonEnemy]:
	var carrier := _tough_enemy(world, Vector2(250.0, 0.0))
	var neighbour := _tough_enemy(world, Vector2(250.0, 30.0))
	var rules := world._content.status_effects
	var burn := StatusParams.for_element(rules, Element.Kind.FIRE, 0.0)
	carrier.conditions.apply(burn, 50.0, &"", carrier.get_def().hp, false)
	var shock := StatusParams.for_element(rules, Element.Kind.LIGHTNING, 0.0)
	carrier.conditions.apply(shock, 0.0, &"", carrier.get_def().hp, false)
	return [carrier, neighbour] as Array[DungeonEnemy]


func test_plasma_sets_whoever_touches_a_burning_shocked_enemy_on_fire() -> void:
	_start_with_chain_lightning()
	var world := build_world()
	_choose(world, "plasma")
	var pair := _burning_pair(world)

	play_frames(world, 30)

	assert_true(pair[1].conditions.burn.is_burning())


func test_without_plasma_the_neighbour_does_not_catch_fire() -> void:
	_start_with_chain_lightning()
	var world := build_world()
	var pair := _burning_pair(world)

	play_frames(world, 30)

	assert_true(pair[0].conditions.burn.is_burning())
	assert_false(pair[1].conditions.burn.is_burning())
