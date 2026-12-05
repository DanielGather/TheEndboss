extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 5.1 und 5.5, Etappe 12): Der Platz `ability_secondary`
# zeigt den gebundenen Zauber mit seinem Bild und die Sperrzeit seiner Auslöser-Rune wie eine
# Abklingzeit; er blitzt bei jedem Auslösen. Ohne gebundenen Zauber sieht er im Boss-Kampf wie ein
# freier Platz aus, im Dungeon ist er ausgeblendet.

const AbilityBarScene = preload("res://src/ui/ability_bar.tscn")
const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"
const DUNGEON_BAR_CONFIG_PATH: String = "res://src/config/dungeon/dungeon_ability_bar_config.tres"

var bar: AbilityBar


func before_each() -> void:
	bar = add_child_autofree(AbilityBarScene.instantiate()) as AbilityBar


func _slot_of(ability: AbilityBarSlotDef.Ability) -> AbilitySlot:
	return bar.find_slot(ability)


func _overlay_of(slot: AbilitySlot) -> ColorRect:
	return slot.get_node("%CooldownOverlay") as ColorRect


func _cooldown_text_of(slot: AbilitySlot) -> Label:
	return slot.get_node("%CooldownLabel") as Label


func _trigger(rune_id: StringName, spell_id: DungeonAbility.Id) -> TriggerRuneState:
	var catalog := load(CATALOG_PATH) as RuneCatalog
	return TriggerRuneState.create(catalog.get_trigger_rune(rune_id), 1, 150.0, spell_id)


func test_without_a_bound_spell_its_slot_looks_free() -> void:
	bar.show_bound_spell(null)

	var slot := _slot_of(AbilityBarSlotDef.Ability.BOUND_SPELL)
	assert_not_null(slot)
	assert_eq(slot.get_slot_def().action, &"ability_secondary")
	assert_true(slot.visible, "im Boss-Kampf bleibt der Platz stehen")
	assert_almost_eq(slot.get_node("%Frame").modulate.a, bar.config.empty_slot_alpha, 0.0001)
	assert_false((slot.get_node("%Icon") as TextureRect).visible)
	assert_false((slot.get_node("%Placeholder") as Label).visible)


func test_the_bound_slot_shows_the_picture_of_every_start_spell() -> void:
	var slot := _slot_of(AbilityBarSlotDef.Ability.BOUND_SPELL)
	for spell_id: DungeonAbility.Id in DungeonAbility.START_SPELL_SOURCES:
		bar.show_bound_spell(_trigger(&"trigger_crit", spell_id))

		assert_not_null(slot.get_icon(), str(spell_id))
		assert_eq(slot.get_icon(), bar.config.get_spell_icon(spell_id), str(spell_id))
		assert_true((slot.get_node("%Icon") as TextureRect).visible, str(spell_id))
		assert_eq(slot.get_node("%Frame").modulate.a, 1.0, str(spell_id))
	bar.show_bound_spell(_trigger(&"trigger_crit", DungeonAbility.Id.FIREBALL))
	assert_eq(slot.get_icon(), _slot_of(AbilityBarSlotDef.Ability.START_SPELL).get_slot_def().icon)


func test_the_lockout_covers_the_bound_slot_like_a_cooldown() -> void:
	# Schmerz-Auslöser Stufe 1: 3 s Sperrzeit, nach 0,5 s noch 2,5 s ("3"), 5/6 bedeckt.
	var trigger := _trigger(&"trigger_pain", DungeonAbility.Id.PULSE)
	trigger.try_fire(TriggerRuneDef.Kind.PAIN)
	trigger.advance(500.0)

	bar.show_bound_spell(trigger)

	var slot := _slot_of(AbilityBarSlotDef.Ability.BOUND_SPELL)
	assert_true(_overlay_of(slot).visible)
	assert_almost_eq(_overlay_of(slot).anchor_top, 1.0 - 2500.0 / 3000.0, 0.0001)
	assert_eq(_cooldown_text_of(slot).text, "3")


func test_the_bound_slot_flashes_when_its_trigger_fires() -> void:
	var trigger := _trigger(&"trigger_crit", DungeonAbility.Id.FROST_LANCE)
	var slot := _slot_of(AbilityBarSlotDef.Ability.BOUND_SPELL)
	bar.show_bound_spell(trigger)
	assert_false(slot.is_flashing(), "noch nicht ausgelöst")

	trigger.try_fire(TriggerRuneDef.Kind.CRIT)
	bar.show_bound_spell(trigger)

	assert_true(slot.is_flashing())


func test_reduced_flashing_dims_the_flash_of_the_bound_slot() -> void:
	var normal := bar.config.get_bound_flash_color(false)
	var reduced := bar.config.get_bound_flash_color(true)

	assert_gt(normal.a, 0.0)
	assert_lt(reduced.a, normal.a)


func test_the_dungeon_bar_hides_the_bound_slot_without_a_bound_spell() -> void:
	var dungeon_bar := AbilityBarScene.instantiate() as AbilityBar
	dungeon_bar.config = load(DUNGEON_BAR_CONFIG_PATH) as AbilityBarConfig
	add_child_autofree(dungeon_bar)
	var slot := dungeon_bar.find_slot(AbilityBarSlotDef.Ability.BOUND_SPELL)
	assert_not_null(slot)

	dungeon_bar.show_bound_spell(null)
	assert_false(slot.visible)

	dungeon_bar.show_bound_spell(_trigger(&"trigger_kill", DungeonAbility.Id.EMBER_BEAM))
	assert_true(slot.visible)
	assert_eq(slot.get_icon(), dungeon_bar.config.get_spell_icon(DungeonAbility.Id.EMBER_BEAM))
