extends GutTest

# Portiert aus BossMinigamePanel.tsx, BossArenaScreen.tsx und BossLootChoice.tsx (TheIdle), ohne
# TS-Test für die Config (die Referenz schreibt die Texte fest in die Komponenten): "Sieg!",
# "Niederlage", "Warlock ist besiegt.", "Versuch es erneut.", "Zurück", "Wähle eine Beute:",
# "Auswählen", "<Name> liegt jetzt im Lager." und den Hinweistext. Der Hinweistext ist hier
# korrigiert (Beschluss 13): Die Referenz sagt "Linksklick oder Leertaste zum Werfen", im Code
# feuert aber nur der Linksklick, die Leertaste ist Blink. Die Tasten setzt `InputActionText` aus
# der InputMap ein (Regel 3), der Text steht nur als Vorlage hier. Neu: "Wiederholen" und der
# Hinweis, dass die Beute nur bis zum Verlassen des Bildschirms offen bleibt.
# Die Meldung bei vollem Lager kommt wie in der Referenz aus der Domain (`plan_boss_loot_claim`).
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Texte.

const CONFIG_DIRECTORY: String = "res://src/config"
const UI_CONFIG_PATH: String = "res://src/config/boss_encounter_ui_config.tres"

const TEXT_PROPERTIES: Array[String] = [
	"boss_name",
	"victory_title",
	"defeat_title",
	"defeat_text",
	"retry_button",
	"back_button",
	"loot_prompt",
	"choose_button",
	"claim_failed_note",
]


func test_all_boss_encounter_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, BossEncounterUiConfig)

	assert_gt(
		all_configs.size(), 0, "Keine BossEncounterUiConfig-.tres unter %s" % CONFIG_DIRECTORY
	)
	for config in all_configs:
		assert_eq(
			(config as BossEncounterUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_texts_of_the_reference_project() -> void:
	var config := load(UI_CONFIG_PATH) as BossEncounterUiConfig
	assert_not_null(config, "%s lässt sich nicht als BossEncounterUiConfig laden" % UI_CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.victory_title, "Sieg!")
	assert_eq(config.defeat_title, "Niederlage")
	assert_eq(config.victory_format % config.boss_name, "Warlock ist besiegt.")
	assert_eq(config.defeat_text, "Versuch es erneut.")
	assert_eq(config.back_button, "Zurück")
	assert_eq(config.loot_prompt, "Wähle eine Beute:")
	assert_eq(config.choose_button, "Auswählen")
	assert_eq(config.claimed_format % "Warlock-Ring", "Warlock-Ring liegt jetzt im Lager.")


func test_the_real_config_has_the_new_texts_of_the_godot_version() -> void:
	var config := load(UI_CONFIG_PATH) as BossEncounterUiConfig

	assert_eq(config.retry_button, "Wiederholen")
	assert_eq(
		config.claim_failed_note, "Die Beute bleibt offen, bis du diesen Bildschirm verlässt."
	)


func test_the_icon_of_a_loot_card_is_larger_than_in_the_reference_like_the_rest_of_the_ui() -> void:
	# Referenz: 40 px bei 16 px Schrift; hier 24 px Schrift (Faktor 1,5): 60.
	var config := load(UI_CONFIG_PATH) as BossEncounterUiConfig

	assert_eq(config.loot_icon_size_px, 60)


func test_a_loot_icon_size_of_zero_or_less_is_rejected() -> void:
	var config := BossEncounterUiConfig.new()

	config.loot_icon_size_px = 0
	assert_string_contains(" ".join(config.validate()), "loot_icon_size_px")

	config.loot_icon_size_px = -8
	assert_string_contains(" ".join(config.validate()), "loot_icon_size_px")


func test_the_hint_names_the_real_controls_fireball_with_the_left_click_and_blink_with_space(
) -> void:
	# Beschluss 13: Linksklick = Feuerball, Leertaste = Blink (die Referenz sagte "Linksklick oder
	# Leertaste zum Werfen"). Vier Platzhalter, in dieser Reihenfolge: Bewegen, Feuerball, Blink,
	# Verlassen.
	var config := load(UI_CONFIG_PATH) as BossEncounterUiConfig

	var hint := config.hint_format % ["WASD", "Linksklick", "Leertaste", "Esc"]

	assert_string_contains(hint, "Bewegen: WASD")
	assert_string_contains(hint, "Feuerball: Linksklick")
	assert_string_contains(hint, "Blink: Leertaste")
	assert_string_contains(hint, "Verlassen: Esc")
	assert_false(hint.contains("Werfen"), "der veraltete Text der Referenz")


func test_a_default_config_has_no_problems() -> void:
	assert_eq(BossEncounterUiConfig.new().validate(), [] as Array[String])


func test_an_empty_text_is_rejected() -> void:
	for property_name in TEXT_PROPERTIES:
		var config := BossEncounterUiConfig.new()
		config.set(property_name, "")

		assert_string_contains(" ".join(config.validate()), property_name)


func test_the_victory_text_needs_the_boss_name_placeholder() -> void:
	var config := BossEncounterUiConfig.new()
	config.victory_format = "Der Boss ist besiegt."

	assert_string_contains(" ".join(config.validate()), "victory_format")


func test_the_victory_text_with_more_than_one_placeholder_is_rejected() -> void:
	# Ein zweiter Platzhalter bräche erst beim Einsetzen ("%s" mit einem Wert), nicht beim Laden.
	var config := BossEncounterUiConfig.new()
	config.victory_format = "%s ist besiegt, %s."

	assert_string_contains(" ".join(config.validate()), "victory_format")


func test_the_claimed_text_needs_the_item_name_placeholder() -> void:
	var config := BossEncounterUiConfig.new()
	config.claimed_format = "Es liegt jetzt im Lager."

	assert_string_contains(" ".join(config.validate()), "claimed_format")


func test_the_claimed_text_with_more_than_one_placeholder_is_rejected() -> void:
	var config := BossEncounterUiConfig.new()
	config.claimed_format = "%s liegt jetzt im %s."

	assert_string_contains(" ".join(config.validate()), "claimed_format")


func test_the_hint_needs_four_placeholders_for_the_keys() -> void:
	var config := BossEncounterUiConfig.new()

	config.hint_format = "Bewegen: %s, Feuerball: %s, Blink: %s"
	assert_string_contains(" ".join(config.validate()), "hint_format")

	config.hint_format = "Bewegen: %s, Feuerball: %s, Blink: %s, Verlassen: %s, Extra: %s"
	assert_string_contains(" ".join(config.validate()), "hint_format")
