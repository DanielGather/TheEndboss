extends GutTest

# Neu, ohne Vorbild in TheIdle: Die Fähigkeitenleiste zeigt je Platz der `AbilityBarConfig` einen
# Rahmen mit Symbol (Bild oder Ersatzzeichen) und darunter die Taste aus der InputMap (Regel 3). Ein
# freier Platz ist abgeblendet. Klingt eine Fähigkeit ab, deckt eine Fläche das Symbol ab (Anteil =
# Fortschritt der Abklingzeit), ab `min_remaining_text_ms` mit der Restzeit in ganzen Sekunden.

const AbilityBarScene = preload("res://src/ui/ability_bar.tscn")

var bar: AbilityBar


func before_each() -> void:
	bar = add_child_autofree(AbilityBarScene.instantiate()) as AbilityBar


func _slot_of(ability: AbilityBarSlotDef.Ability) -> AbilitySlot:
	return bar.find_slot(ability)


func _overlay_of(slot: AbilitySlot) -> ColorRect:
	return slot.get_node("%CooldownOverlay") as ColorRect


func _cooldown_text_of(slot: AbilitySlot) -> Label:
	return slot.get_node("%CooldownLabel") as Label


func _started_cooldown(base_cooldown_s: float) -> AbilityCooldown:
	var cooldown := AbilityCooldown.new()
	cooldown.start(base_cooldown_s, 0.0)
	return cooldown


func test_the_bar_has_a_slot_for_every_entry_of_the_config_in_its_order() -> void:
	var slots := bar.get_slots()

	assert_eq(slots.size(), bar.config.slots.size())
	for slot_index in slots.size():
		assert_eq(slots[slot_index].get_slot_def(), bar.config.slots[slot_index])
		assert_eq(slots[slot_index].get_index(), slot_index, "Reihenfolge von links nach rechts")


func test_every_slot_names_its_key_from_the_input_map() -> void:
	var key_texts: Array[String] = []
	for slot in bar.get_slots():
		key_texts.append((slot.get_node("%KeyLabel") as Label).text)

	assert_eq(key_texts, ["Linksklick", "Rechtsklick", "Leertaste", "1", "2", "3"] as Array[String])


func test_the_fireball_shows_its_picture() -> void:
	var fireball_slot := _slot_of(AbilityBarSlotDef.Ability.START_SPELL)
	var icon := fireball_slot.get_node("%Icon") as TextureRect

	assert_true(icon.visible)
	assert_eq(icon.texture, fireball_slot.get_slot_def().icon)
	assert_false((fireball_slot.get_node("%Placeholder") as Label).visible)


func test_blink_without_a_picture_shows_its_placeholder() -> void:
	var blink_slot := _slot_of(AbilityBarSlotDef.Ability.BLINK)
	var placeholder := blink_slot.get_node("%Placeholder") as Label

	assert_true(placeholder.visible)
	assert_eq(placeholder.text, "»")
	assert_false((blink_slot.get_node("%Icon") as TextureRect).visible)


func test_a_free_slot_is_dimmed_and_shows_no_symbol() -> void:
	var free_slot := bar.get_slots()[3]
	var frame := free_slot.get_node("%Frame") as Control

	assert_false(free_slot.get_slot_def().has_ability())
	assert_almost_eq(frame.modulate.a, bar.config.empty_slot_alpha, 0.0001)
	assert_false((free_slot.get_node("%Icon") as TextureRect).visible)
	assert_false((free_slot.get_node("%Placeholder") as Label).visible)
	assert_eq(_slot_of(AbilityBarSlotDef.Ability.START_SPELL).get_node("%Frame").modulate.a, 1.0)


func test_every_frame_is_square_with_the_size_of_the_config() -> void:
	var expected_size := Vector2(bar.config.slot_size_px, bar.config.slot_size_px)

	for slot in bar.get_slots():
		assert_eq((slot.get_node("%Frame") as Control).custom_minimum_size, expected_size)


func test_a_ready_ability_has_no_cover_and_no_number() -> void:
	bar.show_cooldown(AbilityBarSlotDef.Ability.BLINK, AbilityCooldown.new())

	var blink_slot := _slot_of(AbilityBarSlotDef.Ability.BLINK)
	assert_false(_overlay_of(blink_slot).visible)
	assert_false(_cooldown_text_of(blink_slot).visible)


func test_a_cooldown_covers_the_symbol_by_its_progress_and_shows_the_seconds() -> void:
	# 5 s gestartet, 1,5 s vergangen: 3,5 s übrig (aufgerundet "4"), 70 % bedeckt.
	var cooldown := _started_cooldown(5.0)
	cooldown.tick(1500.0)

	bar.show_cooldown(AbilityBarSlotDef.Ability.BLINK, cooldown)

	var blink_slot := _slot_of(AbilityBarSlotDef.Ability.BLINK)
	assert_true(_overlay_of(blink_slot).visible)
	assert_almost_eq(_overlay_of(blink_slot).anchor_top, 0.3, 0.0001)
	assert_eq(_overlay_of(blink_slot).color, bar.config.cooldown_overlay_color)
	assert_true(_cooldown_text_of(blink_slot).visible)
	assert_eq(_cooldown_text_of(blink_slot).text, "4")


func test_a_short_cooldown_only_covers_the_symbol() -> void:
	# Der Feuerball mit 0,5 s: unter `min_remaining_text_ms` (1000) keine Zahl.
	bar.show_cooldown(AbilityBarSlotDef.Ability.START_SPELL, _started_cooldown(0.5))

	var fireball_slot := _slot_of(AbilityBarSlotDef.Ability.START_SPELL)
	assert_true(_overlay_of(fireball_slot).visible)
	assert_almost_eq(_overlay_of(fireball_slot).anchor_top, 0.0, 0.0001)
	assert_false(_cooldown_text_of(fireball_slot).visible)


func test_a_cooldown_shows_only_on_the_slot_of_its_ability() -> void:
	bar.show_cooldown(AbilityBarSlotDef.Ability.BLINK, _started_cooldown(5.0))

	for slot in bar.get_slots():
		var is_blink := slot.get_slot_def().ability == AbilityBarSlotDef.Ability.BLINK
		assert_eq(_overlay_of(slot).visible, is_blink, str(slot.get_slot_def().action))


func test_a_free_slot_is_no_slot_of_an_ability() -> void:
	assert_null(bar.find_slot(AbilityBarSlotDef.Ability.NONE))


func test_the_remaining_time_is_rounded_up_to_whole_seconds_from_the_threshold() -> void:
	assert_eq(AbilitySlot.format_remaining(5000.0, 1000.0), "5")
	assert_eq(AbilitySlot.format_remaining(4001.0, 1000.0), "5")
	assert_eq(AbilitySlot.format_remaining(1000.0, 1000.0), "1", "genau an der Schwelle")
	assert_eq(AbilitySlot.format_remaining(999.0, 1000.0), "", "unter der Schwelle")
	assert_eq(AbilitySlot.format_remaining(0.0, 0.0), "", "bereit")
	assert_eq(AbilitySlot.format_remaining(400.0, 0.0), "1", "Schwelle 0: immer eine Zahl")


func test_the_bar_does_not_catch_clicks() -> void:
	assert_eq(bar.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	for control in bar.find_children("*", "Control", true, false):
		assert_eq((control as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, str(control.name))


# PRD Kettenblitz/Pulsschlag 4.2, Etappe 5: Der Platz des Start-Zaubers zeigt das Bild des Zaubers
# aus `start_spell_icons`; ein Zauber ohne Eintrag (der Feuerball) das `icon` des Platzes.
func test_the_start_spell_slot_shows_the_picture_of_the_chosen_spell() -> void:
	var slot := _slot_of(AbilityBarSlotDef.Ability.START_SPELL)
	var chain_icon: Texture2D = bar.config.start_spell_icons[DungeonAbility.Id.CHAIN_LIGHTNING]

	bar.show_start_spell(DungeonAbility.Id.CHAIN_LIGHTNING, _started_cooldown(0.9))

	assert_eq(slot.get_icon(), chain_icon)
	assert_true(_overlay_of(slot).visible, "mit der Abklingzeit des Zaubers")
	bar.show_start_spell(DungeonAbility.Id.FIREBALL, AbilityCooldown.new())
	assert_eq(slot.get_icon(), slot.get_slot_def().icon)
