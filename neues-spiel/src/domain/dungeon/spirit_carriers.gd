class_name SpiritCarriers
extends RefCounted
## Die Träger der Entwicklungen der Glutgeister (PRD Karten, Builds und Entwicklungen 9.4, Etappe
## B2): Geisterhorte rufen eigene Geister, Seelenbindungen hängen je einen Geist an die Gegner mit
## dem meisten Leben. Beide sind eigene, gebundene Glutgeister (`EmberSpiritsStartSpell` mit fester
## Zahl Geister) mit der vollen Gestalt (Schwarm, Koloss, Irrlichter, Seelenrufer, Seelenernte), mit
## dem Anteil der Entwicklung; sie zählen nicht als eigener Wurf (kein Aderlass, keine Auslöser je
## Wurf, keine Heilung). Der Ansturm ändert die eigenen Stöße und steht im
## `EmberSpiritsStartSpell`. Zustand eines Laufs.


## Ein Geisterhort: wo er steht, wie viele Geister er schon rief, Wartezeit bis zum nächsten, seine
## Geister.
class Hort:
	var position: Vector2
	var spirits: int = 0
	var wait_ms: float = 0.0
	var spell: EmberSpiritsStartSpell


## Eine Seelenbindung: an wen, wo der zuletzt stand, ihr Geist.
class Bond:
	var target_id: String
	var position: Vector2
	var spell: EmberSpiritsStartSpell


var _horts: Array[Hort] = []
var _bonds: Array[Bond] = []


## Ein Bild der Horte und Bindungen um die Figur `player_position`. Gibt die Treffer zurück, den
## Glutgeistern zugeordnet.
func advance(
	delta_ms: float,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	config: EmberSpiritsConfig,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var evolution := stats.spell_evolution
	var carrier := evolution.carrier if evolution != null else -1
	var hits: Array[AbilityHit] = []
	if carrier == SpellEvolutionEffect.Carrier.SPIRIT_HORT:
		hits.append_array(_lead_horts(delta_ms, player_position, enemies, stats, config, rng))
	else:
		_horts.clear()
	if carrier == SpellEvolutionEffect.Carrier.SOUL_BOND:
		hits.append_array(_lead_bonds(delta_ms, player_position, enemies, stats, config, rng))
	else:
		_bonds.clear()
	return hits


func get_horts() -> Array[Hort]:
	return _horts


func get_bonds() -> Array[Bond]:
	return _bonds


func get_bond_ids() -> Array[String]:
	var ids: Array[String] = []
	for bond in _bonds:
		ids.append(bond.target_id)
	return ids


## Die Horte zum Zeigen.
func get_markers() -> Array[CarrierMarker]:
	var markers: Array[CarrierMarker] = []
	for hort in _horts:
		markers.append(CarrierMarker.create(hort.position, CarrierMarker.Kind.SPIRIT_HORT))
	return markers


## Ein neuer Hort entsteht an der Figur, wenn sie weiter als `radius_px` von allen Horten steht
## (der älteste weicht, sind es schon `count`); jeder Hort ruft alle `interval_ms` einen Geist,
## höchstens `max_spirits`, die vom Hort aus mit `damage_percent` angreifen.
func _lead_horts(
	delta_ms: float,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	config: EmberSpiritsConfig,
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
		hort.spell = EmberSpiritsStartSpell.create(config, 0)
		_horts.append(hort)
		while _horts.size() > evolution.count:
			_horts.remove_at(0)
	var hort_stats := stats.with_damage_factor(evolution.get_damage_factor())
	var hits: Array[AbilityHit] = []
	for hort in _horts:
		hort.wait_ms -= delta_ms
		if hort.wait_ms <= 0.0 and hort.spirits < evolution.max_spirits:
			hort.spirits += 1
			hort.wait_ms = evolution.interval_ms
		if hort.spirits == 0:
			continue
		hort.spell.spirit_count_override = hort.spirits
		hits.append_array(_lead(hort.spell, delta_ms, hort.position, enemies, hort_stats, rng))
	return hits


## Seelenbindung: `count` Bindungen an die Gegner in Reichweite mit dem meisten Leben; stirbt einer
## oder läuft er weg, springt die Bindung. Jeder gebundene Geist greift von seinem Gegner aus mit
## `rate_factor` mal dem Takt und `damage_percent` an (sein Gegner ist ihm stets der nächste).
func _lead_bonds(
	delta_ms: float,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	config: EmberSpiritsConfig,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var evolution := stats.spell_evolution
	var in_range := EmberBeamForms.find_in_radius(player_position, enemies, stats.range_px)
	var by_id: Dictionary[String, TargetCandidate] = {}
	for enemy in in_range:
		by_id[enemy.id] = enemy
	_bonds = _bonds.filter(func(bond: Bond) -> bool: return by_id.has(bond.target_id))
	in_range.sort_custom(func(a: TargetCandidate, b: TargetCandidate) -> bool: return a.hp > b.hp)
	for enemy in in_range:
		if _bonds.size() >= evolution.count:
			break
		if get_bond_ids().has(enemy.id):
			continue
		var bond := Bond.new()
		bond.target_id = enemy.id
		bond.spell = EmberSpiritsStartSpell.create(config, 0)
		bond.spell.spirit_count_override = 1
		_bonds.append(bond)
	var bond_stats := stats.with_damage_factor(evolution.get_damage_factor()).with_cooldown_factor(
		1.0 / evolution.rate_factor
	)
	var hits: Array[AbilityHit] = []
	for bond in _bonds:
		bond.position = by_id[bond.target_id].position
		hits.append_array(_lead(bond.spell, delta_ms, bond.position, enemies, bond_stats, rng))
	return hits


## Ein Bild eigener Geister: Würfe und Heilung verfallen (sie zählen nicht als eigener Wurf).
static func _lead(
	spell: EmberSpiritsStartSpell,
	delta_ms: float,
	at: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var hits := spell.lead(delta_ms, at, enemies, stats, rng)
	spell.take_started_casts()
	spell.take_heal_percent()
	return hits
