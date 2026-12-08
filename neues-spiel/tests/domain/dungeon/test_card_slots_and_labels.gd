extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen, Etappe A1): Plätze der Auswahl (Zauber-, Element- und
# freie Plätze) und Kartennamen je Element.

const P: int = AbilityTag.Tag.PROJECTILE
const F: int = AbilityTag.Tag.FIRE
const L: int = AbilityTag.Tag.LIGHTNING
const C: int = AbilityTag.Tag.CHAIN
const A: int = AbilityTag.Tag.AREA

var _pool: UpgradePoolConfig = UpgradePoolConfig.new()
var _abilities: DungeonAbilitiesConfig = (
	load("res://src/config/dungeon/dungeon_abilities.tres") as DungeonAbilitiesConfig
)


func _state(
	options: Array[AbilityUpgradeOption],
	start_spell: DungeonAbility.Id = DungeonAbility.Id.FIREBALL,
	converted: Element.Kind = Element.Kind.NONE
) -> RunUpgradeState:
	var state := RunUpgradeState.new()
	state.configure(
		options,
		_abilities.get_ability_tags(),
		start_spell,
		converted,
		_abilities.get_ability_stat_keys()
	)
	return state


func _card(option_id: String, pool: AbilityUpgradeOption.CardPool) -> AbilityUpgradeOption:
	var made := UpgradeRollFixture.option(option_id)
	made.card_pool = pool
	return made


func _drawable(option: AbilityUpgradeOption, state: RunUpgradeState) -> bool:
	return UpgradeRoller.is_drawable(option, state, _pool)


# --- Plätze --------------------------------------------------------------------------------------


func test_the_spell_slot_brings_a_spell_card_of_the_start_spell() -> void:
	var spell_card := _card("big_calibre", AbilityUpgradeOption.CardPool.SPELL)
	spell_card.scope = AbilityUpgradeOption.Scope.FIREBALL
	var options: Array[AbilityUpgradeOption] = [spell_card]
	for index in 20:
		options.append(_card("general_%d" % index, AbilityUpgradeOption.CardPool.GENERAL))

	for seed_value in 10:
		var cards := UpgradeRoller.roll(
			_state(options), options, _pool, UpgradeRollFixture.seeded(seed_value)
		)
		assert_true(UpgradeRollFixture.ids_of(cards).has("big_calibre"), "Seed %d" % seed_value)


func test_the_element_slot_brings_a_card_of_the_start_element() -> void:
	var fire_card := _card("fire_value", AbilityUpgradeOption.CardPool.TARGETED)
	fire_card.required_tags = F
	var lightning_card := _card("lightning_value", AbilityUpgradeOption.CardPool.TARGETED)
	lightning_card.required_tags = L
	var options: Array[AbilityUpgradeOption] = [fire_card, lightning_card]
	for index in 20:
		options.append(_card("general_%d" % index, AbilityUpgradeOption.CardPool.GENERAL))

	for seed_value in 10:
		var ids := UpgradeRollFixture.ids_of(
			UpgradeRoller.roll(
				_state(options), options, _pool, UpgradeRollFixture.seeded(seed_value)
			)
		)
		assert_true(ids.has("fire_value"), "Seed %d" % seed_value)
		assert_false(ids.has("lightning_value"), "Blitz-Karte ohne Blitz-Zauber")


func test_a_change_rune_changes_the_element_slot() -> void:
	var fire_card := _card("fire_value", AbilityUpgradeOption.CardPool.TARGETED)
	fire_card.required_tags = F
	var lightning_card := _card("lightning_value", AbilityUpgradeOption.CardPool.TARGETED)
	lightning_card.required_tags = L
	var options: Array[AbilityUpgradeOption] = [fire_card, lightning_card]
	for index in 20:
		options.append(_card("general_%d" % index, AbilityUpgradeOption.CardPool.GENERAL))
	var state := _state(options, DungeonAbility.Id.FIREBALL, Element.Kind.LIGHTNING)

	var ids := UpgradeRollFixture.ids_of(
		UpgradeRoller.roll(state, options, _pool, UpgradeRollFixture.seeded(3))
	)

	assert_true(ids.has("lightning_value"))
	assert_false(ids.has("fire_value"))


func test_the_free_groups_of_the_card_pools() -> void:
	var groups: Dictionary[AbilityUpgradeOption.CardPool, CardSlotDraw.FreeGroup] = {
		AbilityUpgradeOption.CardPool.GENERAL: CardSlotDraw.FreeGroup.GENERAL,
		AbilityUpgradeOption.CardPool.TARGETED: CardSlotDraw.FreeGroup.TARGETED,
		AbilityUpgradeOption.CardPool.ELEMENT: CardSlotDraw.FreeGroup.TARGETED,
		AbilityUpgradeOption.CardPool.MECHANIC: CardSlotDraw.FreeGroup.MECHANIC,
		AbilityUpgradeOption.CardPool.ABILITY: CardSlotDraw.FreeGroup.MECHANIC,
		AbilityUpgradeOption.CardPool.SPELL: CardSlotDraw.FreeGroup.MECHANIC,
	}
	for pool in groups:
		assert_eq(CardSlotDraw.get_free_group(_card("card", pool)), groups[pool])


# --- Kartennamen ---------------------------------------------------------------------------------


func test_a_card_name_follows_the_element_of_the_start_spell() -> void:
	var glowing := _abilities.get_upgrade("glowing_power")

	assert_eq(_abilities.get_card_label(glowing, Element.Kind.FIRE), "Glühende Macht")
	assert_eq(_abilities.get_card_label(glowing, Element.Kind.LIGHTNING), "Geladene Macht")
	assert_eq(_abilities.get_card_label(glowing, Element.Kind.FROST), "Eisige Macht")
	assert_eq(_abilities.get_card_label(glowing, Element.Kind.NONE), "Glühende Macht")


func test_the_wide_card_is_named_after_the_area_of_the_element() -> void:
	var wide := _abilities.get_upgrade("wide_flames")

	assert_eq(_abilities.get_card_label(wide, Element.Kind.FIRE), "Weite Flammen")
	assert_eq(_abilities.get_card_label(wide, Element.Kind.LIGHTNING), "Weites Feld")


func test_a_resolved_card_is_a_copy_with_the_same_effect() -> void:
	var glowing := _abilities.get_upgrade("glowing_power")

	var named := CardLabels.resolve(glowing, _abilities, Element.Kind.LIGHTNING)

	assert_eq(named.label, "Geladene Macht")
	assert_eq(named.id, glowing.id)
	assert_same(named.effect, glowing.effect)
	assert_ne(glowing.label, "Geladene Macht", "das Original bleibt")


func test_a_card_without_template_is_not_copied() -> void:
	var plain := UpgradeRollFixture.option("plain")

	assert_same(CardLabels.resolve(plain, _abilities, Element.Kind.LIGHTNING), plain)


func test_a_slot_never_climbs_to_a_rarer_card_than_rolled() -> void:
	# Eine legendäre Zauberkarte im Zauberplatz kommt so selten wie jede legendäre Karte, nicht
	# bei jedem Level-up, nur weil sie die einzige Karte des Platzes ist.
	var legendary := _card("master", AbilityUpgradeOption.CardPool.SPELL)
	legendary.scope = AbilityUpgradeOption.Scope.FIREBALL
	legendary.rarity = UpgradeRarity.Rarity.LEGENDARY
	var options: Array[AbilityUpgradeOption] = [legendary]
	for index in 20:
		options.append(_card("general_%d" % index, AbilityUpgradeOption.CardPool.GENERAL))
	var offers := 0
	var rolls := 200

	for seed_value in rolls:
		var state := _state(options)
		var cards := UpgradeRoller.roll(
			state, options, _pool, UpgradeRollFixture.seeded(seed_value)
		)
		if UpgradeRollFixture.ids_of(cards).has("master"):
			offers += 1

	assert_lt(offers, rolls / 2, "legendär kam %d von %d Mal" % [offers, rolls])
