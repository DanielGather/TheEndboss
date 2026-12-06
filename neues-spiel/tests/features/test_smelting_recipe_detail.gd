extends GutTest

# Portiert aus SmeltingRecipeDetail.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür):
# die rechte Spalte der Schmelze mit Kopf, "Ergebnis", "Materialien", Belohnung und dem Knopf. Neu
# gegenüber der Referenz (Beschluss 20, Schmelzen ohne Produktionszeit): keine Dauer, kein Stop,
# der Knopf heißt "Herstellen" und stellt sofort her. Ist das Rezept nicht startbar, ist der Knopf
# aus und daneben steht der Grund (der Sperrtext des Rezepts oder "Nicht genug Material", die
# `BLOCKER_MESSAGES` der Referenz). Der Baustein bekommt den Grund als `Outcome` von
# `Eligibility.get_recipe_blocker` und kennt den `GameState` nicht.
#
# Echte Rezepte aus `recipes.config.ts`: Kupferbarren = 10 Kupfererz (frei), Eisenbarren =
# 10 Eisenerz (ab Krypta Stufe 1), Mithril noch gesperrt. Level und XP gibt es nicht mehr.

const DetailScene = preload("res://src/features/smelting/smelting_recipe_detail.tscn")

var game_content: GameContent
var detail: SmeltingRecipeDetail


func before_all() -> void:
	game_content = load("res://src/config/game_content.tres") as GameContent


func before_each() -> void:
	detail = add_child_autofree(DetailScene.instantiate()) as SmeltingRecipeDetail
	watch_signals(detail)


## `crypt_tier` ist die höchste geschaffte Stufe der Krypta (0 = ein neuer Charakter).
func _show(recipe_id: String, crypt_tier: int, inventory: Dictionary[String, int]) -> void:
	var recipe := game_content.get_smelting_recipe(recipe_id)
	var blocker := Eligibility.get_recipe_blocker(
		recipe, inventory, SmeltingFixture.crypt_cleared(crypt_tier), {}
	)
	detail.show_recipe(recipe, game_content, inventory, blocker)


func _label(node_name: String) -> Label:
	return detail.get_node("%" + node_name) as Label


func _craft_button() -> Button:
	return detail.get_node("%CraftButton") as Button


func _header_label(node_name: String) -> Label:
	return detail.get_node("%Header").get_node("%" + node_name) as Label


func test_the_header_shows_name_and_the_owned_output_but_no_level() -> void:
	_show("smelt_ingot_copper", 0, {"ingot_copper": 2})

	assert_eq(_header_label("NameLabel").text, "Kupferbarren")
	assert_false(_header_label("LockLabel").visible)
	assert_eq(_header_label("OwnedLabel").text, "Im Besitz: 2")


func test_the_header_has_no_extra_info_for_smelting() -> void:
	_show("smelt_ingot_copper", 0, {})

	assert_false(_header_label("ExtraInfoLabel").visible)


func test_the_result_is_the_quantity_and_the_name() -> void:
	_show("smelt_ingot_iron", 1, {})

	assert_eq(_label("ResultLabel").text, "1× Eisenbarren")


func test_the_materials_show_available_over_needed() -> void:
	_show("smelt_ingot_copper", 0, {"raw_ore_copper": 4})

	var materials := detail.get_node("%Materials") as RecipeMaterials
	assert_eq(materials.get_child_count(), 1)
	assert_eq((materials.get_child(0).get_node("%NameLabel") as Label).text, "Kupfererz")
	assert_eq((materials.get_child(0).get_node("%AmountLabel") as Label).text, "4 / 10")


func test_there_is_no_xp_reward_any_more() -> void:
	_show("smelt_ingot_iron", 1, {})

	assert_null(detail.get_node_or_null("%RewardLabel"))
	for label in detail.find_children("*", "Label", true, false):
		assert_false((label as Label).text.contains("XP"), (label as Label).text)


func test_there_is_no_duration_because_smelting_is_instant() -> void:
	_show("smelt_ingot_copper", 0, {})

	for label in detail.find_children("*", "Label", true, false):
		assert_false((label as Label).text.contains("Dauer"), (label as Label).text)


func test_the_button_says_make() -> void:
	_show("smelt_ingot_copper", 0, {})

	assert_eq(_craft_button().text, "Herstellen")


func test_a_craftable_recipe_has_an_enabled_button_and_no_reason() -> void:
	_show("smelt_ingot_copper", 0, {"raw_ore_copper": 10})

	assert_false(_craft_button().disabled)
	assert_false(_label("BlockedLabel").visible)


func test_missing_material_disables_the_button_and_names_the_reason() -> void:
	_show("smelt_ingot_copper", 0, {"raw_ore_copper": 9})

	assert_true(_craft_button().disabled)
	assert_true(_label("BlockedLabel").visible)
	assert_eq(_label("BlockedLabel").text, "Nicht genug Material")


func test_a_locked_recipe_disables_the_button_and_names_its_reason() -> void:
	_show("smelt_ingot_iron", 0, {"raw_ore_iron": 10})

	assert_true(_craft_button().disabled)
	assert_eq(_label("BlockedLabel").text, "Schaffe Krypta Stufe 1")

	# Mithril ist noch gar nicht verfügbar, egal was geschafft ist.
	_show("smelt_ingot_mithril", 9, {"raw_ore_mithril": 5})

	assert_true(_craft_button().disabled)
	assert_eq(_label("BlockedLabel").text, "Noch nicht verfügbar.")


func test_a_locked_recipe_shows_its_reason_in_red_in_the_header() -> void:
	_show("smelt_ingot_iron", 0, {"raw_ore_iron": 10})

	assert_true(_header_label("LockLabel").visible)
	assert_eq(_header_label("LockLabel").text, "Schaffe Krypta Stufe 1")
	assert_eq(_header_label("LockLabel").theme_type_variation, &"DangerLabel")


func test_missing_material_alone_shows_no_lock_in_the_header() -> void:
	_show("smelt_ingot_iron", 1, {})

	assert_false(_header_label("LockLabel").visible)
	assert_eq(_label("BlockedLabel").text, "Nicht genug Material")


func test_the_lock_is_named_before_the_material() -> void:
	# `getRecipeBlocker` prüft zuerst die Freischaltung.
	_show("smelt_ingot_iron", 0, {})

	assert_eq(_label("BlockedLabel").text, "Schaffe Krypta Stufe 1")


func test_the_reason_goes_away_when_the_recipe_becomes_craftable() -> void:
	_show("smelt_ingot_copper", 0, {})
	_show("smelt_ingot_copper", 0, {"raw_ore_copper": 10})

	assert_false(_craft_button().disabled)
	assert_false(_label("BlockedLabel").visible)


func test_pressing_the_button_asks_for_the_recipe() -> void:
	_show("smelt_ingot_copper", 0, {"raw_ore_copper": 10})

	_craft_button().pressed.emit()

	assert_signal_emitted_with_parameters(detail, "craft_requested", ["smelt_ingot_copper"])


func test_feedback_is_shown_and_can_be_cleared() -> void:
	_show("smelt_ingot_copper", 0, {})
	assert_false(_label("FeedbackLabel").visible, "zuerst keine Meldung")

	detail.show_feedback("1× Kupferbarren hergestellt.", false)

	assert_true(_label("FeedbackLabel").visible)
	assert_eq(_label("FeedbackLabel").text, "1× Kupferbarren hergestellt.")
	assert_eq(_label("FeedbackLabel").theme_type_variation, &"AccentLabel")

	detail.clear_feedback()

	assert_false(_label("FeedbackLabel").visible)


func test_an_error_message_is_shown_in_red() -> void:
	_show("smelt_ingot_copper", 0, {})

	detail.show_feedback("Das Inventar ist voll", true)

	assert_eq(_label("FeedbackLabel").theme_type_variation, &"DangerLabel")


func test_showing_the_recipe_again_keeps_the_feedback() -> void:
	# Nach dem Herstellen füllt sich das Detail neu (Signale des `GameState`), die Meldung bleibt.
	_show("smelt_ingot_copper", 0, {"raw_ore_copper": 10})
	detail.show_feedback("fertig", false)

	_show("smelt_ingot_copper", 0, {})

	assert_true(_label("FeedbackLabel").visible)
	assert_eq(_label("FeedbackLabel").text, "fertig")
