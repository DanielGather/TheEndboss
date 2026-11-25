extends MainTestCase

# Neu, ohne TS-Vorlage (PRD Sound-System 4): Öffnet die Hauptszene eine Vollbild-Szene (die Arena
# eines Boss), spielt deren Ambiente; schließt sie, kommt das des Panels zurück. Die Boss-Arena
# nennt je Boss ihr Ambiente (Warlock, Deathknight); Dungeon: test_dungeon_world_ambience.gd.


func after_each() -> void:
	AudioTestHelper.restore()


func _open_arena(main: MainScreen, boss_index: int) -> BossArena:
	for button in nav_buttons(main):
		if button.text == "Boss":
			button.pressed.emit()
	boss_fight_button(main, boss_index).pressed.emit()
	return main.find_children("*", "BossArena", true, false)[0] as BossArena


func test_the_warlock_arena_plays_the_warlock_ambience() -> void:
	AudioTestHelper.install_probe([])
	var main := build_main()

	_open_arena(main, 0)

	assert_eq(AudioService.get_current_ambience_scene(), AmbienceScene.Id.BOSS_WARLOCK)


func test_the_deathknight_arena_plays_the_deathknight_ambience() -> void:
	AudioTestHelper.install_probe([])
	var main := build_main()

	_open_arena(main, 1)

	assert_eq(AudioService.get_current_ambience_scene(), AmbienceScene.Id.BOSS_DEATHKNIGHT)


func test_the_archivist_arena_plays_the_archivist_ambience() -> void:
	AudioTestHelper.install_probe([])
	var main := build_main()

	_open_arena(main, 3)

	assert_eq(AudioService.get_current_ambience_scene(), AmbienceScene.Id.BOSS_ARCHIVIST)


func test_closing_the_arena_brings_back_the_ambience_of_the_panel() -> void:
	AudioTestHelper.install_probe([])
	var main := build_main()
	var arena := _open_arena(main, 0)

	arena.exit_requested.emit()

	assert_eq(AudioService.get_current_ambience_scene(), AmbienceScene.Id.WORKSHOP)
