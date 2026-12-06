class_name ArtworkOffense
extends RefCounted
## Die Kunstwerk-Effekte, die den Schaden der Spielfigur betreffen (PRD Crafting-Qualität 5.2):
## Krit-Glut (jeder kritische Treffer verkürzt laufende Abklingzeiten, höchstens alle
## `internal_cooldown_ms`), Schmelzpunkt (Stapel je Ziel erhöhen den Schaden) und Hitzestau (Zeit
## ohne Treffer gegen die Figur erhöht den Schaden, PRD Schmiede-Kunstwerke 3) und Letzter Funke
## (unter einer Lebensschwelle sind alle Treffer kritisch und die Gegner langsamer, Runde 3). Reine
## Entscheidung (Regel 5): Dungeon und Boss-Arena geben jeden Treffer durch `force_crit` und
## `amplify`, wenden die gemeldete Verkürzung auf ihre Abklingzeiten an und lassen Gegner mit
## `get_world_time_scale` laufen. Der Zustand gehört zu einem Lauf.

var _crit_ember: CritEmberEffectDef = null
var _melting_point: MeltingPointStacks = MeltingPointStacks.create(null)
var _has_melting_point: bool = false
var _heat: HeatBuildUp = HeatBuildUp.create(null)
## `null` ohne Letzten Funken.
var _last_spark: LastSpark = null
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
		elif effect is LastSparkEffectDef:
			offense._last_spark = LastSpark.create(effect)
	return offense


## Verändert einer der Effekte den Schaden?
func has_any() -> bool:
	return _crit_ember != null or _has_melting_point or _heat.is_active() or _last_spark != null


func get_melting_stacks(target_id: String) -> int:
	return _melting_point.get_stacks(target_id)


## Lässt Zeit vergehen (Verfall der Stapel, interner Cooldown von Krit-Glut, Dauer und Wartezeit
## des Letzten Funken), in echter Zeit.
func tick(delta_ms: float) -> void:
	_crit_ember_wait_ms = maxf(0.0, _crit_ember_wait_ms - delta_ms)
	_melting_point.advance(delta_ms)
	_heat.tick(delta_ms)
	if _last_spark != null:
		_last_spark.tick(delta_ms)


## Die Figur hat Schaden genommen und steht bei `hp_fraction` ihres Lebens: Hitzestau fällt auf 0,
## unter der Schwelle startet der Letzte Funke. Gibt zurück, ob er gestartet ist.
func on_player_damaged(hp_fraction: float) -> bool:
	_heat.reset()
	return _last_spark != null and _last_spark.on_player_damaged(hp_fraction)


## Letzter Funke: Solange er läuft, wird ein Treffer ohne Krit zum Krit, mit dem Krit-Schaden der
## Endwerte (`crit_damage`, Regel 9). Sonst bleibt der Treffer, wie er ist.
func force_crit(roll: DamageRoll, crit_damage: float) -> DamageRoll:
	if roll.is_crit or _last_spark == null or not _last_spark.is_active():
		return roll
	var forced := DamageRoll.create(roll.damage * crit_damage, true)
	forced.is_minor_tick = roll.is_minor_tick
	forced.chill_fill = roll.chill_fill
	forced.meter_source = roll.meter_source
	return forced


## Das Tempo der Gegner und ihrer Geschosse (1 = normal; im Letzten Funken langsamer).
func get_world_time_scale() -> float:
	return _last_spark.get_world_time_scale() if _last_spark != null else 1.0


## Wie viel Zeit der Letzte Funke noch hat (1 beim Auslösen, 0 ohne ihn), für das Glühen.
func get_last_spark_fraction() -> float:
	return _last_spark.get_remaining_fraction() if _last_spark != null else 0.0


## Wie voll der Hitzestau ist (0 bis 1; 0 ohne den Effekt), für das Glühen der Figur.
func get_heat_fraction() -> float:
	return _heat.get_fraction()


## Ein Treffer der Spielfigur auf dieses Ziel: gibt den Schaden nach Schmelzpunkt zurück (und zählt
## den Treffer als Stapel). Mit `is_crit` meldet `consume_cooldown_reduction_ms` danach die
## Verkürzung. `counts_as_hit` false (ein Takt des Glutstrahls, der nicht zählt): nur der Schaden,
## kein Stapel und keine Verkürzung.
func amplify(target_id: String, amount: float, is_crit: bool, counts_as_hit: bool = true) -> float:
	var amplified := amount * _melting_point.get_factor(target_id) * _heat.get_damage_factor()
	if not counts_as_hit:
		return amplified
	_melting_point.register_hit(target_id)
	if is_crit and _crit_ember != null and _crit_ember_wait_ms <= 0.0:
		_crit_ember_wait_ms = float(_crit_ember.internal_cooldown_ms)
		_pending_reduction_ms += float(_crit_ember.cooldown_reduction_ms)
	return amplified


## `amplify` mit einem Wurf: Ein Takt, der nicht zählt (`DamageRoll.is_minor_tick`), legt keinen
## Stapel und keine Verkürzung.
func amplify_roll(target_id: String, roll: DamageRoll) -> float:
	return amplify(target_id, roll.damage, roll.is_crit, not roll.is_minor_tick)


## Die Verkürzung der Abklingzeiten, die sich seit dem letzten Abholen ergeben hat (Millisekunden);
## setzt sie zurück. Der Aufrufer wendet sie auf alle Fähigkeiten an.
func consume_cooldown_reduction_ms() -> float:
	var reduction_ms := _pending_reduction_ms
	_pending_reduction_ms = 0.0
	return reduction_ms
