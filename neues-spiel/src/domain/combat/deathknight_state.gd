class_name DeathknightState
extends RefCounted
## Der Deathknight als Entscheidung (PRD Boss2_Deathknight): Leben, Phase, Bewegung, Schild und
## Flächenzauber. Er läuft der Figur nach (`BossMover.tick_toward_player`). Schaden trifft erst das
## Schild (`BossShield`), was darüber hinausgeht, das Leben. Solange das Schild steht, zaubert er
## (`AreaCast`): Wird der Zauber fertig, ist der Schaden an der Figur tödlich; das Schild zu brechen
## unterbricht ihn. Die Phase richtet sich nach dem Leben, einseitig wie beim Warlock. Neu, ohne
## Vorbild in TheIdle. Die Szene (`DeathknightBoss`) zeigt ihn. Zustand eines Echtzeit-Laufs: Er
## gehört nie in den Spielstand, der Kampf endet mit einem Ergebnis. Alle Zahlen stehen in der
## `DeathknightConfig`.

var _config: DeathknightConfig
var _mover: BossMoverState
var _phase: BossPhase.Phase = BossPhase.Phase.ONE
var _hp: float
var _max_hp: float
var _miss_heal_multiplier: float = 1.0
var _shield: BossShield
var _area_cast: AreaCast


## Ein neuer Boss mit vollem Leben auf dieser Position (Mitte des Körpers). Die Stufe des Kampfs
## (PRD Balancing-Leiter 7) gibt Faktoren auf das Leben und die Heilung bei Fehlschuss; das Schild
## bleibt, wie die Config es sagt.
static func create(
	config: DeathknightConfig,
	start_position: Vector2,
	hp_multiplier: float = 1.0,
	miss_heal_multiplier: float = 1.0
) -> DeathknightState:
	var boss := DeathknightState.new()
	boss._config = config
	boss._mover = BossMoverState.create_at(start_position)
	boss._max_hp = config.max_hp * hp_multiplier
	boss._miss_heal_multiplier = miss_heal_multiplier
	boss._hp = boss._max_hp
	boss._shield = BossShield.create(config.shield)
	boss._area_cast = AreaCast.create(config.area_cast)
	return boss


func get_hp() -> float:
	return _hp


func get_max_hp() -> float:
	return _max_hp


## Das Leben als Bruchteil des vollen Lebens (0 bis 1).
func get_hp_fraction() -> float:
	return _hp / _max_hp


## Ist das Leben aufgebraucht?
func is_defeated() -> bool:
	return _hp <= 0.0


## Die Mitte des Körpers.
func get_position() -> Vector2:
	return _mover.position


## Die Geschwindigkeit in Einheiten pro Sekunde.
func get_velocity() -> Vector2:
	return _mover.velocity


func get_phase() -> BossPhase.Phase:
	return _phase


## Der Kollisionskreis: Er gilt für Kontaktschaden und Treffer des Feuerballs.
func get_hitbox() -> CircleHitbox:
	return CircleHitbox.create(_mover.position, _config.hitbox_radius)


## Das Schild (nur lesen; ändern darf es allein der Boss über `take_damage` und `advance`).
func get_shield() -> BossShield:
	return _shield


## Der Flächenzauber (nur lesen).
func get_area_cast() -> AreaCast:
	return _area_cast


## Ein Frame (das auf `max_frame_delta_ms` gedeckelte Delta) mit der Hitbox der Figur in einer
## Arena dieser Größe: erst die Bewegung, dann die Phase, dann Schild und Flächenzauber, der
## zaubert, solange das Schild steht. Gibt den Schaden an der Figur in diesem Frame zurück: tödlich
## (`AreaCast.LETHAL_DAMAGE`) in dem Frame, in dem der Zauber fertig wird, sonst 0. Der Zauber geht
## nie durch den Filter: Er ist ein Schadens-Check, kein Angriff zum Ausweichen. Ein besiegter Boss
## tut nichts mehr.
func advance(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	if is_defeated():
		return 0.0
	_mover = BossMover.tick_toward_player(
		_mover, delta_ms, arena_size, _config.hitbox_radius, player, _config.movement, 1.0, false
	)
	_phase = BossPhase.advance(_phase, get_hp_fraction(), _config.get_phase_thresholds())
	_shield.tick(delta_ms)
	var is_shield_up := _shield.has_shield() and not _shield.is_broken()
	var has_cast_hit := _area_cast.advance(delta_ms, is_shield_up)
	return AreaCast.LETHAL_DAMAGE if has_cast_hit else 0.0


## Schaden am Boss: Er trifft erst das Schild, der Rest das Leben (das höchstens bis 0 sinkt).
## Bricht das Schild dabei, ist der Flächenzauber unterbrochen. Danach prüft das Schild, ob das
## Leben eine Schwelle seiner Erneuerung erreicht hat (dann kommt es wieder, und die nächste Phase
## beginnt).
func take_damage(amount: float) -> void:
	if is_defeated():
		return
	var break_count_before := _shield.get_break_count()
	_hp = maxf(0.0, _hp - _shield.absorb(amount))
	if _shield.get_break_count() != break_count_before:
		_area_cast.interrupt()
	if not is_defeated():
		_shield.on_life_changed(get_hp_fraction())


## Heilt den Boss, höchstens bis zum vollen Leben. Ein besiegter Boss wird nicht geheilt.
func heal(amount: float) -> void:
	if is_defeated():
		return
	_hp = minf(_max_hp, _hp + amount)


## Heilung bei Fehlschuss: `miss_count` Feuerbälle haben die Arena verlassen, ohne zu treffen; jeder
## heilt `miss_heal_percent_of_max_hp` Prozent des vollen Lebens, mehrere summieren sich.
func heal_on_player_miss(miss_count: int) -> void:
	if miss_count <= 0:
		return
	var heal_per_miss := (
		_config.miss_heal_percent_of_max_hp / 100.0 * _max_hp * _miss_heal_multiplier
	)
	heal(heal_per_miss * miss_count)
