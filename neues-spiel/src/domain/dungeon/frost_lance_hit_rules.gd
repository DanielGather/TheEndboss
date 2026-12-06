class_name FrostLanceHitRules
extends RefCounted
## Was die Talente der Frostlanze am getroffenen Gegner tun (PRD Talentbäume der Zauber 7.1), aus
## dem `DungeonHitApplier` herausgelöst: Eisnagel, Glaseis, Schockfrost, Splitterkette, Notfrost,
## Ewiges Eis, Dampfstoß, Kernsplitter, Frostkaskade, Polarwind und die Grenze der Eisgeburt. Die
## Treffer tragen die Marke ihrer Lanze (`AbilityHit.lance`), Treffer anderer Quellen keine.
## Frost-Talente wirken nur mit einer Lanze aus Frost. Gibt neue Treffer (Scherben, Dampfstoß)
## zurück, statt sie anzuwenden.


## Nach dem Zustand eines Treffers (`status`, schon aufgelegt): Notfrost friert das erste Ziel
## sofort ein. Hat dieser Lanzentreffer den Gegner eingefroren (`freezes_before`: seine Zahl der
## Einfrierungen davor), merken Glaseis und Ewiges Eis ihn vor, die Kälte eines Frostkerns lässt ihn
## platzen (Frostkaskade), und Schockfrost friert stark Unterkühlte im Umkreis mit ein (sie lösen
## selbst keinen aus).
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
	var chill := enemy.conditions.chill
	if hit.is_lance_first_target and mark.cast.freezes_first:
		chill.freeze_now(status, enemy.elite != null)
	if chill.freeze_count == freezes_before:
		return
	_note_freeze(enemy, mark)
	_queue_cascade(hit, enemy, mark)
	var radius := mark.talents.flash_freeze_radius_px
	if radius <= 0.0:
		return
	var min_chill := mark.talents.flash_freeze_min_chill_percent / 100.0 * EnemyChill.MAX_CHILL
	for target in Targeting.find_enemies_in_radius(enemy.position, horde.get_targets(), radius):
		var other := horde.get_enemy(int(target))
		if other == null or other == enemy or other.conditions.chill.chill < min_chill:
			continue
		if other.conditions.chill.freeze_now(status, other.elite != null):
			_note_freeze(other, mark)


## Nach dem Schaden eines Treffers (`was_frozen`: war der Gegner davor eingefroren): Eisnagel hält
## das erste Ziel einer Lanze fest, Dampfstoß löscht einen Brand; Splitterkette zersplittert einen
## Eingefrorenen, den eine Scherbe trifft; Glaseis lässt einen von der Lanze Eingefrorenen am
## Treffer einer anderen Quelle zersplittern. Gibt die neuen Treffer zurück.
static func after_damage(
	hit: AbilityHit, enemy: DungeonEnemy, was_frozen: bool, horde: EnemyHorde
) -> Array[AbilityHit]:
	var mark := hit.lance
	var follow: Array[AbilityHit] = []
	if mark != null:
		_note_lance_hit(hit, enemy, was_frozen)
		follow.append_array(_steam(hit, enemy, mark))
	if not was_frozen or not enemy.conditions.chill.is_frozen():
		return follow
	if mark != null and hit.shard_amount > 0.0 and mark.take_chain_shatter():
		follow.append_array(_shatter(enemy, hit.shard_amount, mark, horde))
		return follow
	var glass := enemy.marks.glass_ice
	if mark != null or hit.is_minor_tick or hit.is_burn or glass == null:
		return follow
	if enemy.marks.glass_ice_freeze != enemy.conditions.chill.freeze_count:
		return follow
	var amount := hit.amount * glass.talents.glass_ice_percent / 100.0
	follow.append_array(_shatter(enemy, amount, glass, horde))
	return follow


## Kernsplitter: Die Kälte eines Frostkerns (oder einer Frostkaskade) an einem Gegner, der schon
## eingefroren war (`was_frozen`), zersplittert ihn wie ein direkter Treffer mit dem Schaden des
## Treffers am Ziel; höchstens so viele je Wurf. Gibt die Scherben zurück.
static func shatter_in_core(
	hit: AbilityHit, enemy: DungeonEnemy, was_frozen: bool, horde: EnemyHorde
) -> Array[AbilityHit]:
	var mark := hit.lance
	if not hit.is_core_cold or not was_frozen or mark == null or not mark.is_frost:
		return [] as Array[AbilityHit]
	if mark.talents.core_shatter_max <= 0 or mark.cast.core_shatters_left <= 0:
		return [] as Array[AbilityHit]
	mark.cast.core_shatters_left -= 1
	return _shatter(enemy, hit.cold_only_amount * mark.shatter_share, mark, horde)


## Polarwind merkt sich das zersplitterte Ziel des Fächers; Eisgeburt merkt sich, wen ihre Lanze
## getötet hat (kein neue Lanze aus ihm); Eisnagel hält das erste Ziel fest.
static func _note_lance_hit(hit: AbilityHit, enemy: DungeonEnemy, was_frozen: bool) -> void:
	var mark := hit.lance
	var talents := mark.talents
	var is_shatter := was_frozen and hit.shatter_share > 0.0
	if is_shatter and mark.fan != null and talents.polar_turn_deg_per_s > 0.0:
		mark.fan.released_target_id = hit.target_id
	if enemy.is_dying():
		if mark.is_birth and mark.ground != null:
			mark.ground.note_birth_kill(str(enemy.id))
		return
	if hit.is_lance_first_target:
		var hold_ms := talents.nail_elite_ms if enemy.elite != null else talents.nail_ms
		enemy.marks.nail(hold_ms, talents.nail_lockout_ms)


## Dampfstoß: Trifft die Lanze als Frost (voller Treffer) einen brennenden Gegner, erlischt der
## Brand; sein ganzer restlicher Schaden kommt sofort mit Zuschlag, wie ein Brand-Takt ohne
## Elementfaktor, als Treffer der Frostlanze.
static func _steam(hit: AbilityHit, enemy: DungeonEnemy, mark: FrostLanceMark) -> Array[AbilityHit]:
	var burn := enemy.conditions.burn
	var bonus := mark.talents.steam_bonus_percent
	if bonus <= 0.0 or not mark.is_frost or hit.element != Element.Kind.FROST:
		return [] as Array[AbilityHit]
	if hit.is_minor_tick or hit.shard_amount > 0.0 or enemy.is_dying() or not burn.is_burning():
		return [] as Array[AbilityHit]
	var steam := AbilityHit.create(
		hit.target_id, burn.get_remaining_damage() * (1.0 + bonus / 100.0)
	)
	burn.remaining_ms = 0.0
	steam.is_burn = true
	steam.has_element_factor = true
	steam.element = Element.Kind.FROST
	steam.lifesteal_coefficient = burn.lifesteal_coefficient
	steam.source_ability_id = AbilityHit.SOURCE_FROST_LANCE
	steam.meter_source = DamageMeterSource.create(
		DamageMeterSource.OWNER_FROST_LANCE, DamageMeterSource.PART_STEAM
	)
	steam.lance = mark
	return [steam] as Array[AbilityHit]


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
	origin.meter_source = DamageMeterSource.create(
		DamageMeterSource.OWNER_FROST_LANCE, DamageMeterSource.PART_SHATTER
	)
	origin.element = Element.Kind.FROST
	origin.lance = mark
	return FrostShatter.shards_in_crowd(origin, enemy.position, horde.get_targets())


## Eine Einfrierung durch die Lanze: Glaseis merkt den Gegner mit dieser Einfrierung vor, Ewiges
## Eis verkürzt seinen Schutz nach dem Auftauen.
static func _note_freeze(enemy: DungeonEnemy, mark: FrostLanceMark) -> void:
	if mark.talents.immunity_ms > 0.0:
		enemy.conditions.chill.immunity_override_ms = mark.talents.immunity_ms
	if mark.talents.glass_ice_percent <= 0.0:
		return
	enemy.marks.glass_ice = mark
	enemy.marks.glass_ice_freeze = enemy.conditions.chill.freeze_count


## Frostkaskade: Hat die Kälte eines Frostkerns ihn eingefroren, platzt er im nächsten Bild selbst
## (höchstens so viele je Wurf).
static func _queue_cascade(hit: AbilityHit, enemy: DungeonEnemy, mark: FrostLanceMark) -> void:
	if not hit.is_core_cold or mark.ground == null or mark.talents.cascade_radius_px <= 0.0:
		return
	if mark.cast.cascades_left <= 0:
		return
	mark.cast.cascades_left -= 1
	mark.ground.queue_burst(enemy.position, str(enemy.id), hit)
