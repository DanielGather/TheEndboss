extends UiStateTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 7.6, Etappe 7): die Bedienung des neuen Passivbaums. Suche
# (Treffer leuchten, daneben ihre Zahl), Weg-Vorschau beim Überfahren, ein Klick vergibt den Weg,
# Wert-Vorschau im Infokasten, Sektoren zur Orientierung, Knöpfe für den Zoom, und die Ansicht
# zeichnet nur, was im Fenster liegt.

const PageScene = preload("res://src/features/passive_tree/passive_tree_page.tscn")


func _with_kills(kills: int, nodes: PackedStringArray = PackedStringArray()) -> SaveData:
	return SaveData.create_new(game_content).with_meta_progression(
		MetaProgressionState.create(kills).with_passive_nodes(nodes)
	)


func _open_page() -> PassiveTreePage:
	var page := add_child_autofree(PageScene.instantiate()) as PassiveTreePage
	page.size = Vector2(1200, 800)
	page.get_view().size = Vector2(1000, 600)
	page.get_view().reset_view()
	return page


func _screen_of(view: PassiveTreeView, node_id: String) -> Vector2:
	return view.world_to_screen(GameState.get_passive_tree().find_node(node_id).position)


func _hover(view: PassiveTreeView, at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	view._gui_input(motion)


func _click(view: PassiveTreeView, at: Vector2) -> void:
	for is_pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = is_pressed
		click.position = at
		view._gui_input(click)


func _text(page: PassiveTreePage, node_name: String) -> String:
	return (page.get_node("%" + node_name) as Label).text


# Suche


func test_the_search_lights_up_the_hits_and_shows_their_number() -> void:
	start_game_with(_with_kills(0))
	var page := _open_page()

	page.search("Glaskanone")

	assert_eq(page.get_view().get_search_hits(), PackedStringArray(["keystone:glaskanone"]))
	assert_eq(_text(page, "PassiveSearchHitsLabel"), "1 Treffer")


func test_the_search_reads_what_a_node_gives() -> void:
	start_game_with(_with_kills(0))
	var page := _open_page()

	page.search("% Bewegungstempo")

	# Sammler (seit PRD Karten 4.8 Lauftempo statt Aufsammelradius): drei kleine Knoten (jeder
	# zweite von sechs) und der große Knoten.
	assert_eq(page.get_view().get_search_hits().size(), 4)
	assert_eq(_text(page, "PassiveSearchHitsLabel"), "4 Treffer")


func test_a_search_without_hits_says_so_and_an_empty_one_says_nothing() -> void:
	start_game_with(_with_kills(0))
	var page := _open_page()

	page.search("xyzxyz")
	var no_hits := _text(page, "PassiveSearchHitsLabel")
	page.search("")

	assert_eq(no_hits, page.ui_config.search_no_hits_text)
	assert_eq(_text(page, "PassiveSearchHitsLabel"), "")
	assert_eq(page.get_view().get_search_hits().size(), 0)


func test_typing_into_the_search_field_searches() -> void:
	start_game_with(_with_kills(0))
	var page := _open_page()
	var field := page.get_node("%PassiveSearchField") as LineEdit

	field.text = "Bollwerk"
	field.text_changed.emit("Bollwerk")

	assert_eq(page.get_view().get_search_hits(), PackedStringArray(["keystone:bollwerk"]))
	assert_eq(field.placeholder_text, page.ui_config.search_placeholder_text)


func test_the_search_field_is_reachable_with_an_action() -> void:
	start_game_with(_with_kills(0))
	var page := _open_page()
	var field := page.get_node("%PassiveSearchField") as LineEdit

	assert_true(InputMap.has_action(&"passive_search"))
	page.focus_search()

	assert_true(field.has_focus())


# Weg-Vorschau und Vergeben entlang des Wegs


func test_hovering_a_far_node_previews_the_way_and_its_points() -> void:
	start_game_with(_with_kills(100000))
	var view := _open_page().get_view()
	var target := _screen_of(view, "glut:notable")

	_hover(view, target)

	assert_eq(view.get_path_preview().size(), 8)
	assert_eq(view.get_path_preview()[-1], "glut:notable")
	assert_string_contains(view._get_tooltip(target), "Weg dorthin: 8 Punkte")


func test_the_preview_says_when_the_points_do_not_suffice() -> void:
	# 20 Kills: ein Punkt.
	start_game_with(_with_kills(20))
	var view := _open_page().get_view()
	var target := _screen_of(view, "glut:notable")

	_hover(view, target)

	assert_string_contains(view._get_tooltip(target), "Weg dorthin: 8 Punkte (frei: 1)")


func test_an_allocated_node_has_no_way_preview() -> void:
	start_game_with(_with_kills(100000, PackedStringArray(["way:start:glut:0"])))
	var view := _open_page().get_view()

	_hover(view, _screen_of(view, "way:start:glut:0"))

	assert_eq(view.get_path_preview().size(), 0)


func test_a_click_on_a_far_node_allocates_the_whole_way() -> void:
	start_game_with(_with_kills(100000))
	var page := _open_page()
	var view := page.get_view()

	_click(view, _screen_of(view, "glut:notable"))

	assert_eq(GameState.get_allocated_passive_nodes().size(), 8)
	assert_eq(GameState.get_allocated_passive_nodes()[-1], "glut:notable")
	assert_eq(view.get_flash_node_ids().size(), 8, "jeder neue Knoten leuchtet auf")


func test_a_click_without_enough_points_allocates_nothing_and_says_why() -> void:
	start_game_with(_with_kills(20))
	var page := _open_page()
	var view := page.get_view()

	_click(view, _screen_of(view, "glut:notable"))

	assert_eq(GameState.get_allocated_passive_nodes().size(), 0)
	assert_eq(_text(page, "PassiveMessageLabel"), "Der Weg dorthin braucht 8 Punkte, frei ist 1.")


# Wert-Vorschau


func test_the_tooltip_shows_what_the_node_changes() -> void:
	start_game_with(SaveFixture.with_staff(_with_kills(100000), game_content))
	var view := _open_page().get_view()

	var attack := view._get_tooltip(_screen_of(view, "way:start:glut:0"))
	var life := view._get_tooltip(_screen_of(view, "way:start:leben:0"))

	assert_string_contains(attack, "Schaden pro Sekunde +")
	assert_false(attack.contains("Effektives Leben"), "was sich nicht ändert, steht nicht da")
	assert_string_contains(life, "Effektives Leben +")


func test_gains_are_green_and_losses_red() -> void:
	var tree := PassiveTree.build(game_content.passive_tree)
	var to_keystone := tree.path_to(PackedStringArray(), "keystone:glaskanone")
	var before_keystone := to_keystone.slice(0, to_keystone.size() - 1)
	start_game_with(SaveFixture.with_staff(_with_kills(100000, before_keystone), game_content))
	var view := _open_page().get_view()

	var lines := view.build_tooltip_lines("keystone:glaskanone")

	var colors: Dictionary[String, Color] = {}
	for line in lines:
		colors[line.text.get_slice(" ", 0)] = line.color
	assert_eq(colors["Schaden"], view.ui_config.preview_gain_color)
	assert_eq(colors["Effektives"], view.ui_config.preview_loss_color)


# PRD Kettenblitz/Pulsschlag 4.4, Etappe 5: Mit dem Pulsschlag im Stab sagt Scharfschütze, dass nur
# sein Preis wirkt (der Bonus gilt Geschossen, der Abzug Flächen).
func test_a_keystone_says_what_of_it_works_with_the_spell_in_the_staff() -> void:
	var save := SaveFixture.with_staff(_with_kills(100000), game_content)
	var rune_sets := save.meta_progression.staff_runes.with_set(
		"test-staff", StaffRuneSet.create(&"pulse")
	)
	start_game_with(save.with_meta_progression(save.meta_progression.with_staff_runes(rune_sets)))
	var view := _open_page().get_view()

	var texts: Array[String] = []
	for line in view.build_tooltip_lines("keystone:scharfschuetze"):
		texts.append(line.text)

	assert_has(texts, "Mit Pulsschlag wirkt nur der Preis, nicht der Bonus")


# Orientierung


func test_the_view_knows_the_rings_and_the_three_sectors() -> void:
	start_game_with(_with_kills(0))
	var view := _open_page().get_view()

	assert_eq(
		view.get_sector_names(), ["Zerstörung", "Gewandtheit", "Beständigkeit"] as Array[String]
	)
	assert_eq(view.get_ring_radii(), [520.0, 900.0, 1290.0] as Array[float])


func test_the_buttons_zoom_and_lead_back_to_the_start() -> void:
	start_game_with(_with_kills(0))
	var page := _open_page()
	var view := page.get_view()
	var fitted := view.get_zoom()

	(page.get_node("%PassiveZoomInButton") as Button).pressed.emit()
	var zoomed_in := view.get_zoom()
	(page.get_node("%PassiveZoomOutButton") as Button).pressed.emit()
	(page.get_node("%PassiveZoomOutButton") as Button).pressed.emit()
	var zoomed_out := view.get_zoom()
	(page.get_node("%PassiveToStartButton") as Button).pressed.emit()

	assert_gt(zoomed_in, fitted)
	assert_lt(zoomed_out, zoomed_in)
	assert_almost_eq(view.get_zoom(), fitted, 0.0001)
	assert_eq((page.get_node("%PassiveZoomInButton") as Button).text, "Größer")
	assert_eq((page.get_node("%PassiveZoomOutButton") as Button).text, "Kleiner")
	assert_eq((page.get_node("%PassiveToStartButton") as Button).text, "Zum Start")


func test_the_view_draws_only_what_lies_in_the_window() -> void:
	start_game_with(_with_kills(0))
	var view := _open_page().get_view()
	var total := GameState.get_passive_tree().get_nodes().size()

	var all_visible := view.count_visible_nodes()
	for step in 20:
		view.zoom_by(view.ui_config.zoom_step)

	assert_eq(all_visible, total, "zum Start passt der ganze Baum ins Fenster")
	assert_lt(view.count_visible_nodes(), total / 4, "ganz nah sind es nur die Knoten um den Start")


# Fassungen


func test_a_socket_shows_its_relic_in_the_tooltip() -> void:
	var tree := PassiveTree.build(game_content.passive_tree)
	var nodes := tree.path_to(PackedStringArray(), "socket:fokus_sammler")
	var base := _with_kills(1000000, nodes)
	var relics := RelicHoldings.create_empty().with_sockets(
		"tree:fokus_sammler",
		[MintedRelic.create("glutsplitter", PackedFloat32Array([0.7]))] as Array[MintedRelic]
	)
	start_game_with(base.with_meta_progression(base.meta_progression.with_relics(relics)))
	var view := _open_page().get_view()

	var filled := view._get_tooltip(_screen_of(view, "socket:fokus_sammler"))
	var empty := view._get_tooltip(_screen_of(view, "socket:wucht_geschosse"))

	assert_eq(
		Array(filled.split("\n")).count("Fassung"), 1, "Name und Art sind dasselbe Wort: einmal"
	)
	assert_string_contains(filled, "Relikt: Glutsplitter")
	assert_string_contains(filled, "Wurf 70 %")
	assert_string_contains(empty, view.ui_config.socket_empty_text)
	assert_true(view.has_socket_gem("socket:fokus_sammler"))
	assert_false(view.has_socket_gem("socket:wucht_geschosse"))
