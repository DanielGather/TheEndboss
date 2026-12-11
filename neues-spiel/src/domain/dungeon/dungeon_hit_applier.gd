class_name DungeonHitApplier
extends RefCounted
## Wendet die Treffer der Fähigkeiten im Lauf an (`applyAbilityDamage` in AbilityController.ts in
## TheIdle): Schaden am Gegner mit Schadenszahl an seinem Kopf. Gezählt wird die volle Zahl jedes
## Treffers (wie in der Referenz), daraus heilt der Lebensraub. Aus der Welt herausgelöst, damit die
## Welt Platz behält und die Balancing-Simulation dieselbe Anwendung ohne Szene nutzt (ihre Zahlen
## zeigt eine `HitNumberDisplay`: in der Welt die Szenen, in der Simulation nichts). Die Regeln des
## Lebensraubs liest es bei jedem Treffer aus den Inhalten; die Heilung führt `heal_by_lifesteal`
## aus (`PlayerVitals.heal`). Zustand eines Laufs.

## Warnt (nur im Debug-Build, die Welt setzt es) vor Treffern mit Schaden ohne Zeile im
## Damage-Meter, einmal je Fähigkeit, Element und Art (Takt oder Treffer).
var warns_unattributed: bool = false
## Die Bedingungs-Karten des Laufs (PRD Karten 5.3); die Welt stellt sie nach jedem Level-up ein.
var card_effects: CardHitEffects = CardHitEffects.create(RandomNumberGenerator.new())
## Die Element-Karten des Laufs (PRD Karten, Builds und Entwicklungen 8.1); die Welt setzt ihre
## Regeln aus allen gewählten Karten.
var element_effects: CardElementEffects

var _horde: EnemyHorde
var _numbers: HitNumberDisplay
var _lifesteal_budget: LifestealBudget
var _content: DungeonContent
## Schildfunke und Blutquell dieses Laufs (Kills des Zaubers, höchstens so oft je Sekunde).
var _rewards: CorruptionRewards = CorruptionRewards.new()
## Die Regeln der Figur (Berufung, Schlüsselknoten); leer, bis `attach_player` sie bringt.
var _rule_effects: DungeonRuleEffects = null
var _warned_unattributed: Dictionary[String, bool] = {}


static func create(
	horde: EnemyHorde,
	numbers: HitNumberDisplay,
	lifesteal_budget: LifestealBudget,
	content: DungeonContent
) -> DungeonHitApplier:
	var applier := DungeonHitApplier.new()
	applier._horde = horde
	applier._numbers = numbers
	applier._lifesteal_budget = lifesteal_budget
	applier._content = content
	applier._rule_effects = DungeonRuleEffects.create(horde)
	applier.element_effects = CardElementEffects.create(horde)
	return applier


## Ab jetzt gelten das Leben und die Regeln dieser Figur (`DungeonRuleEffects`): Schaden nach Leben
## und Ziel, Lebensraub, stärkere Zustände, Feuertod, Sturmfront, Donnerschlag.
func attach_player(vitals: PlayerVitals) -> void:
	_rule_effects.attach_player(vitals)


## Wendet die Treffer an und bucht den Schaden in den Lauf. Gegner im Flammenmantel und versengte
## Gegner nehmen mehr Schaden (`CloakVulnerability`, `DungeonEnemy.get_damage_taken_factor`), danach
## wirkt der Elementfaktor (Schwäche oder Resistenz, außer bei Brand-Takten), dann der Schock (ein
## Krit auf einen geschockten Gegner macht mehr). Nach dem Schaden wirken die Talente des Treffers
## (Versengen), der Zustand seines Elements (Brand mit den Zuschlägen der Talente, Kälte, Schock),
## dann Rückstoß; ein Treffer der Frostlanze auf einen eingefrorenen Gegner zersplittert
## (`FrostShatter`). Ein Treffer ohne Schaden (Zug des Aschenwirbels) verschiebt den Gegner nur.
## Gibt die Heilung durch Lebensraub zurück (schon nach Gewichtung, Koeffizient und Heilbudget).
## Die Zusatzboni verderbter Runen (`AbilityHit.corruption`, nie an Takten) wirken zuerst auf den
## Schaden (Erstschlag und Großwildjäger nach dem Leben vor dem Treffer, Elementgeprägt mit dem
## eigenen Element); nach dem Schaden folgen Gnadenstoß, Goldader (Krit), Schildfunke und Blutquell
## (Kill) und der zusätzliche Treffer von Elementgeprägt mit fremdem Element.
## `character` sind die Werte der Figur im Lauf: Lebensraub und Zustandsstärke (dazu kommt der
## Zuschlag des Treffers, `AbilityHit.status_power_bonus`). Die Regeln der Figur
## (`DungeonRuleEffects`) wirken mit den Zusatzboni auf den Schaden und hängen ihre Treffer an.
func apply(
	hits: Array[AbilityHit],
	player_position: Vector2,
	character: AbilityCharacterStats,
	unlocked: UnlockedAbilities,
	run: DungeonRun
) -> float:
	var total_damage := 0.0
	var lifesteal_heal := 0.0
	# Ein Aufprall (Talent) hängt seine Treffer hinten an; die Schleife nimmt sie mit.
	var pending: Array[AbilityHit] = hits.duplicate()
	_rule_effects.note_player_position(player_position)
	for hit in pending:
		var enemy := _horde.get_enemy(int(hit.target_id))
		if hit.amount <= 0.0:
			if enemy != null and not enemy.is_dying():
				_push(enemy, hit.push)
				pending.append_array(_apply_cold_only(hit, enemy, character))
			continue
		var amount := hit.amount
		var was_frozen := enemy != null and enemy.conditions.chill.is_frozen()
		var element_factor := 1.0
		var shock_factor := 1.0
		var bonus_factor := 1.0
		if enemy != null:
			amount *= card_effects.promote_crit(hit, enemy)
			amount *= card_effects.get_crit_damage_factor(hit, enemy)
			bonus_factor = (
				card_effects.get_damage_factor(hit, enemy)
				* _get_bonus_factor(hit, enemy)
				* _rule_effects.get_damage_factor(hit, enemy, run.get_elapsed_seconds() * 1000.0)
			)
			amount *= bonus_factor
			amount *= CloakVulnerability.get_damage_factor(
				unlocked.vulnerability_percent,
				enemy.position,
				player_position,
				unlocked.vulnerability_radius_px
			)
			amount *= enemy.get_damage_taken_factor()
			amount *= enemy.marks.get_focus_factor(hit.talents)
			amount *= enemy.marks.get_held_factor(hit.held_damage_bonus_percent)
			if not hit.has_element_factor:
				element_factor = element_effects.get_element_factor(
					hit, enemy.get_def().resistances
				)
			amount *= element_factor
			shock_factor = enemy.conditions.shock.get_crit_damage_factor(hit.is_crit)
			amount *= shock_factor
		var taken := (
			_horde.apply_damage(enemy.id, amount, hit.source_ability_id)
			if enemy != null
			else DamageTaken.missed()
		)
		if taken.landed:
			var executed := _execute(hit, enemy)
			_record(hit, taken, executed, run)
			if hit.is_crit and not hit.is_burn:
				run.record_crit()
			amount += executed
			_show_number(enemy, hit, amount, element_factor, shock_factor > 1.0, run)
			if shock_factor > 1.0:
				enemy.conditions.shock.crits_taken += 1
			var status_power := card_effects.get_status_power(
				hit,
				(
					character.status_power
					+ hit.status_power_bonus
					+ _rule_effects.get_extra_status_power(hit, enemy)
				)
			)
			pending.append_array(_apply_talents(hit, enemy, amount, status_power))
			if was_frozen and hit.shatter_share > 0.0:
				pending.append_array(_shatter(hit, enemy))
			pending.append_array(FrostLanceHitRules.after_damage(hit, enemy, was_frozen, _horde))
			pending.append_array(_apply_corruption(hit, enemy, hit.amount * bonus_factor, run))
			pending.append_array(
				_rule_effects.on_landed(hit, enemy, run.get_elapsed_seconds() * 1000.0, was_frozen)
			)
			pending.append_array(element_effects.on_landed(hit, enemy, amount, was_frozen))
		total_damage += amount
		lifesteal_heal += _lifesteal_budget.take_heal_for_hit(
			amount,
			(
				character.lifesteal
				* _rule_effects.get_lifesteal_factor()
				* card_effects.get_lifesteal_factor(hit)
			),
			hit.lifesteal_coefficient,
			_content.lifesteal_rules
		)
	run.add_damage_dealt(total_damage)
	_numbers.flush_tick_numbers(run.get_elapsed_seconds() * 1000.0)
	return lifesteal_heal


## Die Heilung durch Lebensraub (`amount`, schon nach Gewichtung, Koeffizient und Heilbudget) läuft
## wie jede Heilung durch `PlayerVitals.heal`; was nicht heilt, geht ins Budget zurück. Dazu heilt
## Blutquell und füllt Schildfunke die Barriere (`CorruptionRewards`). Die Heilzahl steht bei
## `number_position`. Gibt zurück, ob sich das Leben geändert hat.
func heal_by_lifesteal(amount: float, vitals: PlayerVitals, number_position: Vector2) -> bool:
	var healed := vitals.heal(amount, PlayerVitals.SOURCE_LIFESTEAL)
	_lifesteal_budget.give_back(amount - healed, vitals.max_hp, _content.lifesteal_rules)
	healed += _rewards.pay_out(vitals)
	if healed <= 0.0:
		return false
	var kind := (
		DamageNumberKind.Kind.HEAL_REDUCED
		if vitals.debuffs.has_active()
		else DamageNumberKind.Kind.HEAL
	)
	_numbers.show_number(number_position, healed, kind)
	return true


## Die Zahl am Kopf des Gegners: Takte gesammelt je Gegner (Laufzeit), Treffer mit ihrem Element und
## dem Zeichen für einen Krit auf einen geschockten Gegner.
func _show_number(
	enemy: DungeonEnemy,
	hit: AbilityHit,
	amount: float,
	element_factor: float,
	is_shock_crit: bool,
	run: DungeonRun
) -> void:
	var head := enemy.position - Vector2(0.0, enemy.get_def().size_px / 2.0)
	if hit.is_burn:
		_numbers.show_tick_number(enemy.id, head, amount, run.get_elapsed_seconds() * 1000.0)
		return
	var kind := DamageNumberKind.for_dungeon_hit(hit.is_crit, false, element_factor)
	_numbers.show_hit_number(head, amount, kind, hit.element, is_shock_crit)


## Versengen, der Zustand des Elements (Brand und Kälte aus dem angerichteten Schaden `amount`,
## Kälte im Verhältnis zum Leben des Gegners, beide mit der Zustandsstärke `status_power`) und
## Rückstoß des Treffers am noch lebenden Gegner. Gibt die Treffer eines Aufpralls zurück.
func _apply_talents(
	hit: AbilityHit, enemy: DungeonEnemy, amount: float, status_power: float
) -> Array[AbilityHit]:
	if enemy.is_dying():
		enemy.killed_by_lightning = hit.element == Element.Kind.LIGHTNING
		return [] as Array[AbilityHit]
	if hit.talents != null:
		enemy.scorch(hit.talents)
		enemy.marks.on_hit(hit.talents)
	var status := StatusParams.for_hit(_content.status_effects, hit, status_power)
	if status != null and hit.corruption != null:
		status.extend_duration(hit.corruption.condition_duration_factor)
	if status != null and hit.status_duration_factor != 1.0:
		status.extend_duration(hit.status_duration_factor)
	if status != null:
		_land_status(status, hit, enemy, amount)
	var second := element_effects.get_second_status(hit, _content.status_effects, status_power)
	if second != null:
		_land_status(second, hit, enemy, amount)
	var position_before := enemy.position
	_push(enemy, hit.push)
	if hit.talents != null and enemy.position != position_before:
		enemy.marks.on_pushed(hit.talents)
	enemy.marks.on_pulse_hit(hit, enemy.elite != null)
	if hit.get_impact() == null:
		return [] as Array[AbilityHit]
	return EnemyImpact.collide(enemy, position_before, hit, _horde)


## Legt den Zustand `status` des Treffers auf (mit den Verstärkungen der Regeln und Karten).
func _land_status(
	status: StatusParams, hit: AbilityHit, enemy: DungeonEnemy, amount: float
) -> void:
	_rule_effects.boost_status(status)
	element_effects.boost_status(status)
	var freezes_before := enemy.conditions.chill.freeze_count
	enemy.conditions.apply(
		status,
		amount,
		hit.source_ability_id,
		enemy.get_def().hp,
		enemy.elite != null,
		hit.meter_source
	)
	FrostLanceHitRules.on_status(hit, enemy, status, freezes_before, _horde)
	_rule_effects.spread_shock(enemy, status)
	element_effects.spread_shock(enemy, status)


## Treffer ohne Schaden der Frostlanze und der Runenmine: Eiswand, Fesselrune und Glyphenbann halten
## fest (`AbilityHit.hold_ms`), Pechfalle verlangsamt, Lockrune gibt ein Laufziel; ein
## Eiskristall friert ein (`freezes_now`), Kälte ohne Schaden (`cold_only_amount`) legt so viel
## Kälte auf, wie ein Treffer mit diesem Schaden nach Versengen und Element des Gegners (ohne Krit
## und Zuschläge) auflegte, mit der Zustandsstärke der Figur und des Treffers. Gibt die Scherben des
## Kernsplitters zurück.
func _apply_cold_only(
	hit: AbilityHit, enemy: DungeonEnemy, character: AbilityCharacterStats
) -> Array[AbilityHit]:
	enemy.marks.on_pulse_hit(hit, enemy.elite != null)
	if hit.cold_only_amount <= 0.0 and not hit.freezes_now:
		return [] as Array[AbilityHit]
	var status := StatusParams.for_hit(
		_content.status_effects, hit, character.status_power + hit.status_power_bonus
	)
	if status == null:
		return [] as Array[AbilityHit]
	var was_frozen := enemy.conditions.chill.is_frozen()
	var amount := (
		hit.cold_only_amount
		* enemy.get_damage_taken_factor()
		* ElementResistances.get_factor_of(enemy.get_def().resistances, hit.element)
	)
	_rule_effects.boost_status(status)
	element_effects.boost_status(status)
	var freezes_before := enemy.conditions.chill.freeze_count
	if hit.freezes_now:
		enemy.conditions.chill.freeze_now(status, enemy.elite != null)
	else:
		enemy.conditions.apply(
			status, amount, hit.source_ability_id, enemy.get_def().hp, enemy.elite != null
		)
	FrostLanceHitRules.on_status(hit, enemy, status, freezes_before, _horde)
	return FrostLanceHitRules.shatter_in_core(hit, enemy, was_frozen, _horde)


## Zersplittern (Frostlanze): Das Einfrieren des getroffenen Gegners endet, die Scherben (aus dem
## Treffer vor den Faktoren der Gegner) treffen alle Gegner im Umkreis, auch ihn.
func _shatter(hit: AbilityHit, enemy: DungeonEnemy) -> Array[AbilityHit]:
	enemy.conditions.chill.shatter()
	return FrostShatter.shards_in_crowd(hit, enemy.position, _horde.get_targets())


## Faktor der Zusatzboni auf einen Treffer am Gegner: Erstschlag (volles Leben), Großwildjäger
## (Elite mehr, normale Gegner weniger; der Dungeon hat keine Bosse) und Elementgeprägt mit dem
## Element des Treffers. Ohne Boni und an Takten 1.
func _get_bonus_factor(hit: AbilityHit, enemy: DungeonEnemy) -> float:
	var shape := hit.corruption
	if shape == null or hit.is_burn:
		return 1.0
	return (
		shape.get_life_factor(enemy.hp / enemy.get_def().hp, false)
		* shape.get_target_factor(enemy.elite != null)
		* shape.get_own_imprint_factor(hit.element)
	)


## Bucht einen angekommenen Treffer ins Damage-Meter des Laufs (ohne Meter nichts): angerichtet ist
## das abgezogene Leben plus der vom Affix-Schild geschluckte Teil, der Rest ist Overkill. Brand
## zählt als Takt (nie als Krit), alle anderen Treffer als Treffer. Ein Gnadenstoß (`executed`:
## das genommene Restleben) ist ein eigener Teil derselben Zeile und trägt den Kill.
func _record(hit: AbilityHit, taken: DamageTaken, executed: float, run: DungeonRun) -> void:
	var meter := run.damage_meter
	if meter == null:
		return
	var run_ms := run.get_elapsed_seconds() * 1000.0
	var is_crit := hit.is_crit and not hit.is_burn
	meter.record_hit(
		hit.meter_source,
		taken.get_effective(),
		taken.overkill,
		is_crit,
		hit.is_burn,
		taken.killed,
		run_ms
	)
	if executed > 0.0:
		var execute_source := DamageMeterSource.part_of(
			hit.meter_source, DamageMeterSource.PART_EXECUTE
		)
		meter.record_hit(execute_source, executed, 0.0, false, false, true, run_ms)
	if warns_unattributed and hit.meter_source == null and taken.get_effective() > 0.0:
		_warn_unattributed(hit)


## Einmal je Fähigkeit, Element und Art: Dieser Treffer landet im Damage-Meter unter „Sonstiges“.
func _warn_unattributed(hit: AbilityHit) -> void:
	var kind := (
		"%s/%d/%s" % [hit.source_ability_id, hit.element, "Takt" if hit.is_burn else "Treffer"]
	)
	if _warned_unattributed.has(kind):
		return
	_warned_unattributed[kind] = true
	push_warning("DAMAGE_METER_UNATTRIBUTED: Treffer ohne Zeile im Damage-Meter (%s)" % kind)


## Gnadenstoß: Steht der Gegner nach dem Treffer unter der Schwelle, stirbt er; gibt das dabei
## genommene Leben zurück (0 ohne Gnadenstoß).
func _execute(hit: AbilityHit, enemy: DungeonEnemy) -> float:
	var shape := hit.corruption
	if shape == null or hit.is_burn or enemy.is_dying():
		return 0.0
	if not shape.should_execute(enemy.hp / enemy.get_def().hp):
		return 0.0
	# Er stirbt sofort, an Schilden vorbei; der Kill gehört der Fähigkeit des Treffers.
	var taken := enemy.hp
	enemy.hp = 0.0
	enemy.killed_by_ability_id = hit.source_ability_id
	return taken


## Nach dem Schaden: Goldader merkt einen Krit für die Beute vor, ein Kill löst Schildfunke und
## Blutquell aus, ein lebender Gegner bekommt den Treffer von Elementgeprägt mit fremdem Element
## (`bonus_amount`: der Treffer mit den Zuschlägen der Boni, vor den Faktoren des Gegners). Gibt
## diese Treffer zurück.
func _apply_corruption(
	hit: AbilityHit, enemy: DungeonEnemy, bonus_amount: float, run: DungeonRun
) -> Array[AbilityHit]:
	var imprint_hits: Array[AbilityHit] = []
	var shape := hit.corruption
	if shape == null or hit.is_burn:
		return imprint_hits
	if hit.is_crit and shape.gold_chance > 0.0 and not hit.is_minor_tick:
		run.queue_gold_roll(enemy.position, shape.gold_chance)
	if enemy.is_dying():
		if shape.has_kill_rewards():
			_rewards.trigger(shape, run.get_elapsed_seconds() * 1000.0)
		return imprint_hits
	var foreign := shape.get_foreign_imprints(hit.element)
	for element: Element.Kind in foreign:
		var imprint_hit := AbilityHit.create(hit.target_id, bonus_amount * foreign[element])
		imprint_hit.element = element
		imprint_hit.source_ability_id = hit.source_ability_id
		imprint_hit.meter_source = DamageMeterSource.part_of(
			hit.meter_source, DamageMeterSource.PART_IMPRINT
		)
		imprint_hit.lifesteal_coefficient = hit.lifesteal_coefficient
		imprint_hit.status_power_bonus = hit.status_power_bonus
		imprint_hit.corruption = shape.get_conditions_only()
		imprint_hits.append(imprint_hit)
	return imprint_hits


## Rückstoß; in der festen Arena bleibt der Gegner in der Welt, auf der unendlichen Karte nicht.
func _push(enemy: DungeonEnemy, push: Vector2) -> void:
	var config := _content.dungeon_config
	enemy.push_by(push, config.world_size, not _horde.get_play_area(config).follows_player)
