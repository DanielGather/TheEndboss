extends GutTest

# Neu (ohne TS-Vorlage): die Fähigkeiten-Leiste des Dungeons als Baustein. Sie bekommt fertige
# `AbilityInfo`s und zeigt je Fähigkeit nur ein kleines gezeichnetes Symbol mit dem Stand des
# Timers, ganz ohne Text; alle Werte stehen im Infokasten unter dem Zeiger. Sie rechnet nichts,
# deshalb setzen die Tests die Zahlen von Hand.

const BarScene = preload("res://src/features/dungeon/ui/ability_list_bar.tscn")


func _bar() -> AbilityListBar:
	return add_child_autofree(BarScene.instantiate()) as AbilityListBar


func _firewave_info(cooldown: AbilityCooldown = null) -> AbilityInfo:
	var stats := FirewaveStats.new()
	stats.damage_per_pulse = 7.0
	stats.cooldown_ms = 4000.0
	stats.radius_px = 220.0
	stats.crit_chance = 0.1
	stats.crit_damage = 2.0
	return AbilityInfo.from_firewave(stats, cooldown if cooldown != null else AbilityCooldown.new())


func _fireball_info(cooldown_ms: float = 500.0) -> AbilityInfo:
	var plans: Array[AbilityProjectilePlan] = [AbilityProjectilePlan.create(0.0, 1.0)]
	var stats := EffectiveAbilityStats.create(
		10.0, cooldown_ms, 750.0, 700.0, 0.0, 2.0, 0.0, plans, 0, 0.0, 0.0
	)
	return AbilityInfo.from_fireball(stats, AbilityCooldown.new())


func test_an_entry_is_made_for_each_ability_in_the_given_order() -> void:
	var bar := _bar()

	bar.show_abilities([_fireball_info(), _firewave_info()] as Array[AbilityInfo])

	var entries := bar.get_entries()
	assert_eq(entries.size(), 2)
	assert_eq(entries[0].get_info().ability_id, DungeonAbility.Id.FIREBALL)
	assert_eq(entries[1].get_info().ability_id, DungeonAbility.Id.FIREWAVE)


func test_a_new_cooldown_value_shows_up_in_the_tooltip_of_the_same_entry() -> void:
	# Abklingzeit-Verringerung gewählt: Die Stats liefern kürzere Zeit, derselbe Eintrag zeigt sie.
	var bar := _bar()
	bar.show_abilities([_fireball_info(500.0)] as Array[AbilityInfo])
	var entry_before := bar.get_entries()[0]

	bar.show_abilities([_fireball_info(350.0)] as Array[AbilityInfo])

	assert_same(bar.get_entries()[0], entry_before, "kein Neuaufbau, solange dieselben da sind")
	var tooltip := entry_before._make_custom_tooltip("") as AbilityTooltip
	add_child_autofree(tooltip)
	assert_true(tooltip.get_line_texts().has("Abklingzeit 0,35 s"))


func test_a_newly_unlocked_ability_adds_an_entry() -> void:
	var bar := _bar()
	bar.show_abilities([_fireball_info()] as Array[AbilityInfo])

	bar.show_abilities([_fireball_info(), _firewave_info()] as Array[AbilityInfo])

	assert_eq(bar.get_entries().size(), 2)


func test_an_entry_shows_only_the_symbol_of_its_ability_and_no_text() -> void:
	var bar := _bar()

	bar.show_abilities([_fireball_info(), _firewave_info()] as Array[AbilityInfo])

	var entries := bar.get_entries()
	assert_eq(entries[0].get_icon().get_ability_id(), DungeonAbility.Id.FIREBALL)
	assert_eq(entries[1].get_icon().get_ability_id(), DungeonAbility.Id.FIREWAVE)
	for entry in entries:
		assert_eq(entry.find_children("*", "Label", true, false).size(), 0)


func test_the_symbols_are_small_and_follow_the_size_of_the_config() -> void:
	var bar := _bar()

	bar.show_abilities([_fireball_info()] as Array[AbilityInfo])

	var edge := float(bar.config.icon_size_px)
	assert_eq(bar.get_entries()[0].get_icon().custom_minimum_size, Vector2(edge, edge))
	assert_lte(edge, 48.0)


func test_a_ready_ability_has_no_cover() -> void:
	var bar := _bar()

	bar.show_abilities([_firewave_info()] as Array[AbilityInfo])

	var entry := bar.get_entries()[0]
	assert_eq(entry.get_covered_fraction(), 0.0)


func test_a_running_cooldown_covers_the_symbol_by_its_progress() -> void:
	var cooldown := AbilityCooldown.new()
	cooldown.start_ms(4000.0)
	cooldown.tick(1000.0)
	var bar := _bar()

	bar.show_abilities([_firewave_info(cooldown)] as Array[AbilityInfo])

	var entry := bar.get_entries()[0]
	assert_almost_eq(entry.get_covered_fraction(), 0.75, 0.0001)


func test_the_timer_follows_the_live_cooldown_without_new_info() -> void:
	var cooldown := AbilityCooldown.new()
	cooldown.start_ms(4000.0)
	var bar := _bar()
	var info := _firewave_info(cooldown)
	bar.show_abilities([info] as Array[AbilityInfo])

	cooldown.tick(2000.0)
	bar.show_abilities([info] as Array[AbilityInfo])

	assert_almost_eq(bar.get_entries()[0].get_covered_fraction(), 0.5, 0.0001)


func test_the_entry_catches_the_mouse_so_the_tooltip_can_open() -> void:
	var bar := _bar()
	bar.show_abilities([_firewave_info()] as Array[AbilityInfo])

	var entry := bar.get_entries()[0]
	assert_eq(entry.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_false(entry.tooltip_text.is_empty(), "ohne Text zeigt Godot keinen Tooltip")
	assert_eq(bar.mouse_filter, Control.MOUSE_FILTER_IGNORE, "der Rest des Bildschirms bleibt frei")


func test_the_tooltip_lists_description_and_all_values() -> void:
	var bar := _bar()
	bar.show_abilities([_firewave_info()] as Array[AbilityInfo])
	var entry := bar.get_entries()[0]

	var tooltip := entry._make_custom_tooltip("") as AbilityTooltip
	add_child_autofree(tooltip)

	assert_eq((tooltip.get_node("%NameLabel") as Label).text, "Feuerwelle")
	assert_false((tooltip.get_node("%DescriptionLabel") as Label).text.is_empty())
	var lines := tooltip.get_line_texts()
	assert_true(lines.has("Schaden 7"))
	assert_true(lines.has("Abklingzeit 4 s"))
	assert_true(lines.has("Krit-Chance 10 %"))
	assert_true(lines.has("AOE-Radius 220"))


# Neu (Blink im Dungeon, 15.11.2026): ein Platz am Ende der Reihe, der hinter den Fähigkeiten
# bleibt.


func test_a_trailing_control_stays_at_the_end_of_the_row() -> void:
	var bar := _bar()
	var trailing := Control.new()
	bar.set_trailing(trailing)

	bar.show_abilities([_fireball_info()] as Array[AbilityInfo])
	bar.show_abilities([_fireball_info(), _firewave_info()] as Array[AbilityInfo])

	var row := bar.get_node("%Row") as HBoxContainer
	assert_eq(row.get_child_count(), 3)
	assert_same(row.get_child(row.get_child_count() - 1), trailing)
	assert_eq(bar.get_entries().size(), 2, "der Platz ist kein Eintrag")
