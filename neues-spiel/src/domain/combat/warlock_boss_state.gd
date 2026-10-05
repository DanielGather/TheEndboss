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
var _bolts: WarlockBoltAbility
var _waves: WarlockWaveAbility
var _pillars: WarlockPillarAbility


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


## Die Mitte des Körpers (die Position der Logik, der Anker im Bild).
func get_position() -> Vector2:
	return _mover.position


## Der Kollisionskreis: Er gilt für Kontaktschaden und Treffer des Feuerballs.
func get_hitbox() -> CircleHitbox:
	return WarlockShapes.get_boss_hitbox(_mover.position, _visual)


## Schaden am Boss (`takeDamage`): Das Leben sinkt höchstens bis 0.
func take_damage(amount: float) -> void:
	_hp = maxf(0.0, _hp - amount)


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


## Wie lange es bis zum nächsten Geschoss dauert, in Millisekunden.
func get_ms_until_next_bolt() -> float:
	return _bolts.get_ms_until_next_bolt()


## Die Geschosse in der Luft (eine Kopie).
func get_bolts() -> Array[WarlockBolt]:
	return _bolts.get_bolts()


## Die Wellen unterwegs (eine Kopie); nur ab Phase 2 gibt es welche.
func get_waves() -> Array[WarlockWave]:
	return _waves.get_waves()


## Das Rechteck einer Welle jetzt (Kollision und Debug-Overlay benutzen dieselbe Form).
func get_wave_box(wave: WarlockWave) -> ObbShape:
	return _waves.get_box_of(wave)


## Die Feuersäulen in Warnung oder Schaden (eine Kopie); nur ab Phase 3 gibt es welche.
func get_pillar_zones() -> Array[HazardZone]:
	return _pillars.get_zones()


## Die Säulen, die gerade ausklingen (eine Kopie).
func get_pillar_fade_outs() -> Array[WarlockPillarFadeOut]:
	return _pillars.get_fade_outs()


## Die Hitbox einer Säule jetzt (Kollision und Debug-Overlay benutzen dieselbe Form).
func get_pillar_ellipse(zone: HazardZone) -> EllipseShape:
	return _pillars.get_ellipse_of(zone)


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
## die Fähigkeiten; sie starten auf der Position, die der Boss nach der Bewegung hat.
func advance(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> float:
	_move(delta_ms, player, arena_size, rng)
	_advance_phase()

	var interval_divisor := _get_ability_interval_divisor()
	var damage_to_player := 0.0
	var bolt_tick := _bolts.advance(
		delta_ms, _mover.position, player, arena_size, interval_divisor, rng
	)
	damage_to_player += bolt_tick.damage_to_player
	if _phase >= BossPhase.Phase.TWO:
		var wave_tick := _waves.advance(
			delta_ms, _mover.position, player, arena_size, interval_divisor
		)
		damage_to_player += wave_tick.damage_to_player
	if _phase >= BossPhase.Phase.THREE:
		var pillar_tick := _pillars.advance(delta_ms, player, arena_size, interval_divisor, rng)
		damage_to_player += pillar_tick.damage_to_player
	return damage_to_player


## Die Wut, Teil 1 (`enrageAbilitySpeedMultiplier`): ab Phase 3 teilt dieser Faktor alle Abstände
## der Fähigkeiten, sie kommen also öfter; davor 1 (keine Änderung).
func _get_ability_interval_divisor() -> float:
	if _phase == BossPhase.Phase.THREE:
		return _gameplay.enrage.ability_speed_multiplier
	return 1.0


## Die Wut, Teil 2 (`enrageMovementSpeedMultiplier`): ab Phase 3 multipliziert dieser Faktor die
## Geschwindigkeit der Bewegung, unabhängig vom Faktor der Fähigkeiten; davor 1.
func _get_movement_speed_multiplier() -> float:
	if _phase == BossPhase.Phase.THREE:
		return _gameplay.enrage.movement_speed_multiplier
	return 1.0


## Die Bewegung: Ist das nächste Geschoss in höchstens `telegraph_duration_s` fällig, bremst der
## Boss und steht still (`shouldTelegraph`), damit der Schuss lesbar ist. Der Radius seiner Hitbox
## gilt für den Rand der Arena und als Abstand zur Figur.
func _move(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> void:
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
func _advance_phase() -> void:
	_phase = BossPhase.advance(_phase, get_hp_fraction(), _gameplay.get_phase_thresholds())
