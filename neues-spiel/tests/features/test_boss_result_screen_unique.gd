extends BossResultScreenTestCase

# Item-Umbau Teil 3, Etappe 7 (PRD Boss-Ressourcen und Unikate 5.5): Fällt ein Unikat, zeigt der
# Ergebnis-Bildschirm über der Auswahl einen eigenen Moment (`UniqueFindMoment`): Überschrift,
# Name mit Qualität in der Akzentfarbe, Effekt und Preis, ein Licht hinter dem Symbol und der Ton
# `LEGENDARY_CARD`. Wartet das Stück im vollen Lager, sagt er das. „Animationen reduzieren“ hält die
# Strahlen still und lässt die Funken weg, „Blitzen verringern“ lässt das Aufleuchten weg und dämpft
# das Licht. Texte von Hand aus unique_config (Standardwerte).

const BEARER: String = "unique_ember_bearer"
const GLOVES: String = "unique_splinter_gloves"


func before_each() -> void:
	super.before_each()
	start_game_with(SaveData.create_new(game_content))


func after_each() -> void:
	AudioTestHelper.restore()
	super.after_each()


func _bearer_drop() -> GearDrop:
	var values := SaveFixture.rolled_piece(&"life", 3, 0.5, [], 0, "warlock")
	return GearDrop.create(BEARER, ItemQuality.Tier.GOOD, "", values)


func _moment(screen: BossResultScreen) -> UniqueFindMoment:
	return screen.get_node("%UniqueFind") as UniqueFindMoment


func _loot(drops: Array[GearDrop]) -> BossVictoryLoot:
	return BossVictoryLoot.create(build_offer(), {} as Dictionary[String, int], "", drops)


func test_without_a_unique_there_is_no_moment() -> void:
	var screen := build_screen()

	screen.show_victory_loot(WARLOCK, _loot([]))

	assert_false(_moment(screen).visible)


func test_a_found_unique_gets_its_moment_with_name_effect_and_light() -> void:
	var screen := build_screen()

	screen.show_victory_loot(WARLOCK, _loot([_bearer_drop()]))

	var moment := _moment(screen)
	assert_true(moment.visible)
	assert_eq(moment.get_name_texts(), ["Glutträger (Gut)"] as Array[String])
	assert_false(moment.is_waiting_shown())
	var glow := moment.get_glow_material()
	assert_not_null(glow)
	assert_eq(
		glow.get_shader_parameter(&"accent_color"),
		(game_content.get_item(BEARER) as GridEquipmentItemDef).unique.accent_color
	)
	var texts: Array[String] = []
	for label in moment.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	assert_true(texts.has("Unikat gefunden!"), str(texts))
	assert_true(texts.has("Effekt: %s" % _bearer_unique().description), str(texts))
	assert_true(texts.has("Preis: %s" % _bearer_unique().drawback_text), str(texts))


func test_the_find_plays_the_legendary_sound_once() -> void:
	AudioTestHelper.install_probe([SoundEvent.Id.LEGENDARY_CARD] as Array[SoundEvent.Id])
	var screen := build_screen()

	screen.show_victory_loot(WARLOCK, _loot([_bearer_drop()]))

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.LEGENDARY_CARD), 1)


func test_a_waiting_piece_says_so() -> void:
	var drop := _bearer_drop()
	var save_data := GameState.save_data
	var gear := save_data.meta_progression.gear.with_pending([drop] as Array[GearDrop])
	start_game_with(save_data.with_meta_progression(save_data.meta_progression.with_gear(gear)))
	var screen := build_screen()

	screen.show_victory_loot(WARLOCK, _loot([drop]))

	assert_true(_moment(screen).is_waiting_shown())


func test_reduced_motion_stills_the_rays_and_reduced_flashing_dims_the_light() -> void:
	var config := game_content.gear_affixes.unique
	var moment := add_child_autofree(_moment(build_screen()).duplicate()) as UniqueFindMoment
	var drops: Array[GearDrop] = [_bearer_drop()]

	moment.show_finds(drops, game_content, [], false, false)
	var full := moment.get_glow_material()
	assert_gt(full.get_shader_parameter(&"turns_per_s") as float, 0.0)
	assert_true(moment.are_sparks_emitting())
	assert_eq(full.get_shader_parameter(&"flash"), 1.0, "leuchtet beim Erscheinen auf")

	moment.show_finds(drops, game_content, [], true, false)
	assert_eq(moment.get_glow_material().get_shader_parameter(&"turns_per_s"), 0.0)
	assert_false(moment.are_sparks_emitting())

	moment.show_finds(drops, game_content, [], false, true)
	var dimmed := moment.get_glow_material()
	assert_eq(dimmed.get_shader_parameter(&"flash"), 0.0, "kein Aufleuchten")
	assert_almost_eq(
		dimmed.get_shader_parameter(&"glow_alpha") as float,
		config.find_glow_alpha * config.find_reduced_flash_factor,
		0.0001
	)


func test_a_defeat_hides_the_moment() -> void:
	var screen := build_screen()
	screen.show_victory_loot(WARLOCK, _loot([_bearer_drop()]))

	screen.show_defeat()

	assert_false(_moment(screen).visible)


func test_title_and_names_are_readable_on_the_panel() -> void:
	var theme := load("res://src/ui/theme.tres") as Theme
	var background := (theme.get_stylebox(&"panel", &"PanelContainer") as StyleBoxFlat).bg_color
	var colors: Array[Color] = [game_content.gear_affixes.unique.rarity_color]
	for item_id: String in [BEARER, GLOVES]:
		colors.append((game_content.get_item(item_id) as GridEquipmentItemDef).unique.accent_color)
	for color in colors:
		assert_gte(ColorContrast.ratio(color, background), 4.5, str(color))


func _bearer_unique() -> UniqueItemDef:
	return (game_content.get_item(BEARER) as GridEquipmentItemDef).unique
