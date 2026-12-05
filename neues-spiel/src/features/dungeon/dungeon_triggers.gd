class_name DungeonTriggers
extends RefCounted
## Was im Dungeon etwas auslöst (PRD Zauber, Auslöser, Runenwörter 5.3, 5.4, Etappe 11), neben dem
## Start-Zauber im `DungeonSpellcaster`: die Auslöser-Rune eines Boss-Stabs zündet den gebundenen
## Zauber (Krit des Hauptzaubers am getroffenen Gegner, Kill durch ihn am Ort des Todes, jeder Blink
## n-mal am Startpunkt, jeder n-te Wurf an der Figur, Schaden an der Figur um sie herum), die
## auslösenden Unterstützungs-Runen wirken auch ohne Bindungsplatz (Widerhall, Todesfunke,
## Überladung). Nur der Hauptzauber löst aus: Treffer und Kills des gebundenen Zaubers, eines
## Widerhalls und einer Nova tragen eine andere Quelle und zählen nicht, so entsteht keine Kette.
## Sperrzeiten und Obergrenzen führen `TriggerRuneState` und `SupportTriggerState`. Zustand eines
## Laufs. Widerhall, Nova und Überladung zeigt `fx` (Etappe 12; den Lichtfaden zeigt der gebundene
## Zauber selbst, wenn er gezündet wird).

## Die Optik von Widerhall, Nova und Überladung (`null`: keine, z. B. in Tests ohne Welt).
var fx: TriggerFxView = null

## Der gebundene Zauber und seine Auslöser-Rune (`null`: keiner).
var _bound: DungeonBoundCaster = null
var _rune: TriggerRuneState = null
var _support: SupportTriggerState = SupportTriggerState.new()
## Sperrfeuer, Herzfeuer und Gewitterzelle der Runenwörter (Etappe 13).
var _words: RuneWordCasting = RuneWordCasting.new()
## Die Laufzeit (Summe der Bilder) für die Obergrenzen je Sekunde.
var _now_ms: float = 0.0
## Wo die Figur vor dem letzten Blink stand (der Blink-Auslöser wirkt dort).
var _blink_start: Vector2 = Vector2.ZERO
## Wie oft die Figur bis zum letzten Bild Schaden genommen hat (Schmerz-Auslöser).
var _seen_damage_count: int = 0
## Orte von Kills, an denen eine Nova des Todesfunkens wartet.
var _spark_points: Array[Vector2] = []
## Gewitterzelle: Orte geschockter Toter und der Schaden ihres letzten Treffers; ihr Blitz springt
## im nächsten Bild.
var _storm_points: Array[Vector2] = []
var _storm_damages: Array[float] = []
## Die auslösenden Runen des zuletzt gerechneten Wurfs (ob der nächste überladen ist).
var _last_shape: SupportTriggerShape = null


## Für den gebundenen Zauber `bound` (`null`: keiner) mit seiner Beschreibung `bound_spell`.
static func create(bound: DungeonBoundCaster, bound_spell: BoundSpell) -> DungeonTriggers:
	var triggers := DungeonTriggers.new()
	if bound == null or bound_spell == null:
		return triggers
	triggers._bound = bound
	triggers._rune = TriggerRuneState.create(
		bound_spell.trigger,
		bound_spell.trigger_level,
		bound_spell.config.blink_repeat_interval_ms,
		bound_spell.ability_id
	)
	return triggers


## Die Auslöser-Rune im Lauf (`null`: kein gebundener Zauber), für die Fähigkeitsleiste.
func get_rune_state() -> TriggerRuneState:
	return _rune


## Ein Bild, bevor der gebundene Zauber wirkt: Die Zeit läuft, der Blink-Auslöser zündet seine
## fälligen Würfe, neuer Schaden an der Figur zündet den Schmerz-Auslöser.
func advance(delta_ms: float, vitals: PlayerVitals) -> void:
	_now_ms += delta_ms
	if _rune == null:
		return
	for _fire in _rune.advance(delta_ms):
		_bound.fire(_blink_start, "")
	var damage_count := vitals.damage_taken_count if vitals != null else 0
	if damage_count > _seen_damage_count and _rune.try_fire(TriggerRuneDef.Kind.PAIN):
		_bound.fire_at_figure()
	_seen_damage_count = damage_count


## Die Werte des nächsten Wurfs bei diesem Anteil des Lebens: Runenwörter (Herzfeuer, Sperrfeuer),
## dann überladen, wenn er der n-te ist (mehr Schaden, größere Flächen).
func adapt_stats(stats: EffectiveAbilityStats, life_fraction: float = 1.0) -> EffectiveAbilityStats:
	stats = _words.adapt_ability_stats(stats, life_fraction)
	var shape := stats.support_triggers
	_last_shape = shape
	if not _support.is_next_overcharged(shape):
		return stats
	return stats.with_damage_factor(shape.overcharge_damage_percent / 100.0).with_area_scale(
		shape.overcharge_size_factor
	)


## Ein Wurf des Hauptzaubers: Überladung zählt, der Takt-Auslöser zündet an der Figur.
func on_cast() -> void:
	if fx != null and _last_shape != null and _support.is_next_overcharged(_last_shape):
		fx.show_overcharge()
	_support.count_cast()
	_words.count_cast()
	if _rune != null and _rune.count_cast():
		_bound.fire_at_figure()


## Die Figur ist von `start` aus geblinkt.
func on_blink(start: Vector2) -> void:
	_blink_start = start
	if _rune != null:
		_rune.start_blink()


## Die Treffer des Hauptzaubers in diesem Bild (`targets`: die Gegner dieses Bildes): Ein Krit
## zündet den Krit-Auslöser am getroffenen Gegner und hallt mit Widerhall wider. Takte (Brand,
## Nebentakte des Glutstrahls) zählen nicht. Gibt die Treffer der Widerhalle, der wartenden Novas
## und der Blitze der Gewitterzelle zurück.
func on_main_hits(
	hits: Array[AbilityHit], targets: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> Array[AbilityHit]:
	var extra: Array[AbilityHit] = []
	var shape := stats.support_triggers
	for hit in hits:
		if not hit.is_crit or hit.is_burn or hit.is_minor_tick:
			continue
		if _rune != null and _rune.try_fire(TriggerRuneDef.Kind.CRIT):
			_fire_at_target(hit.target_id, targets)
		if _support.take_reverb(shape, _now_ms):
			extra.append(SupportTriggerHits.reverb_of(hit, shape.reverb_percent))
			_show_reverb(hit.target_id, targets)
	for point in _spark_points:
		extra.append_array(SupportTriggerHits.nova_at(point, shape, stats, targets))
		if fx != null:
			fx.show_nova(point, shape.spark_radius_px)
	_spark_points.clear()
	for index in _storm_points.size():
		extra.append_array(
			RuneWordHits.storm_bolt_in_crowd(
				_storm_points[index], _storm_damages[index], stats.rune_words, targets
			)
		)
	_storm_points.clear()
	_storm_damages.clear()
	return extra


## Die Toten eines Bildes: Wen der Hauptzauber (`source_id`) getötet hat, zündet den
## Todes-Auslöser am Ort des Todes und (Todesfunke) eine Nova dort im nächsten Bild; war er
## geschockt, springt (Gewitterzelle) im nächsten Bild ein Blitz von dort.
func on_deaths(
	deaths: Array[EnemyDeath], source_id: StringName, stats: EffectiveAbilityStats
) -> void:
	for death in deaths:
		if death.source_ability_id != source_id:
			continue
		if _rune != null and _rune.try_fire(TriggerRuneDef.Kind.KILL):
			_bound.fire(death.position, "")
		if stats != null and _support.take_spark(stats.support_triggers, _now_ms):
			_spark_points.append(death.position)
		if (
			stats != null
			and death.was_shocked
			and _words.take_storm_bolt(stats.rune_words, _now_ms)
		):
			_storm_points.append(death.position)
			_storm_damages.append(death.last_hit_damage)


## Der gebundene Zauber am Gegner `target_id`; ist er nicht mehr unter den Gegnern, an der Figur.
func _fire_at_target(target_id: String, targets: Array[TargetCandidate]) -> void:
	for target in targets:
		if target.id == target_id:
			_bound.fire(target.position, target_id)
			return
	_bound.fire_at_figure()


## Die Echo-Ringe des Widerhalls am Gegner `target_id` (ist er nicht mehr da, keine).
func _show_reverb(target_id: String, targets: Array[TargetCandidate]) -> void:
	if fx == null:
		return
	for target in targets:
		if target.id == target_id:
			fx.show_reverb(target.position)
			return
