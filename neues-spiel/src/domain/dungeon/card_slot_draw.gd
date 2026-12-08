class_name CardSlotDraw
extends RefCounted
## Die Plätze einer Level-up-Auswahl (PRD Karten, Builds und Entwicklungen 4.5 und 4.6). Nach
## Verschmelzungen und der fälligen legendären Karte (Pity) kommen
## 1. der **Zauberplatz**: eine Zauberkarte des Start-Zaubers oder eine Mechanik-Karte zu seinen
##    Tags,
## 2. der **Elementplatz**: eine Element-Karte oder gezielte Werte seines Elements,
## 3. die **freien Plätze**: erst die Gruppe nach `free_weight_*` würfeln (allgemeine Werte,
##    gezielte Werte, Fähigkeiten und Mechanik), dann wie bisher die Seltenheit.
## Ist für einen Platz nichts ziehbar, wird er frei gezogen. Relikte mit mehr Karten geben freie
## Plätze dazu. Dieselbe Familie erscheint über alle Plätze nie zweimal (`UpgradeRoller`).

## Die Gruppen der freien Plätze.
enum FreeGroup { GENERAL, TARGETED, MECHANIC }


## Füllt `cards` bis `choice_count` auf. `drawable` sind die ziehbaren Karten dieses Level-ups.
static func fill(
	cards: Array[AbilityUpgradeOption],
	drawable: Array[AbilityUpgradeOption],
	state: RunUpgradeState,
	config: UpgradePoolConfig,
	rng: RandomNumberGenerator,
	resonance: CardResonance,
	choice_count: int
) -> Array[AbilityUpgradeOption]:
	var filled := cards.duplicate()
	var slot_pools: Array[Array] = [
		_spell_slot_cards(drawable, state), _element_slot_cards(drawable, state)
	]
	for slot_cards: Array in slot_pools:
		if filled.size() >= choice_count:
			break
		var typed: Array[AbilityUpgradeOption] = []
		typed.assign(slot_cards)
		var slot_card := UpgradeRoller.draw_card(typed, filled, config, rng, resonance, false)
		if slot_card == null:
			slot_card = _draw_free(drawable, filled, config, rng, resonance)
		if slot_card == null:
			return filled
		filled.append(slot_card)
	while filled.size() < choice_count:
		var free_card := _draw_free(drawable, filled, config, rng, resonance)
		if free_card == null:
			break
		filled.append(free_card)
	return filled


## Die Gruppe einer Karte auf den freien Plätzen.
static func get_free_group(option: AbilityUpgradeOption) -> FreeGroup:
	match option.card_pool:
		AbilityUpgradeOption.CardPool.GENERAL:
			return FreeGroup.GENERAL
		AbilityUpgradeOption.CardPool.TARGETED, AbilityUpgradeOption.CardPool.ELEMENT:
			return FreeGroup.TARGETED
	return FreeGroup.MECHANIC


## Karten des Zauberplatzes: Zauber- und Meisterkarten des Start-Zaubers und Mechanik-Karten, deren
## Tags der Start-Zauber hat.
static func _spell_slot_cards(
	drawable: Array[AbilityUpgradeOption], state: RunUpgradeState
) -> Array[AbilityUpgradeOption]:
	var start_id := state.build.get_start_ability_id()
	var start_tags := state.build.get_start_tags()
	var slot_cards: Array[AbilityUpgradeOption] = []
	for option in drawable:
		var is_spell_card := (
			option.card_pool == AbilityUpgradeOption.CardPool.SPELL
			and option.is_scoped_to(start_id)
		)
		var card_tags := option.required_tags | option.required_all_tags
		var is_tag_card := (
			option.card_pool == AbilityUpgradeOption.CardPool.MECHANIC
			and (card_tags & start_tags) != 0
		)
		if is_spell_card or is_tag_card:
			slot_cards.append(option)
	return slot_cards


## Karten des Elementplatzes: Element-Karten und gezielte Werte mit dem Element des Start-Zaubers.
static func _element_slot_cards(
	drawable: Array[AbilityUpgradeOption], state: RunUpgradeState
) -> Array[AbilityUpgradeOption]:
	var element_tag := Element.get_tag(state.build.get_start_element())
	var slot_cards: Array[AbilityUpgradeOption] = []
	for option in drawable:
		var card_tags := option.required_tags | option.required_all_tags
		var fits_element := (card_tags & element_tag) != 0
		var is_element_pool := (
			option.card_pool == AbilityUpgradeOption.CardPool.ELEMENT
			or option.card_pool == AbilityUpgradeOption.CardPool.TARGETED
		)
		if is_element_pool and fits_element:
			slot_cards.append(option)
	return slot_cards


## Ein freier Platz: Gruppe würfeln; hat sie nichts mehr, die übrigen Gruppen der Reihe nach.
static func _draw_free(
	drawable: Array[AbilityUpgradeOption],
	taken: Array[AbilityUpgradeOption],
	config: UpgradePoolConfig,
	rng: RandomNumberGenerator,
	resonance: CardResonance
) -> AbilityUpgradeOption:
	for group in _group_order(_roll_group(config, rng)):
		var group_cards: Array[AbilityUpgradeOption] = []
		for option in drawable:
			if get_free_group(option) == group:
				group_cards.append(option)
		var card := UpgradeRoller.draw_card(group_cards, taken, config, rng, resonance)
		if card != null:
			return card
	return null


static func _roll_group(config: UpgradePoolConfig, rng: RandomNumberGenerator) -> FreeGroup:
	var total := config.free_weight_general + config.free_weight_targeted
	total += config.free_weight_mechanic
	var roll := rng.randf() * total
	if roll < config.free_weight_general:
		return FreeGroup.GENERAL
	if roll < config.free_weight_general + config.free_weight_targeted:
		return FreeGroup.TARGETED
	return FreeGroup.MECHANIC


## Die gewürfelte Gruppe zuerst, dann die übrigen in fester Reihenfolge.
static func _group_order(first: FreeGroup) -> Array[FreeGroup]:
	var order: Array[FreeGroup] = [first]
	for group: FreeGroup in [FreeGroup.GENERAL, FreeGroup.TARGETED, FreeGroup.MECHANIC]:
		if group != first:
			order.append(group)
	return order
