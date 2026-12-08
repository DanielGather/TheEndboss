extends DungeonWorldTestCase

# Neu (PRD Karten, Builds und Entwicklungen 10.5, Etappe A7): Nach dem Lauf nennt das
# Ergebnisfenster jede Wegmarken-Option, die der Lauf freigeschaltet hat (wie neue Dungeons in
# `DungeonUnlockHint`). Freie Optionen sind von Anfang an frei.


func test_free_options_are_unlocked_from_the_start() -> void:
	var config := game_content.dungeon.waypoints

	var unlocked := DungeonWaypoints.list_unlocked_ids(config)

	assert_true(unlocked.has("path_ember_soul"), "Glutseele ist frei")
	assert_false(unlocked.has("path_chain_master"), "Kettenmeister braucht 1000 Kills")


func test_the_hint_names_only_options_that_are_new() -> void:
	var config := game_content.dungeon.waypoints
	var before := DungeonWaypoints.list_unlocked_ids(config)
	var without_ember := before.duplicate()
	without_ember.remove_at(without_ember.find("path_ember_soul"))

	assert_eq(DungeonWaypoints.describe_new_unlocks(config, before), "", "nichts Neues")
	assert_eq(
		DungeonWaypoints.describe_new_unlocks(config, without_ember),
		config.unlocked_hint_format.format({"option": "Glutseele"})
	)
