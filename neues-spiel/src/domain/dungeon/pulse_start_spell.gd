class_name PulseStartSpell
extends InstantStartSpell
## Der Pulsschlag als Start-Zauber im Dungeon (PRD Kettenblitz/Pulsschlag 5.2): Er pulst von selbst
## um die Figur, sobald ein Gegner in seinem Radius ist, im Takt der Basisklasse (Abklingzeit,
## Salve). Ein Puls würfelt EINEN Schaden mit Krit und trifft jeden Gegner im Kreis, in der Mitte
## voll, zum Rand hin weniger (`PulseWave`); alle Treffer tragen das Krit-Flag des Pulses.
## Blinkfeuer und Seelenernte zählt `InstantStartSpell`.
##
## Flächen-Runen (Etappe 8): Mit Verweilen bleibt jeder Puls als brennender Boden liegen (so groß
## wie der Puls, Takte mit dem Schaden der Mitte); mit Strudel zieht er jeden getroffenen Gegner
## zur Mitte (`AbilityHit.push`, die Welt verschiebt ihn nach dem Treffer). Zustand eines Laufs.
##
## Talente (`PulseTalents`, nur im Dungeon): Schubwelle stößt weg (mit dem Zug von Strudel
## zusammengezählt), Brandung gibt den Treffern den Aufprall mit, Kernhitze stärkt den Zustand aus
## der inneren Hälfte, Randglut den Rand; Taktgefühl macht jeden n-ten Puls größer (es zählen Pulse
## mit Treffern), Dornenschlag pulst bei Schaden an der Figur (`take_thorn_pulse`,
## `strike_thorns`).
##
## Formen (Etappe 6): Die Feuerwalze ist ein Halbkreis in Laufrichtung (`note_figure_position`) mit
## mehr Reichweite, Rollende Glut lässt dort Boden liegen, Lawine reicht weiter und stößt bis ans
## Ende. Die Implosion zieht zur Mitte; ihr Mittelschlag kommt etwas später auf die dann nahen
## Gegner (Schwerpunkt: mehr Krit-Chance, Schwarzes Loch: hält fest). Der Zwillingspuls sind mehrere
## Pulse je Wurf (Dreiklang: jeder n-te Wurf einer mehr, Vielklang: jeder größer). Was später kommt,
## wird beim Wurf gewürfelt und wartet (`advance_pulses`). Der Dornenschlag nimmt keine Form an.
## Glutstau zählt leere Pulse eines Wurfs, Zähes Feuer sammelt Heilung (`take_heal_percent`),
## Standhaft (`get_damage_taken_factor`) und Letzter Schlag (`adapt`) wirken über die Werte.

## Meisterschaften „Flächen“ (innere Hälfte, Gedränge); `null` = keine.
var specialization: AreaSpecializationRule = null
## Ein Puls eines Trägers (Pulsstein, Pulsregen; PRD Karten 9.4): volle Gestalt, aber kein eigener
## Wurf. Er zählt nicht für Taktgefühl, Dreiklang und Glutstau und verbraucht kein Blinkfeuer;
## seine weiteren Pulse bleiben an seiner Stelle. Der Aufrufer setzt es vor jedem Wurf.
var is_carrier_strike: bool = false
## Weitere Stellen, an denen ein Gegner im Kreis den Pulsschlag auslösen lässt (Pulssteine, die
## Gruppe des Fernpulses); der Aufrufer setzt sie jedes Bild.
var reach_origins: Array[Vector2] = []

var _config: PulseConfig
## Der letzte Puls (Mitte, Radius, Treffer), für die Anzeige; `null` vor dem ersten.
var _last_pulse: AreaPulse = null
## Der liegende Boden der Rune Verweilen.
var _ground: EmberPuddleField = EmberPuddleField.new()
## Taktgefühl: so viele Pulse mit Treffern gab es schon (ohne die des Dornenschlags).
var _pulse_count: int = 0
## Dornenschlag: der zuletzt gesehene Zähler des Schadens an der Figur (-1 = noch keiner) und die
## Zeit bis zum nächsten möglichen Puls.
var _seen_damage_count: int = -1
var _thorn_wait_ms: float = 0.0
## Wo die Figur zuletzt stand und in welche Richtung sie zuletzt gelaufen ist (Feuerwalze; vor dem
## ersten Schritt nach rechts).
var _figure_position: Vector2 = Vector2.INF
var _facing: Vector2 = Vector2.RIGHT
## Dreiklang: so viele Würfe mit Treffern gab es schon.
var _cast_count: int = 0
## Glutstau: so viele Pulse ohne Treffer seit dem letzten mit Treffern.
var _missed_pulses: int = 0
## Pulse, die noch warten (weitere Pulse des Zwillingspulses, Mittelschlag der Implosion).
var _waiting: Array[WaitingPulse] = []
## Zähes Feuer: gesammelte Heilung in Prozent des Lebens, bis der Spellcaster sie abholt.
var _heal_percent: float = 0.0


## Ein Puls, der nach einer Wartezeit kommt. Gewürfelt ist er schon beim Wurf (danach gibt es keinen
## Zufall mehr).
class WaitingPulse:
	var wait_ms: float
	var stats: EffectiveAbilityStats
	var roll: DamageRoll
	## Nummer im Wurf (0 = der erste Puls; Vielklang).
	var index: int = 0
	## Ein Mittelschlag um `center` mit `radius`; sonst ein Puls um die Figur.
	var is_center_strike: bool = false
	## Ein Puls, der an `center` bleibt (Träger, verlegter Wurf) und nicht für Taktgefühl zählt,
	## wenn er von einem Träger kommt.
	var stays: bool = false
	var is_carrier: bool = false
	var center: Vector2 = Vector2.ZERO
	var radius: float = 0.0


## `crit_shots_after_blink` aus den Schlüsselknoten (`AbilityEffectTally`, 0 = ohne Blinkfeuer).
static func create(config: PulseConfig, crit_shots_after_blink: int) -> PulseStartSpell:
	var spell := PulseStartSpell.new()
	spell._config = config
	spell._blink_crits = BlinkCritShots.create(crit_shots_after_blink)
	return spell


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.PULSE


func get_source_id() -> StringName:
	return AbilityHit.SOURCE_PULSE


func get_ability_def(abilities: DungeonAbilitiesConfig) -> AbilityDef:
	return abilities.pulse


func build_info(stats: EffectiveAbilityStats) -> AbilityInfo:
	return AbilityInfo.from_pulse(stats, get_cooldown(), get_radius(stats))


## Letzter Schlag: Bei wenig Leben ist die Abklingzeit kürzer.
func adapt(stats: EffectiveAbilityStats, hp_fraction: float) -> EffectiveAbilityStats:
	var factor := stats.pulse_talents.get_cooldown_factor(hp_fraction)
	return stats if factor == 1.0 else stats.with_cooldown_factor(factor)


## Feuerwalze: Die Richtung ist die des letzten Schritts; im Stand bleibt sie.
func note_figure_position(position: Vector2) -> void:
	if _figure_position != Vector2.INF and not position.is_equal_approx(_figure_position):
		_facing = (position - _figure_position).normalized()
	_figure_position = position


## Der Radius mit diesen Werten: der der Config mal Wirkungsbereich und Flächen-Zuschlägen.
func get_radius(stats: EffectiveAbilityStats) -> float:
	return _config.base_radius_px * stats.area_factor


## Wirkt nur, wenn ein Gegner im Kreis ist (derselbe Test wie der Treffer: sein Trefferkreis ragt
## hinein; mit Taktgefühl der Kreis des nächsten Pulses). Abklingzeit und Salve wie bei jedem
## Start-Zauber.
func plan_cast(
	delta_ms: float,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	while_no_target: DungeonConfig.NoTargetCooldown
) -> TargetCandidate:
	var radius := _get_pulse_radius(stats)
	var direction := _get_direction(stats.pulse_talents)
	var reached := _find_reached(origin, enemies, radius, direction)
	for extra in reach_origins:
		if not reached.is_empty():
			break
		reached = _find_reached(extra, enemies, radius, direction)
	return auto_cast.advance(delta_ms, origin, reached, stats.with_range(INF), while_no_target)


## Ein Puls um die Figur `origin` (das Ziel des Wurfs zählt nicht: er trifft jeden im Kreis). Ohne
## Gegner im Kreis leer, ohne einen Wurf des Blinkfeuers zu verbrauchen und ohne für Taktgefühl zu
## zählen (Glutstau zählt ihn). Weitere Pulse und der Mittelschlag warten danach.
func strike(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	_first_target_id: String,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var talents := stats.pulse_talents
	var radius := _get_pulse_radius(stats)
	var direction := _get_direction(talents)
	var reached := _find_reached(origin, enemies, radius, direction)
	if reached.is_empty():
		if not is_carrier_strike:
			_missed_pulses += 1
		_last_pulse = AreaPulse.create(origin, radius, [] as Array[AbilityHit])
		_last_pulse.facing = direction
		_last_pulse.runs_inward = talents.is_implosion()
		return [] as Array[AbilityHit]
	var roll_stats := _carrier_roll_stats(stats) if is_carrier_strike else _take_roll_stats(stats)
	var buildup := 1.0
	if not is_carrier_strike:
		_pulse_count += 1
		_cast_count += 1
		buildup = _take_buildup(talents)
	var roll := _roll(roll_stats, talents.get_pulse_damage_factor(0) * buildup, rng)
	var hits := _pulse(stats, origin, radius, reached, roll, direction)
	_last_pulse.runs_inward = talents.is_implosion()
	if direction != Vector2.ZERO and talents.rolling_ember != null:
		_ground.spawn_sized(
			origin + direction * radius / 2.0,
			radius * talents.rolling_ember_radius_percent / 100.0,
			roll.damage,
			talents.rolling_ember,
			stats.element
		)
	_wait_for_follow_pulses(stats, origin, roll_stats, rng)
	_wait_for_center_strike(stats, origin, radius, roll_stats, rng)
	return hits


## Ein Bild der wartenden Pulse um die Figur (wo sie jetzt steht) und der Mittelschläge: Gibt die
## fälligen zurück (Mitte, Radius, Treffer, dem Zauber zugeordnet), auch leere, damit die Ansicht
## den Ring zeigt.
func advance_pulses(delta_ms: float, enemies: Array[TargetCandidate]) -> Array[AreaPulse]:
	var fired: Array[AreaPulse] = []
	var still_waiting: Array[WaitingPulse] = []
	for waiting in _waiting:
		waiting.wait_ms -= delta_ms
		if waiting.wait_ms > 0.0:
			still_waiting.append(waiting)
			continue
		fired.append(
			(
				_strike_center(waiting, enemies)
				if waiting.is_center_strike
				else _strike_follow(waiting, enemies)
			)
		)
	_waiting = still_waiting
	return fired


## Zähes Feuer: die seit dem letzten Abholen gesammelte Heilung in Prozent des Lebens (danach 0).
func take_heal_percent() -> float:
	var percent := _heal_percent
	_heal_percent = 0.0
	return percent


## Standhaft: Faktor auf den Schaden an der Figur bei `origin` mit den Gegnern im Radius (Kreis ohne
## Form und Taktgefühl); ohne das Talent 1.
func get_damage_taken_factor(
	stats: EffectiveAbilityStats, origin: Vector2, enemies: Array[TargetCandidate]
) -> float:
	var talents := stats.pulse_talents
	if talents.guard_percent_per_enemy <= 0.0:
		return 1.0
	var inside := _find_reached(origin, enemies, get_radius(stats), Vector2.ZERO)
	return talents.get_damage_taken_factor(inside.size())


## Dornenschlag: Hat die Figur seit dem letzten Bild Schaden genommen (`damage_taken_count` aus
## `PlayerVitals`) und ist die Sperrzeit um, soll jetzt ein Puls kommen. Einmal je Bild; ohne das
## Talent nie.
func take_thorn_pulse(delta_ms: float, damage_taken_count: int, talents: PulseTalents) -> bool:
	_thorn_wait_ms = maxf(0.0, _thorn_wait_ms - delta_ms)
	var was_hit := _seen_damage_count >= 0 and damage_taken_count > _seen_damage_count
	_seen_damage_count = damage_taken_count
	if not was_hit or not talents.has_thorns() or _thorn_wait_ms > 0.0:
		return false
	_thorn_wait_ms = talents.thorn_cooldown_ms
	return true


## Der Puls des Dornenschlags um `origin`: mit dem Anteil des Schadens eines Wurfs (eigener
## Krit-Wurf, ohne Blinkfeuer), im Kreis ohne Taktgefühl. Er zählt nicht als Wurf und seine Treffer
## nicht für Auslöser (`is_minor_tick`); Schaden, Zustände und Kills zählen wie bei jedem Puls.
func strike_thorns(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var radius := get_radius(stats)
	var reached := _find_reached(origin, enemies, radius, Vector2.ZERO)
	if reached.is_empty():
		_last_pulse = AreaPulse.create(origin, radius, [] as Array[AbilityHit])
		return [] as Array[AbilityHit]
	var share := stats.pulse_talents.thorn_damage_percent / 100.0
	var roll_stats := SpellCombatStats.create(
		stats.damage_per_hit * _soul_harvest.get_damage_factor() * share,
		stats.crit_chance,
		stats.crit_damage,
		0.0
	)
	var hits := _pulse(
		stats,
		origin,
		radius,
		reached,
		FireballDamage.roll_fireball_damage(roll_stats, rng),
		Vector2.ZERO
	)
	for hit in hits:
		hit.is_minor_tick = true
		hit.meter_source = DamageMeterSource.create(
			get_source_id(), DamageMeterSource.PART_THORN_PULSE
		)
	return hits


## Ein Bild des liegenden Bodens: die fälligen Takte (`is_burn`, mit dem Element, das der Boden
## beim Puls bekam), dem Pulsschlag zugeordnet.
func advance_ground(delta_ms: float, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	_ground.meter_source = DamageMeterSource.create(get_source_id(), DamageMeterSource.PART_GROUND)
	return AbilityHit.attribute_all(_ground.advance(delta_ms, enemies), get_source_id())


func get_ground() -> Array[EmberPuddle]:
	return _ground.get_puddles()


## Die Laufrichtung der Figur (Schockfront); vor dem ersten Schritt nach rechts.
func get_facing() -> Vector2:
	return _facing


## Der letzte Puls (Mitte, Radius, Treffer); `null` vor dem ersten.
func get_last_pulse() -> AreaPulse:
	return _last_pulse


## Der Radius des nächsten Pulses: mit Taktgefühl ist jeder n-te größer, die Feuerwalze reicht
## weiter.
func _get_pulse_radius(stats: EffectiveAbilityStats) -> float:
	var talents := stats.pulse_talents
	return (
		get_radius(stats)
		* talents.get_beat_radius_factor(_pulse_count + 1)
		* talents.get_reach_factor()
	)


## Die Richtung des Halbkreises der Feuerwalze; ohne sie `Vector2.ZERO` (ein voller Kreis).
func _get_direction(talents: PulseTalents) -> Vector2:
	return _facing if talents.is_roller() else Vector2.ZERO


## Die Werte eines Träger-Pulses: mit Seelenernte, ohne einen Wurf des Blinkfeuers zu verbrauchen.
func _carrier_roll_stats(stats: EffectiveAbilityStats) -> SpellCombatStats:
	return SpellCombatStats.create(
		stats.damage_per_hit * _soul_harvest.get_damage_factor(),
		stats.crit_chance,
		stats.crit_damage,
		0.0
	)


## Ein Schaden mit Krit-Wurf aus `roll_stats`, mal `factor`.
static func _roll(
	roll_stats: SpellCombatStats, factor: float, rng: RandomNumberGenerator
) -> DamageRoll:
	return FireballDamage.roll_fireball_damage(roll_stats.with_damage_factor(factor), rng)


## Glutstau: der Faktor nach den leeren Pulsen seit dem letzten mit Treffern (danach wieder 1).
func _take_buildup(talents: PulseTalents) -> float:
	var factor := talents.get_buildup_factor(_missed_pulses)
	_missed_pulses = 0
	return factor


## Zwillingspuls: die weiteren Pulse dieses Wurfs (Dreiklang: jeder n-te einen mehr) warten, schon
## gewürfelt, je um den Abstand später.
func _wait_for_follow_pulses(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	roll_stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> void:
	var talents := stats.pulse_talents
	for index in range(1, talents.get_pulse_count(_cast_count)):
		var waiting := WaitingPulse.new()
		waiting.wait_ms = talents.twin_delay_ms * index
		waiting.stats = stats
		waiting.index = index
		waiting.center = origin
		waiting.stays = is_carrier_strike or not origin.is_equal_approx(_figure_position)
		waiting.is_carrier = is_carrier_strike
		waiting.roll = _roll(roll_stats, talents.get_pulse_damage_factor(index), rng)
		_waiting.append(waiting)


## Implosion: Der Mittelschlag um die Mitte des Pulses wartet, bis die Gegner gezogen sind; sein
## Krit-Wurf mit Schwerpunkt (nicht mit Kalter Präzision).
func _wait_for_center_strike(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	radius: float,
	roll_stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> void:
	var talents := stats.pulse_talents
	if not talents.is_implosion():
		return
	var center_stats := roll_stats.with_damage_factor(talents.center_damage_percent / 100.0)
	if stats.trade_shape.allows_crit():
		center_stats.crit_chance = minf(
			1.0, center_stats.crit_chance + talents.center_crit_points / 100.0
		)
	var waiting := WaitingPulse.new()
	waiting.wait_ms = talents.center_delay_ms
	waiting.stats = stats
	waiting.is_center_strike = true
	waiting.center = origin
	waiting.radius = radius * talents.center_radius_percent / 100.0
	waiting.roll = FireballDamage.roll_fireball_damage(center_stats, rng)
	_waiting.append(waiting)


## Ein weiterer Puls des Zwillingspulses um die Figur, wo sie jetzt steht (ohne bekannte Stelle: die
## des Wurfs), mit Glutstau und für Taktgefühl gezählt.
func _strike_follow(waiting: WaitingPulse, enemies: Array[TargetCandidate]) -> AreaPulse:
	var stats := waiting.stats
	var origin := waiting.center
	if not waiting.stays and _figure_position != Vector2.INF:
		origin = _figure_position
	var radius := (
		_get_pulse_radius(stats) * stats.pulse_talents.get_pulse_radius_factor(waiting.index)
	)
	var reached := _find_reached(origin, enemies, radius, Vector2.ZERO)
	if reached.is_empty():
		if not waiting.is_carrier:
			_missed_pulses += 1
		return AreaPulse.create(origin, radius, [] as Array[AbilityHit])
	var roll := waiting.roll
	if not waiting.is_carrier:
		_pulse_count += 1
		roll = roll.with_damage(roll.damage * _take_buildup(stats.pulse_talents))
	_pulse(stats, origin, radius, reached, roll, Vector2.ZERO)
	return _last_pulse


## Der Mittelschlag der Implosion: trifft jeden, der jetzt nahe der Mitte steht, mit seinem
## Schaden; mit Kernhitze ist der Zustand stärker (innere Hälfte), mit dem Schwarzen Loch hält er
## fest.
func _strike_center(waiting: WaitingPulse, enemies: Array[TargetCandidate]) -> AreaPulse:
	var talents := waiting.stats.pulse_talents
	var hits: Array[AbilityHit] = []
	for enemy in _find_reached(waiting.center, enemies, waiting.radius, Vector2.ZERO):
		var hit := AbilityHit.create(enemy.id, waiting.roll.damage, waiting.roll.is_crit)
		hit.status_power_factor = talents.get_status_power_factor(0.0, waiting.radius)
		hit.hold_ms = talents.hold_ms
		hit.held_damage_bonus_percent = talents.held_damage_bonus_percent
		hit.slow_percent = talents.slow_percent
		hit.slow_ms = talents.slow_ms
		hits.append(hit)
	_claim_part(hits, DamageMeterSource.PART_IMPLOSION)
	return AreaPulse.create(waiting.center, waiting.radius, _attribute(hits, waiting.stats))


## Ein Puls mit dem Schaden `roll` an den Gegnern `reached`: in der Mitte voll, zum Rand hin weniger
## (Randglut hebt den Rand), mit den Meisterschaften, Mahlstrom, Zug und Stoß, Aufprall, dem
## Zustand der Kernhitze, Nachdruck und dem Zuschlag an Festgehaltenen; mit Verweilen bleibt er als
## Boden liegen. Zähes Feuer sammelt seine Heilung. `direction`: die Richtung der Feuerwalze
## (Lawine stößt dann bis ans Ende), `Vector2.ZERO` für einen Kreis.
func _pulse(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	radius: float,
	reached: Array[TargetCandidate],
	roll: DamageRoll,
	direction: Vector2
) -> Array[AbilityHit]:
	var talents := stats.pulse_talents
	var edge_percent := talents.get_edge_damage_percent(_config.edge_damage_percent)
	var hits: Array[AbilityHit] = []
	for enemy in reached:
		var gap := PulseWave.get_gap(origin, enemy.position, enemy.radius)
		var factor := PulseWave.get_damage_factor(gap, radius, edge_percent)
		if specialization != null:
			factor *= specialization.get_factor(gap, radius, reached.size())
		factor *= stats.rune_words.get_maelstrom_factor(gap, radius)
		var hit := AbilityHit.create(enemy.id, roll.damage * factor, roll.is_crit)
		var pull := maxf(stats.area_shape.get_pull_distance(gap), talents.get_implosion_pull(gap))
		var push := talents.push_px
		if direction != Vector2.ZERO and talents.avalanche_pushes_to_end:
			push = maxf(push, radius - origin.distance_to(enemy.position))
		hit.push = _get_push(origin, enemy.position, pull, push)
		hit.impact = talents.surf
		hit.status_power_factor = talents.get_status_power_factor(gap, radius)
		hit.slow_percent = talents.slow_percent
		hit.slow_ms = talents.slow_ms
		hit.held_damage_bonus_percent = talents.held_damage_bonus_percent
		hits.append(hit)
	_heal_percent += talents.get_heal_percent(reached.size())
	var shape := stats.area_shape
	if shape.ground != null:
		_ground.spawn_sized(
			origin,
			radius,
			roll.damage,
			shape.ground,
			stats.element,
			stats.rune_words.ground_growth_percent_per_s
		)
	_last_pulse = AreaPulse.create(origin, radius, hits)
	_last_pulse.facing = direction
	return _attribute(hits, stats)


## Zug zur Mitte (der stärkere aus Strudel und Implosion, `pull_px`) minus Stoß nach außen
## (Schubwelle oder Lawine, `push_px`); wer genau in der Mitte steht, hat keine Richtung.
static func _get_push(
	origin: Vector2, enemy_position: Vector2, pull_px: float, push_px: float
) -> Vector2:
	var to_center := origin - enemy_position
	if to_center.is_zero_approx():
		return Vector2.ZERO
	return to_center.normalized() * (pull_px - push_px)


## Die Gegner, deren Trefferkreis in den Kreis ragt, in der Reihenfolge der Liste. Mit einer
## Richtung (Feuerwalze) nur der Halbkreis davor: Der Kreis des Gegners muss vor die Figur reichen.
static func _find_reached(
	origin: Vector2, enemies: Array[TargetCandidate], radius: float, direction: Vector2
) -> Array[TargetCandidate]:
	var reached: Array[TargetCandidate] = []
	for enemy in enemies:
		if PulseWave.get_gap(origin, enemy.position, enemy.radius) > radius:
			continue
		if direction != Vector2.ZERO and (enemy.position - origin).dot(direction) < -enemy.radius:
			continue
		reached.append(enemy)
	return reached
