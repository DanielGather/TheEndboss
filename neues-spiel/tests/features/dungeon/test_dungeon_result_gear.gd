extends GutTest
## Der Ergebnis-Bildschirm nennt die gefundene Ausrüstung je Stück in einer eigenen Zeile (PRD
## Item-Affixe 7): Name mit Qualität in deren Farbe, die Tiers von Grundwert und Affixen, die
## Sockel. Ein Stab hat keine gewürfelten Werte und steht nur mit Namen und Qualität da.

const ResultScreenScene = preload("res://src/features/dungeon/ui/dungeon_result_screen.tscn")
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var content: GameContent


func before_all() -> void:
	content = load(GAME_CONTENT_PATH) as GameContent


func _piece(item_id: String, quality: ItemQuality.Tier, socket_count: int) -> GearDrop:
	var affixes: Array[RolledAffix] = [
		RolledAffix.create(&"frost_damage", 5, 0.25),
		RolledAffix.create(&"area_of_effect", 4, 0.75),
	]
	return GearDrop.create(
		item_id,
		quality,
		"",
		ItemAffixes.create(RolledAffix.create(&"life", 6, 0.5), affixes, socket_count, "crypt")
	)


func _show(gear: Array[GearDrop]) -> DungeonResultScreen:
	var screen := ResultScreenScene.instantiate() as DungeonResultScreen
	add_child_autofree(screen)
	var result := DungeonRunResult.create(DungeonRun.Ending.COMPLETED, 60.0, 2, 10, 100.0, {})
	result.gear = gear
	screen.show_result(result, content)
	return screen


func test_every_found_piece_has_a_line_with_quality_tiers_and_sockets() -> void:
	var gear: Array[GearDrop] = [
		_piece("gear_head", ItemQuality.Tier.GOOD, 1),
		_piece("gear_chest", ItemQuality.Tier.NORMAL, 0),
		GearDrop.create("copper_staff", ItemQuality.Tier.FINE, "", null),
	]

	var screen := _show(gear)

	assert_eq(
		screen.get_gear_texts(),
		(
			[
				"Helm (Gut) · T6 / T5 / T4 · 1 Sockel",
				"Brustpanzer · T6 / T5 / T4",
				"Kupferstab des Lehrmeisters (Erlesen)",
			]
			as Array[String]
		)
	)


func test_a_line_has_the_colour_of_its_quality() -> void:
	var gear: Array[GearDrop] = [_piece("gear_head", ItemQuality.Tier.GOOD, 2)]

	var screen := _show(gear)

	var label := screen.get_gear_list().get_child(0) as Label
	assert_eq(
		label.get_theme_color(&"font_color"),
		content.quality_config.get_tier_def(ItemQuality.Tier.GOOD).color
	)
	assert_string_ends_with(label.text, "2 Sockel")


func test_found_gear_counts_as_loot_and_without_gear_there_are_no_lines() -> void:
	var gear: Array[GearDrop] = [_piece("gear_head", ItemQuality.Tier.NORMAL, 0)]

	assert_false((_show(gear).get_node("%NoLootLabel") as Label).visible)
	var empty := _show([] as Array[GearDrop])
	assert_eq(empty.get_gear_texts(), [] as Array[String])
	assert_true((empty.get_node("%NoLootLabel") as Label).visible)
