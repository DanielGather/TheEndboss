extends GutTest

# Portiert aus ItemIcon.tsx und itemImages.config.ts (TheIdle), ohne TS-Test (die Referenz hat
# keinen dafür). Dort stehen die Platzhalter-Farben (`COLOR_BY_ICON_REF`) fest im Komponenten-Code
# und die Bilder (`ICON_IMAGE_FILES`) in einer eigenen Datei: ein Verstoß gegen Regel 8. Hier ist
# beides eine Config-Resource (`ItemIconConfig`) mit einem Eintrag je `icon_ref`; ein Item ohne
# Eintrag hat die Ersatzfarbe (#999999), ein Eintrag ohne Bild bleibt der farbige Platzhalter.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# gegen die Zahlen der Referenz. Die Farben stammen aus `COLOR_BY_ICON_REF`, die Bilder aus
# `ICON_IMAGE_FILES` (nur die vier Item-PNGs); die Einträge für Holz und Bretter entfallen mit den
# Items (Beschluss 19).

const CONFIG_DIRECTORY: String = "res://src/config"
const ICON_CONFIG_PATH: String = "res://src/config/item_icon_config.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _icon(
	icon_ref: String, placeholder_color: Color = Color.RED, texture: Texture2D = null
) -> ItemIconDef:
	var icon_def := ItemIconDef.new()
	icon_def.icon_ref = icon_ref
	icon_def.placeholder_color = placeholder_color
	icon_def.texture = texture
	return icon_def


func _build_config(icons: Array[ItemIconDef]) -> ItemIconConfig:
	var config := ItemIconConfig.new()
	config.icons = icons
	return config


func _assert_color(actual: Color, expected_hex: String, description: String) -> void:
	assert_true(
		actual.is_equal_approx(Color(expected_hex)),
		"%s: erwartet %s, ist %s" % [description, expected_hex, actual.to_html()]
	)


# Config-Test (Regel 8)


func test_all_item_icon_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, ItemIconConfig)

	assert_gt(all_configs.size(), 0, "Keine ItemIconConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as ItemIconConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_placeholder_colors_are_the_ones_of_the_reference_project() -> void:
	# COLOR_BY_ICON_REF in ItemIcon.tsx (ohne Holz und Bretter), Ersatzfarbe "#999999".
	var config := load(ICON_CONFIG_PATH) as ItemIconConfig
	assert_not_null(config, "%s lässt sich nicht als ItemIconConfig laden" % ICON_CONFIG_PATH)
	if config == null:
		return

	var expected_colors: Dictionary[String, String] = {
		"ore-copper": "#c77b3b",
		"ore-iron": "#8d8d8d",
		"ore-mithril": "#6fb8c9",
		"ingot-copper": "#e08a3c",
		"ingot-iron": "#b0b0b0",
		"ingot-mithril": "#8fd8e8",
		"equip-head": "#7c5cff",
		"equip-chest": "#5c7cff",
		"equip-legs": "#5cbfff",
		"equip-weapon": "#ff5c5c",
		"equip-shoulders": "#5cffb8",
		"equip-hands": "#ffb85c",
		"equip-feet": "#c85cff",
		"equip-neck": "#ff5ca8",
		"equip-ring": "#ffe45c",
		"equip-frame": "#b87333",
		"bag-ore": "#5b4636",
		"bag-leather-backpack": "#4a3b2a",
		"bag-jewelry-box": "#6b2d5c",
		"bag-essence": "#2f5d62",
		"station-smelter": "#7a3320",
		"material-glow-coal": "#3d302d",
		"station-forge": "#475466",
		"station-jeweler": "#70578e",
		"material-bone-dust": "#b9af99",
		"material-spirit-essence": "#4691ba",
		"material-essence-small": "#b8a58c",
		"material-essence-medium": "#6fbf73",
		"material-essence-large": "#4f8fd9",
		"material-essence-splendid": "#9b6bd9",
		"material-essence-superior": "#e08a2c",
		"material-essence-glorious": "#f2cf4a",
		# PRD Barriere/Schwarzglut/Verderben 5 (neu, ohne Vorlage).
		"material-black-ember": "#400a12",
		# PRD Zauber, Auslöser, Runenwörter 6.2 (neu, ohne Vorlage; Bild seit Etappe 15).
		"material-rune-tablet": "#6b542e",
		# PRD Boss-Ressourcen und Unikate 4 (Item-Umbau Teil 3, Etappe 1).
		"material-hell-spark": "#4b2a7a",
		"material-frost-seal": "#2b5a75",
		"material-bound-soul": "#2e6b4a",
		"material-forbidden-page": "#6e5320",
	}
	for icon_ref in expected_colors:
		_assert_color(config.get_placeholder_color(icon_ref), expected_colors[icon_ref], icon_ref)
	assert_eq(config.icons.size(), expected_colors.size(), "genau diese Einträge")
	_assert_color(config.fallback_color, "#999999", "fallback_color")


func test_the_real_config_has_pictures_for_the_four_items_of_the_reference_project() -> void:
	# ICON_IMAGE_FILES in itemImages.config.ts: ore-copper, ore-iron, ingot-copper, ingot-iron.
	var config := load(ICON_CONFIG_PATH) as ItemIconConfig
	if config == null:
		fail_test("%s lässt sich nicht als ItemIconConfig laden" % ICON_CONFIG_PATH)
		return

	var expected_files: Dictionary[String, String] = {
		"ore-copper": "res://assets/items/copper_ore.png",
		"ore-iron": "res://assets/items/iron_ore.png",
		"ingot-copper": "res://assets/items/copper_ingot.png",
		"ingot-iron": "res://assets/items/iron_ingot.png",
	}
	for icon_ref in expected_files:
		var texture := config.get_texture(icon_ref)
		assert_not_null(texture, "%s hat kein Bild" % icon_ref)
		if texture != null:
			assert_eq(texture.resource_path, expected_files[icon_ref], icon_ref)
	for icon_ref: String in ["ore-mithril", "ingot-mithril", "equip-head", "equip-ring"]:
		assert_null(config.get_texture(icon_ref), "%s hat in der Referenz kein Bild" % icon_ref)


func test_the_rune_tablet_has_its_own_picture() -> void:
	# PRD Zauber, Auslöser, Runenwörter 6.2, Etappe 15: selbst gezeichnet
	# (tools/material_art/rune_tablet_icon.py).
	var config := load(ICON_CONFIG_PATH) as ItemIconConfig
	var texture := config.get_texture("material-rune-tablet")
	assert_not_null(texture)
	if texture != null:
		assert_eq(texture.resource_path, "res://assets/items/rune_tablet.png")
		assert_eq(texture.get_size(), Vector2(24, 24))


func test_the_four_boss_resources_have_their_own_pictures() -> void:
	# Item-Umbau Teil 3, Etappe 1: selbst gezeichnet (tools/material_art/boss_resource_icons.py).
	var config := load(ICON_CONFIG_PATH) as ItemIconConfig
	for item_name: String in ["hell_spark", "frost_seal", "bound_soul", "forbidden_page"]:
		var texture := config.get_texture("material-%s" % item_name.replace("_", "-"))
		assert_not_null(texture, item_name)
		if texture != null:
			assert_eq(texture.resource_path, "res://assets/items/%s.png" % item_name)
			assert_eq(texture.get_size(), Vector2(24, 24))


func test_every_real_item_has_an_icon_entry() -> void:
	# Sonst bliebe ein neues Item still beim grauen Platzhalter.
	var config := load(ICON_CONFIG_PATH) as ItemIconConfig
	var game_content := load(GAME_CONTENT_PATH) as GameContent
	if config == null or game_content == null:
		fail_test("Config oder Inhalt lassen sich nicht laden")
		return

	assert_gt(game_content.items.size(), 0)
	for item in game_content.items:
		assert_not_null(
			config.get_icon(item.icon_ref), "%s: icon_ref %s" % [item.id, item.icon_ref]
		)


# Nachschlagen


func test_an_unknown_icon_ref_has_the_fallback_color_and_no_picture() -> void:
	var config := _build_config([_icon("ore-copper", Color.RED)])
	config.fallback_color = Color.BLUE

	assert_null(config.get_icon("unknown"))
	assert_eq(config.get_placeholder_color("unknown"), Color.BLUE)
	assert_null(config.get_texture("unknown"))


func test_a_known_icon_ref_has_its_own_color_and_picture() -> void:
	var texture := PlaceholderTexture2D.new()
	var config := _build_config([_icon("ore-copper", Color.RED, texture)])

	assert_eq(config.get_placeholder_color("ore-copper"), Color.RED)
	assert_same(config.get_texture("ore-copper"), texture)


func test_an_icon_without_a_picture_has_no_texture() -> void:
	var config := _build_config([_icon("ore-iron", Color.GREEN)])

	assert_not_null(config.get_icon("ore-iron"))
	assert_null(config.get_texture("ore-iron"))


# validate()


func test_a_valid_config_has_no_problems() -> void:
	var config := _build_config([_icon("ore-copper"), _icon("ore-iron")])

	assert_eq(config.validate(), [] as Array[String])


func test_an_empty_icon_list_is_rejected() -> void:
	var config := _build_config([])

	assert_string_contains(" ".join(config.validate()), "icons ist leer")


func test_an_empty_icon_ref_is_rejected() -> void:
	var config := _build_config([_icon("")])

	assert_string_contains(" ".join(config.validate()), "icon_ref fehlt")


func test_a_duplicate_icon_ref_is_rejected() -> void:
	var config := _build_config([_icon("ore-copper"), _icon("ore-iron"), _icon("ore-copper")])

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "ore-copper")
	assert_string_contains(problems, "mehrfach")


func test_a_missing_entry_is_rejected() -> void:
	var config := _build_config([null])

	assert_string_contains(" ".join(config.validate()), "icons[0] fehlt")


func test_a_negative_border_width_is_rejected() -> void:
	var config := _build_config([_icon("ore-copper")])
	config.border_width_px = -1

	assert_string_contains(" ".join(config.validate()), "border_width_px")


func test_a_negative_corner_radius_is_rejected() -> void:
	var config := _build_config([_icon("ore-copper")])
	config.square_corner_radius_px = -1

	assert_string_contains(" ".join(config.validate()), "square_corner_radius_px")
