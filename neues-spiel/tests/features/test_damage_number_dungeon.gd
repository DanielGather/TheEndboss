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
