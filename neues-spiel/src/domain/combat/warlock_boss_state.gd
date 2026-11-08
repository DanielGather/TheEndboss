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

var _gameplay: WarlockGameplayConfig
var _visual: WarlockVisualConfig
var _hp: float
var _phase: BossPhase.Phase = BossPhase.Phase.ONE
var _mover: BossMoverState
var _attacks: WarlockAttacks
var _animation: WarlockAnimation = WarlockAnimation.new()


## Ein neuer Boss mit vollem Leben in Phase 1 auf dieser Position (Mitte des Körpers).
static func create(
	gameplay: WarlockGameplayConfig, visual: WarlockVisualConfig, start_position: Vector2
) -> WarlockBossState:
	var boss := WarlockBossState.new()
	boss._gameplay = gameplay
	boss._visual = visual
	boss._hp = gameplay.max_hp
	boss._mover = BossMoverState.create_at(start_position)
	boss._attacks = WarlockAttacks.create(gameplay)
	return boss


func get_hp() -> float:
	return _hp


func get_max_hp() -> float:
	return _gameplay.max_hp


## Das Leben als Bruchteil des vollen Lebens (0 bis 1; `hpFraction`).
func get_hp_fraction() -> float:
	return _hp / _gameplay.max_hp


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
	# In der Wut ist der Warlock unverwundbar, solange das Strahlenkreuz läuft.
	if is_enraged() and _gameplay.rotating_beams.enrage_immune and _attacks.beams.is_active():
		return
	_hp = maxf(0.0, _hp - amount * _attacks.beams.get_damage_taken_multiplier())
	_animation.trigger_hurt(_visual.hurt_cooldown_ms)


## Heilt den Boss (`heal`), höchstens bis zum vollen Leben. Ein besiegter Boss wird nicht geheilt.
func heal(amount: float) -> void:
	if is_defeated():
		return
	_hp = minf(_gameplay.max_hp, _hp + amount)


## Heilung bei Fehlschuss (`healOnPlayerMiss`): `miss_count` Feuerbälle haben in diesem Frame die
## Arena verlassen, ohne zu treffen; jeder heilt `miss_heal_percent_of_max_hp` Prozent des vollen
## Lebens, mehrere summieren sich. Gilt in jeder Phase.
func heal_on_player_miss(miss_count: int) -> void:
	if miss_count <= 0:
		return
	var heal_per_miss := (_gameplay.miss_heal_percent_of_max_hp / 100.0) * _gameplay.max_hp
	heal(heal_per_miss * miss_count)


## Die Angriffe (Arkankugel, Feuerwand, Strahlenkreuz): Die Szene liest daraus, was sie zeigt (nur
## lesen; den Takt führt allein `advance`).
func get_attacks() -> WarlockAttacks:
	return _attacks


## Setzt das Leben auf die Schwelle der Wut, wenn es noch darüber liegt (Debug-Taste "Enrage
## jetzt"): Die Wut beginnt dann im nächsten Schritt von `advance`, wie bei einem Treffer. Ein Boss,
## der schon darunter ist, bleibt, wie er ist.
func force_enrage() -> void:
	_hp = minf(_hp, _gameplay.phases.enrage_hp_ratio * _gameplay.max_hp)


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
	# Während der Feuerwand und des Strahlenkreuzes startet keine andere Fähigkeit (die Kugeln in der
	# Luft fliegen weiter), die beiden laufen nie zugleich, und beide warten, bis ein Zauber der Kugel
	# fertig ist.
	var damage_to_player := _collect(
		_attacks.wall.advance(
			delta_ms,
			player,
			arena_size,
			_get_cooldown_multiplier(),
			_get_telegraph_multiplier(),
			not _attacks.orbs.is_casting() and not _attacks.beams.is_active(),
			_gameplay.sweep_wall.is_available_in(_phase, is_enraged()),
			rng,
			is_enraged() and _gameplay.sweep_wall.enrage_second_wall
		)
	)
	damage_to_player += _collect(
		_attacks.beams.advance(
			delta_ms,
			_mover.position,
			player,
			arena_size,
			_get_cooldown_multiplier(),
			_get_telegraph_multiplier(),
			not _attacks.orbs.is_casting() and not _attacks.wall.is_active(),
			_gameplay.rotating_beams.is_available_in(_phase, is_enraged()),
			rng
		)
	)
	if _attacks.beams.consume_arrival():
		_mover = BossMoverState.create_at(arena_size / 2.0)
	_animation.is_cast_held = _attacks.beams.is_holding_the_cast()
	damage_to_player += _collect(
		_attacks.orbs.advance(
			delta_ms,
			_mover.position,
			player,
			arena_size,
			_get_cooldown_multiplier(),
			_get_cast_release_delay_ms(),
			not _attacks.wall.is_active() and not _attacks.beams.is_active(),
			_gameplay.arcane_orb.is_available_in(_phase, is_enraged())
		)
	)
	return damage_to_player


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
