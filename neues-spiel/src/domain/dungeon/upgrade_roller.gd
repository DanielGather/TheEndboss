class_name UpgradeRoller
extends RefCounted
## Die Ziehung der Karten bei einem Level-up (`UpgradeRoller` in PRD Fähigkeiten-Upgrades 5):
## Seltenheit würfeln, daraus gewichtet ein ziehbares Upgrade wählen, Verschmelzung und Pity
## garantieren, Ersatzkarten, wenn nichts mehr geht. Reine Funktionen ohne Szene (Regel 5); den
## Zufall liefert der eine `RandomNumberGenerator` des Laufs, der Stand kommt als `RunUpgradeState`.
##
## Die einzige Veränderung: `roll` zählt den Pity-Zähler des Stands weiter (PRD 5, Schritt 4).
## `reroll` würfelt dasselbe Level-up neu: Der Zähler startet wieder beim Stand vor `roll`.
## Abweichung vom PRD: Ersatzkarten erscheinen nur, wenn gar keine Karte ziehbar ist; sind es
## weniger ziehbare als Plätze, bleibt die Auswahl kürzer (PRD 5, "statt Duplikate").
##
## Wandlungen (PRD Fähigkeiten-Wandlung 3): Hat eine Fähigkeit mit Wandlungen ihre Maximalstufe
## erreicht, ist das nächste Level-up das Wandlungs-Angebot: ihre Wandlungen, links daneben jede
## bereite Verschmelzung mit ihr, keine anderen Karten, ohne Neu würfeln und Verbannen, die Pity
## bleibt. Ablehnen (`decline_transformation`) zieht dasselbe Level-up normal.
##
## Entwicklungen (PRD Karten, Builds und Entwicklungen 9.3) gehen den Wandlungen vor: Ab Zauberrang
## `evolution_spell_rank` bietet das nächste Level-up die Entwicklungen des Start-Zaubers an, ab
## `completion_spell_rank` die Vollendung der gewählten. Gleiches Angebot wie bei der Wandlung;
## Ablehnen (`decline_offer`) ist endgültig.


## Die Karten dieses Level-ups, geordnet: Verschmelzung und Legendär links, dann Selten, dann
## Normal. `options` sind alle Upgrades des Pools. Kann leer sein, wenn es weder ziehbare Karten
## noch Ersatzkarten gibt.
static func roll(
	state: RunUpgradeState,
	options: Array[AbilityUpgradeOption],
	config: UpgradePoolConfig,
	rng: RandomNumberGenerator
) -> Array[AbilityUpgradeOption]:
	state.pity_before_roll = state.pity_counter
	var evolution_offer := find_due_evolution_offer(state, options, config)
	if not evolution_offer.is_empty():
		return evolution_offer
	var due_base_id := find_due_transformation_base(state, options)
	if not due_base_id.is_empty():
		return _build_transformation_offer(state, options, config, due_base_id)
	return _draw_cards(state, options, config, rng)


## Lehnt die fällige Wandlung ab (für den Rest des Laufs) und zieht dasselbe Level-up normal. Leer,
## wenn keine Wandlung fällig ist; dann bleibt der Stand unverändert.
static func decline_transformation(
	state: RunUpgradeState,
	options: Array[AbilityUpgradeOption],
	config: UpgradePoolConfig,
	rng: RandomNumberGenerator
) -> Array[AbilityUpgradeOption]:
	var due_base_id := find_due_transformation_base(state, options)
	if due_base_id.is_empty():
		return []
	state.transformations.decline(due_base_id)
	return roll(state, options, config, rng)


## Lehnt das offene Angebot ab, Entwicklung oder Wandlung (endgültig), und zieht dasselbe Level-up
## neu. Leer, wenn keins fällig ist; dann bleibt der Stand unverändert.
static func decline_offer(
	state: RunUpgradeState,
	options: Array[AbilityUpgradeOption],
	config: UpgradePoolConfig,
	rng: RandomNumberGenerator
) -> Array[AbilityUpgradeOption]:
	var offer := find_due_evolution_offer(state, options, config)
	if offer.is_empty():
		return decline_transformation(state, options, config, rng)
	state.evolutions.decline_open_offer(offer[0].is_completion() or offer[0].is_spell_fusion())
	return roll(state, options, config, rng)


## Das fällige Angebot des Start-Zaubers (leer, wenn keins): ab `completion_spell_rank` die
## Vollendung der gewählten Entwicklung und jede bereite Verschmelzung des Start-Zaubers (PRD 9.3,
## entweder-oder; ohne Entwicklung nur die Verschmelzung, die auch später noch kommt, sobald ihre
## Zusatz-Fähigkeit Stufe 5 hat), sonst ab `evolution_spell_rank` die Entwicklungen des
## Start-Zaubers in der Reihenfolge der Config.
static func find_due_evolution_offer(
	state: RunUpgradeState, options: Array[AbilityUpgradeOption], config: UpgradePoolConfig
) -> Array[AbilityUpgradeOption]:
	var cards: Array[AbilityUpgradeOption] = []
	var rank := state.evolutions.get_spell_rank()
	var chosen_id := state.evolutions.get_chosen()
	if rank >= config.completion_spell_rank and not state.evolutions.is_completion_decided():
		for option in options:
			if option.is_completion() and option.completes_evolution_id == chosen_id:
				cards.append(option)
		for option in options:
			if option.is_spell_fusion() and _is_spell_fusion_ready(option, state):
				cards.append(option)
		if not cards.is_empty():
			return cards
	if rank < config.evolution_spell_rank or state.evolutions.is_evolution_decided():
		return cards
	for option in options:
		var is_evolution := (
			option.is_evolution() and not option.is_completion() and not option.is_spell_fusion()
		)
		if is_evolution and _is_scope_active(option, state):
			cards.append(option)
	return cards


## Ist das ein Angebot, das man ablehnen kann (Entwicklung, Vollendung oder Wandlung)?
static func is_decision_offer(cards: Array[AbilityUpgradeOption]) -> bool:
	for card in cards:
		if card.is_transformation() or card.is_evolution():
			return true
	return false


## Die Option, deren Wandlung jetzt fällig ist (leer, wenn keine): die erste, die in diesem Lauf
## ihre Maximalstufe erreicht hat, Wandlungen hat, nicht ersetzt ist und noch nicht entschieden.
static func find_due_transformation_base(
	state: RunUpgradeState, options: Array[AbilityUpgradeOption]
) -> String:
	var transformable: Dictionary[String, bool] = {}
	for option in options:
		if option.is_transformation():
			transformable[option.transforms_option_id] = true
	if transformable.is_empty():
		return ""
	var stacks: Dictionary[String, int] = {}
	for option_id in state.get_chosen_ids():
		stacks[option_id] = stacks.get(option_id, 0) + 1
		var is_candidate := (
			transformable.has(option_id)
			and state.is_maxed(option_id)
			and not state.is_replaced(option_id)
			and not state.transformations.is_decided(option_id)
		)
		if is_candidate:
			return option_id
	return ""


## Ist das ein Wandlungs-Angebot (mindestens eine Wandlung unter den Karten)?
static func is_transformation_offer(cards: Array[AbilityUpgradeOption]) -> bool:
	for card in cards:
		if card.is_transformation():
			return true
	return false


## Die Namen der Verschmelzungen, die mit dieser Wandlung unmöglich würden (für den Hinweis
## „Feuersturm ist danach nicht mehr möglich“): die mit ihrer Fähigkeit, die noch möglich sind.
static func find_fusions_lost_by(
	transformation: AbilityUpgradeOption,
	state: RunUpgradeState,
	options: Array[AbilityUpgradeOption]
) -> Array[String]:
	var names: Array[String] = []
	for candidate in options:
		var is_open_spell_fusion := (
			candidate.is_spell_fusion()
			and _is_scope_active(candidate, state)
			and not state.evolutions.is_completion_decided()
		)
		var needs_it := (
			(candidate.is_fusion() or is_open_spell_fusion)
			and candidate.fusion_requires_ids.has(transformation.transforms_option_id)
		)
		if needs_it and _is_fusion_still_possible(candidate, state):
			names.append(candidate.label)
	return names


## Würfelt die Karten des offenen Level-ups neu und verbraucht einen Versuch
## (`UpgradePoolConfig.rerolls_per_run` plus `RunUpgradeState.extra_rerolls`). Leer, wenn keine
## Versuche mehr übrig sind oder nichts zu ziehen ist; dann bleibt der Stand unverändert.
static func reroll(
	state: RunUpgradeState,
	options: Array[AbilityUpgradeOption],
	config: UpgradePoolConfig,
	rng: RandomNumberGenerator
) -> Array[AbilityUpgradeOption]:
	if get_rerolls_left(state, config) <= 0:
		return []
	if not find_due_transformation_base(state, options).is_empty():
		return []
	if not find_due_evolution_offer(state, options, config).is_empty():
		return []
	var pity_after_roll := state.pity_counter
	state.pity_counter = state.pity_before_roll
	var cards := _draw_cards(state, options, config, rng)
	if cards.is_empty():
		state.pity_counter = pity_after_roll
		return cards
	state.rerolls_used += 1
	return cards


static func _draw_cards(
	state: RunUpgradeState,
	options: Array[AbilityUpgradeOption],
	config: UpgradePoolConfig,
	rng: RandomNumberGenerator
) -> Array[AbilityUpgradeOption]:
	var drawable := _find_drawable_options(state, options, config)
	var resonance := CardResonance.create(state, options, config)
	var cards: Array[AbilityUpgradeOption] = []

	if config.fusion_guaranteed:
		for fusion in _filter_by_rarity(drawable, UpgradeRarity.Rarity.FUSION):
			if cards.size() < _choice_count(state, config):
				cards.append(fusion)
	var pity_is_due := (
		config.pity_after_level_ups > 0 and (state.pity_counter >= config.pity_after_level_ups)
	)
	pity_is_due = pity_is_due or _is_marked_card_due(state)
	if pity_is_due:
		var legendaries := _filter_by_rarity(drawable, UpgradeRarity.Rarity.LEGENDARY)
		if not legendaries.is_empty() and cards.size() < _choice_count(state, config):
			cards.append(_pick_weighted(legendaries, rng, resonance))

	cards = CardSlotDraw.fill(
		cards, drawable, state, config, rng, resonance, _choice_count(state, config)
	)

	if cards.is_empty():
		cards = _pick_fillers(state, options, config)
	_update_pity(state, cards)
	return _sort_by_rarity(cards)


## Ist das Upgrade jetzt ziehbar? Ersatzkarten werden hier nie gezogen (nur als Ersatz).
static func is_drawable(
	option: AbilityUpgradeOption, state: RunUpgradeState, config: UpgradePoolConfig
) -> bool:
	return (
		not config.filler_upgrade_ids.has(option.id)
		and not option.is_transformation()
		and not option.is_evolution()
		and not state.is_banished(option.id)
		and _is_scope_active(option, state)
		and _is_form_allowed(option, state)
		and not state.is_replaced(option.id)
		and not state.is_maxed(option.id)
		and state.player_level >= option.min_player_level
		and fits_build(option, state.build)
		and _fits_path(option, state)
		and _is_requirement_met(option, state)
		and _fits_into_active_abilities(option, state, config)
		and _is_rarity_allowed(option, state, config)
		and _is_fusion_ready(option, state)
	)


## Wie viele Rerolls noch übrig sind (Config plus Würfelmarken, minus die schon genutzten).
static func get_rerolls_left(state: RunUpgradeState, config: UpgradePoolConfig) -> int:
	return config.rerolls_per_run + state.extra_rerolls - state.rerolls_used


## Wie viele Verbannungen noch übrig sind (PRD_Verbrauchsgueter_Verbannen 5).
static func get_banishes_left(state: RunUpgradeState, config: UpgradePoolConfig) -> int:
	return config.base_banishes_per_run + state.extra_banishes - state.banishes_used


## Darf diese Karte jetzt verbannt werden? Nur mit übrigen Verbannungen, Verschmelzung und
## Ersatzkarten nur, wenn die Config es erlaubt.
static func can_banish(
	option: AbilityUpgradeOption, state: RunUpgradeState, config: UpgradePoolConfig
) -> bool:
	if get_banishes_left(state, config) <= 0:
		return false
	if option.is_transformation() or option.is_evolution():
		return false
	if option.is_fusion() and not config.fusion_banishable:
		return false
	return config.filler_banishable or not config.filler_upgrade_ids.has(option.id)


## Verbannt die Karte an `index` und ersetzt nur sie durch eine neu gezogene (gleiche Ziehung, ohne
## Duplikat zu den übrigen Karten); ist nichts mehr ziehbar, durch eine Ersatzkarte, sonst fällt sie
## weg. Der Pity-Zähler bleibt (die verbannte Karte war angeboten). Ohne erlaubtes Verbannen bleiben
## die Karten, wie sie sind.
static func replace_card(
	cards: Array[AbilityUpgradeOption],
	index: int,
	state: RunUpgradeState,
	options: Array[AbilityUpgradeOption],
	config: UpgradePoolConfig,
	rng: RandomNumberGenerator
) -> Array[AbilityUpgradeOption]:
	if index < 0 or index >= cards.size() or not can_banish(cards[index], state, config):
		return cards
	if is_decision_offer(cards):
		return cards
	state.banish(cards[index].id)
	var others := cards.duplicate()
	others.remove_at(index)
	var drawable := _find_drawable_options(state, options, config)
	var replacement := draw_card(
		drawable, others, config, rng, CardResonance.create(state, options, config)
	)
	if replacement == null:
		for filler in _pick_fillers(state, options, config):
			if not others.has(filler):
				replacement = filler
				break
	var replaced := cards.duplicate()
	if replacement == null:
		replaced.remove_at(index)
	else:
		replaced[index] = replacement
	return replaced


## Die Namen der Verschmelzungen, die diese Option als Bestandteil brauchen (für den Hinweis
## „Feuersturm ist danach nicht mehr möglich“).
static func find_fusions_needing(
	option: AbilityUpgradeOption, options: Array[AbilityUpgradeOption]
) -> Array[String]:
	var names: Array[String] = []
	for candidate in options:
		if candidate.is_fusion() and candidate.fusion_requires_ids.has(option.id):
			names.append(candidate.label)
	return names


static func _find_drawable_options(
	state: RunUpgradeState, options: Array[AbilityUpgradeOption], config: UpgradePoolConfig
) -> Array[AbilityUpgradeOption]:
	var drawable: Array[AbilityUpgradeOption] = []
	for option in options:
		if is_drawable(option, state, config):
			drawable.append(option)
	return drawable


## Eine Option gilt für jede Fähigkeit (`ANY`), für den Start-Zauber (immer aktiv) oder für eine
## bestimmte. Die muss aktiv sein, es sei denn, die Option schaltet sie gerade erst frei (Stufe 1
## des Flammenmantels).
static func _is_scope_active(option: AbilityUpgradeOption, state: RunUpgradeState) -> bool:
	if option.scope == AbilityUpgradeOption.Scope.START_SPELL:
		return true
	if option.scope == AbilityUpgradeOption.Scope.ADDITIONAL_ABILITIES:
		return state.build.get_active_count() > 1
	var granted_ability_id := (
		option.get_effect_for_stack(state.get_stacks(option.id) + 1).get_granted_ability_id()
	)
	for ability_id: DungeonAbility.Id in DungeonAbility.Id.values():
		if option.is_scoped_to(ability_id):
			return state.is_ability_active(ability_id) or granted_ability_id == ability_id
	return true


## Frost-Läufe bekommen keine Formen (PRD Karten 11, bis Phase B; Antwort von Daniel vom
## 08.12.2026): keine Karte, die Mantel, Welle oder Schauer freischaltet.
static func _is_form_allowed(option: AbilityUpgradeOption, state: RunUpgradeState) -> bool:
	if state.build.offers_forms():
		return true
	var granted := option.get_effect_for_stack(state.get_stacks(option.id) + 1)
	return not RunBuild.FORM_ABILITIES.has(granted.get_granted_ability_id())


## Die Voraussetzungen an den Build (PRD Karten, Builds und Entwicklungen 4.3), alle nach den
## wirksamen Tags: ein Tag passt (`required_tags`), alle passen (`required_all_tags`), keines der
## ausgeschlossenen, ein Kennwert passt, genug Elemente.
static func fits_build(option: AbilityUpgradeOption, build: RunBuild) -> bool:
	var tags := build.get_active_tags()
	return (
		AbilityTag.matches_any(tags, option.required_tags)
		and (tags & option.required_all_tags) == option.required_all_tags
		and (tags & option.excluded_tags) == 0
		and build.has_stat_keys(option.required_stat_keys)
		and build.get_element_count() >= option.required_element_count
		and (option.max_element_count == 0 or build.get_element_count() <= option.max_element_count)
		and _fits_start_element(option, build)
	)


## Ein gewählter Pfad (PRD Karten 10.2) nimmt Karten aus dem Pool, die keines seiner Tags und kein
## Element des Builds tragen; Karten ohne Tag-Voraussetzung (allgemeine Werte) bleiben.
static func _fits_path(option: AbilityUpgradeOption, state: RunUpgradeState) -> bool:
	var path_tags := state.waypoints.get_path_tags()
	var card_tags := option.required_tags | option.required_all_tags
	if path_tags == 0 or card_tags == 0:
		return true
	var element_tags := (
		state.build.get_active_tags()
		& (AbilityTag.Tag.FIRE | AbilityTag.Tag.FROST | AbilityTag.Tag.LIGHTNING)
	)
	return (card_tags & (path_tags | element_tags)) != 0


## Wandelkarten (PRD Karten 8.3): nur für einen Start-Zauber ihres Elements und nur eine je Lauf.
static func _fits_start_element(option: AbilityUpgradeOption, build: RunBuild) -> bool:
	if option.effect == null:
		return true
	var required := option.effect.get_required_start_element()
	if required == Element.Kind.NONE:
		return true
	return build.get_start_element() == required and build.get_card_element() == Element.Kind.NONE


static func _is_requirement_met(option: AbilityUpgradeOption, state: RunUpgradeState) -> bool:
	return not option.has_requirement() or state.get_stacks(option.requires_upgrade_id) > 0


## Eine Option, die eine noch inaktive Fähigkeit bringt, braucht einen freien Platz.
static func _fits_into_active_abilities(
	option: AbilityUpgradeOption, state: RunUpgradeState, config: UpgradePoolConfig
) -> bool:
	var next_stack := state.get_stacks(option.id) + 1
	var granted_ability_id := option.get_effect_for_stack(next_stack).get_granted_ability_id()
	if granted_ability_id == AbilityUpgradeEffect.NO_ABILITY:
		return true
	if state.is_ability_active(granted_ability_id as DungeonAbility.Id):
		return true
	var active_count := state.get_active_ability_count()
	if option.is_fusion():
		active_count -= state.count_abilities_replaced_by(option)
	return active_count < config.max_active_abilities


static func _is_rarity_allowed(
	option: AbilityUpgradeOption, state: RunUpgradeState, config: UpgradePoolConfig
) -> bool:
	if option.rarity != UpgradeRarity.Rarity.LEGENDARY:
		return true
	return (
		state.player_level >= config.legendary_min_player_level
		and state.get_legendary_pick_count() < config.max_legendary_per_run
	)


## Eine Verschmelzung ist ziehbar, wenn alle Voraussetzungen auf Maximalstufe sind und keine
## gewandelt oder schon von einer anderen Verschmelzung ersetzt ist (Weg A, PRD
## Fähigkeiten-Wandlung 3.3).
static func _is_fusion_ready(option: AbilityUpgradeOption, state: RunUpgradeState) -> bool:
	if not option.is_fusion():
		return true
	for required_id in option.fusion_requires_ids:
		if not state.is_maxed(required_id):
			return false
	return _is_fusion_still_possible(option, state)


## Eine Verschmelzung des Start-Zaubers ist bereit, wenn sie zu ihm gehört, ihre Zusatz-Fähigkeit
## auf Maximalstufe ist (nicht gewandelt, nicht schon verschmolzen) und sie in den Lauf passt.
static func _is_spell_fusion_ready(option: AbilityUpgradeOption, state: RunUpgradeState) -> bool:
	for required_id in option.fusion_requires_ids:
		if not state.is_maxed(required_id):
			return false
	return _is_scope_active(option, state) and _is_fusion_still_possible(option, state)


## Kann diese Verschmelzung noch kommen? Nicht, wenn sie schon gewählt ist oder eine Voraussetzung
## gewandelt oder von einer anderen Verschmelzung ersetzt wurde.
static func _is_fusion_still_possible(fusion: AbilityUpgradeOption, state: RunUpgradeState) -> bool:
	if state.get_stacks(fusion.id) > 0 or state.is_replaced(fusion.id):
		return false
	for required_id in fusion.fusion_requires_ids:
		if state.is_replaced(required_id) or state.transformations.is_transformed(required_id):
			return false
	return true


## Das Wandlungs-Angebot: die bereiten Verschmelzungen mit dieser Fähigkeit links, dann ihre
## Wandlungen in der Reihenfolge der Config.
static func _build_transformation_offer(
	state: RunUpgradeState,
	options: Array[AbilityUpgradeOption],
	config: UpgradePoolConfig,
	base_option_id: String
) -> Array[AbilityUpgradeOption]:
	var cards: Array[AbilityUpgradeOption] = []
	for option in options:
		var is_ready_fusion := (
			option.is_fusion()
			and option.fusion_requires_ids.has(base_option_id)
			and is_drawable(option, state, config)
		)
		if is_ready_fusion:
			cards.append(option)
	for option in options:
		if option.is_transformation() and option.transforms_option_id == base_option_id:
			cards.append(option)
	return cards


## Eine Karte nach dem Ablauf des PRD: Seltenheit würfeln; ist deren Topf leer, die nächstniedrigere
## versuchen, dann die nächsthöhere. Innerhalb der Seltenheit nach Gewicht mal Resonanz
## (`resonance`, `null` = ohne). `null`, wenn nichts mehr da ist. Ohne `may_climb` (feste Plätze,
## PRD Karten 4.5) nie eine höhere Seltenheit als gewürfelt: Sonst käme die einzige legendäre Karte
## eines kleinen Platz-Topfs bei jedem Level-up.
static func draw_card(
	drawable: Array[AbilityUpgradeOption],
	taken: Array[AbilityUpgradeOption],
	config: UpgradePoolConfig,
	rng: RandomNumberGenerator,
	resonance: CardResonance = null,
	may_climb: bool = true
) -> AbilityUpgradeOption:
	var legendary_is_available := not (
		_find_available(drawable, taken, UpgradeRarity.Rarity.LEGENDARY).is_empty()
	)
	var chosen_rarity := _roll_rarity(config, legendary_is_available, rng)
	for rarity in _get_fallback_order(chosen_rarity):
		if (
			not may_climb
			and UpgradeRarity.ORDER.find(rarity) > UpgradeRarity.ORDER.find(chosen_rarity)
		):
			break
		var available := _find_available(drawable, taken, rarity)
		if not available.is_empty():
			return _pick_weighted(available, rng, resonance)
	return null


## Die ziehbaren Upgrades dieser Seltenheit, deren Werteart (`stat_family`) noch nicht unter den
## Karten ist; dieselbe Werteart erscheint nie zweimal, auch nicht in anderer Seltenheit.
static func _find_available(
	drawable: Array[AbilityUpgradeOption],
	taken: Array[AbilityUpgradeOption],
	rarity: UpgradeRarity.Rarity
) -> Array[AbilityUpgradeOption]:
	var available: Array[AbilityUpgradeOption] = []
	for option in _filter_by_rarity(drawable, rarity):
		if not _is_family_taken(option, taken):
			available.append(option)
	return available


static func _is_family_taken(
	option: AbilityUpgradeOption, taken: Array[AbilityUpgradeOption]
) -> bool:
	for taken_card in taken:
		if taken_card == option or taken_card.get_family_id() == option.get_family_id():
			return true
	return false


## Würfelt die Seltenheit nach den Gewichten; Legendär zählt 0, wenn nichts Legendäres ziehbar ist.
static func _roll_rarity(
	config: UpgradePoolConfig, legendary_is_drawable: bool, rng: RandomNumberGenerator
) -> UpgradeRarity.Rarity:
	var weight_legendary := config.weight_legendary if legendary_is_drawable else 0.0
	var roll := (
		rng.randf()
		* (config.weight_common + config.weight_rare + config.weight_epic + weight_legendary)
	)
	if roll < config.weight_common:
		return UpgradeRarity.Rarity.COMMON
	roll -= config.weight_common
	if roll < config.weight_rare:
		return UpgradeRarity.Rarity.RARE
	roll -= config.weight_rare
	if roll < config.weight_epic:
		return UpgradeRarity.Rarity.EPIC
	return UpgradeRarity.Rarity.LEGENDARY


## Erst die gewürfelte Seltenheit, dann die niedrigeren (absteigend), dann die höheren.
static func _get_fallback_order(chosen: UpgradeRarity.Rarity) -> Array[UpgradeRarity.Rarity]:
	var order: Array[UpgradeRarity.Rarity] = []
	var chosen_index := UpgradeRarity.ORDER.find(chosen)
	for rarity_index in UpgradeRarity.ORDER.size():
		if rarity_index <= chosen_index:
			order.push_front(UpgradeRarity.ORDER[rarity_index])
	for rarity_index in UpgradeRarity.ORDER.size():
		if rarity_index > chosen_index:
			order.append(UpgradeRarity.ORDER[rarity_index])
	return order


static func _filter_by_rarity(
	options: Array[AbilityUpgradeOption], rarity: UpgradeRarity.Rarity
) -> Array[AbilityUpgradeOption]:
	var matching: Array[AbilityUpgradeOption] = []
	for option in options:
		if option.rarity == rarity:
			matching.append(option)
	return matching


## Wählt nach `weight` (mal Resonanz, wenn da) einen Eintrag; ein Wurf je Aufruf.
static func _pick_weighted(
	options: Array[AbilityUpgradeOption],
	rng: RandomNumberGenerator,
	resonance: CardResonance = null
) -> AbilityUpgradeOption:
	var weights: Array[float] = []
	var total_weight := 0.0
	for option in options:
		var option_weight := option.weight
		if resonance != null:
			option_weight *= resonance.get_factor(option)
		weights.append(option_weight)
		total_weight += option_weight
	var roll := rng.randf() * total_weight
	for option_index in options.size():
		var option := options[option_index]
		roll -= weights[option_index]
		if roll < 0.0:
			return option
	return options[options.size() - 1]


## Die Ersatzkarten, soweit sie noch nicht an ihrer Grenze sind.
static func _pick_fillers(
	state: RunUpgradeState, options: Array[AbilityUpgradeOption], config: UpgradePoolConfig
) -> Array[AbilityUpgradeOption]:
	var fillers: Array[AbilityUpgradeOption] = []
	for option in options:
		var is_available := (
			config.filler_upgrade_ids.has(option.id) and not state.is_maxed(option.id)
		)
		if is_available and fillers.size() < _choice_count(state, config):
			fillers.append(option)
	return fillers


## Mit einer legendären Karte (nicht Verschmelzung) geht der Zähler auf 0, sonst um 1 hoch.
static func _update_pity(state: RunUpgradeState, cards: Array[AbilityUpgradeOption]) -> void:
	for card in cards:
		if card.rarity == UpgradeRarity.Rarity.LEGENDARY:
			state.pity_counter = 0
			state.has_offered_legendary = true
			return
	state.pity_counter += 1


## Verschmelzung und Legendär zuerst, dann Selten, dann Normal; innerhalb gleich bleibt die Ordnung.
static func _sort_by_rarity(cards: Array[AbilityUpgradeOption]) -> Array[AbilityUpgradeOption]:
	var sorted_cards: Array[AbilityUpgradeOption] = []
	var order: Array[UpgradeRarity.Rarity] = [
		UpgradeRarity.Rarity.FUSION,
		UpgradeRarity.Rarity.LEGENDARY,
		UpgradeRarity.Rarity.EPIC,
		UpgradeRarity.Rarity.RARE,
		UpgradeRarity.Rarity.COMMON,
	]
	for rarity in order:
		sorted_cards.append_array(_filter_by_rarity(cards, rarity))
	return sorted_cards


## Karten je Level-up: die der Config plus die der Relikte, höchstens `max_choices_per_level_up`.
static func _choice_count(state: RunUpgradeState, config: UpgradePoolConfig) -> int:
	return mini(config.choices_per_level_up + state.extra_choices, config.max_choices_per_level_up)


## Die Gezinkte Karte (PRD_Relikte_Katalog 4.1): Ist bis zu ihrem Level noch keine legendäre Karte
## angeboten worden, gilt dieses Level-up wie eine fällige Pity (einmal je Lauf).
static func _is_marked_card_due(state: RunUpgradeState) -> bool:
	return (
		state.guaranteed_legendary_by_level > 0
		and not state.has_offered_legendary
		and state.player_level >= state.guaranteed_legendary_by_level
	)
