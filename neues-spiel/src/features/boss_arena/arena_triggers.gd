class_name ArenaTriggers
extends RefCounted
## Was im Boss-Kampf etwas auslöst (PRD Zauber, Auslöser, Runenwörter 5.3, 5.4, Etappe 11), neben
## dem Start-Zauber im `PlayerSpellcaster`: die Auslöser-Rune eines Boss-Stabs zündet den
## gebundenen Zauber, die auslösenden Unterstützungs-Runen wirken auch ohne Bindungsplatz
## (Widerhall, Todesfunke, Überladung). Wie im Dungeon (`DungeonTriggers`), mit zwei Unterschieden
## der Arena: Ein Kill ist ein Diener des Bosses, den der Hauptzauber getroffen hat und der im
## nächsten Bild nicht mehr da ist (Boss, Käfige, Siegel, Kristalle und Anker zählen nicht);
## Widerhall und Nova treffen im nächsten Bild als Effekt-Treffer. Ohne Gegner am Auslöser (Kill,
## Blink, Takt, Schmerz) zielt ein ausgelöster Zauber auf das nächste Ziel; nur Runenmine und
## Pulsschlag wirken am Ort selbst. Nur der Hauptzauber löst aus: Treffer des gebundenen Zaubers,
## eines Widerhalls und einer Nova zählen nicht, so entsteht keine Kette. Zustand eines Kampfs.

## Die Optik von Widerhall, Nova und Überladung (Etappe 12; `null`: keine).
var fx: TriggerFxView = null

var _caster: PlayerSpellcaster
var _bound: ArenaBoundCaster = null
var _bound_ability_id: DungeonAbility.Id = DungeonAbility.Id.FIREBALL
var _rune: TriggerRuneState = null
var _support: SupportTriggerState = SupportTriggerState.new()
## Sperrfeuer, Herzfeuer und Gewitterzelle der Runenwörter (Etappe 13).
var _words: RuneWordCasting = RuneWordCasting.new()
## Das Leben der Figur (Herzfeuer; `null` vor dem ersten Bild).
var _vitals: PlayerVitals = null
## Die Kampfzeit (Summe der Bilder) für die Obergrenzen je Sekunde.
var _now_ms: float = 0.0
var _blink_start: Vector2 = Vector2.ZERO
var _seen_damage_count: int = 0
## Meldet er gerade eigene Treffer (Widerhall, Nova)? Dann zählen sie nicht als Hauptzauber.
var _is_reporting: bool = false
## Die Ziele, die der Hauptzauber seit dem letzten Bild getroffen hat, und wo.
var _hit_points: Dictionary[int, Vector2] = {}
## Die Ziele des letzten Bildes und ihre Art.
var _targets: Array[CombatTarget] = []
var _kinds: Dictionary[int, CombatTarget.Kind] = {}
## Widerhalle, die im nächsten Bild treffen.
var _reverbs: Array[PendingHit] = []
## Orte von Kills, an denen eine Nova wartet.
var _spark_points: Array[Vector2] = []
## Gewitterzelle: der Schaden des letzten Treffers des Hauptzaubers je Ziel und die Blitze, die im
## nächsten Bild treffen.
var _last_damages: Dictionary[int, float] = {}
var _storm_bolts: Array[PendingHit] = []


## Ein Treffer, der im nächsten Bild als Effekt-Treffer kommt.
class PendingHit:
	var position: Vector2
	var damage_roll: DamageRoll
	var target_id: int


## Für `caster` (er meldet die Treffer) und seinen gebundenen Zauber `bound` (`null`: keiner).
static func create(
	caster: PlayerSpellcaster, bound: ArenaBoundCaster, bound_spell: BoundSpell
) -> ArenaTriggers:
	var triggers := ArenaTriggers.new()
	triggers._caster = caster
	caster.hit_registered.connect(triggers._on_hit)
	caster.effect_hit_registered.connect(triggers._on_effect_hit)
	if bound == null or bound_spell == null:
		return triggers
	triggers._bound = bound
	triggers._bound_ability_id = bound_spell.ability_id
	triggers._rune = TriggerRuneState.create(
		bound_spell.trigger,
		bound_spell.trigger_level,
		bound_spell.config.blink_repeat_interval_ms,
		bound_spell.ability_id
	)
	return triggers


## Die Auslöser-Rune im Kampf (`null`: kein gebundener Zauber), für die Fähigkeitsleiste.
func get_rune_state() -> TriggerRuneState:
	return _rune


## Ein Bild, bevor der Zauber wirkt (`targets` leer: nichts zu treffen): Kills seit dem letzten
## Bild, Blink- und Schmerz-Auslöser zünden, Widerhalle und Novas treffen.
func advance(
	delta_ms: float, targets: Array[CombatTarget], player_position: Vector2, vitals: PlayerVitals
) -> void:
	_now_ms += delta_ms
	_vitals = vitals
	_note_kills(targets)
	if _rune != null:
		for _fire in _rune.advance(delta_ms):
			_bound.fire(_aim(_blink_start, targets), _blink_start)
		var damage_count := vitals.damage_taken_count if vitals != null else 0
		if damage_count > _seen_damage_count and _rune.try_fire(TriggerRuneDef.Kind.PAIN):
			_bound.fire(_aim(player_position, targets), player_position)
		_seen_damage_count = damage_count
	_report(targets)
	_targets = targets
	_kinds.clear()
	for target in targets:
		_kinds[target.target_id] = target.kind


## Die Werte des nächsten Wurfs: Runenwörter (Herzfeuer, Sperrfeuer), dann überladen, wenn er der
## n-te ist (mehr Schaden, größere Flächen).
func adapt_stats(stats: SpellCombatStats) -> SpellCombatStats:
	var life_fraction := _vitals.get_hp_fraction() if _vitals != null else 1.0
	stats = _words.adapt_combat_stats(stats, _caster.get_boost().rune_words, life_fraction)
	var shape := _caster.get_boost().support_triggers
	if not _support.is_next_overcharged(shape):
		return stats
	return stats.with_damage_factor(shape.overcharge_damage_percent / 100.0).with_area_scale(
		shape.overcharge_size_factor
	)


## Ein Wurf des Hauptzaubers: Überladung zählt, der Takt-Auslöser zündet an der Figur.
func on_cast(player_position: Vector2) -> void:
	if fx != null and _support.is_next_overcharged(_caster.get_boost().support_triggers):
		fx.show_overcharge()
	_support.count_cast()
	_words.count_cast()
	if _rune != null and _rune.count_cast():
		_bound.fire(_aim(player_position, _targets), player_position)


## Die Figur blinkt von `start` aus.
func on_blink(start: Vector2) -> void:
	_blink_start = start
	if _rune != null:
		_rune.start_blink()


## Zählt der Treffer, der gerade gemeldet wird, als einer des Hauptzaubers?
func _is_main() -> bool:
	return not _is_reporting and not (_bound != null and _bound.is_reporting())


func _on_hit(hit_position: Vector2, damage_roll: DamageRoll, target_id: int) -> void:
	if not _is_main():
		return
	_hit_points[target_id] = hit_position
	_last_damages[target_id] = damage_roll.damage
	if not damage_roll.is_crit or damage_roll.is_minor_tick:
		return
	if _rune != null and _rune.try_fire(TriggerRuneDef.Kind.CRIT):
		_bound.fire(hit_position)
	var shape := _caster.get_boost().support_triggers
	if _support.take_reverb(shape, _now_ms):
		var reverb := PendingHit.new()
		reverb.position = hit_position
		reverb.damage_roll = DamageRoll.create(
			damage_roll.damage * shape.reverb_percent / 100.0, false
		)
		reverb.damage_roll.meter_source = DamageMeterSource.part_of(
			damage_roll.meter_source, DamageMeterSource.PART_REVERB
		)
		reverb.target_id = target_id
		_reverbs.append(reverb)
		if fx != null:
			fx.show_reverb(hit_position)


func _on_effect_hit(
	hit_position: Vector2, damage_roll: DamageRoll, _lifesteal_factor: float, target_id: int
) -> void:
	if _is_main():
		_hit_points[target_id] = hit_position
		_last_damages[target_id] = damage_roll.damage


## Getroffene Diener, die nicht mehr da sind, sind tot: Todes-Auslöser, Todesfunke und
## Gewitterzelle am Ort des letzten Treffers. Andere Ziele (Boss, Käfig, Siegel, …) zählen nicht.
## Ohne Ziele (Kampf vorbei) zählt nichts. Die Gewitterzelle prüft keinen Schock: Ihre Wechsel-Rune
## macht jeden Treffer des Zaubers zum Blitz, jeder Getroffene ist also geschockt.
func _note_kills(targets: Array[CombatTarget]) -> void:
	var hit_points := _hit_points
	_hit_points = {}
	if targets.is_empty():
		return
	var alive: Dictionary[int, bool] = {}
	for target in targets:
		alive[target.target_id] = true
	var shape := _caster.get_boost().support_triggers
	for target_id in hit_points:
		var kind: CombatTarget.Kind = _kinds.get(target_id, CombatTarget.Kind.BOSS)
		if alive.has(target_id) or kind != CombatTarget.Kind.ADD:
			continue
		var point := hit_points[target_id]
		if _rune != null and _rune.try_fire(TriggerRuneDef.Kind.KILL):
			_bound.fire(_aim(point, targets), point)
		if _support.take_spark(shape, _now_ms):
			_spark_points.append(point)
		var damage: float = _last_damages.get(target_id, 0.0)
		_last_damages.erase(target_id)
		var words := _caster.get_boost().rune_words
		if _words.take_storm_bolt(words, _now_ms):
			_storm_bolts.append_array(_storm_bolt_at(point, damage, words, targets))


## Widerhalle und Novas treffen jetzt (als Effekt-Treffer, ohne selbst etwas auszulösen).
func _report(targets: Array[CombatTarget]) -> void:
	var pending := _reverbs
	_reverbs = []
	pending.append_array(_storm_bolts)
	_storm_bolts = []
	for point in _spark_points:
		pending.append_array(_nova_at(point, targets))
		if fx != null:
			fx.show_nova(point, _caster.get_boost().support_triggers.spark_radius_px)
	_spark_points.clear()
	if pending.is_empty():
		return
	_is_reporting = true
	for hit in pending:
		_caster.effect_hit_registered.emit(hit.position, hit.damage_roll, 1.0, hit.target_id)
	_is_reporting = false


## Die Nova des Todesfunkens an `center`: ein Anteil eines Treffers des Zaubers an allen Zielen,
## deren Kreis den Umkreis berührt.
func _nova_at(center: Vector2, targets: Array[CombatTarget]) -> Array[PendingHit]:
	var hits: Array[PendingHit] = []
	var shape := _caster.get_boost().support_triggers
	var ability := GameState.game_content.dungeon.abilities.get_start_spell_def(
		_caster.get_ability_id()
	)
	var stats := _caster.get_stats()
	if stats == null:
		return hits
	var damage := (
		stats.damage
		* _caster.get_boost().get_damage_factor_for(stats)
		* ability.base_damage_factor
		* shape.spark_percent
		/ 100.0
	)
	for target in targets:
		if target.hitbox.center.distance_to(center) > shape.spark_radius_px + target.hitbox.radius:
			continue
		var nova := PendingHit.new()
		nova.position = target.hitbox.center
		nova.damage_roll = DamageRoll.create(damage, false)
		nova.damage_roll.meter_source = DamageMeterSource.create(
			DamageMeterSource.OWNER_DEATH_SPARK, DamageMeterSource.PART_DIRECT
		)
		nova.target_id = target.target_id
		hits.append(nova)
	return hits


## Gewitterzelle: der Blitz eines Dieners, der an `point` starb, am nächsten Boss oder Diener,
## dessen Kreis höchstens die Sprungweite entfernt ist (keiner: kein Blitz).
func _storm_bolt_at(
	point: Vector2, last_damage: float, words: RuneWordShape, targets: Array[CombatTarget]
) -> Array[PendingHit]:
	var bolts: Array[PendingHit] = []
	var nearest: CombatTarget = null
	var nearest_gap := words.storm_radius_px
	for target in targets:
		if target.kind != CombatTarget.Kind.BOSS and target.kind != CombatTarget.Kind.ADD:
			continue
		var gap := point.distance_to(target.hitbox.center) - target.hitbox.radius
		if gap <= nearest_gap:
			nearest_gap = gap
			nearest = target
	if nearest == null:
		return bolts
	var bolt := PendingHit.new()
	bolt.position = nearest.hitbox.center
	bolt.damage_roll = DamageRoll.create(last_damage * words.storm_damage_percent / 100.0, false)
	bolt.damage_roll.meter_source = DamageMeterSource.create(
		DamageMeterSource.OWNER_STORM_CELL, DamageMeterSource.PART_DIRECT
	)
	bolt.target_id = nearest.target_id
	bolts.append(bolt)
	return bolts


## Wohin ein ausgelöster Zauber ohne getroffenen Gegner zielt: Runenmine und Pulsschlag an `point`,
## alles andere auf das Ziel, das `point` am nächsten ist (ohne Ziele auf `point`).
func _aim(point: Vector2, targets: Array[CombatTarget]) -> Vector2:
	if (
		_bound_ability_id == DungeonAbility.Id.RUNE_MINE
		or _bound_ability_id == DungeonAbility.Id.PULSE
	):
		return point
	var best := point
	var best_distance := INF
	for target in targets:
		var distance := target.hitbox.center.distance_to(point)
		if distance < best_distance:
			best_distance = distance
			best = target.hitbox.center
	return best
