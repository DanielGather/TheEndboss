extends GutTest

# Portiert aus effects.config.ts (EFFECTS_CONFIG.damageNumbers und view25d, TheIdle) und den
# Aufrufen von `damageNumber` in EnemyController.ts und DungeonWorld.ts: die Arten der
# Schadenszahl im Dungeon. Treffer am Gegner (normal: #FFFFFF 22 px, Krit: #FFB020 32 px), Schaden
# an der Figur (#FF4040 24 px) und Heilung durch Lebensraub (#40E070 22 px); alle 750 ms, sie
# blenden sofort aus (kein voll sichtbarer Anteil wie im Boss-Kampf), steigen 44 und stehen genau
# an der übergebenen Stelle (der Aufrufer rechnet Kopf des Gegners und 50 über der Figur). Die
# Referenz hat dazu keinen Test.

const DamageNumberScene = preload("res://src/features/boss_arena/damage_number.tscn")
const CONFIG_PATH: String = "res://src/config/damage_number_config.tres"
const POSITION: Vector2 = Vector2(500.0, 400.0)


func _number(amount: float, kind: DamageNumberKind.Kind) -> DamageNumber:
	var number := DamageNumberScene.instantiate() as DamageNumber
	number.show_number(POSITION, amount, kind)
	return add_child_autofree(number) as DamageNumber


func _label_of(number: DamageNumber) -> Label:
	return number.get_node("%Label") as Label


func test_a_dungeon_hit_gets_the_crit_or_the_normal_kind() -> void:
	assert_eq(DamageNumberKind.for_dungeon_hit(true), DamageNumberKind.Kind.DUNGEON_CRIT)
	assert_eq(DamageNumberKind.for_dungeon_hit(false), DamageNumberKind.Kind.DUNGEON_NORMAL)


func test_the_real_config_has_the_dungeon_values_of_the_reference() -> void:
	var config := load(CONFIG_PATH) as DamageNumberConfig
	var expected := {
		DamageNumberKind.Kind.DUNGEON_NORMAL: [Color8(0xff, 0xff, 0xff), 22],
		DamageNumberKind.Kind.DUNGEON_CRIT: [Color8(0xff, 0xb0, 0x20), 32],
		DamageNumberKind.Kind.PLAYER_HIT: [Color8(0xff, 0x40, 0x40), 24],
		DamageNumberKind.Kind.HEAL: [Color8(0x40, 0xe0, 0x70), 22],
	}
	for kind: DamageNumberKind.Kind in expected:
		var style := config.get_style(kind)
		var values: Array = expected[kind]
		assert_eq(style.color, values[0], "Art %d" % kind)
		assert_eq(style.font_size_px, values[1], "Art %d" % kind)
		assert_eq(style.duration_ms, 750.0, "Art %d" % kind)
		assert_eq(style.fade_start_fraction, 0.0, "Art %d" % kind)
	assert_eq(config.player_number_offset_y_px, 50.0)


func test_a_dungeon_number_shows_its_amount_in_the_style_of_its_kind() -> void:
	var label := _label_of(_number(12.5, DamageNumberKind.Kind.DUNGEON_CRIT))

	assert_eq(label.text, "12,50")
	assert_eq(label.get_theme_color(&"font_color"), Color8(0xff, 0xb0, 0x20))
	assert_eq(label.get_theme_font_size(&"font_size"), 32)


func test_a_dungeon_number_starts_exactly_at_its_position_and_rises() -> void:
	var number := _number(3.0, DamageNumberKind.Kind.HEAL)
	assert_eq(number.position, POSITION)

	number.advance(375.0)

	assert_almost_eq(number.position.y, 400.0 - 22.0, 0.001)
	assert_almost_eq(number.modulate.a, 0.5, 0.001, "blendet von Anfang an aus")


func test_the_boss_number_keeps_its_spawn_offset() -> void:
	var number := DamageNumberScene.instantiate() as DamageNumber
	number.show_hit(POSITION, DamageRoll.create(1.0, false))
	add_child_autofree(number)

	assert_eq(number.position, POSITION - Vector2(0.0, 30.0))


func test_a_dungeon_font_size_below_one_and_a_bad_offset_are_rejected() -> void:
	for property_name: String in [
		"dungeon_normal_font_size_px",
		"dungeon_crit_font_size_px",
		"player_hit_font_size_px",
		"heal_font_size_px",
	]:
		var config := DamageNumberConfig.new()
		config.set(property_name, 0)
		assert_string_contains(" ".join(config.validate()), property_name)
	var config := DamageNumberConfig.new()
	config.dungeon_duration_ms = 0.0
	config.player_number_offset_y_px = NAN
	var problems := " ".join(config.validate())
	assert_string_contains(problems, "dungeon_duration_ms")
	assert_string_contains(problems, "player_number_offset_y_px")


# Neu (PRD Elemente und Zustände 5.3, Etappe 2): Ein Treffer auf eine Schwäche zeigt „▲“ vor der
# Zahl, einer auf eine Resistenz „▼“ und eine gedämpfte Farbe. Nie nur über Farbe unterscheiden.


func test_a_dungeon_hit_gets_the_kind_of_its_element_factor() -> void:
	var expected := {
		[false, 1.25]: DamageNumberKind.Kind.DUNGEON_WEAK,
		[true, 1.25]: DamageNumberKind.Kind.DUNGEON_WEAK_CRIT,
		[false, 0.75]: DamageNumberKind.Kind.DUNGEON_RESISTED,
		[true, 0.75]: DamageNumberKind.Kind.DUNGEON_RESISTED_CRIT,
		[false, 1.0]: DamageNumberKind.Kind.DUNGEON_NORMAL,
		[true, 1.0]: DamageNumberKind.Kind.DUNGEON_CRIT,
	}
	for case: Array in expected:
		assert_eq(
			DamageNumberKind.for_dungeon_hit(case[0], false, case[1]), expected[case], str(case)
		)
	assert_eq(
		DamageNumberKind.for_dungeon_hit(false, true, 1.25),
		DamageNumberKind.Kind.DUNGEON_BURN,
		"ein Takt bleibt ein Takt"
	)


func test_a_weakness_shows_its_marker_in_the_color_of_the_hit() -> void:
	var config := load(CONFIG_PATH) as DamageNumberConfig

	var weak := _label_of(_number(12.5, DamageNumberKind.Kind.DUNGEON_WEAK))
	var weak_crit := _label_of(_number(12.5, DamageNumberKind.Kind.DUNGEON_WEAK_CRIT))

	assert_eq(weak.text, config.weakness_marker + "12,50")
	assert_eq(weak.get_theme_color(&"font_color"), config.dungeon_normal_color)
	assert_eq(weak_crit.text, config.weakness_marker + "12,50")
	assert_eq(weak_crit.get_theme_color(&"font_color"), config.dungeon_crit_color)
	assert_eq(weak_crit.get_theme_font_size(&"font_size"), config.dungeon_crit_font_size_px)


func test_a_resistance_shows_its_marker_in_a_muted_color() -> void:
	var config := load(CONFIG_PATH) as DamageNumberConfig

	var resisted := _label_of(_number(7.5, DamageNumberKind.Kind.DUNGEON_RESISTED))
	var resisted_crit := _label_of(_number(7.5, DamageNumberKind.Kind.DUNGEON_RESISTED_CRIT))

	assert_eq(resisted.text, config.resistance_marker + "7,50")
	assert_eq(resisted.get_theme_color(&"font_color"), config.dungeon_resisted_color)
	assert_ne(config.dungeon_resisted_color, config.dungeon_normal_color)
	assert_eq(resisted_crit.text, config.resistance_marker + "7,50")
	assert_eq(resisted_crit.get_theme_color(&"font_color"), config.dungeon_resisted_crit_color)
	assert_ne(config.dungeon_resisted_crit_color, config.dungeon_crit_color)
	assert_eq(resisted_crit.get_theme_font_size(&"font_size"), config.dungeon_crit_font_size_px)


func test_the_real_markers_are_the_triangles_of_the_prd_and_the_font_has_them() -> void:
	var config := load(CONFIG_PATH) as DamageNumberConfig
	var label := _label_of(_number(1.0, DamageNumberKind.Kind.DUNGEON_WEAK))
	var font := label.get_theme_font(&"font")

	assert_eq(config.weakness_marker, "▲")
	assert_eq(config.resistance_marker, "▼")
	for marker: String in [config.weakness_marker, config.resistance_marker]:
		assert_true(font.has_char(marker.unicode_at(0)), "Schrift kennt %s" % marker)


func test_an_empty_marker_is_rejected() -> void:
	var config := DamageNumberConfig.new()
	config.weakness_marker = ""
	config.resistance_marker = ""

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "weakness_marker")
	assert_string_contains(problems, "resistance_marker")
