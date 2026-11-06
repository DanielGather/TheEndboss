extends GutTest

# Portiert aus inventoryGridUi.config.ts (TheIdle), ohne TS-Test (die Referenz hat keinen dafür).
# Dort sind es sechs Objekte: `GRID_SIZE_UI` (Zellgröße 44, Symbol beim Ziehen 28),
# `GRID_ROTATION_UI` (Taste R und `clickMaxMovementPx`; hier die Action `rotate_item`,
# Beschlüsse 11 und 38),
# `GRID_TILE_UI` (Zellfarben, Rahmen des aktiven Rasters, Abdunkelung beim Ziehen),
# `GRID_UPGRADE_UI` (Farbe und Größe der Stufenmarke, die Texte stehen in `UpgradeUiConfig`),
# `GRID_TOOLTIP_UI` (Breite, Farben, `noStatsText`; Abstand, Rand und `zIndex` setzt Godot) und
# `GRID_PREVIEW_UI` (Vorschau gültig und ungültig). Hier die Config-Resource `InventoryGridUiConfig`
# (Beschluss 40: Farben und Maße in einer Config, nicht im Code). Dazu kommen Werte, die die
# Referenz in `index.css` stehen hat (`.item-grid`: Rahmen 2 px, Linien 1 px, Farbe
# `--panel-border` #2c303c) und die beiden Titel der Raster aus `InventoryGrids.tsx`.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# gegen die Zahlen der Referenz (Defaults stehen nicht in der `.tres`, PATTERNS 1).

const CONFIG_DIRECTORY: String = "res://src/config"
const GRID_UI_CONFIG_PATH: String = "res://src/config/inventory_grid_ui_config.tres"


func test_all_inventory_grid_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, InventoryGridUiConfig)

	assert_gt(
		all_configs.size(), 0, "Keine InventoryGridUiConfig-.tres unter %s" % CONFIG_DIRECTORY
	)
	for config in all_configs:
		assert_eq(
			(config as InventoryGridUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_sizes_of_the_reference_project() -> void:
	# GRID_SIZE_UI: cellSizePx 44, floatingIconSizePx 28.
	var config := load(GRID_UI_CONFIG_PATH) as InventoryGridUiConfig
	assert_not_null(
		config, "%s lässt sich nicht als InventoryGridUiConfig laden" % GRID_UI_CONFIG_PATH
	)
	if config == null:
		return

	assert_eq(config.cell_size_px, 44)
	assert_eq(config.drag_icon_size_px, 28)


func test_the_icon_sizes_in_the_cell_and_in_the_tooltip_are_their_own_values() -> void:
	# Die Referenz zeichnet das Symbol als Text (Emoji) in Schriftgröße; hier ist es ein Bild
	# (`ItemIcon`) mit eigener Größe: 28 px in der Zelle (so groß wie das Symbol beim Ziehen, aber
	# ein eigener Wert, Beschluss 40) und 24 px im Tooltip (so groß wie das Material-Symbol).
	var config := load(GRID_UI_CONFIG_PATH) as InventoryGridUiConfig

	assert_eq(config.cell_icon_size_px, 28)
	assert_eq(config.tooltip_icon_size_px, 24)


func test_the_real_config_has_the_tile_colors_of_the_reference_project() -> void:
	# GRID_TILE_UI: background #2b3042, borderColor #4a5170, hoverBackground #3a4263,
	# hoverBorderColor #8a94c4, selectedBorderColor #ffd54f, activeGridBorderColor #4caf50,
	# draggedOpacity 0.3.
	var config := load(GRID_UI_CONFIG_PATH) as InventoryGridUiConfig

	assert_eq(config.tile_background, Color("#1e2638"))
	assert_eq(config.tile_border_color, Color("#3a4660"))
	assert_eq(config.hover_background, Color("#2a3550"))
	assert_eq(config.hover_border_color, Color("#7b8fc0"))
	assert_eq(config.selected_border_color, Color("#ffd54f"))
	assert_eq(config.active_grid_border_color, Color("#34d399"))
	assert_almost_eq(config.dragged_opacity, 0.3, 0.0001)


func test_the_real_config_has_the_tile_border_width_of_the_reference_project() -> void:
	# index.css, .item-grid__tile: border: 1px solid (innerhalb der Zelle, `box-sizing: border-box`).
	var config := load(GRID_UI_CONFIG_PATH) as InventoryGridUiConfig

	assert_eq(config.tile_border_width_px, 1)


func test_the_real_config_has_the_preview_colors_of_the_reference_project() -> void:
	# GRID_PREVIEW_UI: validColor rgba(76, 175, 80, 0.5), invalidColor rgba(224, 92, 92, 0.5).
	var config := load(GRID_UI_CONFIG_PATH) as InventoryGridUiConfig

	assert_true(
		config.preview_valid_color.is_equal_approx(Color(76 / 255.0, 175 / 255.0, 80 / 255.0, 0.5))
	)
	assert_true(
		config.preview_invalid_color.is_equal_approx(
			Color(224 / 255.0, 92 / 255.0, 92 / 255.0, 0.5)
		)
	)


func test_the_preview_colors_are_half_transparent_and_differ() -> void:
	var config := load(GRID_UI_CONFIG_PATH) as InventoryGridUiConfig

	assert_almost_eq(config.preview_valid_color.a, 0.5, 0.01)
	assert_almost_eq(config.preview_invalid_color.a, 0.5, 0.01)
	assert_ne(config.preview_valid_color, config.preview_invalid_color)
	assert_gt(config.preview_valid_color.g, config.preview_valid_color.r, "gültig ist grün")
	assert_gt(config.preview_invalid_color.r, config.preview_invalid_color.g, "ungültig ist rot")


func test_the_real_config_has_the_upgrade_badge_of_the_reference_project() -> void:
	# GRID_UPGRADE_UI: badgeColor #ffd54f, badgeFontSizePx 11. Die Größe ist bewusst anders: Die
	# Referenz setzt 11 px bei einer Grundschrift von 16 px, das Theme hier hat 24 px (Faktor 1,5);
	# 11 px waren bei 1280x720 nur noch ein Punkt (Beschluss 40, NOTES).
	var config := load(GRID_UI_CONFIG_PATH) as InventoryGridUiConfig

	assert_eq(config.upgrade_badge_color, Color("#ffd54f"))
	assert_eq(config.upgrade_badge_font_size_px, 16)


func test_the_real_config_has_the_badge_outline_and_inset_of_the_reference_project() -> void:
	# index.css, .item-grid__upgrade-badge: right 2px, bottom 1px (hier ein Wert, 2 px),
	# text-shadow: 0 0 2px #000 (ein schwarzer Umriss von 2 px).
	var config := load(GRID_UI_CONFIG_PATH) as InventoryGridUiConfig

	assert_eq(config.upgrade_badge_outline_color, Color.BLACK)
	assert_eq(config.upgrade_badge_outline_px, 2)
	assert_eq(config.upgrade_badge_inset_px, 2)


func test_the_real_config_has_the_grid_frame_of_the_reference_project() -> void:
	# index.css, .item-grid: border 2px solid var(--panel-border) (#2c303c), Linien 1 px in
	# derselben Farbe.
	var config := load(GRID_UI_CONFIG_PATH) as InventoryGridUiConfig

	assert_eq(config.grid_border_width_px, 2)
	assert_eq(config.grid_line_width_px, 1)
	assert_eq(config.grid_line_color, Color("#262e3f"))
	assert_eq(config.grid_border_color, Color("#262e3f"))


func test_the_real_config_has_the_tooltip_text_of_the_reference_project() -> void:
	# GRID_TOOLTIP_UI: noStatsText "Keine Werte". Nicht übernommen, weil Godot den Tooltip selbst
	# dimensioniert und setzt: maxWidthPx, offsetPx, screenMarginPx und zIndex; Farben und Rahmen
	# stehen im Theme (TooltipPanel).
	var config := load(GRID_UI_CONFIG_PATH) as InventoryGridUiConfig

	assert_eq(config.no_stats_text, "Keine Werte")


func test_the_real_config_has_the_titles_of_the_reference_project() -> void:
	# InventoryGrids.tsx, GRID_TITLES.
	var config := load(GRID_UI_CONFIG_PATH) as InventoryGridUiConfig

	assert_eq(config.active_grid_title, "Aktives Raster (Werte zählen)")
	assert_eq(config.storage_grid_title, "Lager (Reserve, Werte zählen nicht)")


func test_the_real_config_has_a_german_hint_with_a_key_placeholder() -> void:
	# Die Referenz sagt: "Item ziehen, um es zu verschieben. Beim Ziehen mit R drehen, ein Klick
	# dreht auf der Stelle." Der Klick entfällt (Beschluss 11), die Taste kommt aus der InputMap.
	var config := load(GRID_UI_CONFIG_PATH) as InventoryGridUiConfig

	assert_eq(
		config.hint_format % "R", "Item ziehen, um es zu verschieben. Beim Ziehen mit R drehen."
	)


func test_a_failed_move_message_names_the_reason() -> void:
	# InventoryGrids.tsx: "Verschieben fehlgeschlagen: {gridError}".
	var config := load(GRID_UI_CONFIG_PATH) as InventoryGridUiConfig

	assert_eq(
		config.move_failed_format % "Das Item überlappt ein anderes Item.",
		"Verschieben fehlgeschlagen: Das Item überlappt ein anderes Item."
	)


func test_a_default_config_has_no_problems() -> void:
	assert_eq(InventoryGridUiConfig.new().validate(), [] as Array[String])
