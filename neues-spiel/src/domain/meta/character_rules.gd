class_name CharacterRules
extends RefCounted
## Die Regeln der Figur außerhalb von Fähigkeiten (PRD Berufungen und Passivbaum 5.3), gesammelt aus
## den vergebenen Knoten (`PassiveNodeBonus.rules`). `GameState` baut das Objekt, Dungeon und
## Boss-Kampf bekommen es zu Laufbeginn (Regel 5: als Wert, nicht über den Autoload). Leere Regeln
## ändern nichts. Nach `create` nie verändert.
##
## Etappe 3: Die Abfragen fassen die Regeln einmal beim Anlegen zusammen (je Treffer gefragt, also
## ohne Schleife): Zustände (`boost_status`), Schaden je Treffer nach Leben und Ziel, Lebensraub,
## Barriere, und die drei Kernregeln mit eigenen Treffern (Feuertod, Sturmfront, Donnerschlag; je
## die erste Regel ihrer Art). Prozent-Zuschläge mehrerer Regeln zählen zusammen.
##
## Etappe 6: die sieben Schlüsselknoten. Am Abgrund und Reine Lehre zählen zu den Schadens-Regeln
## je Treffer; Kaltes Blut, Geisterhaut, Zauberecho, Gleichklang, Ruhepol und die Grenze von Am
## Abgrund lesen Leben, Zaubernde und Treffer über ihre Regel (je die erste ihrer Art).
##
## Etappe 7: die Meisterschaften. Ihre Regeln zählt `SpecializationRules` je Art zusammen
## (`get_specialization`); Zustände verstärkt `boost_status` mit.
##
## PRD Zauber, Auslöser, Runenwörter 4.8: die Regeln des Frostwebers in `FrostRules` (`get_frost`);
## Kälte und Einfrieren verstärkt `boost_status`. Die Regeln des Runenmeisters wirken am Stab
## (`StaffRuneRules`), sein Schaden je wirkender Rune zählt zu den Schadens-Regeln je Treffer.
##
## PRD Zauber, Auslöser, Runenwörter 4.9: Herdenführer (`CompanionLeaderRule`, die erste ihrer Art)
## multipliziert den Faktor je Treffer: Begleiter mehr, alles andere weniger.

var _rules: Array[PassiveRuleDef] = []
var _boost: ConditionBoostRule = ConditionBoostRule.new()
var _stacks_burn: bool = false
var _death_explosion: BurningDeathExplosionRule = null
var _shock_spread: ShockSpreadRule = null
var _thunder_strike: ThunderStrikeRule = null
var _burning_target_damage_percent: float = 0.0
## Prozent mehr Schaden je Art des Ziels (Großwild, Schwarmbrecher).
var _target_kind_damage_percent: Dictionary[TargetKindDamageRule.TargetKind, float] = {}
var _low_life_rules: Array[LowLifeRule] = []
## Prozent mehr Schaden je Prozent fehlendes Leben (Schmerzrausch).
var _missing_life_damage_percent: float = 0.0
var _barrier_recharge_percent: float = 0.0
var _overheal_barrier_percent: float = 0.0
var _damage_intake: DamageOverTimeIntakeRule = null
var _spell_echo: SpellEchoRule = null
var _element_resonance: ElementResonanceRule = null
var _standstill_area: StandstillAreaRule = null
var _life_cap: LifeCapRule = null
var _life_to_barrier: LifeToBarrierRule = null
var _companion_leader: CompanionLeaderRule = null
## Prozent mehr Schaden je freiem Platz für Unterstützungs-Runen (Reine Lehre) und wie viele frei
## sind.
var _empty_slot_damage_percent: float = 0.0
var _empty_support_slots: int = 0
var _specialization: SpecializationRules = SpecializationRules.new()
var _frost: FrostRules = FrostRules.new()
## Prozent mehr Schaden je wirkender Unterstützungs-Rune (Runenmeister) und wie viele wirken.
var _active_rune_damage_percent: float = 0.0
var _active_support_runes: int = 0


## Regeln in dieser Reihenfolge (die Liste wird kopiert). `empty_support_slots`: freie Plätze für
## Unterstützungs-Runen im Stab des aktiven Rasters (Reine Lehre); `active_support_runes`: wie
## viele Unterstützungs-Runen dort wirken (Runenmeister).
static func create(
	rules: Array[PassiveRuleDef], empty_support_slots: int = 0, active_support_runes: int = 0
) -> CharacterRules:
	var character_rules := CharacterRules.new()
	character_rules._rules = rules.duplicate()
	character_rules._empty_support_slots = maxi(0, empty_support_slots)
	character_rules._active_support_runes = maxi(0, active_support_runes)
	for rule in rules:
		character_rules._sum_up(rule)
	return character_rules


## Keine Regel (z. B. ohne Spiel oder ohne vergebene Regel-Knoten).
static func create_empty() -> CharacterRules:
	return CharacterRules.new()


## Gibt es gar keine Regel?
func is_empty() -> bool:
	return _rules.is_empty()


## Alle Regeln in der Reihenfolge der vergebenen Knoten (eine Kopie).
func get_rules() -> Array[PassiveRuleDef]:
	return _rules.duplicate()


## Verstärkt den Zustand, den ein Treffer gleich auflegt: Brand länger und stärker (und stapelnd mit
## Scheiterhaufen), Schock länger (erst Prozent auf die Grunddauer, dann Millisekunden) und mit mehr
## Krit-Zuschlag, Kälte verfällt langsamer und Einfrieren hält länger (Frostweber).
func boost_status(status: StatusParams) -> void:
	match status.element:
		Element.Kind.FIRE:
			status.duration_ms += _boost.burn_duration_bonus_ms
			status.damage_per_s_percent *= 1.0 + _boost.burn_damage_bonus_percent / 100.0
			status.burn_stacks = _stacks_burn
		Element.Kind.LIGHTNING:
			status.duration_factor *= 1.0 + _boost.shock_duration_bonus_percent / 100.0
			status.shock_bonus_ms += _boost.shock_duration_bonus_ms
			status.shock_crit_damage_bonus_percent += _boost.shock_crit_damage_bonus_percent
		Element.Kind.FROST:
			status.chill_decay_factor *= 1.0 - _boost.chill_decay_slow_percent / 100.0
			status.freeze_bonus_ms += _boost.freeze_duration_bonus_ms
	_specialization.conditions.boost_status(status)


## Faktor auf einen Treffer (keinen Takt) der Figur mit diesem Leben (Anteil 0 bis 1) an einem
## Ziel, das gerade brennt oder nicht, dieser Art, eingefroren (im Boss-Kampf spröde) oder nicht:
## Brandbeschleuniger, Wundfieber, Schmerzrausch, Großwild, Schwarmbrecher, Am Abgrund, Reine
## Lehre, Frostweber, Runenmeister (additiv); danach mal Herdenführer (`is_companion_hit`: ein
## Treffer eines Begleiters).
func get_hit_damage_factor(
	life_fraction: float,
	is_target_burning: bool,
	target_kind: TargetKindDamageRule.TargetKind = TargetKindDamageRule.TargetKind.NORMAL,
	is_target_frozen: bool = false,
	is_companion_hit: bool = false
) -> float:
	var percent := _burning_target_damage_percent if is_target_burning else 0.0
	percent += _frost.frozen_damage_percent if is_target_frozen else 0.0
	percent += _active_rune_damage_percent * _active_support_runes
	percent += _target_kind_damage_percent.get(target_kind, 0.0)
	percent += _empty_slot_damage_percent * _empty_support_slots
	if _life_cap != null:
		percent += _life_cap.damage_percent
	percent += _missing_life_damage_percent * (1.0 - clampf(life_fraction, 0.0, 1.0)) * 100.0
	for rule in _low_life_rules:
		if life_fraction < rule.life_threshold:
			percent += rule.damage_percent
	var leader := (
		_companion_leader.get_damage_factor(is_companion_hit) if _companion_leader != null else 1.0
	)
	return (1.0 + percent / 100.0) * leader


## Faktor auf den Lebensraub bei diesem Leben (Anteil 0 bis 1): Zähne zeigen.
func get_lifesteal_factor(life_fraction: float) -> float:
	var percent := 0.0
	for rule in _low_life_rules:
		if life_fraction < rule.life_threshold:
			percent += rule.lifesteal_bonus_percent
	return 1.0 + percent / 100.0


## Faktor auf das Aufladen der Barriere (Gerinnung); 1 = unverändert.
func get_barrier_recharge_factor() -> float:
	return 1.0 + _barrier_recharge_percent / 100.0


## Bis zu diesem Anteil des maximalen Lebens füllt Überheilung die Barriere (Überfluss); 0 = gar
## nicht.
func get_overheal_barrier_ratio() -> float:
	return _overheal_barrier_percent / 100.0


## Kaltes Blut (erlittener Schaden verteilt sich), oder `null`.
func get_damage_intake() -> DamageOverTimeIntakeRule:
	return _damage_intake


## Zauberecho, oder `null`.
func get_spell_echo() -> SpellEchoRule:
	return _spell_echo


## Gleichklang, oder `null`.
func get_element_resonance() -> ElementResonanceRule:
	return _element_resonance


## Ruhepol, oder `null`.
func get_standstill_area() -> StandstillAreaRule:
	return _standstill_area


## Am Abgrund (Grenze des Lebens), oder `null`.
func get_life_cap() -> LifeCapRule:
	return _life_cap


## Geisterhaut, oder `null`.
func get_life_to_barrier() -> LifeToBarrierRule:
	return _life_to_barrier


## Die zusammengezählten Meisterschaften (ohne Meisterschaft alles auf „nichts“).
func get_specialization() -> SpecializationRules:
	return _specialization


## Die zusammengezählten Regeln des Frostwebers (ohne alles auf „nichts“).
func get_frost() -> FrostRules:
	return _frost


## Feuertod, oder `null`.
func get_death_explosion() -> BurningDeathExplosionRule:
	return _death_explosion


## Sturmfront, oder `null`.
func get_shock_spread() -> ShockSpreadRule:
	return _shock_spread


## Donnerschlag, oder `null`.
func get_thunder_strike() -> ThunderStrikeRule:
	return _thunder_strike


func _sum_up(rule: PassiveRuleDef) -> void:
	if _take_keystone_rule(rule) or _specialization.take(rule) or _frost.take(rule):
		return
	if rule is ConditionBoostRule:
		var boost := rule as ConditionBoostRule
		_boost.burn_duration_bonus_ms += boost.burn_duration_bonus_ms
		_boost.burn_damage_bonus_percent += boost.burn_damage_bonus_percent
		_boost.shock_duration_bonus_ms += boost.shock_duration_bonus_ms
		_boost.shock_duration_bonus_percent += boost.shock_duration_bonus_percent
		_boost.shock_crit_damage_bonus_percent += boost.shock_crit_damage_bonus_percent
		_boost.chill_decay_slow_percent += boost.chill_decay_slow_percent
		_boost.freeze_duration_bonus_ms += boost.freeze_duration_bonus_ms
	elif rule is BurnStackRule:
		_stacks_burn = true
	elif rule is BurningDeathExplosionRule and _death_explosion == null:
		_death_explosion = rule as BurningDeathExplosionRule
	elif rule is ShockSpreadRule and _shock_spread == null:
		_shock_spread = rule as ShockSpreadRule
	elif rule is ThunderStrikeRule and _thunder_strike == null:
		_thunder_strike = rule as ThunderStrikeRule
	elif rule is BurningTargetDamageRule:
		_burning_target_damage_percent += (rule as BurningTargetDamageRule).damage_percent
	elif rule is TargetKindDamageRule:
		for kind: TargetKindDamageRule.TargetKind in TargetKindDamageRule.TargetKind.values():
			_target_kind_damage_percent[kind] = (
				_target_kind_damage_percent.get(kind, 0.0)
				+ (rule as TargetKindDamageRule).get_percent(kind)
			)
	elif rule is LowLifeRule:
		_low_life_rules.append(rule as LowLifeRule)
	elif rule is MissingLifeDamageRule:
		var missing_life := rule as MissingLifeDamageRule
		_missing_life_damage_percent += missing_life.damage_percent_per_missing_percent
	elif rule is BarrierRechargeRule:
		_barrier_recharge_percent += (rule as BarrierRechargeRule).recharge_speed_percent
	elif rule is StaffRuneRule:
		_active_rune_damage_percent += (rule as StaffRuneRule).damage_percent_per_active_rune
	elif rule is EmptySlotDamageRule:
		_empty_slot_damage_percent += (rule as EmptySlotDamageRule).damage_percent_per_empty_slot
	elif rule is OverhealBarrierRule:
		_overheal_barrier_percent = maxf(
			_overheal_barrier_percent, (rule as OverhealBarrierRule).max_barrier_life_percent
		)


## Die Regeln der Schlüsselknoten ohne Zahl zum Zusammenzählen (je die erste ihrer Art). Gibt
## zurück, ob `rule` eine davon war.
func _take_keystone_rule(rule: PassiveRuleDef) -> bool:
	if rule is DamageOverTimeIntakeRule:
		_damage_intake = (
			_damage_intake if _damage_intake != null else rule as DamageOverTimeIntakeRule
		)
	elif rule is SpellEchoRule:
		_spell_echo = _spell_echo if _spell_echo != null else rule as SpellEchoRule
	elif rule is ElementResonanceRule:
		_element_resonance = (
			_element_resonance if _element_resonance != null else rule as ElementResonanceRule
		)
	elif rule is StandstillAreaRule:
		_standstill_area = (
			_standstill_area if _standstill_area != null else rule as StandstillAreaRule
		)
	elif rule is LifeCapRule:
		_life_cap = _life_cap if _life_cap != null else rule as LifeCapRule
	elif rule is LifeToBarrierRule:
		_life_to_barrier = (
			_life_to_barrier if _life_to_barrier != null else rule as LifeToBarrierRule
		)
	elif rule is CompanionLeaderRule:
		_companion_leader = (
			_companion_leader if _companion_leader != null else rule as CompanionLeaderRule
		)
	else:
		return false
	return true
