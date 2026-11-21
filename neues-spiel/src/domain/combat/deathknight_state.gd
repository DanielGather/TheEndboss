class_name DeathknightState
extends RefCounted
## Der Deathknight als Entscheidung (PRD Boss2_Deathknight): Leben, Phase, Bewegung, Fähigkeiten,
## Schild und Flächenzauber. Er läuft der Figur nach (`BossMover.tick_toward_player`); jede
## Fähigkeit steht in ihrer eigenen Klasse (`DeathknightCharge`, `DeathGripAbility`,
## `FrostNovaAbility`), hier läuft nur ihre Reihenfolge: Es läuft höchstens eine zugleich, während
## eines Sturms bestimmt der Sturm, wo er steht, in Griff und Frostnova steht er. Ausnahme ist die
## Fessel der Wut (Wunsch von Daniel vom 21.11.2026): Hält sie die Figur, stürmt er auf sie
## (`DeathknightCharge.start_forced`), und ist der Sturm vorbei, lassen die Ketten los.
##
## Schaden trifft erst das Schild (`BossShield`), was darüber hinausgeht, das Leben. Solange das
## Schild steht, zaubert er (`AreaCast`): Wird der Zauber fertig, ist der Schaden an der Figur
## tödlich; das Schild zu brechen unterbricht ihn. Die Phase richtet sich nach dem Leben, einseitig
## wie beim Warlock. Neu, ohne Vorbild in TheIdle. Die Szene (`DeathknightBoss`) zeigt ihn. Zustand
## eines Echtzeit-Laufs: Er gehört nie in den Spielstand, der Kampf endet mit einem Ergebnis. Alle
## Zahlen stehen in der `DeathknightConfig`.

## Entscheidet je Mechanik, ob ihr Treffer die Figur erreicht (nur die Balancing-Simulation setzt
## einen; `null` = jeder Treffer zählt, wie im Spiel).
var hit_filter: PlayerHitFilter = null

var _config: DeathknightConfig
var _mover: BossMoverState
var _charge: DeathknightCharge
var _grip: DeathGripAbility
var _nova: FrostNovaAbility
var _phase: BossPhase.Phase = BossPhase.Phase.ONE
var _hp: float
var _max_hp: float
var _miss_heal_multiplier: float = 1.0
var _shield: BossShield
var _area_cast: AreaCast
## Hat der Sturm auf die gefesselte Figur dieser Fessel schon begonnen?
var _has_root_charge_started: bool = false


## Ein neuer Boss mit vollem Leben auf dieser Position (Mitte des Körpers). Die Stufe des Kampfs
## (PRD Balancing-Leiter 7) gibt Faktoren auf das Leben (auch des Kettenglieds) und die Heilung bei
## Fehlschuss; das Schild bleibt, wie die Config es sagt. `player_max_hp` ist das volle Leben der
## Figur beim Kampfstart: Die Frostnova nimmt einen Anteil davon.
static func create(
	config: DeathknightConfig,
	start_position: Vector2,
	hp_multiplier: float = 1.0,
	miss_heal_multiplier: float = 1.0,
	player_max_hp: float = 100.0
) -> DeathknightState:
	var boss := DeathknightState.new()
	boss._config = config
	boss._mover = BossMoverState.create_at(start_position)
	boss._max_hp = config.max_hp * hp_multiplier
	boss._miss_heal_multiplier = miss_heal_multiplier
	boss._hp = boss._max_hp
	boss._shield = BossShield.create(config.shield)
	boss._area_cast = AreaCast.create(config.area_cast)
	boss._charge = DeathknightCharge.create(config.charge)
	boss._grip = DeathGripAbility.create(config.death_grip, hp_multiplier)
	boss._nova = FrostNovaAbility.create(config.frost_nova, player_max_hp)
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


## Der Sturmangriff (nur lesen).
func get_charge() -> DeathknightCharge:
	return _charge


## Der Todesgriff (nur lesen).
func get_death_grip() -> DeathGripAbility:
	return _grip


## Die Frostnova (nur lesen).
func get_frost_nova() -> FrostNovaAbility:
	return _nova


## Der Kreis, in dem die gefesselte Figur bleiben muss (`null`: frei).
func get_player_constraint() -> PlayerConstraint:
	return _grip.get_constraint()


## Ein Frame (das auf `max_frame_delta_ms` gedeckelte Delta) mit der Hitbox der Figur in einer
## Arena dieser Größe: erst die Phase, dann Sturmangriff, Todesgriff und Frostnova (eine fällige
## wartet, solange eine andere läuft), dann die Bewegung, zuletzt Schild und Flächenzauber, der
## zaubert, solange das Schild steht. Gibt den Schaden an der Figur in diesem Frame zurück; ist der
## Zauber in diesem Frame fertig, tödlich (`AreaCast.LETHAL_DAMAGE`). Der Zauber geht nie durch den
## Filter: Er ist ein Schadens-Check, kein Angriff zum Ausweichen. Der Zufall (`rng`) wählt die
## Länge einer Sturm-Serie (unter `enrage_hp_ratio`), den freien Kreis der Frostnova und die
## Startpunkte ihrer Frostblitze. Ein
## besiegter Boss tut nichts mehr.
func advance(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> float:
	if is_defeated():
		return 0.0
	_phase = BossPhase.advance(_phase, get_hp_fraction(), _config.get_phase_thresholds())
	var margin := _config.hitbox_radius + _config.movement.edge_margin
	var is_enraged := get_hp_fraction() <= _config.charge.enrage_hp_ratio
	var charge_damage := _charge.advance(
		delta_ms,
		_mover.position,
		_config.hitbox_radius,
		margin,
		player,
		arena_size,
		_phase,
		not (_grip.is_busy() or _nova.is_busy()),
		is_enraged,
		rng
	)
	# Wer gefesselt ist, kann nicht zur Seite: Der Sturm geht dann nicht durch den Filter.
	var damage_to_player := charge_damage
	if not _grip.is_player_bound():
		damage_to_player = PlayerHitFilter.apply(
			hit_filter, CombatMechanic.Kind.DK_CHARGE, charge_damage
		)
	damage_to_player += _grip.advance(
		delta_ms,
		get_hitbox(),
		player,
		_phase,
		not (_charge.is_busy() or _nova.is_busy()),
		hit_filter,
		is_enraged,
		rng,
		arena_size
	)
	_advance_root_charge(player, arena_size, margin)
	damage_to_player += _nova.advance(
		delta_ms,
		player,
		_phase,
		not (_charge.is_busy() or _grip.is_busy()),
		arena_size,
		rng,
		hit_filter
	)
	_move(delta_ms, player, arena_size)
	_shield.tick(delta_ms)
	var is_shield_up := _shield.has_shield() and not _shield.is_broken()
	if _area_cast.advance(delta_ms, is_shield_up):
		return AreaCast.LETHAL_DAMAGE
	return damage_to_player


## Die Fessel der Wut: Hält sie die Figur, beginnt der Sturm auf sie (einmal je Fessel); ist er
## vorbei, lassen die Ketten los. Zerschießt die Figur vorher alle Glieder, stürmt er trotzdem.
func _advance_root_charge(player: CircleHitbox, arena_size: Vector2, margin: float) -> void:
	if _grip.get_state() != DeathGripAbility.State.ROOTED:
		_has_root_charge_started = false
		return
	if not _has_root_charge_started:
		_charge.start_forced(
			_mover.position, margin, player, arena_size, _config.death_grip.root_charge_windup_s
		)
		_has_root_charge_started = true
		return
	if not _charge.is_busy():
		_grip.release()
		_has_root_charge_started = false


## Die Bewegung: Im Sturm und in der Erholung danach steht der Boss, wo der Sturm ihn hinbringt, in
## der Warnung, im Griff und in der Frostnova steht er, sonst läuft er der Figur nach.
func _move(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> void:
	match _charge.get_state():
		DeathknightCharge.State.DASHING, DeathknightCharge.State.RECOVERY:
			_mover = BossMoverState.create_at(_charge.get_position())
			return
		DeathknightCharge.State.WINDUP:
			_mover = BossMoverState.create_at(_mover.position)
			return
	if _grip.is_busy() or _nova.is_busy():
		_mover = BossMoverState.create_at(_mover.position)
		return
	_mover = BossMover.tick_toward_player(
		_mover, delta_ms, arena_size, _config.hitbox_radius, player, _config.movement, 1.0, false
	)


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


## Alle Ziele, die der Feuerball gerade treffen kann: der Boss (`boss_target_id`) und, solange
## die Kette hängt, ihr Glied. Ein besiegter Boss hat keine.
func get_targets(boss_target_id: int) -> Array[CombatTarget]:
	var targets: Array[CombatTarget] = []
	if is_defeated():
		return targets
	targets.append(CombatTarget.create(boss_target_id, get_hitbox(), CombatTarget.Kind.BOSS))
	targets.append_array(_grip.get_targets())
	return targets


## Schaden an einem Ziel aus `get_targets`: am Boss (`boss_target_id`) oder am Kettenglied.
func take_damage_on(target_id: int, amount: float, boss_target_id: int) -> void:
	if target_id == boss_target_id:
		take_damage(amount)
		return
	_grip.damage_chain(target_id, amount)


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
