# gdlint: disable=max-public-methods
# (bis die alten Fähigkeiten entfernt sind)
class_name WarlockBossState
extends RefCounted
## Der Warlock als Entscheidung (`WarlockBoss` in warlock.behavior.ts in TheIdle, ohne Pixi): Leben,
## Phase, Bewegung und die drei Fähigkeiten. Er ist der Koordinator; jede Mechanik steht in ihrer
## eigenen Klasse (`BossMover`, `WarlockBoltAbility`, `WarlockWaveAbility`, `WarlockPillarAbility`,
## `WarlockAnimation`), hier läuft nur ihre Reihenfolge. Die Szene (`WarlockBoss`) zeigt ihn.
## Zustand eines Echtzeit-Laufs: Er gehört nie in den Spielstand, der Kampf endet mit einem
## Ergebnis.
##
## Phasen sind additiv und einseitig (PRD Abschnitt 4): Wer Phase 3 erreicht hat, behält die
## Mechaniken von Phase 1 und 2. Der Wechsel richtet sich nach dem Leben in Prozent, es zählt die
## höchste erreichte Phase, und er wird erst in `advance` geprüft (wie `advancePhase` in der
## Referenz), nicht beim Schaden. Alle Zahlen stehen in der `WarlockGameplayConfig` (Balancing) und
## der `WarlockVisualConfig` (Optik und Hitbox).

var _gameplay: WarlockGameplayConfig
var _visual: WarlockVisualConfig
var _hp: float
var _phase: BossPhase.Phase = BossPhase.Phase.ONE
var _mover: BossMoverState
var _orbs: ArcaneOrbAbility
var _wall: SweepWallAbility
var _beams: RotatingBeamsAbility
var _bolts: WarlockBoltAbility
var _waves: WarlockWaveAbility
var _pillars: WarlockPillarAbility
var _animation: WarlockAnimation = WarlockAnimation.new()


## Ein neuer Boss mit vollem Leben in Phase 1 auf dieser Position (Mitte des Körpers). Der Generator
## würfelt den ersten Abstand des Geschosses (ein Wurf, wie der Konstruktor der Referenz).
static func create(
	gameplay: WarlockGameplayConfig,
	visual: WarlockVisualConfig,
	start_position: Vector2,
	rng: RandomNumberGenerator
) -> WarlockBossState:
	var boss := WarlockBossState.new()
	boss._gameplay = gameplay
	boss._visual = visual
	boss._hp = gameplay.max_hp
	boss._mover = BossMoverState.create_at(start_position)
	boss._orbs = ArcaneOrbAbility.create(gameplay.arcane_orb)
	boss._wall = SweepWallAbility.create(gameplay.sweep_wall)
	boss._beams = RotatingBeamsAbility.create(gameplay.rotating_beams)
	boss._bolts = WarlockBoltAbility.create(gameplay.bolt, rng)
	boss._waves = WarlockWaveAbility.create(gameplay.wave, visual)
	boss._pillars = WarlockPillarAbility.create(gameplay.pillars, visual)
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
	_hp = maxf(0.0, _hp - amount * _beams.get_damage_taken_multiplier())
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


## Die Arkankugel als Fähigkeit: Kugeln in der Luft und die Zeit bis zum nächsten Zauber (nur
## lesen; den Takt führt allein `advance`).
func get_orb_ability() -> ArcaneOrbAbility:
	return _orbs


## Die Feuerwand als Fähigkeit: Zustand, Seite und Rechtecke der Wand (nur lesen; den Takt führt
## allein `advance`).
func get_sweep_wall_ability() -> SweepWallAbility:
	return _wall


## Das Strahlenkreuz als Fähigkeit: Zustand, Winkel und Rechtecke der Strahlen und die Sichtbarkeit
## des Boss (nur lesen; den Takt führt allein `advance`).
func get_rotating_beams_ability() -> RotatingBeamsAbility:
	return _beams


## Kann der Boss getroffen werden? Nicht, solange er für das Strahlenkreuz ausblendet oder der
## Bodenkreis in der Mitte allein glüht: Feuerbälle fliegen dann durch (und zählen als Fehlschuss),
## und es gibt keinen Kontaktschaden.
func is_targetable() -> bool:
	return _beams.is_boss_targetable()


## Das Geschoss als Fähigkeit: Die Szene liest daraus die Geschosse in der Luft und die Zeit bis zum
## nächsten (nur lesen; den Takt führt allein `advance`).
func get_bolt_ability() -> WarlockBoltAbility:
	return _bolts


## Die Welle als Fähigkeit: Wellen unterwegs und ihre Rechtecke; nur ab Phase 2 gibt es welche (nur
## lesen).
func get_wave_ability() -> WarlockWaveAbility:
	return _waves


## Die Feuersäulen als Fähigkeit: Säulen in Warnung oder Schaden, Ausklingen und ihre Ellipsen; nur
## ab Phase 3 gibt es welche (nur lesen).
func get_pillar_ability() -> WarlockPillarAbility:
	return _pillars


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


## Steht der Boss gerade still, weil das nächste Geschoss gleich kommt (Telegraph)?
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


## Die Fähigkeiten dieser Phase: das Geschoss immer, die Welle ab Phase 2, die Säulen ab Phase 3.
## Gibt ihren Schaden an der Figur zurück.
func _advance_abilities(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> float:
	var interval_divisor := _get_ability_interval_divisor()
	# Während der Feuerwand und des Strahlenkreuzes startet keine andere Fähigkeit (die Kugeln in der
	# Luft fliegen weiter), die beiden laufen nie zugleich, und beide warten, bis ein Zauber der Kugel
	# fertig ist.
	var damage_to_player := _collect(
		_wall.advance(
			delta_ms,
			player,
			arena_size,
			_get_cooldown_multiplier(),
			_get_telegraph_multiplier(),
			not _orbs.is_casting() and not _beams.is_active(),
			_gameplay.sweep_wall.is_available_in(_phase, is_enraged()),
			rng
		)
	)
	damage_to_player += _collect(
		_beams.advance(
			delta_ms,
			_mover.position,
			player,
			arena_size,
			_get_cooldown_multiplier(),
			_get_telegraph_multiplier(),
			not _orbs.is_casting() and not _wall.is_active(),
			_gameplay.rotating_beams.is_available_in(_phase, is_enraged()),
			rng
		)
	)
	if _beams.consume_arrival():
		_mover = BossMoverState.create_at(arena_size / 2.0)
	_animation.is_cast_held = _beams.is_holding_the_cast()
	damage_to_player += _collect(
		_orbs.advance(
			delta_ms,
			_mover.position,
			player,
			arena_size,
			_get_cooldown_multiplier(),
			_get_cast_release_delay_ms(),
			not _wall.is_active() and not _beams.is_active(),
			_gameplay.arcane_orb.is_available_in(_phase, is_enraged())
		)
	)
	damage_to_player += _collect(
		_bolts.advance(delta_ms, _mover.position, player, arena_size, interval_divisor, rng)
	)
	if _phase >= BossPhase.Phase.TWO:
		damage_to_player += _collect(
			_waves.advance(delta_ms, _mover.position, player, arena_size, interval_divisor)
		)
	if _phase >= BossPhase.Phase.THREE:
		damage_to_player += _collect(
			_pillars.advance(delta_ms, player, arena_size, interval_divisor, rng)
		)
	return damage_to_player


## Ein Geschoss oder eine Welle löst den Zauber aus (`triggerCast` in `spawnFrostbolt` und
## `spawnWaterWave`); die Säulen tun es nicht. Gibt den Schaden zurück.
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


## Der Teiler der alten Fähigkeiten: Abstände geteilt durch ihn = Abstände mal Abkling-Faktor.
func _get_ability_interval_divisor() -> float:
	return 1.0 / _get_cooldown_multiplier()


## Die Bewegung: Ist das nächste Geschoss in höchstens `telegraph_duration_s` fällig, bremst der
## Boss und steht still (`shouldTelegraph`), damit der Schuss lesbar ist. Der Radius seiner Hitbox
## gilt für den Rand der Arena und als Abstand zur Figur.
func _move(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> void:
	# Während des Strahlenkreuzes bewegt sich der Boss nicht.
	if _beams.is_active():
		_mover = BossMoverState.create_at(_mover.position)
		return
	var should_telegraph := (
		_bolts.get_ms_until_next_bolt() <= _gameplay.telegraph_duration_s * 1000.0
	)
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
## Der Eintritt in Phase 3 löst einmal einen Zauber aus (der einmalige Einleitungs-Cast: Die
## einzelnen Säulen lösen ihn danach nicht mehr aus).
func _advance_phase() -> void:
	var phase_before := _phase
	_phase = BossPhase.advance(_phase, get_hp_fraction(), _gameplay.get_phase_thresholds())
	if _phase != phase_before and _phase == BossPhase.Phase.THREE:
		_animation.trigger_cast()
