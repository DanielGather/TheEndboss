extends GutTest

# Neu (Nachbesserung 6 zu PRD Zauber, Auslöser, Runenwörter 4.8): Mit Gebändigter Glut nennt der
# Tooltip eines Runenplatzes, dass der Nachteil eines zweischneidigen Zusatzbonus nicht wirkt
# (vorher stand dort nur der Name des Bonus, als wirke der Nachteil weiter).

var _ui: RuneUiConfig
var _corruption: RuneCorruptionConfig


func before_all() -> void:
	var content := SaveFixture.load_content()
	_ui = content.runes.ui
	_corruption = content.runes.corruption


func _rules(tames: bool) -> StaffRuneRules:
	var rules := StaffRuneRules.new()
	rules.tames_corruption = tames
	return rules


func test_a_double_edged_bonus_gets_the_hint_with_tamed_ember() -> void:
	var bloodletting := _corruption.get_bonus(&"bloodletting")

	var hint := RuneTexts.describe_tamed_hint(bloodletting, _rules(true), _ui)

	assert_true(bloodletting.is_double_edged)
	assert_eq(hint, _ui.tamed_bonus_hint_format.format({"bonus": bloodletting.display_name}))
	assert_string_contains(hint, bloodletting.display_name)


func test_no_hint_without_the_rule_for_common_bonuses_or_without_bonus() -> void:
	var bloodletting := _corruption.get_bonus(&"bloodletting")
	var common: CorruptionBonusDef = null
	for bonus in _corruption.bonuses:
		if not bonus.is_double_edged:
			common = bonus
			break

	assert_eq(RuneTexts.describe_tamed_hint(bloodletting, _rules(false), _ui), "")
	assert_eq(RuneTexts.describe_tamed_hint(bloodletting, null, _ui), "")
	assert_eq(RuneTexts.describe_tamed_hint(common, _rules(true), _ui), "")
	assert_eq(RuneTexts.describe_tamed_hint(null, _rules(true), _ui), "")


func test_the_hint_text_is_valid() -> void:
	assert_eq(_ui.validate(), [] as Array[String])
