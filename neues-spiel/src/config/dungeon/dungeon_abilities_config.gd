class_name DungeonAbilitiesConfig
extends Resource
## Alle Fähigkeiten des Dungeons und ihre Level-up-Optionen in einem Objekt
## (`DUNGEON_ABILITY_DEFS` in dungeon-abilities.config.ts, `FIREWAVE_CONFIG`, `FLAME_CLOAK_CONFIG`
## und `METEOR_SHOWER_CONFIG` in TheIdle, dazu `DUNGEON_ABILITY_UPGRADE_OPTIONS` in
## dungeon-ability-upgrades.config.ts). Der Feuerball ist die immer aktive Basis-Fähigkeit, die
## übrigen drei schaltet ein Level-up frei (`UnlockAbilityEffect`). Eigene, vom Boss-Kampf
## unabhängige Balance-Achse. **Schaden (Regel 9):** Die Grundschäden sind Vielfache des Basiswerts
## von `attack_damage` (`base_damage_factor` und Verwandte), nie feste Zahlen.

## Die Karte, die eine Form freischaltet oder verschmilzt, je Fähigkeit (Name der Fähigkeit).
const FORM_OPTION_IDS: Dictionary[DungeonAbility.Id, String] = {
	DungeonAbility.Id.FIREWAVE: "fire_wave",
	DungeonAbility.Id.FLAME_CLOAK: "flame_cloak",
	DungeonAbility.Id.METEOR_SHOWER: "unlock_meteor_shower",
	DungeonAbility.Id.FIRESTORM: "firestorm",
	DungeonAbility.Id.EMBER_QUAKE: "ember_quake",
	DungeonAbility.Id.WORLD_BLAZE: "world_blaze",
}

@export_group("Fähigkeiten")
## Die Basis-Fähigkeit.
@export var fireball: AbilityDef
## Die freischaltbare Feuerwelle.
@export var firewave: FirewaveConfig
## Der freischaltbare Flammenmantel.
@export var flame_cloak: FlameCloakConfig
## Der freischaltbare Meteorschauer.
@export var meteor_shower: MeteorShowerConfig
## Der Feuersturm, die Verschmelzung aus Feuerwelle und Flammenmantel.
@export var firestorm: FirestormConfig
## Das Glutbeben, die Verschmelzung aus Meteorschauer und Feuerwelle.
@export var ember_quake: EmberQuakeConfig
## Der Weltenbrand, die Verschmelzung aus Feuersturm und Meteorschauer.
@export var world_blaze: WorldBlazeConfig
## Der Kettenblitz, ein Start-Zauber (Fertigkeits-Rune, PRD Kettenblitz/Pulsschlag 5.1).
@export var chain_lightning: ChainLightningConfig
## Der Pulsschlag, ein Start-Zauber (Fertigkeits-Rune, PRD Kettenblitz/Pulsschlag 5.2).
@export var pulse: PulseConfig
## Die Frostlanze, ein Start-Zauber (Fertigkeits-Rune, PRD Zauber, Auslöser, Runenwörter 4.1).
@export var frost_lance: FrostLanceConfig
## Der Glutstrahl, ein Start-Zauber (Fertigkeits-Rune, PRD Zauber, Auslöser, Runenwörter 4.2).
@export var ember_beam: EmberBeamConfig
## Die Glutgeister, ein Start-Zauber (Fertigkeits-Rune, PRD Zauber, Auslöser, Runenwörter 4.3).
@export var ember_spirits: EmberSpiritsConfig
## Die Runenmine, ein Start-Zauber (Fertigkeits-Rune, PRD Zauber, Auslöser, Runenwörter 4.4).
@export var rune_mine: RuneMineConfig

@export_group("Level-up")
## Alle Optionen der Level-up-Auswahl. Die Reihenfolge ist die der Referenz; bei einem Level-up
## wird zufällig aus den gültigen Optionen gewählt.
@export var upgrades: Array[AbilityUpgradeOption] = []
## Die Wörter je Element für Kartennamen mit Vorlage (`AbilityUpgradeOption.label_template`, PRD
## Karten, Builds und Entwicklungen 4.4), eins je Element (Feuer, Frost, Blitz). Abweichung vom
## PRD: Sie stehen hier statt in der `ElementInfoConfig`, weil jede Kartenauswahl sie kennt.
@export var card_words: Array[ElementCardWords] = []

@export_group("Entwicklungen")
## Wie die Träger der Entwicklungen aussehen (Glutkugeln, Blitzkugeln; PRD Karten 9.4).
@export var carriers_look: SpellCarriersLook = SpellCarriersLook.new()

@export_group("Reaktionen")
## Wie Splittertod und Thermoschock aussehen (PRD Karten 8.1 und 8.2; `CardReactionView`).
@export var card_reaction_look: CardReactionLook = CardReactionLook.new()

@export_group("Formen je Element")
## Die Formen (Mantel, Welle, Schauer, ihre Wandlungen und Verschmelzungen) in anderen Elementen als
## Feuer (PRD Karten, Builds und Entwicklungen 11): Namen, Beschreibungen und Optik, höchstens eine
## je Element. Abweichung vom PRD: eine Def je Element mit allen Formen statt je Form und Element.
@export var form_variants: Array[FormElementVariantDef] = []


## Die Tags jeder Fähigkeit als Bitfeld (`AbilityTag`), für die Ziehung der Level-up-Karten.
func get_ability_tags() -> Dictionary[DungeonAbility.Id, int]:
	return {
		DungeonAbility.Id.FIREBALL: fireball.traits.tags,
		DungeonAbility.Id.FIREWAVE: firewave.traits.tags,
		DungeonAbility.Id.FLAME_CLOAK: flame_cloak.traits.tags,
		DungeonAbility.Id.METEOR_SHOWER: meteor_shower.traits.tags,
		DungeonAbility.Id.FIRESTORM: firestorm.traits.tags,
		DungeonAbility.Id.EMBER_QUAKE: ember_quake.traits.tags,
		DungeonAbility.Id.WORLD_BLAZE: world_blaze.traits.tags,
		DungeonAbility.Id.CHAIN_LIGHTNING: chain_lightning.traits.tags,
		DungeonAbility.Id.PULSE: pulse.traits.tags,
		DungeonAbility.Id.FROST_LANCE: frost_lance.traits.tags,
		DungeonAbility.Id.EMBER_BEAM: ember_beam.traits.tags,
		DungeonAbility.Id.EMBER_SPIRITS: ember_spirits.traits.tags,
		DungeonAbility.Id.RUNE_MINE: rune_mine.traits.tags,
	}


## Die Kennwerte jeder Fähigkeit als Bitfeld (`AbilityStatKey`), für die Voraussetzungen der Karten.
func get_ability_stat_keys() -> Dictionary[DungeonAbility.Id, int]:
	var keys: Dictionary[DungeonAbility.Id, int] = {}
	var traits_by_id := _get_ability_traits()
	for ability_id in traits_by_id:
		keys[ability_id] = traits_by_id[ability_id].stat_keys
	return keys


## Die Kennzeichen jeder Fähigkeit des Laufs (mit Zusatz-Fähigkeiten und Verschmelzungen).
func _get_ability_traits() -> Dictionary[DungeonAbility.Id, AbilityTraits]:
	return {
		DungeonAbility.Id.FIREBALL: fireball.traits,
		DungeonAbility.Id.FIREWAVE: firewave.traits,
		DungeonAbility.Id.FLAME_CLOAK: flame_cloak.traits,
		DungeonAbility.Id.METEOR_SHOWER: meteor_shower.traits,
		DungeonAbility.Id.FIRESTORM: firestorm.traits,
		DungeonAbility.Id.EMBER_QUAKE: ember_quake.traits,
		DungeonAbility.Id.WORLD_BLAZE: world_blaze.traits,
		DungeonAbility.Id.CHAIN_LIGHTNING: chain_lightning.traits,
		DungeonAbility.Id.PULSE: pulse.traits,
		DungeonAbility.Id.FROST_LANCE: frost_lance.traits,
		DungeonAbility.Id.EMBER_BEAM: ember_beam.traits,
		DungeonAbility.Id.EMBER_SPIRITS: ember_spirits.traits,
		DungeonAbility.Id.RUNE_MINE: rune_mine.traits,
	}


## Die Wörter dieses Elements für Kartennamen; ohne Element (NONE) die des Feuers (Runenmine ohne
## Wechsel-Rune gilt als Feuer). `null`, wenn sie fehlen.
func get_card_words(element: Element.Kind) -> ElementCardWords:
	var wanted := Element.Kind.FIRE if element == Element.Kind.NONE else element
	for words in card_words:
		if words != null and words.element == wanted:
			return words
	return null


## Der Name dieser Karte im Lauf mit diesem Element (Vorlage mit den Wörtern des Elements).
func get_card_label(option: AbilityUpgradeOption, element: Element.Kind) -> String:
	return option.get_label_for(get_card_words(element))


## Die Formen in diesem Element, oder `null` (Feuer und ohne Element: die Optionen selbst).
func get_form_variant(element: Element.Kind) -> FormElementVariantDef:
	for variant in form_variants:
		if variant != null and variant.element == element:
			return variant
	return null


## Wie die Form `ability_id` in diesem Element in der Fähigkeitsleiste heißt; `null` = wie in der
## `AbilityListUiConfig` (Feuer, oder keine Form).
func get_form_display(ability_id: DungeonAbility.Id, element: Element.Kind) -> AbilityDisplay:
	var variant := get_form_variant(element)
	if variant == null or not FORM_OPTION_IDS.has(ability_id):
		return null
	var text := variant.find_text(FORM_OPTION_IDS[ability_id])
	return text.ability_display if text != null else null


## Die Fähigkeit dieses Start-Zaubers (Grundschaden, Abklingzeit, Tags); `null`, wenn die ID kein
## Start-Zauber ist (`DungeonAbility.can_be_start_spell`).
func get_start_spell_def(ability_id: DungeonAbility.Id) -> AbilityDef:
	var defs: Dictionary[DungeonAbility.Id, AbilityDef] = {
		DungeonAbility.Id.FIREBALL: fireball,
		DungeonAbility.Id.CHAIN_LIGHTNING: chain_lightning,
		DungeonAbility.Id.PULSE: pulse,
		DungeonAbility.Id.FROST_LANCE: frost_lance,
		DungeonAbility.Id.EMBER_BEAM: ember_beam,
		DungeonAbility.Id.EMBER_SPIRITS: ember_spirits,
		DungeonAbility.Id.RUNE_MINE: rune_mine,
	}
	return defs.get(ability_id)


## Die Option mit dieser ID, oder `null`, wenn es keine gibt.
func get_upgrade(upgrade_id: String) -> AbilityUpgradeOption:
	for option in upgrades:
		if option != null and option.id == upgrade_id:
			return option
	return null


## Prüft sich selbst und die Verweise der Optionen untereinander (Regel 8): doppelte IDs und
## `requires_upgrade_id`, das keine Option nennt. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if fireball == null:
		problems.append("fireball fehlt.")
	else:
		_append_prefixed(problems, "fireball", fireball.validate())
	if firewave == null:
		problems.append("firewave fehlt.")
	else:
		_append_prefixed(problems, "firewave", firewave.validate())
	if flame_cloak == null:
		problems.append("flame_cloak fehlt.")
	else:
		_append_prefixed(problems, "flame_cloak", flame_cloak.validate())
	if meteor_shower == null:
		problems.append("meteor_shower fehlt.")
	else:
		_append_prefixed(problems, "meteor_shower", meteor_shower.validate())
	if firestorm == null:
		problems.append("firestorm fehlt.")
	else:
		_append_prefixed(problems, "firestorm", firestorm.validate())
	if ember_quake == null:
		problems.append("ember_quake fehlt.")
	else:
		_append_prefixed(problems, "ember_quake", ember_quake.validate())
	if world_blaze == null:
		problems.append("world_blaze fehlt.")
	else:
		_append_prefixed(problems, "world_blaze", world_blaze.validate())
	if chain_lightning == null:
		problems.append("chain_lightning fehlt.")
	else:
		_append_prefixed(problems, "chain_lightning", chain_lightning.validate())
	if pulse == null:
		problems.append("pulse fehlt.")
	else:
		_append_prefixed(problems, "pulse", pulse.validate())
	if frost_lance == null:
		problems.append("frost_lance fehlt.")
	else:
		_append_prefixed(problems, "frost_lance", frost_lance.validate())
	if ember_beam == null:
		problems.append("ember_beam fehlt.")
	else:
		_append_prefixed(problems, "ember_beam", ember_beam.validate())
	if ember_spirits == null:
		problems.append("ember_spirits fehlt.")
	else:
		_append_prefixed(problems, "ember_spirits", ember_spirits.validate())
	if rune_mine == null:
		problems.append("rune_mine fehlt.")
	else:
		_append_prefixed(problems, "rune_mine", rune_mine.validate())
	if carriers_look == null:
		problems.append("carriers_look fehlt.")
	else:
		_append_prefixed(problems, "carriers_look", carriers_look.validate())
	if card_reaction_look == null:
		problems.append("card_reaction_look fehlt.")
	else:
		_append_prefixed(problems, "card_reaction_look", card_reaction_look.validate())
	problems.append_array(_find_upgrade_problems())
	problems.append_array(_find_card_word_problems())
	problems.append_array(_find_form_variant_problems())
	return problems


## Je Element höchstens eine Variante; jeder Text nennt eine Option, jede Form hat ihre Anzeige.
func _find_form_variant_problems() -> Array[String]:
	var problems: Array[String] = []
	var elements: Dictionary[Element.Kind, bool] = {}
	for variant in form_variants:
		if variant == null:
			problems.append("form_variants: leerer Eintrag.")
			continue
		if elements.has(variant.element):
			problems.append("form_variants: Element %d kommt doppelt vor." % variant.element)
		elements[variant.element] = true
		_append_prefixed(problems, "form_variants", variant.validate())
		for text in variant.texts:
			if text != null and get_upgrade(text.option_id) == null:
				problems.append("form_variants: Option %s gibt es nicht." % text.option_id)
		for ability_id in FORM_OPTION_IDS:
			var text := variant.find_text(FORM_OPTION_IDS[ability_id])
			if text == null or text.ability_display == null:
				problems.append(
					(
						"form_variants: %s braucht einen Text mit ability_display."
						% [FORM_OPTION_IDS[ability_id]]
					)
				)
	return problems


## Jedes Element (Feuer, Frost, Blitz) hat genau einen Eintrag mit allen Wörtern.
## Nutzt eine Karte eine Namensvorlage, braucht jedes Element genau einen Eintrag, sonst höchstens
## einen.
func _find_card_word_problems() -> Array[String]:
	var problems: Array[String] = []
	var needs_words := upgrades.any(
		func(option: AbilityUpgradeOption) -> bool:
			return option != null and not option.label_template.is_empty()
	)
	for element: Element.Kind in [Element.Kind.FIRE, Element.Kind.FROST, Element.Kind.LIGHTNING]:
		var count := 0
		for words in card_words:
			if words != null and words.element == element:
				count += 1
				_append_prefixed(problems, "card_words", words.validate())
		if count > 1 or (needs_words and count == 0):
			problems.append(
				"card_words: Element %d braucht genau einen Eintrag (hat %d)." % [element, count]
			)
	return problems


func _find_upgrade_problems() -> Array[String]:
	var problems: Array[String] = []
	var known_ids: Dictionary[String, bool] = {}
	for option in upgrades:
		if option != null:
			known_ids[option.id] = true

	var seen_ids: Dictionary[String, bool] = {}
	for upgrade_index in upgrades.size():
		var option := upgrades[upgrade_index]
		if option == null:
			problems.append("upgrades[%d] fehlt." % upgrade_index)
			continue
		var prefix := 'Option "%s"' % option.id
		_append_prefixed(problems, prefix, option.validate())
		if seen_ids.has(option.id):
			problems.append('doppelte Option-ID "%s".' % option.id)
		seen_ids[option.id] = true
		if option.has_requirement() and not known_ids.has(option.requires_upgrade_id):
			problems.append(
				(
					'%s: requires_upgrade_id "%s" nennt keine Option.'
					% [prefix, option.requires_upgrade_id]
				)
			)
		for required_id in option.fusion_requires_ids:
			if not known_ids.has(required_id):
				problems.append(
					'%s: fusion_requires_ids "%s" nennt keine Option.' % [prefix, required_id]
				)
		problems.append_array(_find_transformation_problems(option, prefix))
		var evolution := get_upgrade(option.completes_evolution_id)
		if option.is_completion() and (evolution == null or evolution.is_completion()):
			problems.append(
				(
					'%s: completes_evolution_id "%s" nennt keine Entwicklung.'
					% [prefix, option.completes_evolution_id]
				)
			)
	return problems


## Eine Wandlung muss eine Option mit Stufen nennen (sonst wird sie nie fällig).
func _find_transformation_problems(option: AbilityUpgradeOption, prefix: String) -> Array[String]:
	var problems: Array[String] = []
	if not option.is_transformation() or option.transforms_option_id.is_empty():
		return problems
	var base := get_upgrade(option.transforms_option_id)
	if base == null:
		problems.append(
			(
				'%s: transforms_option_id "%s" nennt keine Option.'
				% [prefix, option.transforms_option_id]
			)
		)
	elif not base.has_pick_limit():
		problems.append(
			(
				'%s: transforms_option_id "%s" hat keine Maximalstufe.'
				% [prefix, option.transforms_option_id]
			)
		)
	return problems


func _append_prefixed(
	problems: Array[String], prefix: String, child_problems: Array[String]
) -> void:
	for child_problem in child_problems:
		problems.append("%s: %s" % [prefix, child_problem])
