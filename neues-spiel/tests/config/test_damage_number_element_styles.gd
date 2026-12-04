extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Etappe 7): Schadenszahlen je Element. Normale Treffer haben
# die Farbe ihres Elements (Glut, Gletscher, Sturmgelb), Krits behalten ihre Krit-Farbe, Treffer auf
# eine Resistenz ihre gedämpfte. Ein Krit auf einen geschockten Gegner ist größer und hat ein
# eigenes Zeichen (nie nur Farbe).

const CONFIG_PATH: String = "res://src/config/damage_number_config.tres"

var _config: DamageNumberConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as DamageNumberConfig


func test_normal_hits_take_the_color_of_their_element() -> void:
	var normal := DamageNumberKind.Kind.DUNGEON_NORMAL
	assert_eq(
		_config.get_hit_style(normal, Element.Kind.FIRE, false).color, _config.fire_number_color
	)
	assert_eq(
		_config.get_hit_style(normal, Element.Kind.FROST, false).color, _config.frost_number_color
	)
	assert_eq(
		_config.get_hit_style(normal, Element.Kind.LIGHTNING, false).color,
		_config.lightning_number_color
	)
	assert_eq(
		_config.get_hit_style(normal, Element.Kind.NONE, false).color, _config.dungeon_normal_color
	)
	assert_eq(
		_config.get_hit_style(DamageNumberKind.Kind.BOSS_NORMAL, Element.Kind.FROST, false).color,
		_config.frost_number_color,
		"auch im Boss-Kampf"
	)


func test_weakness_keeps_its_marker_and_takes_the_element_color() -> void:
	var style := _config.get_hit_style(DamageNumberKind.Kind.DUNGEON_WEAK, Element.Kind.FIRE, false)

	assert_eq(style.color, _config.fire_number_color)
	assert_eq(style.prefix, _config.weakness_marker)


func test_crits_and_resisted_hits_keep_their_own_color() -> void:
	var crit := _config.get_hit_style(DamageNumberKind.Kind.DUNGEON_CRIT, Element.Kind.FROST, false)
	var resisted := _config.get_hit_style(
		DamageNumberKind.Kind.DUNGEON_RESISTED, Element.Kind.FROST, false
	)

	assert_eq(crit.color, _config.dungeon_crit_color)
	assert_eq(resisted.color, _config.dungeon_resisted_color)


func test_a_shock_crit_is_bigger_and_has_its_own_marker() -> void:
	var crit := DamageNumberKind.Kind.DUNGEON_WEAK_CRIT
	var plain := _config.get_hit_style(crit, Element.Kind.LIGHTNING, false)
	var shocked := _config.get_hit_style(crit, Element.Kind.LIGHTNING, true)

	assert_eq(shocked.font_size_px, roundi(plain.font_size_px * _config.shock_crit_size_factor))
	assert_gt(shocked.font_size_px, plain.font_size_px)
	assert_eq(shocked.prefix, _config.shock_crit_marker + _config.weakness_marker)
	assert_eq(shocked.color, plain.color)


func test_the_element_colors_differ_from_each_other_and_from_the_burn_ticks() -> void:
	var colors: Array[Color] = [
		_config.fire_number_color,
		_config.frost_number_color,
		_config.lightning_number_color,
		_config.burn_color,
		_config.dungeon_crit_color,
	]
	for first in colors.size():
		for second in range(first + 1, colors.size()):
			assert_ne(colors[first], colors[second])


func test_the_smallest_shown_amount_follows_the_decimals() -> void:
	assert_almost_eq(
		_config.get_smallest_shown_amount(), 0.5 / pow(10.0, _config.decimals), 0.000001
	)


func test_bad_values_are_rejected() -> void:
	var config := DamageNumberConfig.new()
	config.shock_crit_marker = ""
	config.shock_crit_size_factor = 0.5
	config.tick_number_interval_ms = -1.0

	assert_eq(config.validate().size(), 3)
