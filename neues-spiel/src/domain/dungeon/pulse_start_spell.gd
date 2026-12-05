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

## Meisterschaften „Flächen“ (innere Hälfte, Gedränge); `null` = keine.
var specialization: AreaSpecializationRule = null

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
	var reached := _find_reached(origin, enemies, _get_pulse_radius(stats))
	return auto_cast.advance(delta_ms, origin, reached, stats.with_range(INF), while_no_target)


## Ein Puls um die Figur `origin` (das Ziel des Wurfs zählt nicht: er trifft jeden im Kreis). Ohne
## Gegner im Kreis leer, ohne einen Wurf des Blinkfeuers zu verbrauchen und ohne für Taktgefühl zu
## zählen.
func strike(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	_first_target_id: String,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var radius := _get_pulse_radius(stats)
	var reached := _find_reached(origin, enemies, radius)
	if reached.is_empty():
		_last_pulse = AreaPulse.create(origin, radius, [] as Array[AbilityHit])
		return [] as Array[AbilityHit]
	_pulse_count += 1
	var roll := FireballDamage.roll_fireball_damage(_take_roll_stats(stats), rng)
	return _pulse(stats, origin, radius, reached, roll)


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
	var reached := _find_reached(origin, enemies, radius)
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
		stats, origin, radius, reached, FireballDamage.roll_fireball_damage(roll_stats, rng)
	)
	for hit in hits:
		hit.is_minor_tick = true
	return hits


## Ein Bild des liegenden Bodens: die fälligen Takte (`is_burn`, mit dem Element, das der Boden
## beim Puls bekam), dem Pulsschlag zugeordnet.
func advance_ground(delta_ms: float, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	return AbilityHit.attribute_all(_ground.advance(delta_ms, enemies), get_source_id())


func get_ground() -> Array[EmberPuddle]:
	return _ground.get_puddles()


## Der letzte Puls (Mitte, Radius, Treffer); `null` vor dem ersten.
func get_last_pulse() -> AreaPulse:
	return _last_pulse


## Der Radius des nächsten Pulses: mit Taktgefühl ist jeder n-te größer.
func _get_pulse_radius(stats: EffectiveAbilityStats) -> float:
	return get_radius(stats) * stats.pulse_talents.get_beat_radius_factor(_pulse_count + 1)


## Ein Puls mit dem Schaden `roll` an den Gegnern `reached`: in der Mitte voll, zum Rand hin weniger
## (Randglut hebt den Rand), mit den Meisterschaften, Mahlstrom, Zug und Stoß, Aufprall und dem
## Zustand der Kernhitze; mit Verweilen bleibt er als Boden liegen.
func _pulse(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	radius: float,
	reached: Array[TargetCandidate],
	roll: DamageRoll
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
		hit.push = _get_push(
			origin, enemy.position, stats.area_shape.get_pull_distance(gap), talents
		)
		hit.impact = talents.surf
		hit.status_power_factor = talents.get_status_power_factor(gap, radius)
		hits.append(hit)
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
	return _attribute(hits, stats)


## Zug zur Mitte (Strudel, `pull_px`) minus Stoß nach außen (Schubwelle); wer genau in der Mitte
## steht, hat keine Richtung.
static func _get_push(
	origin: Vector2, enemy_position: Vector2, pull_px: float, talents: PulseTalents
) -> Vector2:
	var to_center := origin - enemy_position
	if to_center.is_zero_approx():
		return Vector2.ZERO
	return to_center.normalized() * (pull_px - talents.push_px)


## Die Gegner, deren Trefferkreis in den Kreis ragt, in der Reihenfolge der Liste.
static func _find_reached(
	origin: Vector2, enemies: Array[TargetCandidate], radius: float
) -> Array[TargetCandidate]:
	var reached: Array[TargetCandidate] = []
	for enemy in enemies:
		if PulseWave.get_gap(origin, enemy.position, enemy.radius) <= radius:
			reached.append(enemy)
	return reached
