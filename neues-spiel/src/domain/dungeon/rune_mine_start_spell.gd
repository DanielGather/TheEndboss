class_name RuneMineStartSpell
extends InstantStartSpell
## Die Runenmine als Start-Zauber im Dungeon (PRD Zauber, Auslöser, Runenwörter 4.4): Im Takt der
## Basisklasse (Abklingzeit, Salve) legt die Figur eine Mine an ihre Position, solange es irgendwo
## Gegner gibt; ein Legen ist ein Wurf (Aderlass, Instabil, Zauberecho, „jeder n-te Wurf“). Die Mine
## wird nach `arm_ms` scharf und explodiert, sobald ein Gegner sie berührt; über `max_mines` hinaus
## zündet die älteste (`RuneMineField`). Schaden und Krit sind beim Legen gewürfelt; die
## Explosion trifft jeden Gegner, dessen Trefferkreis in ihren Umkreis ragt, mit vollem Schaden (ein
## Treffer je Gegner).
##
## Flächen-Runen wie beim Pulsschlag: Der Umkreis wächst mit Wirkungsbereich und Flächen-Zuschlägen,
## Verweilen lässt die Explosion als brennenden Boden liegen, Strudel zieht die Getroffenen zur
## Mitte, Pulsieren verkürzt das Legen; Meisterschaften „Flächen“ wirken auf die Explosion.
## Kettenzündung (`TrapShape`) zündet Minen im Umkreis mit Zuschlag.
##
## Talente (PRD Talentbäume der Zauber 7.4, nur im Dungeon, `EffectiveAbilityStats.mine_talents`):
## Sie wirken auf alle liegenden Minen wie die Kettenzündung der zuletzt gelegten. Formen und
## Vertiefungen hier, nachwirkende Explosionen in `RuneMineBlasts`, Treffer ohne Schaden (Lockrune,
## Pechfalle, Glyphenbann) in `RuneMineMarks`. Was an Abklingzeit, Leben, Stand oder Bewegung der
## Figur hängt (Nachschub, Glyphenkreis, Minenläufer, Dichtes Feld, Letzte Reserve, Eingegraben),
## wirkt nur am Hauptzauber (`is_main`). Zustand eines Laufs.

## Meisterschaften „Flächen“ (innere Hälfte, Gedränge); `null` = keine.
var specialization: AreaSpecializationRule = null
## Ist das der Start-Zauber der Figur (nicht der gebundene Zweitzauber)? Nur dann wirken die
## Talente, die an Abklingzeit, Leben, Stand oder Bewegung der Figur hängen.
var is_main: bool = false
## So viele Minen dürfen über der Höchstzahl liegen (Minenteppich: eine ganze Linie auf einmal); der
## Aufrufer setzt es.
var extra_max_mines: int = 0

var _config: RuneMineConfig
var _field: RuneMineField = RuneMineField.new()
## Der liegende Boden der Rune Verweilen.
var _ground: EmberPuddleField = EmberPuddleField.new()
## Die Kettenzündung der zuletzt gelegten Mine (gilt für alle liegenden).
var _trap: TrapShape = TrapShape.new()
## Die Talente der zuletzt gelegten Mine (gelten für alle liegenden, wie die Kettenzündung).
var _talents: RuneMineTalents = RuneMineTalents.new()
## Die Explosionen seit dem letzten Abholen (für die Anzeige).
var _explosions: Array[AreaPulse] = []
## Nachbeben und Doppelsprung, die noch warten.
var _blasts: RuneMineBlasts = RuneMineBlasts.new()
## Lockrune, Pechfalle, Glyphenbann und die Ringe des Glyphenkreises.
var _marks: RuneMineMarks = RuneMineMarks.new()
## Wie oft der Hauptzauber gelegt hat (Glyphenkreis).
var _lay_count: int = 0
## Der Anteil am Leben der Figur beim letzten `adapt` (Letzte Reserve).
var _life_fraction: float = 1.0
## Wo die Figur steht (Minenläufer) und wie lange schon (Eingegraben).
var _figure_position: Vector2 = Vector2.INF
var _last_origin: Vector2 = Vector2.INF
var _standing_ms: float = 0.0
## Nachschub: so lange wirkt er nicht noch einmal; Minenläufer: so lange ist die Figur schneller.
var _resupply_wait_ms: float = 0.0
var _runner_left_ms: float = 0.0
## Leichenrune: wen die Explosionen dieses Bildes getroffen haben (true = nur Leichenrunen), die
## laufende Zeit und wann zuletzt Leichenrunen kamen.
var _struck_by_corpse: Dictionary[String, bool] = {}
var _clock_ms: float = 0.0
var _corpse_times: Array[float] = []


## `crit_shots_after_blink` aus den Schlüsselknoten (`AbilityEffectTally`, 0 = ohne Blinkfeuer).
static func create(config: RuneMineConfig, crit_shots_after_blink: int) -> RuneMineStartSpell:
	var spell := RuneMineStartSpell.new()
	spell._config = config
	spell._blink_crits = BlinkCritShots.create(crit_shots_after_blink)
	return spell


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.RUNE_MINE


func get_source_id() -> StringName:
	return AbilityHit.SOURCE_RUNE_MINE


func get_ability_def(abilities: DungeonAbilitiesConfig) -> AbilityDef:
	return abilities.rune_mine


func build_info(stats: EffectiveAbilityStats) -> AbilityInfo:
	return AbilityInfo.from_rune_mine(stats, get_cooldown(), get_radius(stats))


## Der Umkreis der Explosion mit diesen Werten: der der Config mal Wirkungsbereich und
## Flächen-Zuschlägen.
func get_radius(stats: EffectiveAbilityStats) -> float:
	return _config.explosion_radius_px * stats.area_factor


## Merkt den Anteil am Leben (Letzte Reserve); im Stand legt der Hauptzauber schneller
## (Eingegraben).
func adapt(stats: EffectiveAbilityStats, hp_fraction: float) -> EffectiveAbilityStats:
	_life_fraction = hp_fraction
	var factor := stats.mine_talents.get_cooldown_factor(_standing_ms) if is_main else 1.0
	return stats if factor == 1.0 else stats.with_cooldown_factor(factor)


func note_figure_position(position: Vector2) -> void:
	_figure_position = position


## Faktor auf das Tempo der Figur (Minenläufer), 1 = unverändert.
func get_move_speed_factor() -> float:
	if _runner_left_ms <= 0.0:
		return 1.0
	return 1.0 + _talents.runner_speed_percent / 100.0


## Legt im Takt, solange es Gegner gibt, gleich wie weit weg (das Ziel gibt nur die Blickrichtung
## der Cast-Animation). Abklingzeit und Salve wie bei jedem Start-Zauber. Zählt den Stand der Figur
## (Eingegraben).
func plan_cast(
	delta_ms: float,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	while_no_target: DungeonConfig.NoTargetCooldown
) -> TargetCandidate:
	_standing_ms = _standing_ms + delta_ms if origin.is_equal_approx(_last_origin) else 0.0
	_last_origin = origin
	return auto_cast.advance(delta_ms, origin, enemies, stats.with_range(INF), while_no_target)


## Legt eine Mine an `origin` (die Figur; Minenwurf: zum nächsten Gegner hin) mit einem Wurf aus
## Schaden und Krit (Nachbeben: ein zweiter). Gibt die Treffer der Minen zurück, die dadurch zünden
## (die älteste über der Höchstzahl); meist leer. Jedes n-te Legen des Hauptzaubers legt den Ring
## des Glyphenkreises.
func strike(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	_first_target_id: String,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var talents := stats.mine_talents
	_talents = talents
	_trap = stats.trap_shape
	var roll_stats := _take_roll_stats(stats)
	var is_reserve := is_main and talents.is_reserve_active(_life_fraction)
	var factor := talents.get_lay_damage_factor(is_reserve)
	var roll := _scaled(FireballDamage.roll_fireball_damage(roll_stats, rng), factor)
	var mine := RuneMine.create(_landing(origin, enemies, talents), get_radius(stats), roll)
	mine.ability_stats = stats
	mine.talent_state = RuneMineTalentState.new()
	if talents.aftershock_damage_percent > 0.0:
		mine.talent_state.aftershock_roll = _scaled(
			FireballDamage.roll_fireball_damage(roll_stats, rng), factor
		)
	if is_reserve and talents.form != RuneMineTalents.Form.TIME_BOMB:
		mine.age_ms = _get_arm_ms()
	var max_mines := (
		maxi(1, _config.max_mines + stats.trap_shape.extra_traps)
		+ (talents.extra_mines if is_main else 0)
		+ extra_max_mines
	)
	var detonated := _field.lay(mine, max_mines, _trap)
	if is_main:
		_lay_count += 1
		if talents.lays_ring(_lay_count):
			detonated.append_array(_lay_ring(mine, stats))
	return _explode_all(detonated, enemies)


## Ein Bild der Minen und des Bodens: Minen werden scharf, springen (Springmine) und zünden bei
## Berührung, nach ihrer Zeit (Zeitbombe) oder aus der Ferne (Fernzünder), samt Kette; Nachbeben
## und Doppelsprung kommen nach; der Boden der Rune Verweilen brennt; Lockrune, Pechfalle und
## Glyphenbann wirken ohne Schaden. Gibt alle Treffer zurück, der Runenmine zugeordnet.
func advance_ground(delta_ms: float, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	var talents := _talents
	_struck_by_corpse.clear()
	_clock_ms += delta_ms
	_resupply_wait_ms = maxf(0.0, _resupply_wait_ms - delta_ms)
	_runner_left_ms = maxf(0.0, _runner_left_ms - delta_ms)
	if talents.form == RuneMineTalents.Form.LEAPING:
		_leap(delta_ms, enemies, talents)
	var bodies: Array[CircleHitbox] = []
	for enemy in enemies:
		bodies.append(CircleHitbox.create(enemy.position, enemy.radius))
	var is_bomb := talents.form == RuneMineTalents.Form.TIME_BOMB
	var detonated := _field.advance(
		delta_ms,
		INF if is_bomb else _get_arm_ms(),
		talents.bomb_fuse_ms if is_bomb else 0.0,
		_config.trigger_radius_px * talents.get_trigger_factor(),
		bodies,
		_trap
	)
	detonated.append_array(_remote_detonations(enemies, talents))
	_resupply(detonated, talents)
	_note_runner(talents)
	_ground.meter_source = DamageMeterSource.create(get_source_id(), DamageMeterSource.PART_GROUND)
	var hits := AbilityHit.attribute_all(_ground.advance(delta_ms, enemies), get_source_id())
	for blast in _blasts.take_due(delta_ms):
		var blast_hits := RuneMineBlasts.hits_in(
			blast.center,
			blast.radius_px,
			blast.damage,
			blast.is_crit,
			blast.stats,
			enemies,
			specialization
		)
		_explosions.append(AreaPulse.create(blast.center, blast.radius_px, blast_hits))
		hits.append_array(_attribute(blast_hits, blast.stats))
	hits.append_array(_explode_all(detonated, enemies))
	var marks := _marks.hits_for(delta_ms, _field.get_mines(), enemies, talents, _get_arm_ms())
	hits.append_array(AbilityHit.attribute_all(marks, get_source_id()))
	return hits


func get_ground() -> Array[EmberPuddle]:
	return _ground.get_puddles()


## Die liegenden Minen, die älteste zuerst (für die Anzeige).
func get_mines() -> Array[RuneMine]:
	return _field.get_mines()


## Was die Anzeige von den Talenten wissen muss (Form, Lockrune, Zeitbombe, Pechfalle, Glyphenbann).
func get_picture() -> RuneMinePicture:
	return RuneMinePicture.create(_talents, _marks.get_ring_centers())


## Die Explosionen seit dem letzten Aufruf (Mitte, Umkreis, Treffer; für die Anzeige).
func take_explosions() -> Array[AreaPulse]:
	var explosions := _explosions
	_explosions = []
	return explosions


## Die Explosionen dieser Minen: je Gegner im Umkreis ein Treffer mit dem Schaden der Mine (samt
## Kettenzündung und Meisterschaften), Strudel zieht zur Mitte, Verweilen legt Boden. Hohlladung
## trifft den Gegner härter, der sie berührt hat; die Fesselrune hält Überlebende fest. Danach
## Nachbeben, Doppelsprung und Zweitzündung.
func _explode_all(mines: Array[RuneMine], enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for mine in mines:
		var stats := mine.ability_stats
		var talents := stats.mine_talents
		var damage := mine.get_damage(_trap)
		var toucher_id := ""
		if mine.touched_by >= 0 and mine.touched_by < enemies.size():
			toucher_id = enemies[mine.touched_by].id
		var mine_hits := RuneMineBlasts.hits_in(
			mine.position,
			mine.radius_px,
			damage,
			mine.damage_roll.is_crit,
			stats,
			enemies,
			specialization
		)
		for hit in mine_hits:
			if hit.target_id == toucher_id and talents.toucher_damage_percent > 0.0:
				hit.amount *= talents.toucher_damage_percent / 100.0
			if talents.bind_hold_ms > 0.0:
				hit.hold_ms = talents.bind_hold_ms
				hit.elite_hold_ms = talents.bind_elite_hold_ms
		if stats.area_shape.ground != null:
			_ground.spawn_sized(
				mine.position,
				mine.radius_px,
				damage,
				stats.area_shape.ground,
				stats.element,
				stats.rune_words.ground_growth_percent_per_s
			)
		_explosions.append(AreaPulse.create(mine.position, mine.radius_px, mine_hits))
		hits.append_array(_attribute(mine_hits, stats))
		_note_struck(mine, mine_hits)
		_follow_up(mine, damage, toucher_id, enemies)
	return hits


## Leichenrune (Entwicklung, PRD Karten 9.4): Für jeden, den eine Mine in diesem Bild getötet hat,
## liegt an seiner Stelle eine scharfe Mine mit dem Anteil der Entwicklung, höchstens so viele je
## Sekunde. Tote nur durch Leichenrunen zählen nur mit Kettenfeld. Ohne Leichenrune nichts.
func lay_corpse_mines(
	deaths: Array[EnemyDeath], stats: EffectiveAbilityStats, rng: RandomNumberGenerator
) -> void:
	var evolution := stats.spell_evolution
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.CORPSE_RUNE:
		return
	_corpse_times = _corpse_times.filter(func(at: float) -> bool: return _clock_ms - at < 1000.0)
	for death in deaths:
		if not _struck_by_corpse.has(death.enemy_id):
			continue
		if _struck_by_corpse[death.enemy_id] and not evolution.cascades:
			continue
		if _corpse_times.size() >= evolution.max_per_second:
			return
		_corpse_times.append(_clock_ms)
		var roll_stats := SpellCombatStats.create(
			stats.damage_per_hit * evolution.get_damage_factor(),
			stats.crit_chance,
			stats.crit_damage,
			0.0
		)
		var roll := FireballDamage.roll_fireball_damage(roll_stats, rng)
		var mine := _lay_free(death.position, get_radius(stats), roll, stats, "")
		mine.age_ms = _get_arm_ms()
		mine.talent_state.is_corpse = true


## Leichenrune: merkt, wen diese Mine getroffen hat (eine gewöhnliche Mine zählt vor einer
## Leichenrune).
func _note_struck(mine: RuneMine, mine_hits: Array[AbilityHit]) -> void:
	var is_corpse := mine.talent_state != null and mine.talent_state.is_corpse
	for hit in mine_hits:
		var was_corpse_only: bool = _struck_by_corpse.get(hit.target_id, true)
		_struck_by_corpse[hit.target_id] = was_corpse_only and is_corpse


## Was einer Explosion folgt: Nachbeben (vorgemerkt), Doppelsprung (zum nächsten Gegner außer dem,
## der sie gezündet hat) und Zweitzündung (eine neue Bombe am selben Ort); nie an einer Folge-Mine.
func _follow_up(
	mine: RuneMine, damage: float, toucher_id: String, enemies: Array[TargetCandidate]
) -> void:
	var state := mine.talent_state
	if state == null or state.is_follow_up:
		return
	var stats := mine.ability_stats
	var talents := stats.mine_talents
	if state.aftershock_roll != null:
		_blasts.add(
			mine.position,
			mine.radius_px * talents.aftershock_radius_factor,
			_scaled(state.aftershock_roll, talents.aftershock_damage_percent / 100.0),
			talents.aftershock_delay_ms,
			stats
		)
	var is_leaping := talents.form == RuneMineTalents.Form.LEAPING
	if is_leaping and talents.double_leap_damage_percent > 0.0:
		var next := _find_nearest(mine.position, enemies, talents.double_leap_radius_px, toucher_id)
		if next != null:
			_blasts.add(
				next.position,
				mine.radius_px,
				DamageRoll.create(
					damage * talents.double_leap_damage_percent / 100.0, mine.damage_roll.is_crit
				),
				mine.position.distance_to(next.position) / talents.leap_speed_px * 1000.0,
				stats
			)
	var is_bomb := talents.form == RuneMineTalents.Form.TIME_BOMB
	if is_bomb and talents.rebirth_damage_percent > 0.0:
		_lay_free(
			mine.position,
			mine.radius_px,
			_scaled(mine.damage_roll, talents.rebirth_damage_percent / 100.0),
			stats,
			""
		)


## Glyphenkreis: ein Ring kleiner Minen um `center` (eigene Höchstzahl). Gibt die Minen zurück, die
## dadurch zünden.
func _lay_ring(center: RuneMine, stats: EffectiveAbilityStats) -> Array[RuneMine]:
	var talents := stats.mine_talents
	var ring_id := _marks.add_ring(center.position)
	var roll := _scaled(center.damage_roll, talents.ring_damage_percent / 100.0)
	var detonated: Array[RuneMine] = []
	for index in talents.ring_count:
		var angle := TAU * index / talents.ring_count
		var at := center.position + Vector2.RIGHT.rotated(angle) * talents.ring_distance_px
		var small := RuneMine.create(at, talents.ring_radius_px * stats.area_factor, roll)
		small.group = RuneMineTalentState.GROUP_RING
		small.ability_stats = stats
		small.talent_state = RuneMineTalentState.new()
		small.talent_state.ring_id = ring_id
		detonated.append_array(_field.lay(small, talents.ring_max_mines, _trap))
	return detonated


## Eine Folge-Mine ohne Höchstzahl (Hälfte des Bombardements mit ihrem Ziel, neue Bombe).
func _lay_free(
	at: Vector2, radius_px: float, roll: DamageRoll, stats: EffectiveAbilityStats, target_id: String
) -> RuneMine:
	var mine := RuneMine.create(at, radius_px, roll)
	mine.group = RuneMineTalentState.GROUP_FREE
	mine.ability_stats = stats
	mine.talent_state = RuneMineTalentState.new()
	mine.talent_state.is_follow_up = true
	mine.talent_state.has_split = true
	mine.talent_state.leap_target_id = target_id
	_field.lay(mine, RuneMineTalentState.UNLIMITED, _trap)
	return mine


## Springmine: Scharfe Minen springen auf ihren Gegner zu (ohne Gegner in Reichweite bleiben sie
## liegen). Bombardement: Beim ersten Sprung teilt sich die Mine, wenn es einen zweiten Gegner gibt.
func _leap(delta_ms: float, enemies: Array[TargetCandidate], talents: RuneMineTalents) -> void:
	for mine: RuneMine in _field.get_mines().duplicate():
		var state := mine.talent_state
		if state == null or not mine.is_armed(_get_arm_ms()):
			continue
		var target := _find_by_id(enemies, state.leap_target_id)
		if target == null:
			target = _find_nearest(mine.position, enemies, talents.leap_radius_px, "")
		if target == null:
			continue
		state.leap_target_id = target.id
		if not state.has_split and talents.split_damage_percent > 0.0:
			state.has_split = true
			_split(mine, target, enemies, talents)
		mine.position = mine.position.move_toward(
			target.position, talents.leap_speed_px * delta_ms / 1000.0
		)


## Bombardement: Die Mine teilt sich in zwei mit je weniger Schaden; die Hälfte springt den
## nächsten Gegner nach `target` an. Ohne zweiten Gegner bleibt sie ganz.
func _split(
	mine: RuneMine,
	target: TargetCandidate,
	enemies: Array[TargetCandidate],
	talents: RuneMineTalents
) -> void:
	var second := _find_nearest(mine.position, enemies, talents.leap_radius_px, target.id)
	if second == null:
		return
	mine.damage_roll = _scaled(mine.damage_roll, talents.split_damage_percent / 100.0)
	var half := _lay_free(
		mine.position, mine.radius_px, mine.damage_roll, mine.ability_stats, second.id
	)
	half.age_ms = mine.age_ms


## Fernzünder: Eine scharfe Mine, die lange genug unberührt liegt, zündet, sobald ein Gegner im
## größeren Umkreis ist, und trifft so weit. Mit der Zeitbombe ohne Wirkung.
func _remote_detonations(
	enemies: Array[TargetCandidate], talents: RuneMineTalents
) -> Array[RuneMine]:
	var detonated: Array[RuneMine] = []
	if talents.remote_idle_ms <= 0.0 or talents.form == RuneMineTalents.Form.TIME_BOMB:
		return detonated
	for mine: RuneMine in _field.get_mines().duplicate():
		if mine.age_ms < _get_arm_ms() + talents.remote_idle_ms:
			continue
		var reach := mine.radius_px * talents.remote_radius_factor
		for enemy in enemies:
			if PulseWave.get_gap(mine.position, enemy.position, enemy.radius) <= reach:
				mine.radius_px = reach
				detonated.append_array(_field.detonate(mine, _trap))
				break
	return detonated


## Nachschub (nur am Hauptzauber): Zündet eine Mine durch Berührung, ist die Abklingzeit um.
func _resupply(detonated: Array[RuneMine], talents: RuneMineTalents) -> void:
	if not is_main or talents.resupply_lockout_ms <= 0.0 or _resupply_wait_ms > 0.0:
		return
	for mine in detonated:
		if mine.touched_by >= 0:
			get_cooldown().shorten(get_cooldown().get_remaining_ms())
			_resupply_wait_ms = talents.resupply_lockout_ms
			return


## Minenläufer (nur am Hauptzauber): Steht die Figur auf einer eigenen scharfen Mine, läuft sie eine
## Weile schneller.
func _note_runner(talents: RuneMineTalents) -> void:
	if not is_main or talents.runner_speed_percent <= 0.0 or _figure_position == Vector2.INF:
		return
	var reach := _config.trigger_radius_px * talents.get_trigger_factor()
	for mine in _field.get_mines():
		if mine.is_armed(_get_arm_ms()) and mine.position.distance_to(_figure_position) <= reach:
			_runner_left_ms = talents.runner_duration_ms
			return


## Minenwurf: Die Mine landet bis zur Weite zum nächsten Gegner hin; ohne Talent an `origin`.
static func _landing(
	origin: Vector2, enemies: Array[TargetCandidate], talents: RuneMineTalents
) -> Vector2:
	if talents.throw_range_px <= 0.0:
		return origin
	var nearest := Targeting.find_nearest_target(origin, enemies, INF)
	if nearest == null:
		return origin
	return origin.move_toward(nearest.position, talents.throw_range_px)


## Zeit, bis eine Mine scharf ist: die der Config mal Scharfmachen (Zauberkarte, `TrapShape`).
func _get_arm_ms() -> float:
	return _config.arm_ms * _trap.get_arm_factor()


## Der nächste Gegner höchstens `radius_px` von `center`, außer `except_id`; `null` = keiner.
static func _find_nearest(
	center: Vector2, enemies: Array[TargetCandidate], radius_px: float, except_id: String
) -> TargetCandidate:
	var nearest: TargetCandidate = null
	var nearest_distance := radius_px
	for enemy in enemies:
		var distance := center.distance_to(enemy.position)
		if enemy.id != except_id and distance <= nearest_distance:
			nearest = enemy
			nearest_distance = distance
	return nearest


static func _find_by_id(enemies: Array[TargetCandidate], enemy_id: String) -> TargetCandidate:
	if enemy_id.is_empty():
		return null
	for enemy in enemies:
		if enemy.id == enemy_id:
			return enemy
	return null


static func _scaled(roll: DamageRoll, factor: float) -> DamageRoll:
	return DamageRoll.create(roll.damage * factor, roll.is_crit)
