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


## Regeln in dieser Reihenfolge (die Liste wird kopiert).
static func create(rules: Array[PassiveRuleDef]) -> CharacterRules:
	var character_rules := CharacterRules.new()
	character_rules._rules = rules.duplicate()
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
## Krit-Zuschlag. Kälte bleibt, wie sie ist.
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


## Faktor auf einen Treffer (keinen Takt) der Figur mit diesem Leben (Anteil 0 bis 1) an einem
## Ziel, das gerade brennt oder nicht, dieser Art: Brandbeschleuniger, Wundfieber, Schmerzrausch,
## Großwild, Schwarmbrecher (additiv).
func get_hit_damage_factor(
	life_fraction: float,
	is_target_burning: bool,
	target_kind: TargetKindDamageRule.TargetKind = TargetKindDamageRule.TargetKind.NORMAL
) -> float:
	var percent := _burning_target_damage_percent if is_target_burning else 0.0
	percent += _target_kind_damage_percent.get(target_kind, 0.0)
	percent += _missing_life_damage_percent * (1.0 - clampf(life_fraction, 0.0, 1.0)) * 100.0
	for rule in _low_life_rules:
		if life_fraction < rule.life_threshold:
			percent += rule.damage_percent
	return 1.0 + percent / 100.0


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
	if rule is ConditionBoostRule:
		var boost := rule as ConditionBoostRule
		_boost.burn_duration_bonus_ms += boost.burn_duration_bonus_ms
		_boost.burn_damage_bonus_percent += boost.burn_damage_bonus_percent
		_boost.shock_duration_bonus_ms += boost.shock_duration_bonus_ms
		_boost.shock_duration_bonus_percent += boost.shock_duration_bonus_percent
		_boost.shock_crit_damage_bonus_percent += boost.shock_crit_damage_bonus_percent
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
	elif rule is OverhealBarrierRule:
		_overheal_barrier_percent = maxf(
			_overheal_barrier_percent, (rule as OverhealBarrierRule).max_barrier_life_percent
		)
