class_name FrostLanceGround
extends RefCounted
## Was die Frostlanze mit ihren Talenten in der Welt hinterlässt (PRD Talentbäume der Zauber 7.1):
## Eiswände bzw. Eisringe des Gletschers (halten fest, Nebentakte mit Kälte, Bruchkante beim
## Schmelzen), Eiskristalle der Frostsaat (frieren den ersten ein, der sie berührt), die kleinen
## Frostkerne der Frostkaskade (ein Bild später) und die Lanzen der Eisgeburt (aus eingefroren
## Gestorbenen). Gehört zu den Geschossen (`DungeonFireballShots`), die Treffer kommen mit deren
## Treffern zurück. Reine Kreis-Mathematik, Zufall nur über den Generator des Wurfs. Zustand eines
## Laufs.

## Nur Anzeige: Ohne Anzeige (Simulation) holt niemand die Meldungen ab; darüber fällt die älteste
## weg.
const MAX_FLASHES: int = 32

var _walls: Array[IceWall] = []
## Wände, die über der Obergrenze lagen: Sie schmelzen im nächsten Bild (Bruchkante).
var _melting: Array[IceWall] = []
var _crystals: Array[Crystal] = []
var _bursts: Array[Burst] = []
## Eisgeburt: die Werte und der Generator des letzten Wurfs, die Eingefrorenen des letzten Bildes,
## von Lanzen der Eisgeburt Getötete, die Orte eingefroren Gestorbener (warten auf das nächste
## Bild), die Zeiten der letzten Geburten und die neuen Lanzen.
var _config: FrostLanceConfig = null
var _stats: EffectiveAbilityStats = null
var _rng: RandomNumberGenerator = null
var _frozen_positions: Dictionary[String, Vector2] = {}
var _birth_kills: Dictionary[String, bool] = {}
var _pending_births: PackedVector2Array = PackedVector2Array()
var _birth_times_ms: Array[float] = []
var _elapsed_ms: float = 0.0
var _births: Array[FireballFlight] = []
## Nur Anzeige: wo seit dem letzten Abholen ein Frostkern oder eine Frostkaskade geplatzt ist.
var _flashes: Array[Flash] = []


## Eine Eiswand (oder ein Eisring) des Gletschers.
class IceWall:
	var center: Vector2
	## Flugrichtung der Lanze; die Wand steht quer dazu.
	var direction: Vector2
	var mark: FrostLanceMark
	var remaining_ms: float
	var tick_left_ms: float
	## Schaden je Takt und des Zersplitterns (Bruchkante), vor den Faktoren der Gegner.
	var tick_damage: float
	var shatter_damage: float
	var element: Element.Kind
	var chill_factor: float
	var status_power_bonus: float
	## Die Gegner, die sie im letzten Bild festhielt (Nummer -> Stelle).
	var held: Dictionary[String, Vector2] = {}


## Ein Eiskristall der Frostsaat.
class Crystal:
	var position: Vector2
	var remaining_ms: float
	var mark: FrostLanceMark
	## Der Zersplitterte selbst friert an seinem Kristall nicht ein.
	var source_id: String


## Ein kleiner Frostkern der Frostkaskade, der im nächsten Bild platzt.
class Burst:
	var position: Vector2
	var cold_amount: float
	var source_id: String
	var mark: FrostLanceMark
	var chill_factor: float
	var status_power_bonus: float


## Nur Anzeige: Ein Frostkern (oder eine Frostkaskade) platzt hier in Kälte, so weit.
class Flash:
	var position: Vector2
	var radius_px: float


## Ein Treffer ohne Schaden, der nur Kälte auflegt (Reifbahn, Frostkern, Frostkaskade): so viel,
## wie ein Treffer mit `cold_amount` Schaden (vor den Faktoren des Gegners). Frost, zählt nicht als
## Treffer (`is_minor_tick`), kein Lebensraub.
static func cold_hit_of(
	target_id: String,
	cold_amount: float,
	mark: FrostLanceMark,
	chill_factor: float,
	status_power_bonus: float
) -> AbilityHit:
	var hit := AbilityHit.create(target_id, 0.0)
	hit.cold_only_amount = cold_amount
	hit.element = Element.Kind.FROST
	hit.chill_factor = chill_factor
	hit.status_power_bonus = status_power_bonus
	hit.lifesteal_coefficient = 0.0
	hit.is_minor_tick = true
	hit.lance = mark
	return hit


## Ein Wurf der Lanze beginnt: Werte, Generator und Config für die Lanzen der Eisgeburt.
func note_launch(
	stats: EffectiveAbilityStats, rng: RandomNumberGenerator, config: FrostLanceConfig
) -> void:
	_stats = stats
	_rng = rng
	_config = config


## Gletscher: Die Bahn der Lanze endet an `position`; dort steht jetzt eine Wand (bzw. ein Ring).
## Über der Obergrenze schmilzt die älteste.
func add_wall(flight: FireballFlight, position: Vector2) -> void:
	var mark := flight.lance
	if mark == null or mark.get_form() != FrostLanceTalents.Form.GLACIER:
		return
	var talents := mark.talents
	var wall := IceWall.new()
	wall.center = position
	wall.direction = flight.velocity.normalized()
	wall.mark = mark
	wall.remaining_ms = talents.wall_duration_ms
	wall.tick_left_ms = 0.0
	wall.tick_damage = flight.damage_roll.damage * talents.wall_tick_percent / 100.0
	wall.shatter_damage = flight.damage_roll.damage * mark.shatter_share
	wall.element = flight.element
	wall.chill_factor = flight.chill_factor
	wall.status_power_bonus = flight.status_power_bonus
	_walls.append(wall)
	while _walls.size() > maxi(1, talents.wall_max_count):
		_melting.append(_walls.pop_front())


## Frostsaat: Das Zersplittern von `source_id` an `position` lässt einen Kristall liegen (höchstens
## so viele, der älteste vergeht).
func add_crystal(position: Vector2, mark: FrostLanceMark, source_id: String) -> void:
	if mark == null or not mark.is_frost or mark.talents.seed_duration_ms <= 0.0:
		return
	var crystal := Crystal.new()
	crystal.position = position
	crystal.remaining_ms = mark.talents.seed_duration_ms
	crystal.mark = mark
	crystal.source_id = source_id
	_crystals.append(crystal)
	while _crystals.size() > maxi(1, mark.talents.seed_max_count):
		_crystals.pop_front()


## Frostkaskade: Der Gegner `source_id` an `position` platzt im nächsten Bild wie ein kleiner
## Frostkern mit der Kälte des Treffers `hit`.
func queue_burst(position: Vector2, source_id: String, hit: AbilityHit) -> void:
	var burst := Burst.new()
	burst.position = position
	burst.cold_amount = hit.cold_only_amount
	burst.source_id = source_id
	burst.mark = hit.lance
	burst.chill_factor = hit.chill_factor
	burst.status_power_bonus = hit.status_power_bonus
	_bursts.append(burst)


## Nur Anzeige: Ein Frostkern platzt an `position` mit diesem Umkreis.
func note_flash(position: Vector2, radius_px: float) -> void:
	var flash := Flash.new()
	flash.position = position
	flash.radius_px = radius_px
	_flashes.append(flash)
	while _flashes.size() > MAX_FLASHES:
		_flashes.pop_front()


## Wo seit dem letzten Aufruf Frostkerne geplatzt sind; danach keine.
func take_flashes() -> Array[Flash]:
	var flashes := _flashes
	_flashes = []
	return flashes


## Eisgeburt: Eine Lanze der Eisgeburt hat diesen Gegner getötet (er gebiert keine).
func note_birth_kill(enemy_id: String) -> void:
	_birth_kills[enemy_id] = true


## Eisgeburt: Die Horde meldet ihre Toten. Wer im letzten Bild eingefroren war, gebiert im nächsten
## Bild eine Lanze (nicht, wer von einer Lanze der Eisgeburt starb). Wer verschwindet, ohne zu
## sterben (ein fliehender Schatz-Goblin), steht in keiner Meldung und gebiert keine.
func note_deaths(deaths: Array[EnemyDeath]) -> void:
	for death in deaths:
		if _frozen_positions.has(death.enemy_id) and not _birth_kills.has(death.enemy_id):
			_pending_births.append(_frozen_positions[death.enemy_id])
		_birth_kills.erase(death.enemy_id)


## Die Wände und Ringe, die gerade stehen.
func get_walls() -> Array[IceWall]:
	return _walls


## Die Kristalle, die gerade liegen.
func get_crystals() -> Array[Crystal]:
	return _crystals


## Die Lanzen der Eisgeburt seit dem letzten Abholen; danach keine.
func take_births() -> Array[FireballFlight]:
	var births := _births
	_births = []
	return births


## Ein Bild (das gedeckelte Delta): Wände halten und takten, schmelzen (Bruchkante), Kristalle
## frieren ein, Kaskaden platzen, eingefroren Gestorbene gebären Lanzen. Gibt die Treffer zurück.
func advance(delta_ms: float, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	_elapsed_ms += delta_ms
	var hits: Array[AbilityHit] = []
	hits.append_array(_burst(enemies))
	for melted in _melting:
		hits.append_array(_melt(melted, enemies))
	_melting = []
	var standing: Array[IceWall] = []
	for wall in _walls:
		wall.remaining_ms -= delta_ms
		if wall.remaining_ms <= 0.0:
			hits.append_array(_melt(wall, enemies))
			continue
		hits.append_array(_hold_and_tick(wall, delta_ms, enemies))
		standing.append(wall)
	_walls = standing
	hits.append_array(_touch_crystals(delta_ms, enemies))
	_give_births(enemies)
	return hits


## Eine Wand hält jeden fest, der sie berührt (bis sie schmilzt), und trifft alle im Takt mit
## einem Nebentakt (kein Krit; legt den Zustand ihres Elements auf).
func _hold_and_tick(
	wall: IceWall, delta_ms: float, enemies: Array[TargetCandidate]
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	wall.held.clear()
	for enemy in enemies:
		if FrostLanceForms.touches_wall(
			wall.center, wall.direction, wall.mark.talents, enemy.position, enemy.radius
		):
			wall.held[enemy.id] = enemy.position
	wall.tick_left_ms -= delta_ms
	var is_tick := wall.tick_left_ms <= 0.0
	if is_tick:
		wall.tick_left_ms += wall.mark.talents.wall_tick_ms
	for enemy_id in wall.held:
		var hold := AbilityHit.create(enemy_id, 0.0)
		# Bis die Wand schmilzt: Die Horde lässt das Festhalten vor dem nächsten Treffer ablaufen,
		# auch mit einem langen Bild.
		hold.hold_ms = wall.remaining_ms
		hold.is_minor_tick = true
		hold.lifesteal_coefficient = 0.0
		hits.append(hold)
		if is_tick:
			var tick := AbilityHit.create(enemy_id, wall.tick_damage)
			tick.is_minor_tick = true
			tick.element = wall.element
			tick.chill_factor = wall.chill_factor
			tick.status_power_bonus = wall.status_power_bonus
			tick.lance = wall.mark
			tick.meter_source = DamageMeterSource.create(
				DamageMeterSource.OWNER_FROST_LANCE, DamageMeterSource.PART_ICE_WALL
			)
			hits.append(tick)
	return hits


## Eine Wand schmilzt; mit Bruchkante zersplittert jeder, den sie zuletzt festhielt, als wäre er
## eingefroren (Scherben im Umkreis der Lanze).
func _melt(wall: IceWall, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	var shards: Array[AbilityHit] = []
	if not wall.mark.talents.breaks_on_melt or not wall.mark.is_frost:
		return shards
	for enemy_id in wall.held:
		var origin := AbilityHit.create(enemy_id, wall.shatter_damage)
		origin.shatter_share = 1.0
		origin.shatter_radius_px = wall.mark.shatter_radius_px
		origin.source_ability_id = AbilityHit.SOURCE_FROST_LANCE
		origin.meter_source = DamageMeterSource.create(
			DamageMeterSource.OWNER_FROST_LANCE, DamageMeterSource.PART_SHATTER
		)
		origin.status_power_bonus = wall.status_power_bonus
		origin.lance = wall.mark
		shards.append_array(FrostShatter.shards_in_crowd(origin, wall.held[enemy_id], enemies))
	return shards


## Kristalle vergehen; der erste Gegner, der einen berührt, friert sofort ein (`freezes_now`).
## Eingefrorene und der Zersplitterte selbst lösen ihn nicht aus.
func _touch_crystals(delta_ms: float, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var lying: Array[Crystal] = []
	for crystal in _crystals:
		crystal.remaining_ms -= delta_ms
		if crystal.remaining_ms <= 0.0:
			continue
		var toucher := _find_toucher(crystal, enemies)
		if toucher.is_empty():
			lying.append(crystal)
			continue
		var freeze := AbilityHit.create(toucher, 0.0)
		freeze.freezes_now = true
		freeze.element = Element.Kind.FROST
		freeze.is_minor_tick = true
		freeze.lifesteal_coefficient = 0.0
		freeze.lance = crystal.mark
		hits.append(freeze)
	_crystals = lying
	return hits


func _find_toucher(crystal: Crystal, enemies: Array[TargetCandidate]) -> String:
	for enemy in enemies:
		if enemy.is_frozen or enemy.id == crystal.source_id:
			continue
		var reach := crystal.mark.talents.seed_radius_px + enemy.radius
		if crystal.position.distance_to(enemy.position) <= reach:
			return enemy.id
	return ""


## Frostkaskade: Jeder wartende kleine Frostkern legt allen anderen Gegnern in seinem Umkreis die
## Kälte ohne Schaden auf (sie zählen wieder als Frostkern).
func _burst(enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	var cold: Array[AbilityHit] = []
	for burst in _bursts:
		var radius := burst.mark.talents.cascade_radius_px
		note_flash(burst.position, radius)
		for target_id in Targeting.find_enemies_in_radius(burst.position, enemies, radius):
			if target_id == burst.source_id:
				continue
			var hit := cold_hit_of(
				target_id,
				burst.cold_amount,
				burst.mark,
				burst.chill_factor,
				burst.status_power_bonus
			)
			hit.is_core_cold = true
			cold.append(hit)
	_bursts = []
	return cold


## Eisgeburt: Aus jedem eingefroren Gestorbenen (`note_deaths`) fliegt eine Lanze zum nächsten
## Gegner (höchstens so viele je Sekunde); danach merkt es sich, wer jetzt eingefroren ist. Wer
## gerade eingefroren ist, behält seinen Ort, bis die Horde ihn als tot meldet.
func _give_births(enemies: Array[TargetCandidate]) -> void:
	var origins := _pending_births
	_pending_births = PackedVector2Array()
	if _stats == null or _stats.lance_talents.birth_damage_percent <= 0.0:
		return
	for origin in origins:
		_give_birth(origin, enemies)
	var frozen_now: Dictionary[String, Vector2] = {}
	for enemy in enemies:
		if enemy.is_frozen:
			frozen_now[enemy.id] = enemy.position
	_frozen_positions = frozen_now


func _give_birth(origin: Vector2, enemies: Array[TargetCandidate]) -> void:
	if _stats == null or _stats.lance_talents.birth_damage_percent <= 0.0:
		return
	var talents := _stats.lance_talents
	_birth_times_ms = _birth_times_ms.filter(
		func(time_ms: float) -> bool: return _elapsed_ms - time_ms < 1000.0
	)
	if _birth_times_ms.size() >= talents.birth_max_per_s:
		return
	var nearest := Targeting.find_nearest_target(origin, enemies, INF)
	if nearest == null:
		return
	_birth_times_ms.append(_elapsed_ms)
	var roll_stats := SpellCombatStats.create(
		_stats.damage_per_hit * talents.birth_damage_percent / 100.0,
		_stats.crit_chance,
		_stats.crit_damage,
		0.0
	)
	var flight := FireballFlight.launch(
		origin,
		(nearest.position - origin).angle(),
		_stats.projectile_speed_px,
		FireballDamage.roll_fireball_damage(roll_stats, _rng)
	)
	flight.pierce_hits_remaining = _config.pierce_count
	flight.talents = _stats.talents
	flight.element = _stats.element
	flight.status_power_bonus = _stats.status_power_bonus
	flight.max_range_px = _stats.range_px
	FrostLanceShots.mark(flight, _config, talents, null, FrostLanceMark.Cast.new(), self)
	flight.lance.is_birth = true
	_births.append(flight)
