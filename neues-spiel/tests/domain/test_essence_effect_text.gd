extends GutTest

# Neu, ohne TS-Vorlage (PRD Essenzen 2, 4): die Zeilen zur Wirkung einer Essenz über die Qualität
# hinaus, aus essence_config.tres; und die Migration des alten Zusatzfachs der Schmiede.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _content: GameContent


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func _lines(essence_id: String) -> Array[String]:
	var config := _content.essence_config
	return EssenceEffectText.build_lines(config.get_essence(essence_id), config)


func test_the_small_essence_brings_nothing_beyond_quality() -> void:
	assert_eq(_lines("essence_small"), [] as Array[String])


func test_the_medium_essence_refines_with_a_chance() -> void:
	assert_eq(
		_lines("essence_medium"), ["Veredelung: 1 Wert(e) +10 %, Chance 25 %"] as Array[String]
	)


func test_the_glorious_essence_names_both_socket_chances() -> void:
	assert_eq(
		_lines("essence_glorious"),
		(
			[
				"Veredelung: 3 Wert(e) +20 %",
				"Extra-Sockel +2: Chance 25 %",
				"Extra-Sockel +1: Chance 75 %",
			]
			as Array[String]
		)
	)


func test_a_version_21_forge_compartment_goes_to_the_storage() -> void:
	var document := SaveData.create_new(_content).to_dict()
	document["schema_version"] = 21
	(document["meta_progression"] as Dictionary).erase("item_refinements")
	var forge_id := ""
	for storage_entry: Dictionary in document["storage_grid"]:
		if storage_entry["item_id"] == "station_forge":
			forge_id = storage_entry["instance_id"]
	document["bag_contents"][forge_id + "/additive"] = [
		{
			"instance_id": "old-bone",
			"item_id": "bone_dust",
			"column": 0,
			"row": 0,
			"rotation_quarter_turns": 0,
			"mirrored": false,
			"count": 3,
		}
	]

	var loaded := SaveData.from_dict(SaveMigration.upgrade(document), _content)

	assert_true(loaded.is_ok, loaded.message)
	var holdings := (loaded as LoadedSave).save_data.holdings
	assert_eq(holdings.find_container_id("old-bone"), ContainerIds.STORAGE)
	assert_eq(holdings.count_of("bone_dust"), 3)
