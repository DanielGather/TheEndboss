extends GutTest

# Neu (Fehler 05.12., Daniel): Im Runen-Fenster hatten die neueren Runen (Zielsuche, Sog, Blutmagie,
# Kettenzünder …) keine Wirkung, nur den Preis oder gar nichts. Die ersten sieben Runen beschreibt
# die `RuneUiConfig`, alle anderen ihr Effekt selbst (`describe_strength`, wie auf den Karten).

var _content: GameContent
var _ui: RuneUiConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_ui = _content.runes.ui


func _level_text(rune_id: StringName, level: int) -> String:
	return RuneTexts.describe_level(_content.runes.get_support_rune(rune_id), level, _ui)


## Der Preis-Teil einer Stufenzeile, aus der Config.
func _price_text(rune_id: StringName, level: int) -> String:
	var cost := _content.runes.get_support_rune(rune_id).get_damage_cost_percent(level)
	return " · Preis: −%d %% Schaden" % roundi(cost)


func test_every_rune_says_what_it_does_on_every_level() -> void:
	# Wunsch von Daniel, 05.12.2026: keine Notlösung wie „Glutgeist(er)“, die Zahl bestimmt das Wort.
	var makeshift_plural := RegEx.create_from_string("\\((e|er|en|n|s)\\)")
	for rune in _content.runes.support_runes:
		for level in range(1, rune.effects_by_level.size() + 1):
			var text := RuneTexts.describe_level(rune, level, _ui)
			assert_false(text.is_empty(), "%s Stufe %d" % [rune.id, level])
			assert_false(text.begins_with("Preis"), "%s Stufe %d: %s" % [rune.id, level, text])
			assert_null(makeshift_plural.search(text), "%s Stufe %d: %s" % [rune.id, level, text])


func test_newer_runes_name_their_effect_and_their_price() -> void:
	assert_eq(_level_text(&"vortex", 1), "Zieht Gegner 30 px zur Mitte · Preis: +10 % Abklingzeit")
	assert_eq(_level_text(&"lens", 1), "+25 % erhöhter Schaden, −25 % AOE-Radius")
	assert_eq(_level_text(&"branching", 1), "+1 Sprung" + _price_text(&"branching", 1))


func test_an_unleashed_newer_rune_names_its_effect_without_its_deduction() -> void:
	var unleashed := _content.runes.corruption.get_bonus(&"unleashed")
	var lens := _content.runes.get_support_rune(&"lens")

	assert_eq(RuneTexts.describe_level(lens, 1, _ui, unleashed), "+25 % Schaden")
