class_name StaffRuneRules
extends RefCounted
## Was die Regeln der Figur am Stab und an den Runen ändern (`StaffRuneRule`, Runenmeister und
## Seelenrufer, PRD Zauber, Auslöser, Runenwörter 4.8), einmal zusammengezählt. `GameState` baut es
## aus den vergebenen Knoten der Berufung und gibt es dem Aufbau des Stabs (`StaffLoadout`), den
## Plätzen (`StaffRules`, `VoraciousSlots`, `RuneSocketing`), dem Verschmelzen und dem Verderben
## mit. Nicht in der gemessenen Spielerstärke (PRD Berufungen und Passivbaum 5.7). Nach `create`
## nie verändert; `null` an einer Stelle heißt: keine Regel.

## Verschmelzen ohne Material?
var free_merge: bool = false
## Verderben ohne „Zerbricht“?
var corruption_never_shatters: bool = false
## Was von den Preisen der Runen auf Abklingzeit und Schaden bleibt (1 = voll).
var cooldown_price_factor: float = 1.0
var damage_price_factor: float = 1.0
## So viele Plätze für Unterstützungs-Runen mehr, auch über die Höchstzahl hinaus.
var extra_support_slots: int = 0
## Verlieren zweischneidige Zusatzboni ihren Nachteil (Gebändigte Glut)?
var tames_corruption: bool = false
## Um so viele Stufen höher zählen Runenwörter (`RuneWords.find`).
var rune_word_level_bonus: int = 0
## Erbe: Unterstützungs-Runen, die auch zu Begleitern passen.
var inherited_rune_ids: Array[StringName] = []


## Zählt die Regeln `StaffRuneRule` unter `rules` zusammen; andere Regeln zählen nicht.
static func create(rules: Array[PassiveRuleDef]) -> StaffRuneRules:
	var staff_rules := StaffRuneRules.new()
	for rule in rules:
		var staff_rule := rule as StaffRuneRule
		if staff_rule == null:
			continue
		staff_rules.free_merge = staff_rules.free_merge or staff_rule.free_merge
		staff_rules.corruption_never_shatters = (
			staff_rules.corruption_never_shatters or staff_rule.corruption_never_shatters
		)
		staff_rules.cooldown_price_factor *= (
			1.0 - staff_rule.cooldown_price_reduction_percent / 100.0
		)
		staff_rules.damage_price_factor *= 1.0 - staff_rule.damage_price_reduction_percent / 100.0
		staff_rules.extra_support_slots += staff_rule.extra_support_slots
		staff_rules.tames_corruption = staff_rules.tames_corruption or staff_rule.tames_corruption
		staff_rules.rune_word_level_bonus += staff_rule.rune_word_level_bonus
		for rune_id in staff_rule.inherited_rune_ids:
			if not staff_rules.inherited_rune_ids.has(rune_id):
				staff_rules.inherited_rune_ids.append(rune_id)
	return staff_rules


## Die Regeln aus den vergebenen Knoten der Berufung in diesem Spielstand (Aufräumen beim Laden,
## `StaffRuneCleanup`); ohne Katalog der Berufungen keine.
static func from_save(save_data: SaveData, game_content: GameContent) -> StaffRuneRules:
	if game_content.meta_progression == null or game_content.meta_progression.vocations == null:
		return StaffRuneRules.new()
	return create(
		VocationAllocation.collect_rules(
			save_data.meta_progression.vocation,
			game_content.meta_progression.vocations,
			save_data.boss_records
		)
	)


## So viele Plätze mehr (0 ohne Regeln).
static func get_extra_slots(staff_rules: StaffRuneRules) -> int:
	return staff_rules.extra_support_slots if staff_rules != null else 0


## Um so viele Stufen höher zählen Runenwörter (Wortgewalt; 0 ohne Regeln).
static func get_rune_word_level_bonus(staff_rules: StaffRuneRules) -> int:
	return staff_rules.rune_word_level_bonus if staff_rules != null else 0


## Der Zusatzbonus, wie er im Stab wirkt: gebändigt, wenn die Regeln es sagen.
static func shape_bonus(
	bonus: CorruptionBonusDef, staff_rules: StaffRuneRules
) -> CorruptionBonusDef:
	if bonus == null or staff_rules == null or not staff_rules.tames_corruption:
		return bonus
	return bonus.tamed()


## Erben Begleiter mit diesen Tags überhaupt (Erbe vergeben, die Fertigkeit hat Begleiter)?
static func inherits_any(staff_rules: StaffRuneRules, ability_tags: int) -> bool:
	return (
		staff_rules != null
		and ability_tags & AbilityTag.Tag.COMPANION != 0
		and not staff_rules.inherited_rune_ids.is_empty()
	)


## Passt diese Rune über Erbe zu einer Fertigkeit mit diesen Tags (nur Begleiter)?
static func inherits(staff_rules: StaffRuneRules, rune_id: StringName, ability_tags: int) -> bool:
	return (
		staff_rules != null
		and ability_tags & AbilityTag.Tag.COMPANION != 0
		and staff_rules.inherited_rune_ids.has(rune_id)
	)
