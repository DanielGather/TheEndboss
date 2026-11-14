extends MainTestCase

# Neu (PRD Account-Meilensteine 6.2): „Zu den Meilensteinen“ am Ende eines Kampfs schließt die
# Vollbild-Szene und zeigt das Profil auf dem Reiter „Meilensteine“.


func _open_arena(main: MainScreen) -> BossArena:
	for button in nav_buttons(main):
		if button.text == "Boss":
			button.pressed.emit()
	boss_fight_button(main).pressed.emit()
	return main.find_children("*", "BossArena", true, false)[0] as BossArena


func test_a_wish_for_the_milestones_closes_the_arena_and_shows_the_milestones_tab() -> void:
	var main := build_main()
	var arena := _open_arena(main)

	arena.milestones_requested.emit()

	assert_true((main.get_node("%GameLayout") as Control).visible)
	assert_false(arena.is_inside_tree())
	var profiles := panels(main).filter(func(panel: Node) -> bool: return panel is ProfileScreen)
	var profile := profiles[0] as ProfileScreen
	assert_true(profile.visible)
	assert_eq(profile.get_tab(), ProfileScreen.Tab.MILESTONES)
	assert_eq(visible_panel_count(main), 1)
