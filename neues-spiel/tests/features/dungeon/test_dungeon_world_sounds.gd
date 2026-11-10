extends DungeonWorldTestCase

# Neu, ohne TS-Vorlage (PRD Sound-System 4): Die Töne im Ablauf der Dungeon-Welt: Das Level-up
# macht das Ambiente leiser und wieder lauter, eine gewählte Karte macht `UI_POP`, die Pause leiser;
# ein Treffer der Fähigkeiten an einem Gegner klingt als `ENEMY_HIT`.
# Config aus `DungeonConfigFixture`: EXP-Schwelle für Level 2 ist 10.


func before_each() -> void:
	super.before_each()
	AudioTestHelper.install_probe([SoundEvent.Id.UI_POP, SoundEvent.Id.ENEMY_HIT])


func after_each() -> void:
	AudioService.set_paused_ducking(false)
	AudioTestHelper.restore()


func test_a_level_up_ducks_the_ambience_and_the_choice_restores_it() -> void:
	without_waves()
	var world := build_world()

	world.gain_xp(10)
	assert_true(AudioService._is_ducked)

	world.choose_upgrade(world.get_offered_choices()[0].id)
	assert_false(AudioService._is_ducked)


func test_choosing_a_card_plays_a_pop() -> void:
	without_waves()
	var world := build_world()
	world.gain_xp(10)
	var overlay := world.get_node("%LevelUpOverlay") as LevelUpOverlay
	var first_card := overlay.get_cards()[0]

	first_card.chosen.emit(first_card.get_option_id())

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_POP), 1)


func test_pausing_the_run_ducks_the_ambience_and_resuming_restores_it() -> void:
	var world := build_world()

	world.pause()
	assert_true(AudioService._is_ducked)

	world.resume()
	assert_false(AudioService._is_ducked)


func test_a_hit_on_an_enemy_plays_the_enemy_hit_event() -> void:
	without_waves()
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", Vector2(800.0, 400.0))

	world._apply_hits([AbilityHit.create(str(enemy.id), 1.0)] as Array[AbilityHit])

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.ENEMY_HIT), 1)


func test_a_dead_enemy_plays_the_enemy_death_event() -> void:
	AudioTestHelper.install_probe([SoundEvent.Id.ENEMY_DEATH])
	without_waves()
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", Vector2(800.0, 400.0))
	enemy.has_entered_world = true
	world.get_horde().apply_damage(enemy.id, 100000.0)

	world.run_frame(FRAME_S)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.ENEMY_DEATH), 1)
