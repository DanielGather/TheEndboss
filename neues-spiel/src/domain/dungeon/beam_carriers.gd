class_name BeamCarriers
extends RefCounted
## Die Träger der Entwicklungen des Glutstrahls (PRD Karten, Builds und Entwicklungen 9.4, Etappe
## B2): Gluttürme brennen eigene Strahlen (ein eigener, gebundener `EmberBeamStartSpell` je Turm,
## mit eigener Hitze und voller Gestalt; Turmkette: Linien zwischen den Türmen), Hitzestöße schalten
## den eigenen Strahl im Takt an und aus, Glutsäulen brechen unter dem Ziel aus dem Boden. Träger
## zählen nicht als eigener Wurf (kein Aderlass, keine Auslöser je Wurf). Zustand eines Laufs.


## Ein Glutturm: wo er steht, wie lange er noch brennt, sein Strahl.
class Tower:
	var position: Vector2
	var left_ms: float
	var beam: EmberBeamStartSpell


## Eine Glutsäule: wo sie ist, wie lange noch, an wem sie hängt.
class Pillar:
	var position: Vector2
	var left_ms: float
	var target_id: String = ""
	var since_tick_ms: float = 0.0


## Was der eigene Strahl in diesem Bild tun soll (Hitzestöße).
enum Burst { BURNING, STARTS_HOT, PAUSED, PAUSED_KEEPING_HEAT }

var _towers: Array[Tower] = []
var _tower_wait_ms: float = 0.0
var _line_since_ms: float = 0.0
var _pillars: Array[Pillar] = []
var _pillar_wait_ms: float = 0.0
var _burst_ms: float = 0.0
var _was_paused: bool = false


## Hitzestöße: ob der eigene Strahl in diesem Bild brennt. Ein Stoß beginnt mit voller Hitze; in
## der Pause geht er aus (Dauerglut: die Hitze bleibt). Ohne Hitzestöße brennt er immer.
func advance_burst(delta_ms: float, evolution: SpellEvolutionEffect) -> Burst:
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.HEAT_BURSTS:
		_burst_ms = 0.0
		_was_paused = false
		return Burst.BURNING
	var cycle_ms := evolution.window_ms + evolution.interval_ms
	_burst_ms = fmod(_burst_ms + delta_ms, cycle_ms)
	if _burst_ms >= evolution.window_ms:
		_was_paused = true
		return Burst.PAUSED_KEEPING_HEAT if evolution.keeps_heat else Burst.PAUSED
	if _was_paused:
		_was_paused = false
		return Burst.STARTS_HOT
	return Burst.BURNING


## Ein Bild der Türme und Säulen von der Figur `player_position` aus: neue Türme im Takt an der
## Figur, neue Säulen unter `main_target` (dem Ziel des eigenen Strahls, `Vector2.INF` = keins).
## Gibt alle Treffer zurück, dem Glutstrahl zugeordnet.
func advance(
	delta_ms: float,
	player_position: Vector2,
	main_target: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	config: EmberBeamConfig,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var evolution := stats.spell_evolution
	var hits: Array[AbilityHit] = []
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.GLOW_TOWER:
		_towers.clear()
	else:
		hits.append_array(_burn_towers(delta_ms, player_position, enemies, stats, config, rng))
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.GLOW_PILLAR:
		_pillars.clear()
	else:
		hits.append_array(_burn_pillars(delta_ms, main_target, enemies, stats, rng))
	return hits


## Die Türme gerade (für die Anzeige ihrer Strahlen).
func get_towers() -> Array[Tower]:
	return _towers


## Türme und Säulen zum Zeigen.
func get_markers() -> Array[CarrierMarker]:
	var markers: Array[CarrierMarker] = []
	for tower in _towers:
		markers.append(CarrierMarker.create(tower.position, CarrierMarker.Kind.BEAM_TOWER))
	for pillar in _pillars:
		markers.append(CarrierMarker.create(pillar.position, CarrierMarker.Kind.BEAM_COLUMN))
	return markers


## Die Säulen gerade (zum Prüfen).
func get_pillars() -> Array[Pillar]:
	return _pillars


func _burn_towers(
	delta_ms: float,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	config: EmberBeamConfig,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var evolution := stats.spell_evolution
	_tower_wait_ms -= delta_ms
	if _tower_wait_ms <= 0.0:
		_tower_wait_ms = evolution.interval_ms
		var tower := Tower.new()
		tower.position = player_position
		tower.left_ms = evolution.window_ms
		tower.beam = EmberBeamStartSpell.create(config, 0)
		_towers.append(tower)
		while _towers.size() > evolution.count:
			_towers.remove_at(0)
	var hits: Array[AbilityHit] = []
	var tower_stats := stats.with_damage_factor(evolution.get_damage_factor())
	var burning: Array[Tower] = []
	for tower in _towers:
		tower.left_ms -= delta_ms
		if tower.left_ms <= 0.0:
			continue
		burning.append(tower)
		hits.append_array(tower.beam.channel(delta_ms, tower.position, enemies, tower_stats, rng))
		tower.beam.take_started_casts()
	_towers = burning
	hits.append_array(_burn_lines(delta_ms, enemies, stats, rng))
	return hits


## Turmkette: Die Linien zwischen den Türmen treffen jeden darauf im Takt des Strahls mit dem
## Anteil `inside_damage_percent`.
func _burn_lines(
	delta_ms: float,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var evolution := stats.spell_evolution
	var hits: Array[AbilityHit] = []
	if evolution.inside_damage_percent <= 0.0 or _towers.size() < 2:
		_line_since_ms = 0.0
		return hits
	_line_since_ms += delta_ms
	if _line_since_ms < stats.cooldown_ms:
		return hits
	_line_since_ms -= stats.cooldown_ms
	var damage := stats.damage_per_hit * evolution.inside_damage_percent / 100.0
	for index in _towers.size() - 1:
		for enemy in EmberBeamForms.find_on_line(
			_towers[index].position,
			_towers[index + 1].position,
			enemies,
			evolution.radius_px,
			"",
			enemies.size()
		):
			hits.append(_roll(enemy.id, damage, stats, rng))
	return _attribute(hits, stats, DamageMeterSource.PART_SIDE_BEAM)


func _burn_pillars(
	delta_ms: float,
	main_target: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var evolution := stats.spell_evolution
	_pillar_wait_ms -= delta_ms
	if _pillar_wait_ms <= 0.0 and main_target != Vector2.INF:
		_pillar_wait_ms = evolution.interval_ms
		_raise_pillars(main_target, enemies, evolution)
	var hits: Array[AbilityHit] = []
	var damage := stats.damage_per_hit * evolution.get_damage_factor()
	var standing: Array[Pillar] = []
	for pillar in _pillars:
		pillar.left_ms -= delta_ms
		if pillar.left_ms <= 0.0:
			continue
		standing.append(pillar)
		_follow(pillar, enemies, evolution, delta_ms)
		pillar.since_tick_ms += delta_ms
		while pillar.since_tick_ms >= stats.cooldown_ms:
			pillar.since_tick_ms -= stats.cooldown_ms
			for enemy in EmberBeamForms.find_in_radius(
				pillar.position, enemies, evolution.radius_px
			):
				hits.append(_roll(enemy.id, damage, stats, rng))
	_pillars = standing
	return _attribute(hits, stats, DamageMeterSource.PART_DIRECT)


## Neue Säulen: die erste unter dem Ziel, weitere (Säulenfeld) unter den nächsten anderen Gegnern.
func _raise_pillars(
	main_target: Vector2, enemies: Array[TargetCandidate], evolution: SpellEvolutionEffect
) -> void:
	var taken: Array[TargetCandidate] = []
	var aim := Targeting.find_nearest_target(main_target, enemies, INF)
	while aim != null and _pillars.size() < evolution.count:
		var pillar := Pillar.new()
		pillar.position = aim.position
		pillar.left_ms = evolution.window_ms
		pillar.target_id = aim.id
		_pillars.append(pillar)
		taken.append(aim)
		var others := enemies.filter(
			func(enemy: TargetCandidate) -> bool: return not taken.has(enemy)
		)
		aim = Targeting.find_nearest_target(main_target, others, INF)


## Eine Säule folgt ihrem Gegner; ist er tot, wandert sie mit `speed_px` zum nächsten.
func _follow(
	pillar: Pillar,
	enemies: Array[TargetCandidate],
	evolution: SpellEvolutionEffect,
	delta_ms: float
) -> void:
	var goal: TargetCandidate = null
	for enemy in enemies:
		if enemy.id == pillar.target_id:
			goal = enemy
	if goal == null:
		goal = Targeting.find_nearest_target(pillar.position, enemies, INF)
		if goal == null:
			return
		pillar.target_id = goal.id
	pillar.position = pillar.position.move_toward(
		goal.position, evolution.speed_px * delta_ms / 1000.0
	)


static func _roll(
	enemy_id: String, damage: float, stats: EffectiveAbilityStats, rng: RandomNumberGenerator
) -> AbilityHit:
	var is_crit := rng.randf() < stats.crit_chance
	var hit := AbilityHit.create(
		enemy_id, damage * (stats.crit_damage if is_crit else 1.0), is_crit
	)
	hit.is_minor_tick = true
	return hit


static func _attribute(
	hits: Array[AbilityHit], stats: EffectiveAbilityStats, part_id: StringName
) -> Array[AbilityHit]:
	for hit in hits:
		hit.element = stats.element
		hit.status_power_bonus = stats.status_power_bonus
		hit.corruption = stats.corruption_shape
	AbilityHit.claim_meter_all(
		hits, DamageMeterSource.create(AbilityHit.SOURCE_EMBER_BEAM, part_id)
	)
	return AbilityHit.attribute_all(hits, AbilityHit.SOURCE_EMBER_BEAM)
