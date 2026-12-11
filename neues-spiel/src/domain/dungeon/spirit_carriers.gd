class_name SpiritCarriers
extends RefCounted
## Die Träger der Entwicklungen der Glutgeister (PRD Karten, Builds und Entwicklungen 9.4, Etappe
## B2): Geisterhorte rufen eigene Geister, die im Takt der Geister die nächsten Gegner am Hort
## stoßen; Seelenbindungen hängen sich an die Gegner mit dem meisten Leben und stoßen sie doppelt
## so oft. (Der Ansturm ändert die eigenen Stöße und steht im `EmberSpiritsStartSpell`.) Träger
## zählen nicht als eigener Wurf. Zustand eines Laufs.


## Ein Geisterhort: wo er steht, wie viele Geister er schon rief, Wartezeit bis zum nächsten.
class Hort:
	var position: Vector2
	var spirits: int = 0
	var wait_ms: float = 0.0


var _horts: Array[Hort] = []
var _hort_since_ms: float = 0.0
## Seelenbindung: die gebundenen Gegner und die Zeit seit dem letzten Stoß.
var _bond_ids: Array[String] = []
var _bond_since_ms: float = 0.0


## Ein Bild der Horte und Bindungen um die Figur `player_position`. Gibt die Treffer zurück, den
## Glutgeistern zugeordnet.
func advance(
	delta_ms: float,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var evolution := stats.spell_evolution
	var carrier := evolution.carrier if evolution != null else -1
	var hits: Array[AbilityHit] = []
	if carrier == SpellEvolutionEffect.Carrier.SPIRIT_HORT:
		hits.append_array(_lead_horts(delta_ms, player_position, enemies, stats, rng))
	else:
		_horts.clear()
	if carrier == SpellEvolutionEffect.Carrier.SOUL_BOND:
		hits.append_array(_strike_bonds(delta_ms, player_position, enemies, stats, rng))
	else:
		_bond_ids.clear()
	return _attribute(hits, stats)


func get_horts() -> Array[Hort]:
	return _horts


func get_bond_ids() -> Array[String]:
	return _bond_ids


## Die Horte zum Zeigen (die Größe wächst mit ihren Geistern).
func get_markers() -> Array[CarrierMarker]:
	var markers: Array[CarrierMarker] = []
	for hort in _horts:
		markers.append(
			CarrierMarker.create(
				hort.position, CarrierMarker.Kind.SPIRIT_HORT, 1.0 + hort.spirits * 0.2
			)
		)
	return markers


## Ein neuer Hort entsteht an der Figur, wenn sie weiter als `radius_px` von allen Horten steht
## (der älteste weicht, sind es schon `count`); jeder Hort ruft alle `interval_ms` einen Geist,
## höchstens `max_spirits`. Im Takt der Geister stößt jeder Geist eines Horts einen der nächsten
## Gegner in Reichweite des Horts mit `damage_percent`.
func _lead_horts(
	delta_ms: float,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var evolution := stats.spell_evolution
	var is_near := false
	for hort in _horts:
		is_near = is_near or hort.position.distance_to(player_position) <= evolution.radius_px
	if not is_near:
		var hort := Hort.new()
		hort.position = player_position
		hort.wait_ms = evolution.interval_ms
		_horts.append(hort)
		while _horts.size() > evolution.count:
			_horts.remove_at(0)
	for hort in _horts:
		hort.wait_ms -= delta_ms
		if hort.wait_ms <= 0.0 and hort.spirits < evolution.max_spirits:
			hort.spirits += 1
			hort.wait_ms = evolution.interval_ms
	var hits: Array[AbilityHit] = []
	_hort_since_ms += delta_ms
	if _hort_since_ms < stats.cooldown_ms:
		return hits
	_hort_since_ms -= stats.cooldown_ms
	var damage := stats.damage_per_hit * evolution.get_damage_factor()
	for hort in _horts:
		var near := _nearest(hort.position, enemies, stats.range_px)
		if near.is_empty():
			continue
		for spirit in hort.spirits:
			hits.append(_roll(near[spirit % near.size()].id, damage, stats, rng))
	return hits


## Seelenbindung: `count` Bindungen an die Gegner in Reichweite mit dem meisten Leben; stirbt einer
## oder läuft er weg, springt die Bindung. Jede Bindung stößt im halben Takt der Geister mit
## `damage_percent`.
func _strike_bonds(
	delta_ms: float,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var evolution := stats.spell_evolution
	var in_range := _nearest(player_position, enemies, stats.range_px)
	var ids: Array[String] = []
	for enemy in in_range:
		ids.append(enemy.id)
	_bond_ids = _bond_ids.filter(func(bond_id: String) -> bool: return ids.has(bond_id))
	in_range.sort_custom(func(a: TargetCandidate, b: TargetCandidate) -> bool: return a.hp > b.hp)
	for enemy in in_range:
		if _bond_ids.size() >= evolution.count:
			break
		if not _bond_ids.has(enemy.id):
			_bond_ids.append(enemy.id)
	var hits: Array[AbilityHit] = []
	var interval := stats.cooldown_ms / 2.0
	_bond_since_ms += delta_ms
	if _bond_since_ms < interval:
		return hits
	_bond_since_ms -= interval
	var damage := stats.damage_per_hit * evolution.get_damage_factor()
	for bond_id in _bond_ids:
		hits.append(_roll(bond_id, damage, stats, rng))
	return hits


## Die Gegner in `range_px` um `center`, der nächste zuerst.
static func _nearest(
	center: Vector2, enemies: Array[TargetCandidate], range_px: float
) -> Array[TargetCandidate]:
	var near := EmberBeamForms.find_in_radius(center, enemies, range_px)
	near.sort_custom(
		func(a: TargetCandidate, b: TargetCandidate) -> bool:
			return center.distance_squared_to(a.position) < center.distance_squared_to(b.position)
	)
	return near


static func _roll(
	enemy_id: String, damage: float, stats: EffectiveAbilityStats, rng: RandomNumberGenerator
) -> AbilityHit:
	var is_crit := rng.randf() < stats.crit_chance
	return AbilityHit.create(enemy_id, damage * (stats.crit_damage if is_crit else 1.0), is_crit)


static func _attribute(hits: Array[AbilityHit], stats: EffectiveAbilityStats) -> Array[AbilityHit]:
	for hit in hits:
		hit.element = stats.element
		hit.status_power_bonus = stats.status_power_bonus
		hit.corruption = stats.corruption_shape
	AbilityHit.claim_meter_all(
		hits,
		DamageMeterSource.create(AbilityHit.SOURCE_EMBER_SPIRITS, DamageMeterSource.PART_DIRECT)
	)
	return AbilityHit.attribute_all(hits, AbilityHit.SOURCE_EMBER_SPIRITS)
