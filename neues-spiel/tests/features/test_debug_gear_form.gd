extends UiStateTestCase

# Item-Umbau Teil 1, Etappe 11: Das Formular „Stück mit Werten“ im Debug-Item-Geber legt ein
# Rüstungs- oder Schmuckstück mit genau den gewählten Werten ins Lager
# (`GameState.add_debug_gear_piece`). Die Affix-Auswahl kommt aus dem Pool der Item-Art; ein
# Stückzahl-Affix sperrt die Tier-Auswahl. Erwartet aus `gear_affix_config.tres`: Helm Grundwert
# Leben oder Barriere; Handschuhe mit „+1 Durchschlag“ (extra_pierce).

const DebugItemGiverScene = preload("res://src/features/debug/debug_item_giver.tscn")


func _build_form() -> DebugGearForm:
	var giver := add_child_autofree(DebugItemGiverScene.instantiate()) as DebugItemGiver
	for child in giver.get_children():
		if child is DebugGearForm:
			return child as DebugGearForm
	return null


func test_the_giver_has_the_form_with_labels() -> void:
	start_game_with(SaveFixture.rich_save())
	var gear_form := _build_form()

	assert_not_null(gear_form)
	if gear_form == null:
		return
	var captions: Array[String] = []
	for label in gear_form.find_children("*", "Label", true, false):
		captions.append((label as Label).text)
	for caption: String in ["Stück mit Werten", "Qualität", "Sockel", "Grundwert", "Affix 1"]:
		assert_has(captions, caption)


func test_the_chosen_values_land_in_storage() -> void:
	start_game_with(SaveFixture.rich_save())
	var gear_form := _build_form()
	var gear_before := GameState.save_data.meta_progression.gear.pieces.size()
	gear_form.select_item("gear_head")
	gear_form.set_quality_and_sockets(ItemQuality.Tier.MASTERWORK, 2)
	gear_form.set_place(0, &"barrier", 1, 100.0)
	gear_form.set_place(1, &"fire_damage", 3, 25.0)
	gear_form.set_place(2, &"life_regen", 6, 0.0)
	watch_signals(gear_form)

	gear_form.give()

	assert_signal_emitted(gear_form, "piece_given")
	var gear := GameState.save_data.meta_progression.gear
	assert_eq(gear.pieces.size(), gear_before + 1)
	var found: ItemAffixes = null
	for instance_id: String in gear.pieces:
		if instance_id.begins_with("debug-"):
			found = gear.get_affixes(instance_id)
	assert_not_null(found)
	if found == null:
		return
	assert_eq(
		found.to_dict(),
		{
			"base": {"affix": "barrier", "tier": 1, "t": 1.0},
			"affixes":
			[
				{"affix": "fire_damage", "tier": 3, "t": 0.25},
				{"affix": "life_regen", "tier": 6, "t": 0.0},
			],
			"sockets": 2,
			"origin": "crypt",
			"corrupted": false,
		}
	)


func test_a_count_affix_locks_its_tier_and_is_given_without_tier() -> void:
	start_game_with(SaveFixture.rich_save())
	var gear_form := _build_form()
	gear_form.select_item("gear_hands")
	gear_form.set_place(0, &"attack_damage", 2, 50.0)
	gear_form.set_place(1, &"extra_pierce", 3, 50.0)
	gear_form.set_place(2, &"crit_chance", 4, 50.0)

	gear_form.give()

	var gear := GameState.save_data.meta_progression.gear
	var pierce_tiers: Array[int] = []
	for instance_id: String in gear.pieces:
		for rolled in gear.get_affixes(instance_id).affixes:
			if rolled.affix_id == &"extra_pierce" and instance_id.begins_with("debug-"):
				pierce_tiers.append(rolled.tier)
	assert_eq(pierce_tiers, [RolledAffix.NO_TIER] as Array[int])
