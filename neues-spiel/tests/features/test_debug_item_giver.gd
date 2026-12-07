extends UiStateTestCase

# Neu, ohne TS-Vorlage (Beschluss 23): Der Debug-Item-Geber gibt Rohstoffe und Barren, damit
# Schmelze und Schmiede vor dem Dungeon testbar sind (ohne Bergbau gibt es vor dem Dungeon keine
# Rohstoffquelle). Er bucht über `GameState.collect_dungeon_loot`, nicht an den Spielregeln vorbei:
# Die 16-Slot-Regel gilt, und der `SaveService` speichert. Er gehört nur in den Debug-Build (Regel
# 10: Dev-Funktionen nur mit `OS.is_debug_build()`).

const DebugItemGiverScene = preload("res://src/features/debug/debug_item_giver.tscn")


func _build_giver() -> DebugItemGiver:
	return add_child_autofree(DebugItemGiverScene.instantiate()) as DebugItemGiver


func _buttons(giver: DebugItemGiver) -> Array[Button]:
	var buttons: Array[Button] = []
	for button in giver.get_node("%ButtonGrid").get_children():
		buttons.append(button as Button)
	return buttons


func _message_text(giver: DebugItemGiver) -> String:
	return (giver.get_node("%MessageLabel") as Label).text


func test_there_is_one_button_for_each_ore_ingot_and_frame_in_the_order_of_the_content() -> void:
	var giver := _build_giver()

	var texts: Array[String] = []
	var relic_texts: Array[String] = []
	for button in _buttons(giver):
		if button.text.begins_with("[Stab]") or button.text.begins_with("[Rune]"):
			continue
		if button.text.begins_with("[Auslöser]") or button.text.begins_with("[Runenwort]"):
			continue
		(relic_texts if button.text.begins_with("[Relikt]") else texts).append(button.text)
	assert_eq(
		relic_texts.size(), GameState.game_content.relics.relics.size() + 1, "alle, dann je Relikt"
	)
	assert_eq(relic_texts[0], "[Relikt] Alle Relikte ins Lager")
	assert_eq(relic_texts[1], "[Relikt] Glutsplitter ins Lager")
	assert_eq(
		texts,
		(
			[
				"+10 Kupfererz",
				"+10 Eisenerz",
				"+10 Mithril-Erz",
				"+10 Kupferbarren",
				"+10 Eisenbarren",
				"+10 Mithril-Barren",
				"+10 Glutkohle",
				"+10 Knochenstaub",
				"+10 Geisteressenz",
				"+10 Kleine Essenz",
				"+10 Mittlere Essenz",
				"+10 Große Essenz",
				"+10 Prächtige Essenz",
				"+10 Überragende Essenz",
				"+10 Glorreiche Essenz",
				"+10 Schwarzglut",
				"+10 Runentafel",
				"+10 Höllenfunke",
				"+10 Frostsiegel",
				"+10 Gebundene Seele",
				"+10 Verbotene Seite",
				"[Groß] Kupferner Keilrahmen ins Lager",
				"[Groß] Kristall ins Lager",
				"[Groß] Treppe ins Lager",
				"[Groß] Blitz ins Lager",
				"[Groß] Riegel ins Lager",
				"[Groß] Säulenrahmen ins Lager",
				"[Klein] Fassung ins Lager",
				"[Klein] Schiene ins Lager",
				"[Klein] Winkel ins Lager",
				"[Klein] Achteck ins Lager",
				"[Klein] Stiefel ins Lager",
				"[Klein] Stab ins Lager",
				"[Klein] T-Stück ins Lager",
				"[Klein] Zickzack ins Lager",
				"[Klein] Kreuz ins Lager",
				"[Klein] Doppelfassung ins Lager",
				"[Mehrfach] Dreifachfassung ins Lager",
				"[Mehrfach] Schräge Doppelfassung ins Lager",
				"[Mehrfach] Brust und Ring ins Lager",
				"Alle Rahmen prüfen",
				"[Kunstwerk] Ring: Zwillingsfeuer ins Lager",
				"[Kunstwerk] Ring: Glutkern ins Lager",
				"[Kunstwerk] Ring: Funkenschild ins Lager",
				"[Kunstwerk] Ring: Krit-Glut ins Lager",
				"[Kunstwerk] Ring: Phönixfeder ins Lager",
				"[Kunstwerk] Ring: Schmelzpunkt ins Lager",
				"[Kunstwerk] Handschuhe: Hitzestau ins Lager",
				"[Kunstwerk] Handschuhe: Glutorbit ins Lager",
				"[Kunstwerk] Handschuhe: Rachefeuer ins Lager",
				"[Kunstwerk] Handschuhe: Glutsprung ins Lager",
				"[Kunstwerk] Handschuhe: Aschenwirbel ins Lager",
				"[Kunstwerk] Handschuhe: Glutherz ins Lager",
				"[Kunstwerk] Handschuhe: Feuernova ins Lager",
				"[Kunstwerk] Handschuhe: Letzter Funke ins Lager",
				"[Kunstwerk] Handschuhe: Phasenglut ins Lager",
				"[Kunstwerk] Handschuhe: Spiegelbild ins Lager",
				"[Tasche] Erzbeutel ins Lager",
				"[Tasche] Lederrucksack ins Lager",
				"[Tasche] Schmuckschatulle ins Lager",
				"[Tasche] Essenz-Tasche ins Lager",
				"[Unikat] Splitterhandschuhe ins Lager",
				"[Unikat] Glutträger ins Lager",
			]
			as Array[String]
		)
	)


func test_every_staff_and_every_rune_has_a_button() -> void:
	# Neu (PRD Stäbe/Runen/Passivbaum, Etappe 5).
	var giver := _build_giver()

	var staff_texts: Array[String] = []
	var rune_texts: Array[String] = []
	for button in _buttons(giver):
		if button.text.begins_with("[Stab]"):
			staff_texts.append(button.text)
		if button.text.begins_with("[Rune]"):
			rune_texts.append(button.text)
	assert_eq(staff_texts.size(), 8)
	assert_eq(staff_texts[0], "[Stab] Lehrlingsstab ins Lager")
	# 4 Fertigkeits-Runen (Feuerball, Kettenblitz, Pulsschlag, Frostlanze) und 24 Unterstützungs-Runen
	# (mit den zwei Wechsel-Runen und den 15 für Kette, Geschosse, Flächen und Tausch) in je 3 Stufen.
	# Seit PRD Zauber, Auslöser, Runenwörter 4.2 und 4.6 (Etappe 2): Glutstrahl, Bündelung, Streulicht.
	# Seit Etappe 3: Glutgeister, Rudel, Opferglut; seit Etappe 4: Runenmine, Kettenzündung, Sog,
	# Zeitzünder; seit Etappe 11: Widerhall, Todesfunke, Überladung.
	assert_eq(rune_texts.size(), 7 + 34 * 3)
	assert_true(rune_texts.has("[Rune] +3 Frostwechsel (Stufe 1)"))
	assert_true(rune_texts.has("[Rune] +3 Gabelblitz (Stufe 3)"))
	assert_true(rune_texts.has("[Rune] +3 Durchbohren (Stufe 2)"))


func test_a_rune_button_gives_runes_and_a_staff_button_a_staff() -> void:
	start_game_with(SaveData.create_new(game_content))
	var giver := _build_giver()

	for button in _buttons(giver):
		if button.text in ["[Rune] +3 Durchbohren (Stufe 2)", "[Stab] Knochenzepter ins Lager"]:
			button.pressed.emit()

	assert_eq(GameState.save_data.holdings.count_of("rune_pierce_2"), 3)
	var scepters := 0
	for grid_entry in GameState.save_data.holdings.get_all_entries():
		if grid_entry.item_id == "deathknight_staff":
			scepters += 1
	assert_eq(scepters, 1)


func test_equipment_is_not_offered() -> void:
	var giver := _build_giver()

	# Kein Knopf gibt einen Helm (gear_head "Helm", "Warlock-Helm", "Todesritter-Helm"): Rüstung
	# kommt nur als Kunstwerk-Träger der Effekte vor (Ring und Handschuhe).
	for button in _buttons(giver):
		assert_false(button.text.contains("Helm"), button.text)


func test_a_click_books_the_items_into_the_inventory_and_saves() -> void:
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 3}))

	_buttons(giver)[0].pressed.emit()

	assert_eq(GameState.save_data.holdings.count_of("raw_ore_copper"), 13)
	assert_eq(repository.saved_documents.size(), 1, "gespeichert")


func test_a_click_on_an_item_that_was_not_owned_adds_a_new_slot() -> void:
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({}))

	_buttons(giver)[2].pressed.emit()

	assert_eq(GameState.save_data.holdings.count_of("raw_ore_mithril"), 10)


func test_the_quantity_comes_from_the_config() -> void:
	var many_items := DebugItemGiverConfig.new()
	many_items.quantity_per_click = 25
	var giver := DebugItemGiverScene.instantiate() as DebugItemGiver
	giver.config = many_items
	add_child_autofree(giver)
	start_game_with(new_character_with_inventory({}))

	_buttons(giver)[0].pressed.emit()

	assert_eq(_buttons(giver)[0].text, "+25 Kupfererz")
	assert_eq(GameState.save_data.holdings.count_of("raw_ore_copper"), 25)


func test_after_a_click_it_says_what_was_given() -> void:
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({}))

	_buttons(giver)[3].pressed.emit()

	assert_eq(_message_text(giver), "10× Kupferbarren gegeben.")


func test_without_a_game_a_click_changes_nothing_and_says_why() -> void:
	var giver := _build_giver()

	_buttons(giver)[0].pressed.emit()

	assert_eq(_message_text(giver), "Es ist kein Spielstand geladen.")
	assert_eq(repository.saved_documents.size(), 0)


func test_it_is_available_in_a_debug_build_only() -> void:
	assert_true(DebugItemGiver.is_available(true))
	assert_false(DebugItemGiver.is_available(false))


func test_this_test_run_is_a_debug_build_so_the_giver_stays() -> void:
	# GUT läuft mit dem Editor-Binary: ein Debug-Build.
	var giver := _build_giver()

	assert_true(DebugItemGiver.is_available())
	assert_false(giver.is_queued_for_deletion())


func test_the_frame_button_puts_the_frame_into_the_storage_and_saves() -> void:
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({}))

	_buttons(giver)[21].pressed.emit()

	var frame_ids: Array[String] = []
	for grid_entry in GameState.save_data.storage_grid:
		if grid_entry.item_id == "copper_wedge_frame":
			frame_ids.append(grid_entry.instance_id)
	assert_eq(frame_ids, ["debug-0"] as Array[String])
	assert_eq(_message_text(giver), "Kupferner Keilrahmen ins Lager gelegt.")
	assert_eq(repository.saved_documents.size(), 1)


func test_a_second_click_gets_a_new_instance_id() -> void:
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({}))

	_buttons(giver)[21].pressed.emit()
	_buttons(giver)[21].pressed.emit()

	var frame_ids: Array[String] = []
	for grid_entry in GameState.save_data.storage_grid:
		if grid_entry.item_id == "copper_wedge_frame":
			frame_ids.append(grid_entry.instance_id)
	assert_eq(frame_ids, ["debug-0", "debug-1"] as Array[String])


# Kunstwerk-Ringe (PRD Crafting-Qualität 8, Debug-Item-Geber): ein Ring (gear_ring) als Kunstwerk
# mit jeweils einem Effekt des Pools, damit sich die Effekte im Spiel ausprobieren lassen.


func _artwork_button(giver: DebugItemGiver, effect_name: String) -> Button:
	for button in _buttons(giver):
		if button.text == "[Kunstwerk] Ring: %s ins Lager" % effect_name:
			return button
	fail_test("kein Knopf für %s" % effect_name)
	return Button.new()


func _find_entry(item_id: String) -> GridItemEntry:
	for grid_entry in GameState.save_data.storage_grid:
		if grid_entry.item_id == item_id:
			return grid_entry
	return null


func test_an_artwork_button_puts_a_ring_with_that_effect_into_the_storage() -> void:
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({}))

	_artwork_button(giver, "Glutkern").pressed.emit()

	var ring := _find_entry("gear_ring")
	assert_not_null(ring, "der Ring liegt im Lager")
	assert_eq(GameState.save_data.item_qualities[ring.instance_id], ItemQuality.Tier.ARTWORK)
	assert_eq(GameState.save_data.item_artwork_effects[ring.instance_id], "ember_core")
	assert_eq(repository.saved_documents.size(), 1, "gespeichert")
	assert_eq(_message_text(giver), "Ring (Kunstwerk, Glutkern) ins Lager gelegt.")


func test_the_artwork_ring_comes_with_rolled_values_of_the_first_dungeon() -> void:
	# Rüstung und Schmuck gibt es nie ohne gewürfelte Werte (PRD Item-Affixe 4.1): Der Ring würfelt
	# wie ein Fund der Krypta auf Stufe 1, deren Tier-Fenster T6 bis T4 enthält, mit einem
	# Grundwert und zwei Affixen.
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({}))

	_artwork_button(giver, "Glutkern").pressed.emit()

	var ring := _find_entry("gear_ring")
	assert_not_null(ring, "der Ring liegt im Lager")
	if ring == null:
		return
	var rolled := GameState.save_data.meta_progression.gear.get_affixes(ring.instance_id)
	assert_not_null(rolled, "der Ring trägt gewürfelte Werte")
	if rolled == null:
		return
	assert_eq(rolled.origin_id, "crypt")
	assert_eq(rolled.affixes.size(), 2)
	for rolled_affix in rolled.get_all():
		assert_between(rolled_affix.tier, 4, 6, str(rolled_affix.affix_id))
		assert_between(rolled_affix.roll_t, 0.0, 1.0)


func test_every_artwork_button_gives_its_own_effect() -> void:
	var expected_ids: Dictionary[String, String] = {
		"Zwillingsfeuer": "twin_fire",
		"Glutkern": "ember_core",
		"Funkenschild": "spark_shield",
		"Krit-Glut": "crit_ember",
		"Phönixfeder": "phoenix_feather",
		"Schmelzpunkt": "melting_point",
	}
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({}))

	for effect_name in expected_ids:
		_artwork_button(giver, effect_name).pressed.emit()

	var found_effect_ids: Array[String] = []
	found_effect_ids.assign(GameState.save_data.item_artwork_effects.values())
	found_effect_ids.sort()
	var expected_effect_ids: Array[String] = []
	expected_effect_ids.assign(expected_ids.values())
	expected_effect_ids.sort()
	assert_eq(found_effect_ids, expected_effect_ids)


func test_the_bag_button_puts_an_empty_essence_bag_into_the_storage() -> void:
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({}))
	var bag_button: Button = null
	for button in _buttons(giver):
		if button.text == "[Tasche] Essenz-Tasche ins Lager":
			bag_button = button
	assert_not_null(bag_button)
	if bag_button == null:
		return

	bag_button.pressed.emit()

	var bag := _find_entry("bag_essence")
	assert_not_null(bag, "die Tasche liegt im Lager")
	assert_eq(_message_text(giver), "Essenz-Tasche ins Lager gelegt.")
	assert_eq(repository.saved_documents.size(), 1, "gespeichert")


func test_each_unique_button_puts_a_rolled_unique_into_the_storage() -> void:
	# Item-Umbau Teil 3, Etappe 4: gewürfelt wie der Fund (nur Grundwert, Herkunft = Boss).
	var giver := _build_giver()
	start_game_with(new_character_with_inventory({}))

	for button in _buttons(giver):
		if button.text.begins_with("[Unikat]"):
			button.pressed.emit()

	for item_id: String in ["unique_splinter_gloves", "unique_ember_bearer"]:
		var unique_entry := _find_entry(item_id)
		assert_not_null(unique_entry, item_id)
		if unique_entry == null:
			continue
		var values := GameState.save_data.meta_progression.gear.get_affixes(
			unique_entry.instance_id
		)
		assert_eq(values.affixes.size(), 0, item_id)
	assert_eq(_message_text(giver), "Glutträger ins Lager gelegt.")


func test_the_ring_item_of_the_artwork_buttons_comes_from_the_config() -> void:
	assert_eq(DebugItemGiverConfig.new().artwork_ring_item_id, "gear_ring")
	var config := DebugItemGiverConfig.new()
	config.artwork_ring_item_id = " "

	assert_string_contains(" ".join(config.validate()), "artwork_ring_item_id")


func _find_button(giver: DebugItemGiver, text: String) -> Button:
	for button in _buttons(giver):
		if button.text == text:
			return button
	return null


# Neu (PRD Zauber, Auslöser, Runenwörter 7, Etappe 15): alle Runenwörter aufdecken und vergessen.
func test_the_rune_word_buttons_reveal_and_forget_all_words() -> void:
	start_game_with(SaveData.create_new(game_content))
	var giver := _build_giver()
	watch_signals(GameState)

	_find_button(giver, "[Runenwort] Alle aufdecken").pressed.emit()

	assert_eq(GameState.get_known_rune_word_ids().size(), game_content.runes.words.words.size())
	assert_signal_emitted(GameState, "rune_words_discovered")
	assert_eq(_message_text(giver), "Alle Runenwörter aufgedeckt.")

	_find_button(giver, "[Runenwort] Alle vergessen").pressed.emit()

	assert_eq(GameState.get_known_rune_word_ids().size(), 0)
