class_name DungeonHitApplier
extends RefCounted
## Wendet die Treffer der Fähigkeiten im Lauf an (`applyAbilityDamage` in AbilityController.ts in
## TheIdle): Schaden am Gegner mit Schadenszahl an seinem Kopf. Gezählt wird die volle Zahl jedes
## Treffers (wie in der Referenz), daraus heilt der Lebensraub. Aus der Welt herausgelöst, damit die
## Welt Platz behält und die Balancing-Simulation dieselbe Anwendung ohne Szene nutzt (ihre Zahlen
## zeigt eine `HitNumberDisplay`: in der Welt die Szenen, in der Simulation nichts). Die Regeln des
## Lebensraubs liest es bei jedem Treffer aus den Inhalten; die Heilung führt `heal_by_lifesteal`
## aus (`PlayerVitals.heal`). Zustand eines Laufs.

var _horde: EnemyHorde
var _numbers: HitNumberDisplay
var _lifesteal_budget: LifestealBudget
var _content: DungeonContent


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
	return applier


## Wendet die Treffer an und bucht den Schaden in den Lauf. Gegner im Flammenmantel und versengte
## Gegner nehmen mehr Schaden (`CloakVulnerability`, `DungeonEnemy.get_damage_taken_factor`), danach
## wirkt der Elementfaktor (Schwäche oder Resistenz, außer bei Brand-Takten), dann der Schock (ein
## Krit auf einen geschockten Gegner macht mehr). Nach dem Schaden wirken die Talente des Treffers
## (Versengen), der Zustand seines Elements (Brand mit den Zuschlägen der Talente, Kälte, Schock),
## dann Rückstoß. Ein Treffer ohne Schaden (Zug des Aschenwirbels) verschiebt den Gegner nur. Gibt
## die Heilung durch Lebensraub zurück (schon nach Gewichtung, Koeffizient und Heilbudget).
## `character` sind die Werte der Figur im Lauf: Lebensraub und Zustandsstärke (dazu kommt der
## Zuschlag des Treffers, `AbilityHit.status_power_bonus`).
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
	for hit in pending:
		var enemy := _horde.get_enemy(int(hit.target_id))
		if hit.amount <= 0.0:
			if enemy != null and not enemy.is_dying():
				_push(enemy, hit.push)
			continue
		var amount := hit.amount
		var element_factor := 1.0
		var shock_factor := 1.0
		if enemy != null:
			amount *= CloakVulnerability.get_damage_factor(
				unlocked.vulnerability_percent,
				enemy.position,
				player_position,
				unlocked.vulnerability_radius_px
			)
			amount *= enemy.get_damage_taken_factor()
			amount *= enemy.marks.get_focus_factor(hit.talents)
			if not hit.has_element_factor:
				element_factor = ElementResistances.get_factor_of(
					enemy.get_def().resistances, hit.element
				)
			amount *= element_factor
			shock_factor = enemy.conditions.shock.get_crit_damage_factor(hit.is_crit)
			amount *= shock_factor
		if enemy != null and _horde.apply_damage(enemy.id, amount, hit.source_ability_id):
			_show_number(enemy, hit, amount, element_factor, shock_factor > 1.0, run)
			if shock_factor > 1.0:
				enemy.conditions.shock.crits_taken += 1
			pending.append_array(
				_apply_talents(hit, enemy, amount, character.status_power + hit.status_power_bonus)
			)
		total_damage += amount
		lifesteal_heal += _lifesteal_budget.take_heal_for_hit(
			amount, character.lifesteal, hit.lifesteal_coefficient, _content.lifesteal_rules
		)
	run.add_damage_dealt(total_damage)
	_numbers.flush_tick_numbers(run.get_elapsed_seconds() * 1000.0)
	return lifesteal_heal


## Die Heilung durch Lebensraub (`amount`, schon nach Gewichtung, Koeffizient und Heilbudget) läuft
## wie jede Heilung durch `PlayerVitals.heal`; was nicht heilt, geht ins Budget zurück. Die Heilzahl
## steht bei `number_position`. Gibt zurück, ob sich das Leben geändert hat.
func heal_by_lifesteal(amount: float, vitals: PlayerVitals, number_position: Vector2) -> bool:
	var healed := vitals.heal(amount, PlayerVitals.SOURCE_LIFESTEAL)
	_lifesteal_budget.give_back(amount - healed, vitals.max_hp, _content.lifesteal_rules)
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
		return [] as Array[AbilityHit]
	if hit.talents != null:
		enemy.scorch(hit.talents)
		enemy.marks.on_hit(hit.talents)
	var status := StatusParams.for_hit(_content.status_effects, hit, status_power)
	if status != null:
		enemy.conditions.apply(
			status, amount, hit.source_ability_id, enemy.get_def().hp, enemy.elite != null
		)
	var position_before := enemy.position
	_push(enemy, hit.push)
	if hit.talents != null and enemy.position != position_before:
		enemy.marks.on_pushed(hit.talents)
	if hit.talents == null or hit.talents.impact == null:
		return [] as Array[AbilityHit]
	return EnemyImpact.collide(enemy, position_before, hit, _horde)


## Rückstoß; in der festen Arena bleibt der Gegner in der Welt, auf der unendlichen Karte nicht.
func _push(enemy: DungeonEnemy, push: Vector2) -> void:
	var config := _content.dungeon_config
	enemy.push_by(push, config.world_size, not _horde.get_play_area(config).follows_player)
