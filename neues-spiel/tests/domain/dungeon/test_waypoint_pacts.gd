extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 10.3 und 10.4, Etappe A7; Daniels Antworten vor A7):
# Die Folgeschritte der Wegmarken. Opfer gibt eine Karte mit allen Stufen auf und hebt eine andere
# auf ihre legendäre Seltenheit (gleiche Familie). Erzwungene Verschmelzung bietet Verschmelzungen
# an, deren Voraussetzungen auf beliebiger Stufe gewählt sind. Krönung hebt die Meisterkarte der
# gewählten Talent-Form auf Stufe 2. Zauberbund braucht einen anderen Zauber in den Runen. Gibt es
# nichts zu wählen, kommt die Option nicht. Mit dem echten Inhalt.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _abilities: DungeonAbilitiesConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func _state() -> RunUpgradeState:
	var state := RunUpgradeState.new()
	state.configure(
		_abilities.upgrades,
		_abilities.get_ability_tags(),
		DungeonAbility.Id.FIREBALL,
		Element.Kind.NONE,
		_abilities.get_ability_stat_keys()
	)
	return state


func _choose(state: RunUpgradeState, option_id: String, times: int = 1) -> void:
	for _index in times:
		state.apply(_abilities.get_upgrade(option_id))


func _pact(follow_up: WaypointOption.FollowUp) -> WaypointOption:
	var pact := WaypointOption.new()
	pact.id = "test_pact"
	pact.follow_up = follow_up
	return pact


func _ids(options: Array[AbilityUpgradeOption]) -> Array[String]:
	var ids: Array[String] = []
	for option in options:
		ids.append(option.id)
	return ids


func test_sacrifice_needs_a_second_card_with_a_legendary_rarity() -> void:
	var state := _state()
	var context := WaypointContext.new()
	var sacrifice := _pact(WaypointOption.FollowUp.SACRIFICE)
	_choose(state, "glowing_power")
	assert_false(WaypointPacts.has_choice(sacrifice, state, context), "nur eine Karte")

	_choose(state, "swift_feet", 2)

	assert_true(WaypointPacts.has_choice(sacrifice, state, context))
	assert_eq(
		_ids(WaypointPacts.find_raises(state, "swift_feet")),
		["glowing_power_legendary"] as Array[String]
	)


func test_sacrifice_gives_up_every_stage_and_raises_the_other_card() -> void:
	var state := _state()
	_choose(state, "glowing_power")
	_choose(state, "swift_feet", 2)
	var raised := WaypointPacts.find_raises(state, "swift_feet")[0]

	WaypointPacts.apply_sacrifice(state, "swift_feet", raised)

	assert_eq(state.get_stacks("swift_feet"), 0)
	assert_eq(state.get_stacks("glowing_power_legendary"), 1)
	assert_eq(state.get_stacks("glowing_power"), 1, "die gehobene Karte bleibt")
	assert_eq(state.get_legendary_pick_count(), 1)


func test_an_ability_card_is_never_a_sacrifice() -> void:
	var state := _state()
	_choose(state, "flame_cloak")
	_choose(state, "glowing_power")
	_choose(state, "swift_feet")

	assert_false(_ids(WaypointPacts.find_sacrifices(state)).has("flame_cloak"))


func test_a_forced_fusion_needs_both_abilities_at_any_stage() -> void:
	var state := _state()
	var forced := _pact(WaypointOption.FollowUp.FORCED_FUSION)
	_choose(state, "fire_wave")
	assert_false(WaypointPacts.has_choice(forced, state, WaypointContext.new()))

	_choose(state, "flame_cloak")

	assert_eq(_ids(WaypointPacts.find_forced_fusions(state)), ["firestorm"] as Array[String])
	state.apply(WaypointPacts.find_forced_fusions(state)[0])
	assert_true(state.is_replaced("fire_wave"), "die Verschmelzung ersetzt wie sonst")
	assert_eq(WaypointPacts.find_forced_fusions(state), [] as Array[AbilityUpgradeOption])


func test_crowning_raises_the_master_card_of_the_chosen_form_to_stage_two() -> void:
	var state := _state()
	var crowning := _pact(WaypointOption.FollowUp.CROWNING)
	var nodes: Array[StringName] = [&"fireball_splitterglut"]
	var context := WaypointContext.new()
	context.crowning_option_id = WaypointPacts.find_crowning_option_id(
		_abilities.upgrades, nodes, DungeonAbility.Id.FIREBALL
	)
	assert_eq(context.crowning_option_id, "fireball_shard_rain", "ohne Talent-Rang 7")
	assert_false(WaypointPacts.has_choice(crowning, state, WaypointContext.new()), "ohne Form")

	WaypointPacts.apply_crowning(state, WaypointPacts.find_crowning(state, context))

	assert_eq(state.get_stacks("fireball_shard_rain"), 2)
	assert_false(WaypointPacts.has_choice(crowning, state, context), "steht schon auf Stufe 2")


func test_spell_bond_needs_another_spell_in_the_runes() -> void:
	var bond := _pact(WaypointOption.FollowUp.SPELL_BOND)
	var context := WaypointContext.new()
	assert_false(WaypointPacts.has_choice(bond, _state(), context))

	context.bond_spell_ids = [DungeonAbility.Id.CHAIN_LIGHTNING] as Array[DungeonAbility.Id]

	assert_true(WaypointPacts.has_choice(bond, _state(), context))
