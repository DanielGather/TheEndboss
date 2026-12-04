extends DungeonWorldTestCase

# Neu (PRD Fähigkeiten-Upgrades 14 und 17.29): Das Dev-Panel (F7). Es gibt Upgrades direkt (mit
# Maximalstufe), löst Level-ups und Geisterbrand aus, zieht nur Legendäres und zeigt Pity und
# Heilbudget. Es wirkt nur im Debug-Build.


func before_each() -> void:
	super.before_each()
	without_waves()


func _panel(world: DungeonWorld) -> DevUpgradePanel:
	return world.get_node("%DevPanel") as DevUpgradePanel


func _f7() -> InputEventKey:
	var event := InputMap.action_get_events(&"dev_upgrade_panel")[0].duplicate() as InputEventKey
	event.pressed = true
	return event


func test_the_panel_lists_every_upgrade_of_the_pool() -> void:
	var world := build_world()

	assert_eq(_panel(world).get_option_count(), game_content.dungeon.abilities.upgrades.size())


func test_f7_shows_and_hides_the_panel_in_the_debug_build() -> void:
	var world := build_world(true)
	assert_false(_panel(world).visible)

	world._unhandled_input(_f7())
	assert_true(_panel(world).visible)
	world._unhandled_input(_f7())

	assert_false(_panel(world).visible)


func test_f7_does_nothing_in_a_release_build() -> void:
	var world := build_world(false)

	world._unhandled_input(_f7())

	assert_false(_panel(world).visible)


func test_giving_an_upgrade_applies_it_without_a_level_up_and_respects_the_maximum() -> void:
	var world := build_world(true)
	var panel := _panel(world)
	panel.select_option("quick_cast")

	for pick in 7:
		panel.give_requested.emit("quick_cast")

	var state := world.get_run().get_leveling().get_upgrades()
	assert_eq(state.get_stacks("quick_cast"), 5, "höchstens die Maximalstufe")
	assert_eq(world.get_run().get_leveling().get_level(), 1, "ohne Level-up")


func test_giving_a_new_ability_unlocks_it() -> void:
	var world := build_world(true)

	_panel(world).give_requested.emit("fire_wave")

	assert_true(world.is_ability_unlocked(DungeonAbility.Id.FIREWAVE))


func test_giving_does_nothing_in_a_release_build() -> void:
	var world := build_world(false)

	_panel(world).give_requested.emit("fire_wave")

	assert_false(world.is_ability_unlocked(DungeonAbility.Id.FIREWAVE))


func test_the_level_up_button_triggers_a_level_up_with_a_choice() -> void:
	var world := build_world(true)

	_panel(world).level_up_requested.emit()

	assert_eq(world.get_run().get_leveling().get_level(), 2)
	assert_eq(world.get_offered_choices().size(), 4)


func test_only_legendary_offers_only_legendary_cards_or_fillers() -> void:
	var world := build_world(true)
	_panel(world).only_legendary_toggled.emit(true)
	world.get_run().get_leveling().get_upgrades().player_level = 9

	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())

	for card in world.get_offered_choices():
		var is_legendary_or_filler := (
			card.rarity >= UpgradeRarity.Rarity.LEGENDARY
			or game_content.dungeon.upgrade_pool.filler_upgrade_ids.has(card.id)
		)
		assert_true(is_legendary_or_filler, card.id)


func test_the_ghostfire_button_afflicts_the_player() -> void:
	var world := build_world(true)

	_panel(world).ghostfire_requested.emit()

	assert_true(world.get_player_vitals().debuffs.has_active())


func test_the_magnet_button_places_a_magnet_at_once() -> void:
	var world := build_world(true)
	world.run_frame(FRAME_S)
	var button := _panel(world).get_node("%MagnetSpawnButton") as Button

	button.pressed.emit()

	assert_eq(button.text, "Magnet jetzt spawnen")
	var magnets := world.get_node("%Magnets") as DungeonMagnets
	assert_eq(magnets.get_field().get_magnets().size(), 1)


func test_the_magnet_effect_button_pulls_the_orbs_at_once() -> void:
	var world := build_world(true)
	world.get_loot().get_exp_orbs().spawn(Vector2(200.0, 200.0), 5, config.exp_orb, seeded(1))
	world.run_frame(FRAME_S)
	var button := _panel(world).get_node("%MagnetPullButton") as Button

	button.pressed.emit()

	assert_eq(button.text, "Magnet-Wirkung sofort auslösen")
	assert_eq(world.get_loot().get_exp_orbs().get_orbs()[0].pickup.state, LootPickup.State.MAGNET)


func test_the_panel_shows_the_pity_counter_and_the_lifesteal_budget() -> void:
	var world := build_world(true)
	world._unhandled_input(_f7())
	world.run_frame(FRAME_S)

	assert_string_contains(_panel(world).get_state_text(), "Pity: 0")
	assert_string_contains(_panel(world).get_state_text(), "Heilbudget:")


func test_the_dev_texts_are_valid() -> void:
	assert_eq(game_content.dungeon.dev_config.validate(), [] as Array[String])
	var broken := DungeonDevConfig.new()
	broken.state_format = "kaputt"
	broken.give_button_text = ""

	var problems := " ".join(broken.validate())

	assert_string_contains(problems, "state_format")
	assert_string_contains(problems, "give_button_text")


# PRD Kettenblitz/Pulsschlag 8, Etappe 10: Der Schalter „Start-Zauber wechseln“ wechselt mitten im
# Lauf den Zauber samt Optik und Kunstwerk-Quelle; zurück zum Feuerball ohne Optik. Die Auswahl
# nennt die Fertigkeits-Runen (seit PRD Zauber, Auslöser, Runenwörter 4.1 vier, mit der Frostlanze).
func test_the_start_spell_can_be_switched_in_the_run() -> void:
	var world := build_world(true)
	var panel := _panel(world)
	assert_eq(panel._spell_select.item_count, 6)

	assert_true(panel.switch_start_spell(DungeonAbility.Id.CHAIN_LIGHTNING))
	assert_true(world._caster.spell is ChainLightningStartSpell)
	assert_true(world._caster.get_fx() is ChainLightningFx)
	assert_eq(world._behaviors.actives.start_spell_source, AbilityHit.SOURCE_CHAIN_LIGHTNING)

	panel.switch_start_spell(DungeonAbility.Id.PULSE)
	assert_true(world._caster.spell is PulseStartSpell)
	assert_true(world._caster.get_fx() is PulseFx)

	panel.switch_start_spell(DungeonAbility.Id.FIREBALL)
	assert_true(world._caster.spell is FireballStartSpell)
	assert_null(world._caster.get_fx())
	for frame in 5:
		world.run_frame(FRAME_S)


func test_the_start_spell_switch_does_nothing_in_a_release_build() -> void:
	var world := build_world(false)

	assert_false(_panel(world).switch_start_spell(DungeonAbility.Id.CHAIN_LIGHTNING))
	assert_true(world._caster.spell is FireballStartSpell)
