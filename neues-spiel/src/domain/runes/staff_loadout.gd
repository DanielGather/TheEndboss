class_name StaffLoadout
extends Outcome
## Der Aufbau des Stabs im aktiven Raster (PRD Stäbe/Runen/Passivbaum 5.6): die Fertigkeits-Rune,
## die Unterstützungs-Runen in der Reihenfolge ihrer Plätze und was sie an der Fertigkeit ändern.
## Erfolg von `from_active_grid` und `build`; ein Fehlschlag ist `Outcome.failure()` mit
## RUN_NO_STAFF oder RUN_NO_SKILL_RUNE. Nach dem Erzeugen nie verändert. Reine Funktionen (Regel 5).

const _NO_LOADOUT_MESSAGE: String = "Lege einen Stab mit einer Fertigkeits-Rune ins aktive Raster."

## Der Stab.
var staff: StaffItemDef
## Seine Instanz im Besitz; leer bei einem Aufbau ohne Spielstand (Referenzfigur).
var staff_instance_id: String = ""
## Die Fertigkeits-Rune: Sie bestimmt, was der Stab zaubert.
var skill_rune: SkillRuneDef
## Die Fertigkeits-Rune im Bindungsplatz (PRD Zauber, Auslöser, Runenwörter 5.1); `null`: keine,
## der Stab hat den Platz nicht, sie ist unbekannt oder derselbe Zauber wie der Hauptzauber.
var bound_skill_rune: SkillRuneDef = null
## Die Auslöser-Rune im Auslöser-Platz und ihre Stufe; `null` und 0 ohne.
var trigger_rune: TriggerRuneDef = null
var trigger_level: int = 0
## Alle Unterstützungs-Runen im Stab in der Reihenfolge ihrer Plätze, auch die, die nicht passen.
var runes: Array[LoadoutRune] = []
## Die Runenwörter im Stab von links nach rechts (PRD Zauber, Auslöser, Runenwörter 6.1); ihre
## Zusatzregeln stehen in `effects`.
var rune_words: Array[LoadoutRuneWord] = []
## Wie viele Plätze für Unterstützungs-Runen der Stab hat (mit Qualität und gewürfelten Plätzen).
var support_slot_count: int = 0
## Was die wirkenden Runen an der Fertigkeit ändern, in fester Reihenfolge: die Wirkung jeder Rune
## nach Platz, dann die Schadens-Preise, dann die Zusatzboni verderbter Runen
## (`CorruptionBonusEffect`), dann die Zusatzregeln der Runenwörter (`RuneWordEffect`), dann
## Schussrhythmus oder Bündelung der Stabeigenschaft, dann der zusammengezählte Aufschlag auf die
## Abklingzeit. Eine entfesselte Rune bringt ihre Wirkung ohne
## Abzüge und keinen Preis mit. Die Boni wirken nur, wenn ihre Rune wirkt.
## Sie gelten nur für die Fähigkeit der Fertigkeits-Rune und stehen vor Schlüsselknoten und
## Talenten.
var effects: Array[AbilityUpgradeEffect] = []
## Nur für die Spielerstärke: Faktor auf den Schaden pro Sekunde aus Runen und Stabeigenschaft.
var power_dps_factor: float = 1.0
## Nur für die Spielerstärke: Faktor auf das effektive Leben.
var power_ehp_factor: float = 1.0
## Das Element der vordersten wirkenden Wechsel-Rune; NONE = keine.
var converted_element: Element.Kind = Element.Kind.NONE
## Die Regeln der Figur am Stab (Runenmeister, Seelenrufer); `null` = keine.
var staff_rune_rules: StaffRuneRules = null
## Abzug vom maximalen Leben als Anteil (0 = keiner, -0,3 = 30 % weniger): der Lebenspreis der
## Stabeigenschaft Blutpakt je wirkender Rune. Er zählt wie die Prozent-Werte der Schlüsselknoten
## (`with_percent_stats`).
var max_hp_percent: float = 0.0


func _init() -> void:
	super(true, "", "")


## Der Aufbau aus dem Stab im aktiven Raster des Besitzes. Fehlschlag: RUN_NO_STAFF (dort liegt
## kein Stab) oder RUN_NO_SKILL_RUNE (in ihm steckt keine bekannte Fertigkeits-Rune).
## `corrupted_runes` liefert die Daten verderbter Runen (`null` = keine), `staff_rune_rules` die
## Regeln der Figur am Stab (`null` = keine).
static func from_active_grid(
	holdings: ItemHoldings,
	staff_runes: StaffRunes,
	item_qualities: Dictionary[String, int],
	game_content: GameContent,
	corrupted_runes: CorruptedRunes = null,
	staff_rune_rules: StaffRuneRules = null
) -> Outcome:
	var staff_entry := StaffRules.find_active_staff_entry(holdings, game_content)
	if staff_entry == null:
		return Outcome.failure(ErrorCodes.RUN_NO_STAFF, _NO_LOADOUT_MESSAGE)
	var outcome := build(
		game_content.get_item(staff_entry.item_id) as StaffItemDef,
		ItemQuality.get_tier(item_qualities, staff_entry.instance_id),
		staff_runes.get_set(staff_entry.instance_id),
		game_content,
		staff_entry.instance_id,
		corrupted_runes,
		staff_rune_rules
	)
	if outcome.is_ok:
		(outcome as StaffLoadout).staff_instance_id = staff_entry.instance_id
	return outcome


## Der Aufbau dieses Stabs mit diesen Runen (ohne Spielstand, z. B. für eine Referenzfigur).
## Fehlschlag: RUN_NO_SKILL_RUNE. `instance_id` nennt die Instanz eines Stabs, der seine Plätze
## würfelt; `corrupted_runes` liefert die Daten verderbter Runen (`null` = keine). Die Regeln der
## Figur am Stab (`staff_rune_rules`, `null` = keine): mehr Plätze, kleinere Preise, gebändigte
## Zusatzboni und Runen, die über Erbe zu Begleitern passen.
static func build(
	staff_def: StaffItemDef,
	quality: ItemQuality.Tier,
	rune_set: StaffRuneSet,
	game_content: GameContent,
	instance_id: String = "",
	corrupted_runes: CorruptedRunes = null,
	staff_rune_rules: StaffRuneRules = null
) -> Outcome:
	var catalog := game_content.runes
	var skill := catalog.get_skill_rune(rune_set.skill_rune_id) if catalog != null else null
	if skill == null:
		return Outcome.failure(ErrorCodes.RUN_NO_SKILL_RUNE, _NO_LOADOUT_MESSAGE)
	var loadout := StaffLoadout.new()
	loadout.staff = staff_def
	loadout.skill_rune = skill
	loadout.staff_rune_rules = staff_rune_rules
	loadout._collect_bound_spell(staff_def, rune_set, catalog)
	var ability_tags: int = game_content.dungeon.abilities.get_ability_tags().get(
		skill.ability_id, 0
	)
	var slot_count := StaffRules.support_slot_count_for(
		staff_def,
		quality,
		game_content.staff_config,
		instance_id,
		StaffRuneRules.get_extra_slots(staff_rune_rules)
	)
	loadout.support_slot_count = slot_count
	var levels := derive_slot_levels(
		staff_def, slot_count, rune_set, catalog, corrupted_runes, staff_rune_rules
	)
	for slot_index: int in levels:
		var socketed := rune_set.get_support(slot_index)
		var rune := catalog.get_support_rune(socketed.rune_id)
		var bonus := find_bonus(socketed, corrupted_runes, catalog, staff_rune_rules)
		var is_guide := bonus != null and not bonus.acts_itself()
		var rune_level := levels[slot_index]
		var fits := (
			(
				rune.fits_tags(ability_tags)
				or StaffRuneRules.inherits(staff_rune_rules, rune.id, ability_tags)
			)
			and not is_guide
		)
		var conversion := rune.get_effect(rune_level.effective_level) as ElementConversionEffect
		var is_overridden := (
			fits and conversion != null and loadout.converted_element != Element.Kind.NONE
		)
		if fits and conversion != null and not is_overridden:
			loadout.converted_element = conversion.element
		var corrupted: CorruptedRune = null
		if corrupted_runes != null and socketed.is_corrupted():
			corrupted = corrupted_runes.get_rune(socketed.instance_id)
		var loadout_rune := LoadoutRune.create(
			rune, slot_index, rune_level, fits, is_overridden, corrupted
		)
		loadout_rune.bonus = bonus
		loadout_rune.is_guide = is_guide
		if bonus != null and rune.get_effect(rune_level.effective_level).stacks_with_copies():
			loadout_rune.copies = bonus.get_copies()
		loadout.runes.append(loadout_rune)
	loadout.rune_words = RuneWords.find(
		loadout.runes,
		catalog.words,
		ability_tags,
		StaffRuneRules.get_rune_word_level_bonus(staff_rune_rules),
		VoraciousSlots.get_blocked_slots(rune_set, corrupted_runes, catalog, staff_rune_rules)
	)
	loadout._collect_effects(ability_tags)
	return loadout


## Die Fähigkeit, mit der Lauf und Boss-Kampf beginnen.
func get_start_ability_id() -> DungeonAbility.Id:
	return skill_rune.ability_id


## Wirkt ein gebundener Zauber? Nur mit einer Fertigkeits-Rune im Bindungsplatz und einer
## Auslöser-Rune; ohne Auslöser tut er nichts (PRD Zauber, Auslöser, Runenwörter 5.1).
func has_bound_spell() -> bool:
	return bound_skill_rune != null and trigger_rune != null


## Die Tags der Fertigkeit mit diesem Aufbau: Eine Wechsel-Rune tauscht das Element-Tag
## (PRD Elemente und Zustände 7), damit sich Effekte mit Tag-Filter nach dem neuen Element richten.
func get_skill_tags(base_tags: int) -> int:
	if converted_element == Element.Kind.NONE:
		return base_tags
	return Element.replace_tag(base_tags, converted_element)


## Wie viele Plätze für Unterstützungs-Runen leer sind (Schlüsselknoten Reine Lehre): Eine Rune, die
## nicht passt, belegt ihren Platz.
func get_empty_support_slot_count() -> int:
	return maxi(0, support_slot_count - runes.size())


## Die wirkenden Runen in der Reihenfolge ihrer Plätze.
func get_active_runes() -> Array[LoadoutRune]:
	var active: Array[LoadoutRune] = []
	for loadout_rune in runes:
		if loadout_rune.is_active:
			active.append(loadout_rune)
	return active


## Die Prozent-Werte für die Endwerte: `base` (z. B. die des Passivbaums, `null` = keine) plus
## der Lebenspreis dieses Aufbaus. `base` bleibt unverändert.
func with_percent_stats(base: StatBlock) -> StatBlock:
	var combined := StatBlock.new()
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		combined.set_value(stat_key, base.get_value(stat_key) if base != null else 0.0)
	combined.set_value(
		Stats.StatKey.MAX_HP, combined.get_value(Stats.StatKey.MAX_HP) + max_hp_percent
	)
	return combined


## Haben die Runen in diesem Stab ihren Schadens- und Abklingzeit-Preis? Der Blutpakt erlässt ihn.
func has_rune_prices() -> bool:
	return not staff.staff_trait is StaffTraitLifePrice


## Der Aufschlag auf die Abklingzeit aus allen wirkenden Runen in Prozent (sie werden addiert).
## Das Runengeflecht erlässt ihn, der Schadens-Preis bleibt.
func get_cooldown_cost_percent() -> float:
	if not has_rune_prices() or staff.staff_trait is StaffTraitNoCooldownPrice:
		return 0.0
	var cost_percent := 0.0
	for loadout_rune in get_active_runes():
		if not loadout_rune.is_unleashed():
			cost_percent += (
				loadout_rune.rune.get_cooldown_cost_percent(loadout_rune.level)
				* loadout_rune.copies
			)
	if staff_rune_rules != null:
		cost_percent *= staff_rune_rules.cooldown_price_factor
	return cost_percent


## Was diese wirkende Rune am Zauber ändert: ihre Wirkung je Kopie, dahinter ihre Schadens-Preise
## (Entfesselt: ohne Abzüge und ohne Preis; Gebändigte Glut: kleinerer Preis). Dieselbe Rechnung wie
## `effects`, für die Aufschlüsselung des Schadens je Rune (`SkillDamageSources`).
func get_rune_effects(loadout_rune: LoadoutRune) -> Array[AbilityUpgradeEffect]:
	var rune_effects := _get_rune_effect_copies(loadout_rune)
	rune_effects.append_array(_get_rune_damage_prices(loadout_rune))
	return rune_effects


## Die Stufe, auf der eine Rune dieser Stufe in diesem Stab wirkt.
static func get_effective_level(
	staff_def: StaffItemDef, rune_level: int, rune_config: RuneConfig
) -> int:
	return derive_level(staff_def, rune_level, rune_config).effective_level


## Die wirkende Stufe einer Rune dieser Stufe in diesem Stab mit ihrer Herleitung (PRD
## Barriere/Schwarzglut/Verderben 6.3): Die Stabeigenschaft Lehrmeister hebt sie an, dazu
## `extra_bonuses` (Zusatzboni, Leitrune); die Zuschläge stapeln frei bis
## `RuneConfig.max_effective_level`.
static func derive_level(
	staff_def: StaffItemDef,
	rune_level: int,
	rune_config: RuneConfig,
	extra_bonuses: Array[RuneLevelBonus] = []
) -> RuneLevel:
	var bonuses: Array[RuneLevelBonus] = []
	var level_trait := staff_def.staff_trait as StaffTraitRuneLevelBonus
	if level_trait != null:
		bonuses.append(
			RuneLevelBonus.create(
				RuneLevelBonus.Source.STAFF_TRAIT, level_trait.level_bonus, level_trait.display_name
			)
		)
	bonuses.append_array(extra_bonuses)
	return RuneLevel.create(rune_level, bonuses, rune_config.max_effective_level)


## Die wirkende Stufe jeder bekannten Unterstützungs-Rune in den `slot_count` Plätzen des Stabs
## (Platz -> Stufe mit Herleitung, in der Reihenfolge der Plätze): Lehrmeister, der eigene
## Zusatzbonus (Aderlass; Einzelgängerin je nachdem, ob sie die einzige Rune im Stab ist) und eine
## Leitrune im Platz links daneben. Braucht keine Fertigkeits-Rune (Runen-Fenster, Infokasten).
## Mit `staff_rune_rules` (Gebändigte Glut) wirken die Zusatzboni gebändigt.
static func derive_slot_levels(
	staff_def: StaffItemDef,
	slot_count: int,
	rune_set: StaffRuneSet,
	catalog: RuneCatalog,
	corrupted_runes: CorruptedRunes = null,
	staff_rune_rules: StaffRuneRules = null
) -> Dictionary[int, RuneLevel]:
	var slots: Array[int] = []
	for slot_index in rune_set.get_occupied_slots():
		var rune_id := rune_set.get_support(slot_index).rune_id
		if slot_index < slot_count and catalog.get_support_rune(rune_id) != null:
			slots.append(slot_index)
	var levels: Dictionary[int, RuneLevel] = {}
	for slot_index in slots:
		var socketed := rune_set.get_support(slot_index)
		var bonuses: Array[RuneLevelBonus] = []
		var own := find_bonus(socketed, corrupted_runes, catalog, staff_rune_rules)
		if own != null and own.get_own_level_bonus(slots.size() == 1) != 0:
			bonuses.append(
				RuneLevelBonus.create(
					RuneLevelBonus.Source.CORRUPTION,
					own.get_own_level_bonus(slots.size() == 1),
					own.display_name
				)
			)
		var guide: CorruptionBonusDef = null
		if slots.has(slot_index - 1):
			guide = find_bonus(
				rune_set.get_support(slot_index - 1), corrupted_runes, catalog, staff_rune_rules
			)
		if guide != null and guide.get_neighbor_level_bonus() != 0:
			bonuses.append(
				RuneLevelBonus.create(
					RuneLevelBonus.Source.GUIDE_RUNE,
					guide.get_neighbor_level_bonus(),
					guide.display_name
				)
			)
		levels[slot_index] = derive_level(staff_def, socketed.level, catalog.config, bonuses)
	return levels


## Der Zusatzbonus der Rune in einem Platz (`null`: keine verderbte Rune, kein Bonus, keine Daten
## oder kein Katalog); mit `staff_rune_rules` (Gebändigte Glut) gebändigt.
static func find_bonus(
	socketed: SocketedRune,
	corrupted_runes: CorruptedRunes,
	catalog: RuneCatalog,
	staff_rune_rules: StaffRuneRules = null
) -> CorruptionBonusDef:
	if socketed == null or not socketed.is_corrupted() or corrupted_runes == null:
		return null
	var corrupted := corrupted_runes.get_rune(socketed.instance_id)
	if corrupted == null or not corrupted.has_bonus() or catalog.corruption == null:
		return null
	return StaffRuneRules.shape_bonus(
		catalog.corruption.get_bonus(corrupted.bonus_id), staff_rune_rules
	)


## Was die Stabeigenschaft am Zauber ändert: Schussrhythmus (Salve), Bündelung (Brennglas) oder
## Seelenernte; leer bei Eigenschaften, die nur Runen und Preise ändern.
static func build_trait_effects(staff_def: StaffItemDef) -> Array[AbilityUpgradeEffect]:
	var trait_effects: Array[AbilityUpgradeEffect] = []
	if staff_def.staff_trait is StaffTraitVolley:
		trait_effects.append(VolleyCastEffect.create(staff_def.staff_trait as StaffTraitVolley))
	if staff_def.staff_trait is StaffTraitFocusedProjectiles:
		trait_effects.append(
			FocusedProjectilesEffect.create(staff_def.staff_trait as StaffTraitFocusedProjectiles)
		)
	if staff_def.staff_trait is StaffTraitSoulHarvest:
		trait_effects.append(
			SoulHarvestEffect.create(staff_def.staff_trait as StaffTraitSoulHarvest)
		)
	return trait_effects


## Bindungs- und Auslöser-Rune, wenn der Stab die Plätze hat. Die Unterstützungs-Runen gelten nicht
## für den gebundenen Zauber (Annahme A4): `effects` bleibt die des Hauptzaubers.
func _collect_bound_spell(
	staff_def: StaffItemDef, rune_set: StaffRuneSet, catalog: RuneCatalog
) -> void:
	if not staff_def.has_bound_spell_slots:
		return
	var bound := catalog.get_skill_rune(rune_set.bound_skill_rune_id)
	if bound != null and bound.id != skill_rune.id:
		bound_skill_rune = bound
	trigger_rune = catalog.get_trigger_rune(rune_set.trigger_rune_id)
	trigger_level = rune_set.trigger_level if trigger_rune != null else 0


func _collect_effects(ability_tags: int) -> void:
	var prices: Array[AbilityUpgradeEffect] = []
	var bonuses: Array[AbilityUpgradeEffect] = []
	if staff.staff_trait != null:
		power_dps_factor *= staff.staff_trait.power_dps_factor
		power_ehp_factor *= staff.staff_trait.power_ehp_factor
	for loadout_rune in get_active_runes():
		effects.append_array(_get_rune_effect_copies(loadout_rune))
		prices.append_array(_get_rune_damage_prices(loadout_rune))
		power_dps_factor *= loadout_rune.rune.get_power_dps_factor(
			loadout_rune.level_derivation.power_level
		)
		if loadout_rune.bonus != null:
			bonuses.append(
				CorruptionBonusEffect.create(
					loadout_rune.bonus, loadout_rune.corrupted.bonus_element
				)
			)
	effects.append_array(prices)
	effects.append_array(bonuses)
	for rune_word in rune_words:
		effects.append(rune_word.get_effect())
	effects.append_array(build_trait_effects(staff))
	if StaffRuneRules.inherits_any(staff_rune_rules, ability_tags):
		effects.append(CompanionInheritEffect.create())
	var life_price := staff.staff_trait as StaffTraitLifePrice
	if life_price != null:
		var copies := 0
		for loadout_rune in get_active_runes():
			copies += loadout_rune.copies
		max_hp_percent = -life_price.life_price_percent / 100.0 * copies
	var cooldown_cost := get_cooldown_cost_percent()
	if cooldown_cost > 0.0:
		effects.append(CooldownCostEffect.create(cooldown_cost))


## Die Wirkung der Rune je Kopie; eine entfesselte ohne ihre Abzüge.
func _get_rune_effect_copies(loadout_rune: LoadoutRune) -> Array[AbilityUpgradeEffect]:
	var effect := loadout_rune.rune.get_effect(loadout_rune.level)
	if loadout_rune.is_unleashed():
		effect = effect.without_price()
	var copies: Array[AbilityUpgradeEffect] = []
	for copy in loadout_rune.copies:
		copies.append(effect)
	return copies


## Der Schadens-Preis der Rune je Kopie; keiner, wenn sie entfesselt ist oder der Stab die Preise
## erlässt (Blutpakt).
func _get_rune_damage_prices(loadout_rune: LoadoutRune) -> Array[AbilityUpgradeEffect]:
	var prices: Array[AbilityUpgradeEffect] = []
	var damage_cost := loadout_rune.rune.get_damage_cost_percent(loadout_rune.level)
	if staff_rune_rules != null:
		damage_cost *= staff_rune_rules.damage_price_factor
	if damage_cost <= 0.0 or not has_rune_prices() or loadout_rune.is_unleashed():
		return prices
	for copy in loadout_rune.copies:
		prices.append(DamagePriceEffect.create(damage_cost))
	return prices
