class_name ArtworkOffense
extends RefCounted
## Die Kunstwerk-Effekte, die den Schaden der Spielfigur betreffen (PRD Crafting-Qualität 5.2):
## Krit-Glut (jeder kritische Treffer verkürzt laufende Abklingzeiten, höchstens alle
## `internal_cooldown_ms`), Schmelzpunkt (Stapel je Ziel erhöhen den Schaden) und Hitzestau (Zeit
## ohne Treffer gegen die Figur erhöht den Schaden, PRD Schmiede-Kunstwerke 3). Reine
## Entscheidung (Regel 5): Dungeon und Boss-Arena geben jeden Treffer durch `amplify` und wenden die
## gemeldete Verkürzung auf ihre Abklingzeiten an. Der Zustand gehört zu einem Lauf.

var _crit_ember: CritEmberEffectDef = null
var _melting_point: MeltingPointStacks = MeltingPointStacks.create(null)
var _has_melting_point: bool = false
var _heat: HeatBuildUp = HeatBuildUp.create(null)
var _crit_ember_wait_ms: float = 0.0
var _pending_reduction_ms: float = 0.0


static func create(effect_set: ArtworkEffectSet) -> ArtworkOffense:
	var offense := ArtworkOffense.new()
	for effect in effect_set.get_effects():
		if effect is CritEmberEffectDef:
			offense._crit_ember = effect
		elif effect is MeltingPointEffectDef:
			offense._melting_point = MeltingPointStacks.create(effect)
			offense._has_melting_point = true
		elif effect is HeatBuildUpEffectDef:
			offense._heat = HeatBuildUp.create(effect)
	return offense


## Verändert einer der Effekte den Schaden?
func has_any() -> bool:
	return _crit_ember != null or _has_melting_point or _heat.is_active()


func get_melting_stacks(target_id: String) -> int:
	return _melting_point.get_stacks(target_id)


## Lässt Zeit vergehen (Verfall der Stapel, interner Cooldown von Krit-Glut).
func tick(delta_ms: float) -> void:
	_crit_ember_wait_ms = maxf(0.0, _crit_ember_wait_ms - delta_ms)
	_melting_point.advance(delta_ms)
	_heat.tick(delta_ms)


## Die Figur hat Schaden genommen: Hitzestau fällt auf 0.
func on_player_damaged() -> void:
	_heat.reset()


## Wie voll der Hitzestau ist (0 bis 1; 0 ohne den Effekt), für das Glühen der Figur.
func get_heat_fraction() -> float:
	return _heat.get_fraction()


## Ein Treffer der Spielfigur auf dieses Ziel: gibt den Schaden nach Schmelzpunkt zurück (und zählt
## den Treffer als Stapel). Mit `is_crit` meldet `consume_cooldown_reduction_ms` danach die
## Verkürzung.
func amplify(target_id: String, amount: float, is_crit: bool) -> float:
	var amplified := amount * _melting_point.get_factor(target_id) * _heat.get_damage_factor()
	_melting_point.register_hit(target_id)
	if is_crit and _crit_ember != null and _crit_ember_wait_ms <= 0.0:
		_crit_ember_wait_ms = float(_crit_ember.internal_cooldown_ms)
		_pending_reduction_ms += float(_crit_ember.cooldown_reduction_ms)
	return amplified


## Die Verkürzung der Abklingzeiten, die sich seit dem letzten Abholen ergeben hat (Millisekunden);
## setzt sie zurück. Der Aufrufer wendet sie auf alle Fähigkeiten an.
func consume_cooldown_reduction_ms() -> float:
	var reduction_ms := _pending_reduction_ms
	_pending_reduction_ms = 0.0
	return reduction_ms
