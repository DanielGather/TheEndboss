class_name FrostLanceHitRules
extends RefCounted
## Was die Talente der Frostlanze am getroffenen Gegner tun (PRD Talentbäume der Zauber 7.1), aus
## dem `DungeonHitApplier` herausgelöst: Eisnagel, Glaseis, Schockfrost und Splitterkette. Die
## Treffer tragen die Marke ihrer Lanze (`AbilityHit.lance`), Treffer anderer Quellen keine.
## Frost-Talente wirken nur mit einer Lanze aus Frost. Gibt neue Treffer (Scherben) zurück, statt
## sie anzuwenden.


## Nach dem Zustand eines Treffers (`status`, schon aufgelegt): Hat dieser Lanzentreffer den Gegner
## eingefroren (`freezes_before`: seine Zahl der Einfrierungen davor), merkt Glaseis ihn vor und
## Schockfrost friert stark Unterkühlte im Umkreis mit ein (sie lösen selbst keinen aus).
static func on_status(
	hit: AbilityHit,
	enemy: DungeonEnemy,
	status: StatusParams,
	freezes_before: int,
	horde: EnemyHorde
) -> void:
	var mark := hit.lance
	if mark == null or not mark.is_frost or status.element != Element.Kind.FROST:
		return
	if enemy.conditions.chill.freeze_count == freezes_before:
		return
	_mark_glass_ice(enemy, mark)
	var radius := mark.talents.flash_freeze_radius_px
	if radius <= 0.0:
		return
	var min_chill := mark.talents.flash_freeze_min_chill_percent / 100.0 * EnemyChill.MAX_CHILL
	for target in Targeting.find_enemies_in_radius(enemy.position, horde.get_targets(), radius):
		var other := horde.get_enemy(int(target))
		if other == null or other == enemy or other.conditions.chill.chill < min_chill:
			continue
		if other.conditions.chill.freeze_now(status, other.elite != null):
			_mark_glass_ice(other, mark)


## Nach dem Schaden eines Treffers (`was_frozen`: war der Gegner davor eingefroren): Eisnagel hält
## das erste Ziel einer Lanze fest; Splitterkette zersplittert einen Eingefrorenen, den eine Scherbe
## trifft; Glaseis lässt einen von der Lanze Eingefrorenen am Treffer einer anderen Quelle
## zersplittern. Gibt die Scherben zurück.
static func after_damage(
	hit: AbilityHit, enemy: DungeonEnemy, was_frozen: bool, horde: EnemyHorde
) -> Array[AbilityHit]:
	var mark := hit.lance
	if mark != null and hit.is_lance_first_target and not enemy.is_dying():
		var talents := mark.talents
		var hold_ms := talents.nail_elite_ms if enemy.elite != null else talents.nail_ms
		enemy.marks.nail(hold_ms, talents.nail_lockout_ms)
	if not was_frozen or not enemy.conditions.chill.is_frozen():
		return [] as Array[AbilityHit]
	if mark != null and hit.shard_amount > 0.0 and mark.take_chain_shatter():
		return _shatter(enemy, hit.shard_amount, mark, horde)
	var glass := enemy.marks.glass_ice
	if mark != null or hit.is_minor_tick or hit.is_burn or glass == null:
		return [] as Array[AbilityHit]
	if enemy.marks.glass_ice_freeze != enemy.conditions.chill.freeze_count:
		return [] as Array[AbilityHit]
	return _shatter(enemy, hit.amount * glass.talents.glass_ice_percent / 100.0, glass, horde)


## Zersplittert den Gegner: Das Einfrieren endet, Scherben mit `shard_amount` (vor den Faktoren der
## Gegner) treffen alle im Umkreis der Lanze, auch ihn; sie tragen die Marke (Splitterkette).
static func _shatter(
	enemy: DungeonEnemy, shard_amount: float, mark: FrostLanceMark, horde: EnemyHorde
) -> Array[AbilityHit]:
	enemy.conditions.chill.shatter()
	var origin := AbilityHit.create(str(enemy.id), shard_amount)
	origin.shatter_share = 1.0
	origin.shatter_radius_px = mark.shatter_radius_px
	origin.source_ability_id = AbilityHit.SOURCE_FROST_LANCE
	origin.lance = mark
	return FrostShatter.shards_in_crowd(origin, enemy.position, horde.get_targets())


## Glaseis: merkt den Gegner mit dieser Einfrierung vor.
static func _mark_glass_ice(enemy: DungeonEnemy, mark: FrostLanceMark) -> void:
	if mark.talents.glass_ice_percent <= 0.0:
		return
	enemy.marks.glass_ice = mark
	enemy.marks.glass_ice_freeze = enemy.conditions.chill.freeze_count
