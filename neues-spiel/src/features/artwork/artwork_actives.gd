class_name ArtworkActives
extends Node2D
## Die Kunstwerke der Schmiede mit eigener Wirkung im Kampf (PRD Schmiede-Kunstwerke 3): Glutorbit
## und Rachefeuer treffen Gegner, Hitzestau lässt die Figur glühen (den Schaden rechnet
## `ArtworkOffense`). Ein Baustein für Dungeon und Boss-Kampf, damit beide nur wenige Zeilen
## dazubekommen: Die Szene ruft jedes Bild `advance` und wendet die gelieferten Treffer an, und
## meldet mit `on_player_damaged`, dass die Figur Schaden genommen hat. Gezeichnet wird in
## Welt-Koordinaten (der Knoten sitzt im Ursprung der Welt). Zustand eines Laufs.

var _offense: ArtworkOffense = ArtworkOffense.new()
var _heat_def: HeatBuildUpEffectDef = null
var _orbit_def: EmberOrbitEffectDef = null
var _orbit: EmberOrbit = null
var _ring_def: RetaliationRingEffectDef = null
var _ring: RetaliationRing = null
var _player_position: Vector2 = Vector2.ZERO
var _target_positions: Dictionary[String, Vector2] = {}


## Der Baustein für die Effekte dieses Sets. `offense` ist die Schadens-Rechnung des Laufs (sie
## hält den Hitzestau).
static func create(effect_set: ArtworkEffectSet, offense: ArtworkOffense) -> ArtworkActives:
	var actives := ArtworkActives.new()
	actives.name = "ArtworkActives"
	actives._offense = offense
	for effect in effect_set.get_effects():
		if effect is HeatBuildUpEffectDef:
			actives._heat_def = effect
		elif effect is EmberOrbitEffectDef:
			actives._orbit_def = effect
			actives._orbit = EmberOrbit.create(effect)
		elif effect is RetaliationRingEffectDef:
			actives._ring_def = effect
			actives._ring = RetaliationRing.create(effect)
	return actives


## Die Ziele des Boss-Kampfs als Kandidaten (die ID als Text).
static func to_candidates(targets: Array[CombatTarget]) -> Array[TargetCandidate]:
	var candidates: Array[TargetCandidate] = []
	for target in targets:
		candidates.append(
			TargetCandidate.create(
				str(target.target_id), target.hitbox.center, target.hitbox.radius
			)
		)
	return candidates


## Ein Bild: Steine und Ring bewegen sich und treffen Gegner. `hit_damage` ist der Treffer-Schaden
## des Feuerballs (Regel 9). Gibt die Treffer dieses Bildes zurück.
func advance(
	delta_ms: float, player_position: Vector2, targets: Array[TargetCandidate], hit_damage: float
) -> Array[AbilityHit]:
	_player_position = player_position
	_target_positions.clear()
	for target in targets:
		_target_positions[target.id] = target.position
	var hits: Array[AbilityHit] = []
	if _orbit != null:
		var orbit_ids := _orbit.advance(delta_ms, player_position, targets)
		hits.append_array(
			_build_hits(
				orbit_ids, hit_damage, _orbit_def.damage_percent, _orbit_def.lifesteal_coefficient
			)
		)
	if _ring != null:
		var ring_ids := _ring.advance(delta_ms, targets)
		hits.append_array(
			_build_hits(
				ring_ids, hit_damage, _ring_def.damage_percent, _ring_def.lifesteal_coefficient
			)
		)
	queue_redraw()
	return hits


## Die Figur hat Schaden genommen: Hitzestau fällt auf 0, Rachefeuer startet einen Ring.
func on_player_damaged() -> void:
	_offense.on_player_damaged()
	if _ring != null:
		_ring.trigger(_player_position)


## Wo dieses Ziel im letzten Bild stand (für die Schadenszahl).
func get_target_position(target_id: String) -> Vector2:
	return _target_positions.get(target_id, _player_position)


## Hat das Set einen der Effekte dieses Bausteins?
func has_any() -> bool:
	return _heat_def != null or _orbit != null or _ring != null


func _build_hits(
	target_ids: Array[String], hit_damage: float, damage_percent: float, lifesteal: float
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for target_id in target_ids:
		var hit := AbilityHit.create(target_id, hit_damage * damage_percent / 100.0)
		hit.lifesteal_coefficient = lifesteal
		hits.append(hit)
	return hits


func _draw() -> void:
	if _heat_def != null:
		var glow := _heat_def.glow_color
		glow.a *= _offense.get_heat_fraction()
		if glow.a > 0.0:
			draw_circle(_player_position, _heat_def.glow_radius, glow)
	if _orbit != null:
		for stone in _orbit.get_stone_positions(_player_position):
			draw_circle(stone, _orbit_def.stone_radius, _orbit_def.stone_color)
	if _ring != null and _ring.is_active():
		draw_arc(
			_ring.get_center(),
			_ring.get_radius(),
			0.0,
			TAU,
			64,
			_ring_def.ring_color,
			_ring_def.ring_width_px
		)
