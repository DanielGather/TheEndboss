extends GutTest

# PRD_Sockel_Praegen 4.4, 7 und 12: Gleiche Relikte wirken nur einmal (bester Wurf), verschiedene
# addieren sich, nicht passende wirken nicht; Relikte und Verbrauchsgüter landen zusammen in den
# `RunModifiers`, ohne Relikte bleibt alles neutral.

const CATALOG_PATH: String = "res://src/config/relics/relic_catalog.tres"
const CONSUMABLES_PATH: String = "res://src/config/consumables/consumable_catalog.tres"

var _catalog: RelicCatalog


func before_each() -> void:
	_catalog = load(CATALOG_PATH) as RelicCatalog


func _candidate(relic_id: String, t: float, item_id: String, fits: bool = true) -> ActiveRelic:
	var relic := _catalog.get_relic(relic_id)
	var rolls_t := PackedFloat32Array()
	if not relic.rolls.is_empty():
		rolls_t.append(t)
	return ActiveRelic.create(relic, rolls_t, item_id, fits)


func test_of_two_equal_relics_only_the_best_roll_counts() -> void:
	var weak := _candidate("glutsplitter", 0.2, "ring-1")
	var strong := _candidate("glutsplitter", 0.7, "ring-2")
	var effect_set := RelicEffectSet.build([weak, strong] as Array[ActiveRelic])
	var modifiers := RunModifiers.create_neutral()

	effect_set.apply_to(modifiers)

	assert_eq(
		[weak.status, strong.status], [ActiveRelic.Status.DUPLICATE, ActiveRelic.Status.ACTIVE]
	)
	assert_almost_eq(modifiers.ability_damage_percent[DungeonAbility.Id.FIREBALL], 0.17, 0.0001)


func test_different_relics_add_up_and_a_misfit_does_not_count() -> void:
	var effect_set := (
		RelicEffectSet
		. build(
			(
				[
					_candidate("glutsplitter", 1.0, "ring-1"),
					_candidate("magnetstein", 0.0, "hat-1"),
					_candidate("seherauge", 0.0, "amulet-1", false),
				]
				as Array[ActiveRelic]
			)
		)
	)
	var modifiers := RunModifiers.create_neutral()

	effect_set.apply_to(modifiers)

	assert_almost_eq(modifiers.ability_damage_percent[DungeonAbility.Id.FIREBALL], 0.2, 0.0001)
	assert_almost_eq(modifiers.pickup_radius_percent, 0.3, 0.0001)
	assert_eq(modifiers.extra_choices, 0, "passt nicht mehr, wirkt nicht")
	assert_eq(effect_set.get_active().size(), 2)


func test_relics_and_consumables_end_up_together() -> void:
	var consumables := load(CONSUMABLES_PATH) as ConsumableCatalog
	var effect_set := RelicEffectSet.build(
		[_candidate("seherauge", 0.0, "amulet-1")] as Array[ActiveRelic]
	)

	var modifiers := RunModifiersBuilder.build({"wuerfelmarke": 2}, consumables, effect_set)

	assert_eq([modifiers.extra_choices, modifiers.extra_rerolls], [1, 2])


func test_without_relics_everything_stays_neutral() -> void:
	var consumables := load(CONSUMABLES_PATH) as ConsumableCatalog

	var modifiers := RunModifiersBuilder.build({}, consumables)

	assert_eq(
		[
			modifiers.extra_choices,
			modifiers.pickup_radius_percent,
			modifiers.ability_damage_percent
		],
		[0, 0.0, {}]
	)


func test_a_relic_with_a_required_ability_waits_for_it() -> void:
	var relic := _catalog.get_relic("glutsplitter").duplicate() as RelicDef
	relic.requires_ability = true
	relic.required_ability = DungeonAbility.Id.FIREWAVE
	var active := ActiveRelic.create(relic, PackedFloat32Array([0.5]), "ring-1", true)

	assert_true(active.is_waiting([DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]))
	assert_false(
		active.is_waiting(
			[DungeonAbility.Id.FIREBALL, DungeonAbility.Id.FIREWAVE] as Array[DungeonAbility.Id]
		)
	)
