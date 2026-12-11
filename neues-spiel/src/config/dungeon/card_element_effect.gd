class_name CardElementEffect
extends AbilityUpgradeEffect
## Eine Element-Karte für Feuer, Frost oder Blitz (PRD Karten, Builds und Entwicklungen 8.1). Sie
## gilt für jede Quelle ihres Elements im Lauf (`CardElementRules`), auch für Zusatz-Fähigkeiten;
## angeboten wird sie nur, wenn eine aktive Fähigkeit das Element hat (`required_tags` der Option).

## Was die Karte tut.
enum Rule {
	## Brand `amount` Millisekunden länger (Langer Brand).
	BURN_DURATION,
	## Stirbt ein Brennender, springt sein Brand auf `count` Gegner im Umkreis `radius_px`
	## (Flugfeuer).
	FLYING_FIRE,
	## Stirbt ein Gegner am Brand, explodiert er im Umkreis `radius_px` mit `amount` % des
	## Brand-Takts mal `count` (Aschenexplosion).
	ASH_EXPLOSION,
	## Schockstärke +`amount` % (Starkstrom).
	SHOCK_POWER,
	## Stirbt ein Geschockter, trifft ein Blitz `count` Gegner im Umkreis `radius_px` mit `amount` %
	## des tödlichen Treffers (Kurzschluss).
	SHORT_CIRCUIT,
	## Ein frischer Schock springt auf `count` Gegner im Umkreis `radius_px` mit `amount` % Stärke
	## (Stromfluss).
	CURRENT_FLOW,
	## Reaktion Plasma (PRD 8.2): Ein Geschockter, der brennt, zündet alle Gegner im Umkreis
	## `radius_px` an, die ihn berühren; geprüft alle `amount` Millisekunden.
	PLASMA,
	## Brand +`amount` % stärker (Pfad Glutseele, PRD 10.2). Die `.tres` speichern die Regel als
	## Zahl: Neue kommen nur ans Ende.
	BURN_POWER,
	## Jeder Zustand, den du auflegst, hält `amount` % länger (Ausdauer, PRD 5.2; Kennwert Dauer).
	STATUS_DURATION,
	## Kälteaufbau +`amount` % (Klirrende Kälte).
	CHILL_POWER,
	## Einfrieren hält `amount` Millisekunden länger (Tiefschlaf).
	FREEZE_DURATION,
	## Stirbt ein Eingefrorener, treffen Scherben `count` Gegner im Umkreis `radius_px` mit `amount` %
	## des tödlichen Treffers (Splittertod).
	SHATTER_DEATH,
	## Reaktion Thermoschock (Feuer + Frost): Ein Feuertreffer auf einen Eingefrorenen beendet das
	## Einfrieren und trifft alle Gegner im Umkreis `radius_px` mit `amount` % des Treffers.
	THERMAL_SHOCK,
	## Reaktion Supraleiter (Frost + Blitz): Ketten springen zwischen Eingefrorenen ohne
	## Reichweitengrenze und ohne Abzug.
	SUPERCONDUCTOR,
	## Schlüsselstein Permafrost (PRD 10.3): Eingefrorene bleiben bis zum Tod eingefroren, Elite
	## nur so lange wie sonst (halb so lang wie normal).
	PERMAFROST,
}

@export_group("Element-Karte")
## Was die Karte tut.
@export var rule: Rule = Rule.BURN_DURATION
## Millisekunden, Prozent des Schadens oder Prozent der Stärke je nach Regel. Referenzwerte im PRD.
@export var amount: float = 1000.0
## Anzahl der Ziele (Flugfeuer, Kurzschluss, Stromfluss) bzw. Brand-Takte (Aschenexplosion).
@export_range(1, 20) var count: int = 2
## Umkreis in Einheiten (nicht bei Langer Brand und Starkstrom).
@export var radius_px: float = 100.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var rules := tally.card_element_rules
	match rule:
		Rule.BURN_DURATION:
			rules.burn_extra_ms += amount
		Rule.FLYING_FIRE:
			rules.flying_fire_targets = maxi(rules.flying_fire_targets, count)
			rules.flying_fire_radius_px = maxf(rules.flying_fire_radius_px, radius_px)
		Rule.ASH_EXPLOSION:
			# Die stärkere Explosion gilt ganz (Glutseele schwächt keine Aschenexplosion-Karte).
			var current := (
				rules.ash_percent * rules.ash_tick_count if rules.ash_radius_px > 0.0 else 0.0
			)
			if amount * count > current:
				rules.ash_percent = amount
				rules.ash_tick_count = count
			rules.ash_radius_px = maxf(rules.ash_radius_px, radius_px)
		Rule.SHOCK_POWER:
			rules.shock_power_percent += amount
		Rule.BURN_POWER:
			rules.burn_power_percent += amount
		Rule.STATUS_DURATION:
			rules.status_duration_percent += amount
		Rule.CHILL_POWER:
			rules.chill_power_percent += amount
		Rule.FREEZE_DURATION:
			rules.freeze_extra_ms += amount
		Rule.SHATTER_DEATH:
			rules.shatter_death_targets = maxi(rules.shatter_death_targets, count)
			rules.shatter_death_percent = maxf(rules.shatter_death_percent, amount)
			rules.shatter_death_radius_px = maxf(rules.shatter_death_radius_px, radius_px)
		Rule.THERMAL_SHOCK:
			rules.thermal_shock_percent = maxf(rules.thermal_shock_percent, amount)
			rules.thermal_shock_radius_px = maxf(rules.thermal_shock_radius_px, radius_px)
		Rule.SUPERCONDUCTOR:
			tally.chain_shape.superconducts = true
		Rule.PERMAFROST:
			rules.permafrost = true
		Rule.SHORT_CIRCUIT:
			rules.short_circuit_targets = maxi(rules.short_circuit_targets, count)
			rules.short_circuit_percent = maxf(rules.short_circuit_percent, amount)
			rules.short_circuit_radius_px = maxf(rules.short_circuit_radius_px, radius_px)
		Rule.CURRENT_FLOW:
			rules.current_flow_targets = maxi(rules.current_flow_targets, count)
			rules.current_flow_radius_px = maxf(rules.current_flow_radius_px, radius_px)
			rules.current_flow_share = maxf(rules.current_flow_share, amount / 100.0)
		Rule.PLASMA:
			rules.plasma_radius_px = maxf(rules.plasma_radius_px, radius_px)
			rules.plasma_check_ms = amount


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_element_rule(self)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST


## Das Element der Karte (Brand-Regeln Feuer, Schock-Regeln Blitz).
func get_element() -> Element.Kind:
	if rule in [Rule.BURN_DURATION, Rule.FLYING_FIRE, Rule.ASH_EXPLOSION, Rule.BURN_POWER]:
		return Element.Kind.FIRE
	if rule in [Rule.PLASMA, Rule.STATUS_DURATION, Rule.THERMAL_SHOCK, Rule.SUPERCONDUCTOR]:
		return Element.Kind.NONE
	if rule in [Rule.CHILL_POWER, Rule.FREEZE_DURATION, Rule.SHATTER_DEATH, Rule.PERMAFROST]:
		return Element.Kind.FROST
	return Element.Kind.LIGHTNING


func validate() -> Array[String]:
	var problems: Array[String] = []
	var limit := 10000.0 if rule in [Rule.BURN_DURATION, Rule.FREEZE_DURATION] else 500.0
	var has_amount := rule not in [Rule.SUPERCONDUCTOR, Rule.PERMAFROST]
	if has_amount and not (amount > 0.0 and amount <= limit):
		problems.append("amount muss über 0 und höchstens %s sein (ist %s)." % [limit, amount])
	if not (radius_px > 0.0 and radius_px <= 600.0):
		problems.append("radius_px muss über 0 und höchstens 600 sein (ist %s)." % radius_px)
	return problems
