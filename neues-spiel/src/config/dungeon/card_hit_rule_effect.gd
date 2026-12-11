class_name CardHitRuleEffect
extends AbilityUpgradeEffect
## Eine Bedingungs-Karte (PRD Karten, Builds und Entwicklungen 5.3): Sie wirkt am einzelnen Treffer
## und hängt vom Ziel ab. Die Welt sammelt die Regeln aller gewählten Karten (`CardHitRules`) und
## wendet sie über `CardHitEffects` an. Schaden-Regeln zählen in den Topf „erhöht“: +20 % gegen
## Brennende und +20 % aus anderen Karten ergeben +40 %, nicht 1,2 × 1,2.

## Was die Karte tut.
enum Rule {
	## `amount` % erhöhter Schaden gegen brennende Gegner (Schwelbrand).
	DAMAGE_VS_BURNING,
	## `amount` % erhöhter Schaden gegen Gegner unter `threshold_percent` % Leben (Hinrichtung).
	DAMAGE_VS_LOW_LIFE,
	## `amount` Punkte Krit-Chance gegen geschockte Gegner (Spannungsspitze).
	CRIT_CHANCE_VS_SHOCKED,
	## Der erste Treffer auf jeden Gegner ist kritisch (Auftakt).
	FIRST_HIT_CRIT,
	## Kritische Treffer legen den Zustand `amount`-mal so stark auf (Funkenzünder).
	CRIT_STATUS_FACTOR,
	## Lebensraub bei kritischen Treffern `amount`-mal so hoch (Lebensfunke).
	CRIT_LIFESTEAL_FACTOR,
	## `amount` % erhöhter Schaden gegen eingefrorene Gegner (Frostbiss).
	DAMAGE_VS_FROZEN,
	## `amount` Punkte Krit-Schaden gegen eingefrorene Gegner (Sprödbruch).
	CRIT_DAMAGE_VS_FROZEN,
}

@export_group("Regel")
## Was die Karte tut.
@export var rule: Rule = Rule.DAMAGE_VS_BURNING
## Die Stärke: Prozent, Krit-Punkte oder Faktor je nach Regel (bei „erster Treffer“ ohne Bedeutung).
## Referenzwert: 20 (Schwelbrand), 15 (Spannungsspitze), 2 (Funkenzünder).
@export var amount: float = 20.0
## Nur für „wenig Leben“: unter wie viel Prozent des Lebens die Karte wirkt (1 bis 99).
@export var threshold_percent: float = 30.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var rules := tally.card_hit_rules
	match rule:
		Rule.DAMAGE_VS_BURNING:
			rules.burning_damage_percent += amount
		Rule.DAMAGE_VS_LOW_LIFE:
			rules.low_life_damage_percent += amount
			rules.low_life_threshold = maxf(rules.low_life_threshold, threshold_percent / 100.0)
		Rule.CRIT_CHANCE_VS_SHOCKED:
			rules.shocked_crit_chance += amount / 100.0
		Rule.FIRST_HIT_CRIT:
			rules.first_hit_crits = true
		Rule.CRIT_STATUS_FACTOR:
			rules.crit_status_factor *= amount
		Rule.CRIT_LIFESTEAL_FACTOR:
			rules.crit_lifesteal_factor *= amount
		Rule.DAMAGE_VS_FROZEN:
			rules.frozen_damage_percent += amount
		Rule.CRIT_DAMAGE_VS_FROZEN:
			rules.frozen_crit_damage += amount / 100.0


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_hit_rule(rule, amount, threshold_percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST


func validate() -> Array[String]:
	var problems: Array[String] = []
	var needs_factor := rule == Rule.CRIT_STATUS_FACTOR or rule == Rule.CRIT_LIFESTEAL_FACTOR
	if needs_factor and not (amount > 1.0 and amount <= 5.0):
		problems.append("amount muss als Faktor über 1 und höchstens 5 sein (ist %s)." % amount)
	elif (
		rule != Rule.FIRST_HIT_CRIT and not needs_factor and not (amount > 0.0 and amount <= 200.0)
	):
		problems.append("amount muss über 0 und höchstens 200 sein (ist %s)." % amount)
	if (
		rule == Rule.DAMAGE_VS_LOW_LIFE
		and not (threshold_percent >= 1.0 and threshold_percent <= 99.0)
	):
		problems.append("threshold_percent muss von 1 bis 99 liegen (ist %s)." % threshold_percent)
	return problems
