class_name CardHitEffects
extends RefCounted
## Wendet die Bedingungs-Karten (`CardHitRules`, PRD Karten, Builds und Entwicklungen 5.3) am
## einzelnen Treffer an; `DungeonHitApplier` fragt vor dem Schaden.
## - Auftakt und Spannungsspitze machen einen Treffer nachträglich kritisch (mit dem Krit-Schaden
##   seines Zaubers), nie bei einem Zauber, der nicht kritisch treffen kann, und nie an Takten.
## - Schwelbrand und Hinrichtung zählen in den Topf „erhöht“ des Zaubers: Faktor
##   (1 + erhöht + Bedingung) / (1 + erhöht).
## - Funkenzünder und Lebensfunke verstärken Zustand und Lebensraub kritischer Treffer.
## Die Werte je Zauber (`CardHitStats`) kommen aus der Welt; ein Treffer ohne eigene Werte (z. B.
## einer Zusatz-Fähigkeit) nutzt die des Start-Zaubers. Zustand eines Laufs.

var _rules: CardHitRules = CardHitRules.new()
var _stats_by_source: Dictionary[StringName, CardHitStats] = {}
var _fallback: CardHitStats = CardHitStats.new()
## Gegner, die schon einen Treffer abbekommen haben (Auftakt).
var _hit_enemy_ids: Dictionary[int, bool] = {}
var _rng: RandomNumberGenerator


static func create(rng: RandomNumberGenerator) -> CardHitEffects:
	var effects := CardHitEffects.new()
	effects._rng = rng
	return effects


## Ab jetzt gelten diese Regeln und Werte; `fallback` sind die des Start-Zaubers.
func configure(
	rules: CardHitRules,
	stats_by_source: Dictionary[StringName, CardHitStats],
	fallback: CardHitStats
) -> void:
	_rules = rules
	_stats_by_source = stats_by_source
	_fallback = fallback


## Macht den Treffer kritisch, wenn eine Karte es verlangt, und gibt den Faktor auf seinen Schaden
## zurück (1 = unverändert). Merkt sich den Gegner für den Auftakt.
func promote_crit(hit: AbilityHit, enemy: DungeonEnemy) -> float:
	var is_first_hit := not _hit_enemy_ids.has(enemy.id)
	_hit_enemy_ids[enemy.id] = true
	if hit.is_crit or hit.is_burn or _rules.is_empty():
		return 1.0
	var stats := _stats_of(hit)
	if not stats.allows_crit:
		return 1.0
	var promoted := _rules.first_hit_crits and is_first_hit
	if not promoted and _rules.shocked_crit_chance > 0.0 and enemy.conditions.shock.is_shocked():
		# Die Karte gibt Punkte dazu: Von den bisher nicht kritischen Treffern wird so ein Anteil
		# kritisch, dass insgesamt Krit-Chance + Punkte herauskommt.
		var missing := 1.0 - stats.crit_chance
		promoted = missing > 0.0 and _rng.randf() < _rules.shocked_crit_chance / missing
	if not promoted:
		return 1.0
	hit.is_crit = true
	return stats.crit_damage


## Der Faktor der Bedingungen im Topf „erhöht“ auf diesen Treffer (1 = keine Bedingung erfüllt).
func get_damage_factor(hit: AbilityHit, enemy: DungeonEnemy) -> float:
	if hit.is_burn:
		return 1.0
	var condition_percent := 0.0
	if _rules.burning_damage_percent > 0.0 and enemy.conditions.burn.is_burning():
		condition_percent += _rules.burning_damage_percent
	if _rules.frozen_damage_percent > 0.0 and enemy.conditions.chill.is_frozen():
		condition_percent += _rules.frozen_damage_percent
	if enemy.hp < enemy.get_def().hp * _rules.low_life_threshold:
		condition_percent += _rules.low_life_damage_percent
	if condition_percent <= 0.0:
		return 1.0
	var increased := 1.0 + _stats_of(hit).increased_percent / 100.0
	return (increased + condition_percent / 100.0) / maxf(0.01, increased)


## Sprödbruch: Faktor auf einen kritischen Treffer an einem Eingefrorenen (Krit-Schaden + Punkte
## geteilt durch Krit-Schaden), auch auf einen Krit aus `promote_crit`; sonst 1.
func get_crit_damage_factor(hit: AbilityHit, enemy: DungeonEnemy) -> float:
	if not hit.is_crit or hit.is_burn or _rules.frozen_crit_damage <= 0.0:
		return 1.0
	if not enemy.conditions.chill.is_frozen():
		return 1.0
	var crit_damage := maxf(1.0, _stats_of(hit).crit_damage)
	return (crit_damage + _rules.frozen_crit_damage) / crit_damage


## Die Zustandsstärke eines Treffers (`status_power`: Zuschlag, 0 = Grundwert).
func get_status_power(hit: AbilityHit, status_power: float) -> float:
	if not hit.is_crit:
		return status_power
	return (1.0 + status_power) * _rules.crit_status_factor - 1.0


## Der Faktor auf den Lebensraub dieses Treffers.
func get_lifesteal_factor(hit: AbilityHit) -> float:
	return _rules.crit_lifesteal_factor if hit.is_crit and not hit.is_burn else 1.0


func _stats_of(hit: AbilityHit) -> CardHitStats:
	return _stats_by_source.get(hit.source_ability_id, _fallback)


## Stellt die Regeln und Werte aus den Effekten der aktiven Fähigkeiten ein (`effects_of`: Fähigkeit
## → ihre Effekte, wie `AbilityStats.select_applicable_upgrade_effects`). Die Regeln gelten für alle
## Fähigkeiten; sie kommen aus den Effekten des Start-Zaubers.
func configure_from(
	effects_of: Callable, build: RunBuild, character: AbilityCharacterStats
) -> void:
	var stats_by_source: Dictionary[StringName, CardHitStats] = {}
	var start_tally := _tally_of(effects_of, build.get_start_ability_id())
	var fallback := CardHitStats.from_tally(start_tally, character)
	for ability_id in build.get_active_ids():
		var source := DungeonAbility.get_source_id(ability_id)
		if not source.is_empty():
			stats_by_source[source] = CardHitStats.from_tally(
				_tally_of(effects_of, ability_id), character
			)
	configure(start_tally.card_hit_rules, stats_by_source, fallback)


static func _tally_of(effects_of: Callable, ability_id: DungeonAbility.Id) -> AbilityEffectTally:
	var effects: Array[AbilityUpgradeEffect] = effects_of.call(ability_id)
	return AbilityEffectTally.from_effects(effects)
