extends GutTest
## Item-Umbau Teil 1, Etappe 11: Ausrüstung, Schmuck und Stäbe werden nicht mehr hergestellt, sie
## fallen im Dungeon und bei Bossen. Die Schmiede bleibt als Station, stellt aber nichts her. Kein
## Text für den Spieler behauptet noch, dass die Schmiede Stücke macht oder Zusätze braucht.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const ENCYCLOPEDIA_PATH: String = "res://src/config/encyclopedia/encyclopedia_info_config.tres"


func test_no_staff_comes_from_the_forge() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	for item_id: String in ["copper_staff", "iron_staff_resonance", "iron_staff_volley"]:
		var description := content.get_item(item_id).description
		assert_false(description.contains("Schmiede"), "%s: %s" % [item_id, description])


func test_the_old_forge_additives_no_longer_promise_better_quality() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	for item_id: String in ["bone_dust", "spirit_essence"]:
		var description := content.get_item(item_id).description
		assert_false(description.contains("Zusatz für die Schmiede"), description)
		assert_false(description.contains("wahrscheinlicher"), description)


func test_bone_dust_names_only_the_deathknight_as_source() -> void:
	# PRD Item-Umschmieden 5.2: Knochenstaub fällt nicht mehr im Dungeon.
	var description := (load(GAME_CONTENT_PATH) as GameContent).get_item("bone_dust").description
	assert_string_contains(description, "Deathknight")
	assert_false(description.contains("Dungeon"), description)


func test_the_relic_window_points_to_the_dungeon_for_socket_items() -> void:
	var text := RelicImprintConfig.new().no_items_text
	assert_false(text.contains("stelle eines"), text)
	assert_string_contains(text, "Dungeon")


func test_the_shop_does_not_sell_forge_additives() -> void:
	var intro := ShopUiConfig.new().buy_intro
	assert_false(intro.contains("Schmiede"), intro)


func test_the_artwork_heading_does_not_name_the_forge() -> void:
	var quality := QualityConfig.new()
	var heading := quality.info_forge_effects_heading
	assert_false(heading.contains("Schmiede"), heading)
	assert_ne(heading, quality.info_effects_heading, "zwei Abschnitte, zwei Überschriften")


func test_the_profile_tile_does_not_claim_only_equipment_is_crafted() -> void:
	var labels := ProfileUiConfig.new().tile_labels
	assert_false(labels.has("Ausrüstung hergestellt"))
	assert_has(labels, "Stücke hergestellt")


func test_the_first_steps_find_gear_in_the_dungeon() -> void:
	var texts := load(ENCYCLOPEDIA_PATH) as EncyclopediaInfoConfig
	assert_string_contains(texts.first_steps_lines[2], "3. Finde im Dungeon und bei Bossen")
	for line in texts.first_steps_lines:
		assert_false(line.contains("Stell in der Schmiede"), line)


func test_the_jeweler_makes_only_frames() -> void:
	var texts := load(ENCYCLOPEDIA_PATH) as EncyclopediaInfoConfig
	assert_string_contains(texts.jewelcrafting_lines[0], "Barren hinein, Rahmen heraus.")
	for line in texts.jewelcrafting_lines:
		assert_false(line.contains("Schmuck"), line)
