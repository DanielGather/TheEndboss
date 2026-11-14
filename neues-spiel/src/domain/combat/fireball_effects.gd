class_name FireballEffects
extends RefCounted
## Die Kunstwerk-Effekte, die den Feuerball verändern (PRD Crafting-Qualität 5.2 und 5.3):
## Zwillingsfeuer (jeder n-te Schuss feuert einen zweiten Feuerball, leicht versetzt) und Glutkern
## (jeder n-te Feuerball ist größer und explodiert beim Einschlag). Eine reine Entscheidung
## (Regel 5): Der Schuss-Zähler ist der einzige Zustand und gehört zu einem Lauf (Dungeon oder
## Boss-Kampf); Szenen führen aus, was `plan_next_shot` entscheidet, und markieren die Feuerbälle
## (`mark_twin`, `mark_ember_core`). Alle Zahlen stehen in den Effekt-Configs.

var _twin: TwinFireEffectDef = null
var _ember_core: EmberCoreEffectDef = null
var _shot_count: int = 0


## Die Feuerball-Effekte dieses Sets; ohne einen von beiden bleibt der Teil leer.
static func create(effect_set: ArtworkEffectSet) -> FireballEffects:
	var effects := FireballEffects.new()
	for effect in effect_set.get_effects():
		if effect is TwinFireEffectDef:
			effects._twin = effect
		elif effect is EmberCoreEffectDef:
			effects._ember_core = effect
	return effects


## Verändert einer der Effekte den Feuerball?
func has_any() -> bool:
	return _twin != null or _ember_core != null


## Zählt den nächsten Schuss und sagt, was er auslöst. Zwillingsfeuer: der 3., 6., 9. ...;
## Glutkern: der 10., 20. ...
func plan_next_shot() -> FireballShotPlan:
	_shot_count += 1
	var is_twin_shot := _twin != null and _shot_count % _twin.every_nth_shot == 0
	var is_ember_shot := _ember_core != null and _shot_count % _ember_core.every_nth_shot == 0
	return FireballShotPlan.create(is_twin_shot, is_ember_shot)


## Um wie viel der zweite Feuerball versetzt fliegt (Bogenmaß). 0 ohne Zwillingsfeuer.
func get_twin_angle_offset_rad() -> float:
	return deg_to_rad(_twin.angle_offset_deg) if _twin != null else 0.0


## Wie lange der zweite Feuerball nach dem ersten wartet (Millisekunden). 0 ohne Zwillingsfeuer.
func get_twin_delay_ms() -> float:
	return float(_twin.delay_ms) if _twin != null else 0.0


## Macht diesen Feuerball zum zweiten des Zwillingsfeuers (Lebensraub nach Config).
func mark_twin(flight: FireballFlight) -> void:
	flight.is_twin = true
	flight.lifesteal_coefficient = _twin.lifesteal_coefficient


## Macht diesen Feuerball zum Glutkern: Er explodiert beim Einschlag und wird größer (mal seiner
## Größe, die ein Talent schon verändert haben kann). Hat er schon eine größere Explosion (Upgrade
## "Explosionsradius"), bleibt die größere.
func mark_ember_core(flight: FireballFlight) -> void:
	flight.is_ember_core = true
	flight.visual_scale *= _ember_core.visual_scale
	flight.visual_brightness = _ember_core.visual_brightness
	if _ember_core.radius > flight.explosion_radius:
		flight.explosion_radius = _ember_core.radius
	if flight.explosion_radius > 0.0:
		flight.explosion_damage_multiplier = maxf(
			flight.explosion_damage_multiplier, _ember_core.damage_factor
		)
	flight.explosion_lifesteal_coefficient = _ember_core.lifesteal_coefficient
