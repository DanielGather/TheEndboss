extends GutTest
## Die Anzeige der `GearAffixConfig` (Etappe 10): Zeilen-Vorlagen, Tier-Farben und ihr Kontrast auf
## dem Infokasten. Ablehnungsfälle an einer Kopie der echten Config.

const CONFIG_PATH: String = "res://src/config/gear/gear_affix_config.tres"

var config: GearAffixConfig


func before_all() -> void:
	config = load(CONFIG_PATH) as GearAffixConfig


func _copy() -> GearAffixConfig:
	return config.duplicate(true) as GearAffixConfig


func test_a_row_format_needs_its_placeholders() -> void:
	var built := _copy()
	built.stat_line_format = "{name}"
	built.tier_format = "(T{tier})"

	var problems := built.validate()

	assert_has(problems, 'stat_line_format braucht den Platzhalter "{value}".')
	assert_has(problems, 'tier_format braucht den Platzhalter "{min}".')


func test_there_must_be_six_tier_colours() -> void:
	var built := _copy()
	built.tier_colors.remove_at(0)

	assert_has(built.validate(), "tier_colors braucht 6 Farben (hat 5).")


func test_a_tier_colour_too_dark_for_the_tooltip_is_rejected() -> void:
	var built := _copy()
	built.tier_colors[5] = Color(0.2, 0.2, 0.2)

	assert_true(
		built.validate().any(func(problem: String) -> bool: return problem.begins_with("T6: "))
	)


func test_the_tier_colours_of_the_real_config_are_readable_on_the_tooltip() -> void:
	var background := config.get_tooltip_background_over_white()
	for tier in range(1, GearAffixDef.TIER_COUNT + 1):
		assert_gte(ColorContrast.ratio(config.get_tier_color(tier), background), 4.5, "T%d" % tier)


## Der Hintergrund, gegen den die Farben geprüft werden, ist der des Infokastens im Theme.
func test_the_tooltip_background_is_the_one_of_the_theme() -> void:
	var theme := load("res://src/ui/theme.tres") as Theme
	var panel := theme.get_stylebox(&"panel", &"TooltipPanel") as StyleBoxFlat

	assert_eq(config.tooltip_background_color, panel.bg_color)


## Die Tier-Farben sind eine Familie für sich: Keine liegt im Farbton nah an einer Qualitätsfarbe
## (die Namen tragen schon die Qualitätsfarbe).
func test_the_tier_colours_differ_in_hue_from_the_quality_colours() -> void:
	var quality := load("res://src/config/crafting/quality_config.tres") as QualityConfig
	for tier in range(1, GearAffixDef.TIER_COUNT + 1):
		var tier_color := config.get_tier_color(tier)
		for quality_def in quality.tiers:
			if quality_def.color.s < 0.1:
				continue
			var distance := absf(tier_color.h - quality_def.color.h)
			distance = minf(distance, 1.0 - distance)
			assert_gt(distance, 0.05, "T%d gegen %s" % [tier, quality_def.display_name])
