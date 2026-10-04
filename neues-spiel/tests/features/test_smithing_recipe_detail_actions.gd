extends SmithingDetailTestCase

# Neu, ohne TS-Vorlage: der Herstellen-Knopf des Schmiede-Details und die Meldungen darunter
# (RecipeDetail.tsx in TheIdle zeigt `craftPlan.message` neben dem Knopf). Ist das Rezept nicht
# herstellbar, ist der Knopf aus und darunter steht die Meldung der Domain (`plan_smithing_craft`:
# `SMITHING_LEVEL_TOO_LOW`, `SMITHING_MISSING_MATERIALS`, `SMITHING_STORAGE_FULL`). Kopf, Werte und
# Material: test_smithing_recipe_detail.gd.

# Knopf und Grund


func test_the_button_says_make() -> void:
	_show("craft_iron_hat", {})

	assert_eq(_craft_button().text, "Herstellen")


func test_a_craftable_recipe_has_an_enabled_button_and_no_reason() -> void:
	_show("craft_iron_hat", {"ingot_copper": 3})

	assert_false(_craft_button().disabled)
	assert_false(_label("BlockedLabel").visible)


func test_each_reason_disables_the_button_and_shows_the_message_of_the_domain() -> void:
	var reasons: Dictionary[String, String] = {
		ErrorCodes.SMITHING_LEVEL_TOO_LOW: "Benötigt Schmiede-Level 5",
		ErrorCodes.SMITHING_MISSING_MATERIALS: "Nicht genug Material",
		ErrorCodes.SMITHING_STORAGE_FULL: "Das Lager ist voll",
	}
	for blocking_code in reasons:
		_show("craft_iron_hat", {}, Outcome.failure(blocking_code, reasons[blocking_code]))

		assert_true(_craft_button().disabled, blocking_code)
		assert_true(_label("BlockedLabel").visible, blocking_code)
		assert_eq(_label("BlockedLabel").text, reasons[blocking_code], blocking_code)


func test_the_reason_stands_below_the_button() -> void:
	var button := _craft_button()
	var reason := _label("BlockedLabel")

	assert_eq(reason.get_parent(), button.get_parent(), "in derselben Spalte")
	assert_gt(reason.get_index(), button.get_index(), "hinter dem Knopf, also darunter")
	assert_true(button.get_parent() is VBoxContainer)


func test_the_reason_goes_away_when_the_recipe_becomes_craftable() -> void:
	_show("craft_iron_hat", {}, Outcome.failure(ErrorCodes.SMITHING_MISSING_MATERIALS, "x"))
	_show("craft_iron_hat", {"ingot_copper": 3})

	assert_false(_craft_button().disabled)
	assert_false(_label("BlockedLabel").visible)


func test_pressing_the_button_asks_for_the_recipe() -> void:
	_show("craft_iron_hat", {"ingot_copper": 3})

	_craft_button().pressed.emit()

	assert_signal_emitted_with_parameters(detail, "craft_requested", ["craft_iron_hat"])


# Meldung nach dem Herstellen


func test_feedback_is_shown_and_can_be_cleared() -> void:
	_show("craft_iron_hat", {})
	assert_false(_label("FeedbackLabel").visible, "zuerst keine Meldung")

	detail.show_feedback("Kupferhut hergestellt, +30 XP.", false)

	assert_true(_label("FeedbackLabel").visible)
	assert_eq(_label("FeedbackLabel").text, "Kupferhut hergestellt, +30 XP.")
	assert_eq(_label("FeedbackLabel").theme_type_variation, &"AccentLabel")

	detail.clear_feedback()

	assert_false(_label("FeedbackLabel").visible)


func test_an_error_message_is_shown_in_red() -> void:
	_show("craft_iron_hat", {})

	detail.show_feedback("Das Lager ist voll", true)

	assert_eq(_label("FeedbackLabel").theme_type_variation, &"DangerLabel")


func test_showing_the_recipe_again_keeps_the_feedback() -> void:
	_show("craft_iron_hat", {"ingot_copper": 3})
	detail.show_feedback("fertig", false)

	_show("craft_iron_hat", {})

	assert_true(_label("FeedbackLabel").visible)
	assert_eq(_label("FeedbackLabel").text, "fertig")
