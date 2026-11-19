class_name WarlockBossState
extends RefCounted
## Der Warlock als Entscheidung (`WarlockBoss` in warlock.behavior.ts in TheIdle, ohne Pixi, dazu
## PRD Warlock-Mechaniken): Leben, Phase, Bewegung und die drei Angriffe. Er ist der Koordinator;
## jede Mechanik steht in ihrer eigenen Klasse (`BossMover`, `WarlockAttacks`, `WarlockAnimation`),
## hier läuft nur ihre Reihenfolge und ihre Sperre: Während Feuerwand und Strahlenkreuz startet
## keine andere Fähigkeit, die beiden laufen nie zugleich. Die Szene (`WarlockBoss`) zeigt ihn.
## Zustand eines Echtzeit-Laufs: Er gehört nie in den Spielstand, der Kampf endet mit einem
## Ergebnis.
##
## Phasen sind additiv und einseitig: Wer die Wut erreicht hat, behält die Mechaniken der
## Phasen davor, und die Wut gibt alle Angriffe frei. Der Wechsel richtet sich nach dem Leben in
## Prozent, es zählt die höchste erreichte Phase, und er wird erst in `advance` geprüft (wie
## `advancePhase` in der Referenz), nicht beim Schaden. Alle Zahlen stehen in der
## `WarlockGameplayConfig` (Balancing) und der `WarlockVisualConfig` (Optik und Hitbox).

## Entscheidet je Mechanik, ob ihr Treffer die Figur erreicht (nur die Balancing-Simulation setzt
## einen; `null` = jeder Treffer zählt, wie im Spiel).
var hit_filter: PlayerHitFilter = null

var _gameplay: WarlockGameplayConfig
var _visual: WarlockVisualConfig
var _hp: float
var _max_hp: float
var _miss_heal_multiplier: float = 1.0
var _phase: BossPhase.Phase = BossPhase.Phase.ONE
var _mover: BossMoverState
var _attacks: WarlockAttacks
var _animation: WarlockAnimation = WarlockAnimation.new()
var _second_wall_countdown_ms: float = -1.0
var _big_pause_ms: float = 0.0
var _last_big_was_wall: bool = false


## Ein neuer Boss mit vollem Leben in Phase 1 auf dieser Position (Mitte des Körpers). Die Stufe
## des Kampfs (PRD Balancing-Leiter 7) gibt Faktoren auf das Leben und die Heilung bei Fehlschuss.
static func create(
	gameplay: WarlockGameplayConfig,
	visual: WarlockVisualConfig,
	start_position: Vector2,
	hp_multiplier: float = 1.0,
	miss_heal_multiplier: float = 1.0
) -> WarlockBossState:
	var boss := WarlockBossState.new()
	boss._gameplay = gameplay
	boss._visual = visual
	boss._max_hp = gameplay.max_hp * hp_multiplier
	boss._miss_heal_multiplier = miss_heal_multiplier
	boss._hp = boss._max_hp
	boss._mover = BossMoverState.create_at(start_position)
	boss._attacks = WarlockAttacks.create(gameplay)
	return boss


func get_hp() -> float:
	return _hp


func get_max_hp() -> float:
	return _max_hp


## Das Leben als Bruchteil des vollen Lebens (0 bis 1; `hpFraction`).
func get_hp_fraction() -> float:
	return _hp / _max_hp


## Ist das Leben aufgebraucht (`isDefeated`)?
func is_defeated() -> bool:
	return _hp <= 0.0


func get_phase() -> BossPhase.Phase:
	return _phase


## Ist die Wut ausgelöst? Sie beginnt einmal beim Lebensanteil `enrage_hp_ratio` (Phase 3) und
## bleibt bis zum Ende des Kampfes.
func is_enraged() -> bool:
	return _phase == BossPhase.Phase.THREE


## Die Mitte des Körpers (die Position der Logik, der Anker im Bild).
func get_position() -> Vector2:
	return _mover.position


## Der Kollisionskreis: Er gilt für Kontaktschaden und Treffer des Feuerballs.
func get_hitbox() -> CircleHitbox:
	return WarlockShapes.get_boss_hitbox(_mover.position, _visual)


## Schaden am Boss (`takeDamage`): Das Leben sinkt höchstens bis 0, und der Boss reagiert (die
## Treffer-Reaktion, außer er zaubert gerade oder die letzte war vor weniger als
## `hurt_cooldown_ms`).
func take_damage(amount: float) -> void:
	_hp = maxf(0.0, _hp - amount * get_damage_taken_multiplier())
	_animation.trigger_hurt(_visual.hurt_cooldown_ms)


## Mit welchem Faktor ein Treffer den Boss gerade trifft: der des Strahlenkreuzes, in der Wut dazu
## weniger, solange das Strahlenkreuz läuft.
func get_damage_taken_multiplier() -> float:
	var enrage_factor := 1.0
	if is_enraged() and _attacks.beams.is_active():
		enrage_factor = _gameplay.rotating_beams.enrage_damage_taken_multiplier
	return _attacks.beams.get_damage_taken_multiplier() * enrage_factor


## Heilt den Boss (`heal`), höchstens bis zum vollen Leben. Ein besiegter Boss wird nicht geheilt.
func heal(amount: float) -> void:
	if is_defeated():
		return
	_hp = minf(_max_hp, _hp + amount)


## Heilung bei Fehlschuss (`healOnPlayerMiss`): `miss_count` Feuerbälle haben in diesem Frame die
## Arena verlassen, ohne zu treffen; jeder heilt `miss_heal_percent_of_max_hp` Prozent des vollen
## Lebens, mehrere summieren sich. Gilt in jeder Phase.
func heal_on_player_miss(miss_count: int) -> void:
	if miss_count <= 0:
		return
	var heal_per_miss := (
		_gameplay.miss_heal_percent_of_max_hp / 100.0 * _max_hp * _miss_heal_multiplier
	)
	heal(heal_per_miss * miss_count)


## Die Angriffe (Arkankugel, Feuerwand, Strahlenkreuz): Die Szene liest daraus, was sie zeigt (nur
## lesen; den Takt führt allein `advance`).
func get_attacks() -> WarlockAttacks:
	return _attacks


## Setzt das Leben auf die Schwelle der Wut, wenn es noch darüber liegt (Debug-Taste "Enrage
## jetzt"): Die Wut beginnt dann im nächsten Schritt von `advance`, wie bei einem Treffer. Ein Boss,
## der schon darunter ist, bleibt, wie er ist.
func force_enrage() -> void:
	_hp = minf(_hp, _gameplay.phases.enrage_hp_ratio * _max_hp)


## Kann der Boss getroffen werden? Nicht, solange er für das Strahlenkreuz ausblendet oder der
## Bodenkreis in der Mitte allein glüht: Feuerbälle fliegen dann durch (und zählen als Fehlschuss),
## und es gibt keinen Kontaktschaden.
func is_targetable() -> bool:
	return _attacks.beams.is_boss_targetable()


## Die Animationszustände und der Blick: Die Szene liest daraus Zustand, Blickrichtung und den
## Neustart des Bildes (`consume_restart`); alles andere führt allein `advance`.
func get_animation() -> WarlockAnimation:
	return _animation


## Hält der Boss das erste Laufbild (PRD: im Stand kein Idle)? Ja, wenn er läuft, aber stillsteht.
func is_holding_first_frame() -> bool:
	return _animation.is_holding_first_frame(_mover.velocity, _visual.stationary_speed_threshold)


## Die Geschwindigkeit der Bewegung in Einheiten pro Sekunde.
func get_velocity() -> Vector2:
	return _mover.velocity


## Steht der Boss gerade still, weil die nächste Arkankugel gleich kommt (Telegraph)?
func is_telegraphing() -> bool:
	return _mover.mode == BossMoverState.Mode.TELEGRAPHING


## Ein Frame des Boss (`update`). `delta_ms` ist das auf `max_frame_delta_ms` gedeckelte Delta,
## `player` die Hitbox der Figur. Gibt den gesamten Schaden an der Figur in diesem Frame zurück; ihn
## wendet der Aufrufer an.
##
## Reihenfolge wie in der Referenz: erst die Bewegung (mit Telegraph), dann der Phasenwechsel, dann
## die Uhr der Animationszustände, dann die Fähigkeiten (sie starten auf der Position, die der Boss
## nach der Bewegung hat, und lösen den Zauber aus), zuletzt der Blick.
func advance(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> float:
	_move(delta_ms, player, arena_size, rng)
	_advance_phase()
	_animation.advance(
		delta_ms,
		_visual.get_cast_duration_ms() / _get_cast_speed_multiplier(),
		_visual.get_hurt_duration_ms()
	)

	var damage_to_player := _advance_abilities(delta_ms, player, arena_size, rng)
	_animation.resolve_facing(
		_mover.position,
		player.center,
		_mover.velocity.x,
		_visual.facing,
		_visual.stationary_speed_threshold
	)
	return damage_to_player


## Die Angriffe: Feuerwand, Strahlenkreuz, Arkankugel, in dieser Reihenfolge (die Sperren der großen
## Mechaniken gelten für alles, was nach ihnen kommt). Gibt ihren Schaden an der Figur zurück.
func _advance_abilities(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> float:
	# Die Kugel startet nur, wenn weder Feuerwand noch Strahlenkreuz laufen (Kugeln in der Luft fliegen
	# weiter). Die beiden großen Mechaniken warten auf einen Zauber der Kugel und auf die Pause nach
	# der letzten; nur in der Wut dürfen sie sich überschneiden (dann kommt die Wand während des
	# Kreuzes).
	# Die Pause gilt nur, wenn nichts läuft; während einer großen Mechanik darf in der Wut die andere
	# beginnen.
	var is_big_running := _is_wall_busy() or _attacks.beams.is_active()
	var can_start_big := (_big_pause_ms <= 0.0 or is_big_running) and not _attacks.orbs.is_casting()
	var damage_to_player := PlayerHitFilter.apply(
		hit_filter,
		CombatMechanic.Kind.FIRE_WALL,
		_advance_walls(delta_ms, player, arena_size, rng, can_start_big)
	)
	var beams_damage := _collect(
		_attacks.beams.advance(
			delta_ms,
			_mover.position,
			player,
			arena_size,
			_get_cooldown_multiplier(),
			_get_telegraph_multiplier(),
			can_start_big and (is_enraged() or not _is_wall_busy()) and not _wall_has_turn(),
			_gameplay.rotating_beams.is_available_in(_phase, is_enraged()),
			rng,
			_get_beams_rotation_multiplier()
		)
	)
	damage_to_player += PlayerHitFilter.apply(
		hit_filter, CombatMechanic.Kind.ROTATING_BEAMS, beams_damage
	)
	if _attacks.beams.is_active():
		_last_big_was_wall = false
	if _attacks.beams.consume_arrival():
		_mover = BossMoverState.create_at(arena_size / 2.0)
	_animation.is_cast_held = _attacks.beams.is_holding_the_cast()
	var orbs_damage := _collect(
		_attacks.orbs.advance(
			delta_ms,
			_mover.position,
			player,
			arena_size,
			_get_cooldown_multiplier(),
			_get_cast_release_delay_ms(),
			not _is_wall_busy() and not _attacks.beams.is_active(),
			_gameplay.arcane_orb.is_available_in(_phase, is_enraged())
		)
	)
	damage_to_player += PlayerHitFilter.apply(
		hit_filter, CombatMechanic.Kind.ARCANE_ORB, orbs_damage
	)
	_update_big_pause(delta_ms)
	return damage_to_player


## Die Feuerwand und, in der Wut, die zweite von der Gegenseite: Sie startet `second_wall_delay_s`
## nach der ersten und kann zugleich mit ihr unterwegs sein.
func _advance_walls(
	delta_ms: float,
	player: CircleHitbox,
	arena_size: Vector2,
	rng: RandomNumberGenerator,
	can_start_big: bool
) -> float:
	var wall_config := _gameplay.sweep_wall
	var can_start_wall := (
		can_start_big
		and not _attacks.wall_second.is_active()
		and _second_wall_countdown_ms < 0.0
		and (is_enraged() or not _attacks.beams.is_active())
		and not (
			_last_big_was_wall
			and _is_waiting(
				_attacks.beams.get_ms_until_next_cast(),
				_gameplay.rotating_beams.is_available_in(_phase, is_enraged())
			)
		)
	)
	var first_tick := _attacks.wall.advance(
		delta_ms,
		player,
		arena_size,
		_get_cooldown_multiplier(),
		_get_telegraph_multiplier(),
		can_start_wall,
		wall_config.is_available_in(_phase, is_enraged()),
		rng
	)
	if first_tick.did_cast:
		_last_big_was_wall = true
	if (
		first_tick.did_cast
		and _phase == BossPhase.Phase.TWO
		and wall_config.second_wall_in_phase_two
	):
		# Der Schritt des Zaubers zählt nicht mit: Die zweite Wand beginnt genau nach der Verzögerung.
		_second_wall_countdown_ms = wall_config.second_wall_delay_s * 1000.0 + delta_ms
	var damage := _collect(first_tick)

	if _second_wall_countdown_ms >= 0.0:
		_second_wall_countdown_ms -= delta_ms
		if _second_wall_countdown_ms <= 0.0:
			_second_wall_countdown_ms = -1.0
			var other_side := (
				SweepWallAbility.Origin.RIGHT
				if _attacks.wall.get_origin() == SweepWallAbility.Origin.LEFT
				else SweepWallAbility.Origin.LEFT
			)
			_attacks.wall_second.request_cast_from(other_side)
	damage += _collect(
		_attacks.wall_second.advance(
			delta_ms,
			player,
			arena_size,
			_get_cooldown_multiplier(),
			_get_telegraph_multiplier(),
			true,
			false,
			rng
		)
	)
	return damage


## Wartet eine Fähigkeit seit ihrem Ablauf darauf, dass sie starten darf (Uhr bei 0, Phase frei)?
func _is_waiting(ms_until_next_cast: float, is_available: bool) -> bool:
	return is_available and ms_until_next_cast <= 0.0


## Hat die Feuerwand Vorrang vor dem Strahlenkreuz? Ja, wenn zuletzt das Kreuz dran war und die Wand
## wartet: So lösen sie sich ab, und keine verhungert, wenn beide zugleich bereit sind.
func _wall_has_turn() -> bool:
	var wall_waits := _is_waiting(
		_attacks.wall.get_ms_until_next_cast(),
		_gameplay.sweep_wall.is_available_in(_phase, is_enraged())
	)
	return wall_waits and not _last_big_was_wall


## Läuft eine der beiden Wände oder wartet die zweite noch auf ihren Beginn?
func _is_wall_busy() -> bool:
	return (
		_attacks.wall.is_active()
		or _attacks.wall_second.is_active()
		or _second_wall_countdown_ms >= 0.0
	)


## Nach Feuerwand und Strahlenkreuz beginnt eine Pause, in der keine der beiden neu startet: Sonst
## lösten sie sich ab, und die Arkankugel käme nie zum Zug.
func _update_big_pause(delta_ms: float) -> void:
	if _is_wall_busy() or _attacks.beams.is_active():
		_big_pause_ms = _gameplay.pause_after_big_mechanic_s * 1000.0
		return
	_big_pause_ms = maxf(0.0, _big_pause_ms - delta_ms)


## Das Drehtempo des Strahlenkreuzes, das jetzt beginnt: in der Wut schneller.
func _get_beams_rotation_multiplier() -> float:
	if is_enraged():
		return _gameplay.rotating_beams.enrage_rotation_multiplier
	return 1.0


## Ein Angriff, der beginnt, lässt den Boss zaubern (Arkankugel beim Zauber, Feuerwand beim Beginn
## der Vorwarnung, Strahlenkreuz bei der Ankunft in der Mitte). Gibt den Schaden zurück.
func _collect(tick: WarlockAbilityTick) -> float:
	if tick.did_cast:
		_animation.trigger_cast()
	return tick.damage_to_player


## Die Wut, Teil 1: Abstände und Abklingzeiten der Fähigkeiten gelten mal diesem Faktor (kleiner als
## 1 = öfter); ohne Wut 1 (keine Änderung).
func _get_cooldown_multiplier() -> float:
	if is_enraged():
		return _gameplay.phases.enrage_cooldown_multiplier
	return 1.0


## Die Wut, Teil 2: Vorwarnzeiten der Fähigkeiten gelten mal diesem Faktor; ohne Wut 1.
func _get_telegraph_multiplier() -> float:
	if is_enraged():
		return _gameplay.phases.enrage_telegraph_multiplier
	return 1.0


## Die Wut, Teil 3: Die Cast-Animation läuft mit diesem Tempo (größer als 1 = schneller); ohne Wut
## 1.
func _get_cast_speed_multiplier() -> float:
	if is_enraged():
		return _gameplay.phases.enrage_cast_speed_multiplier
	return 1.0


## Die Zeit vom Beginn des Zaubers bis zum Freisetzungsbild: In der Wut zaubert der Boss schneller,
## das Bild kommt also früher.
func _get_cast_release_delay_ms() -> float:
	return _visual.get_cast_release_delay_ms() / _get_cast_speed_multiplier()


## Die Wut, Teil 4 (`enrageMovementSpeedMultiplier`): multipliziert die Geschwindigkeit der
## Bewegung, unabhängig von den Faktoren der Fähigkeiten; ohne Wut 1.
func _get_movement_speed_multiplier() -> float:
	if is_enraged():
		return _gameplay.phases.enrage_movement_speed_multiplier
	return 1.0


## Kommt die nächste Arkankugel gleich (in höchstens `telegraph_duration_s`, mal dem Faktor der Wut)
## oder zaubert der Boss sie gerade? Nur, solange die Phase die Kugel freigibt.
func _is_orb_about_to_fly() -> bool:
	if not _gameplay.arcane_orb.is_available_in(_phase, is_enraged()):
		return false
	if _attacks.orbs.is_casting():
		return true
	var window_ms := _gameplay.telegraph_duration_s * 1000.0 * _get_telegraph_multiplier()
	var ms_until_cast := _attacks.orbs.get_ms_until_next_cast()
	return ms_until_cast > 0.0 and ms_until_cast <= window_ms


## Die Bewegung: Ist die nächste Arkankugel gleich fällig oder gerade im Zauber, bremst der Boss und
## steht still (`shouldTelegraph`), damit der Schuss lesbar ist. Der Radius seiner Hitbox gilt für
## den Rand der Arena und als Abstand zur Figur.
func _move(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> void:
	# Während des Strahlenkreuzes bewegt sich der Boss nicht.
	if _attacks.beams.is_active():
		_mover = BossMoverState.create_at(_mover.position)
		return
	var should_telegraph := _is_orb_about_to_fly()
	_mover = BossMover.tick(
		_mover,
		delta_ms,
		arena_size,
		WarlockShapes.get_boss_radius(_visual),
		player,
		_gameplay.movement,
		_get_movement_speed_multiplier(),
		should_telegraph,
		rng
	)


## Wechselt die Phase, wenn das Leben die nächste Schwelle erreicht hat (`advancePhase`): einseitig,
## die höchste erreichte Phase zählt, ein großer Treffer darf Phasen überspringen.
##
## Der Eintritt in die Wut löst einmal einen Zauber aus (der einmalige Einleitungs-Cast).
func _advance_phase() -> void:
	var phase_before := _phase
	_phase = BossPhase.advance(_phase, get_hp_fraction(), _gameplay.get_phase_thresholds())
	if _phase != phase_before and _phase == BossPhase.Phase.THREE:
		_animation.trigger_cast()
