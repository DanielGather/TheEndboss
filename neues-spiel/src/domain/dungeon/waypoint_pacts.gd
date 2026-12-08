class_name WaypointPacts
extends RefCounted
## Die Folgeschritte der Wegmarken-Optionen (PRD Karten, Builds und Entwicklungen 10.3 und 10.4;
## Daniels Antworten vor A7): Opfer und Erzwungene Verschmelzung lassen im selben Fenster wählen,
## Zauberbund wählt einen Zauber der übrigen Fertigkeits-Runen, Krönung hebt die Meisterkarte der
## gewählten Talent-Form auf Stufe 2. Gibt es nichts zu wählen, wird die Option gar nicht angeboten
## (`has_choice`). Reine Funktionen auf dem Stand des Laufs.

## Krönung hebt die Meisterkarte auf diese Stufe (PRD 10.4).
const CROWNING_STAGE: int = 2


## Gibt es für den Folgeschritt dieser Option etwas zu wählen oder zu tun?
static func has_choice(
	option: WaypointOption, state: RunUpgradeState, context: WaypointContext
) -> bool:
	match option.follow_up:
		WaypointOption.FollowUp.SACRIFICE:
			return not find_sacrifices(state).is_empty()
		WaypointOption.FollowUp.FORCED_FUSION:
			return not find_forced_fusions(state).is_empty()
		WaypointOption.FollowUp.SPELL_BOND:
			return not context.bond_spell_ids.is_empty()
		WaypointOption.FollowUp.CROWNING:
			return find_crowning(state, context) != null
	return true


## Opfer, erster Schritt: die gewählten Werte-Karten, die sich aufgeben lassen und nach deren
## Aufgabe noch eine andere Karte gehoben werden kann.
static func find_sacrifices(state: RunUpgradeState) -> Array[AbilityUpgradeOption]:
	var sacrifices: Array[AbilityUpgradeOption] = []
	for option in _chosen_value_cards(state):
		if not find_raises(state, option.id).is_empty():
			sacrifices.append(option)
	return sacrifices


## Opfer, zweiter Schritt: für jede andere gewählte Werte-Karte ihre legendäre Seltenheit (gleiche
## Familie), sofern es sie gibt, sie nicht die Karte selbst ist und noch eine Stufe frei hat.
static func find_raises(
	state: RunUpgradeState, sacrificed_id: String
) -> Array[AbilityUpgradeOption]:
	var raises: Array[AbilityUpgradeOption] = []
	for chosen in _chosen_value_cards(state):
		if chosen.id == sacrificed_id or chosen.rarity == UpgradeRarity.Rarity.LEGENDARY:
			continue
		var legendary := _find_legendary_of(state, chosen)
		if legendary != null and not raises.has(legendary):
			raises.append(legendary)
	return raises


## Opfer ausführen: die Karte mit allen Stufen aufgeben, die legendäre eine Stufe dazu.
static func apply_sacrifice(
	state: RunUpgradeState, sacrificed_id: String, raised: AbilityUpgradeOption
) -> void:
	state.give_up(sacrificed_id)
	state.apply(raised)


## Erzwungene Verschmelzung: die Verschmelzungen, deren Voraussetzungen alle gewählt sind (auf
## beliebiger Stufe), die noch nicht gewählt und deren Voraussetzungen nicht ersetzt sind.
static func find_forced_fusions(state: RunUpgradeState) -> Array[AbilityUpgradeOption]:
	var fusions: Array[AbilityUpgradeOption] = []
	for option in state.get_options():
		if not option.is_fusion() or state.get_stacks(option.id) > 0:
			continue
		var is_ready := option.fusion_requires_ids.size() > 0
		for required_id in option.fusion_requires_ids:
			if state.get_stacks(required_id) == 0 or state.is_replaced(required_id):
				is_ready = false
		if is_ready:
			fusions.append(option)
	return fusions


## Krönung: die Meisterkarte der gewählten Talent-Form, solange sie unter Stufe 2 steht; sonst
## `null`.
static func find_crowning(state: RunUpgradeState, context: WaypointContext) -> AbilityUpgradeOption:
	var master := state.get_option(context.crowning_option_id)
	if master == null or state.get_stacks(master.id) >= _crowning_stage(master):
		return null
	return master


## Krönung ausführen: die Meisterkarte bis Stufe 2, ohne Talent-Rang 7.
static func apply_crowning(state: RunUpgradeState, master: AbilityUpgradeOption) -> void:
	while state.get_stacks(master.id) < _crowning_stage(master):
		state.apply(master)


## Die Meisterkarte der gewählten Talent-Form: eine Karte des Start-Zaubers, deren erster nötiger
## Talent-Knoten (die Form) gewählt ist. Leer, wenn es keine gibt.
static func find_crowning_option_id(
	options: Array[AbilityUpgradeOption],
	chosen_node_ids: Array[StringName],
	start_ability_id: DungeonAbility.Id
) -> String:
	for option in options:
		if (
			option.required_mastery_nodes.size() > 1
			and option.is_scoped_to(start_ability_id)
			and chosen_node_ids.has(option.required_mastery_nodes[0])
		):
			return option.id
	return ""


static func _crowning_stage(master: AbilityUpgradeOption) -> int:
	if not master.has_pick_limit():
		return CROWNING_STAGE
	return mini(CROWNING_STAGE, master.max_picks_per_run)


## Die gewählten Karten, die nur Werte geben: keine neue Fähigkeit, keine Verschmelzung, Wandlung
## oder Entwicklung, nicht ersetzt; jede einmal.
static func _chosen_value_cards(state: RunUpgradeState) -> Array[AbilityUpgradeOption]:
	var cards: Array[AbilityUpgradeOption] = []
	for option_id in state.get_pick_counts():
		var option := state.get_option(option_id)
		if (
			option != null
			and option.rarity in UpgradeRarity.ORDER
			and option.effect.get_granted_ability_id() == AbilityUpgradeEffect.NO_ABILITY
			and not state.is_replaced(option_id)
		):
			cards.append(option)
	return cards


static func _find_legendary_of(
	state: RunUpgradeState, card: AbilityUpgradeOption
) -> AbilityUpgradeOption:
	for option in state.get_options():
		if (
			option.rarity == UpgradeRarity.Rarity.LEGENDARY
			and option.get_family_id() == card.get_family_id()
			and option.id != card.id
			and not state.is_maxed(option.id)
		):
			return option
	return null
