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
## Gegner nehmen mehr Schaden (`CloakVulnerability`, `DungeonEnemy.get_damage_taken_factor`). Nach
## dem Schaden wirken die Talente des Treffers: Versengen, Brand, dann Rückstoß. Ein Treffer ohne
## Schaden (Zug des Aschenwirbels) verschiebt den Gegner nur. Gibt die Heilung durch Lebensraub
## zurück (schon nach Gewichtung, Koeffizient und Heilbudget).
func apply(
	hits: Array[AbilityHit],
	player_position: Vector2,
	lifesteal: float,
	unlocked: UnlockedAbilities,
	run: DungeonRun
) -> float:
	var total_damage := 0.0
	var lifesteal_heal := 0.0
	for hit in hits:
		var enemy := _horde.get_enemy(int(hit.target_id))
		if hit.amount <= 0.0:
			if enemy != null and not enemy.is_dying():
				enemy.push_by(hit.push, _content.dungeon_config.world_size)
			continue
		var amount := hit.amount
		if enemy != null:
			amount *= CloakVulnerability.get_damage_factor(
				unlocked.vulnerability_percent,
				enemy.position,
				player_position,
				unlocked.vulnerability_radius_px
			)
			amount *= enemy.get_damage_taken_factor()
		if enemy != null and _horde.apply_damage(enemy.id, amount, hit.source_ability_id):
			var head := enemy.position - Vector2(0.0, enemy.get_def().size_px / 2.0)
			_numbers.show_number(
				head, amount, DamageNumberKind.for_dungeon_hit(hit.is_crit, hit.is_burn)
			)
			_apply_talents(hit, enemy, amount)
		total_damage += amount
		lifesteal_heal += _lifesteal_budget.take_heal_for_hit(
			amount, lifesteal, hit.lifesteal_coefficient, _content.lifesteal_rules
		)
	run.add_damage_dealt(total_damage)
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


## Versengen, Brand (aus dem angerichteten Schaden `amount`) und Rückstoß des Treffers am noch
## lebenden Gegner.
func _apply_talents(hit: AbilityHit, enemy: DungeonEnemy, amount: float) -> void:
	if enemy.is_dying():
		return
	if hit.talents != null:
		enemy.scorch(hit.talents)
		if hit.talents.has_burn():
			enemy.burn.ignite(hit.talents, amount, hit.source_ability_id)
	enemy.push_by(hit.push, _content.dungeon_config.world_size)
