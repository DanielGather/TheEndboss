class_name BoneCageAbility
extends RefCounted
## Das Knochengefängnis als Entscheidung (PRD Boss3_Seelenhirte, Abschnitt 3.5): In den Phasen, in
## denen es verfügbar ist, zaubert der Boss im Takt `cast_s` lang (die Ansage folgt der Figur),
## dann schließt sich der Käfig um sie. Er hält sie fest (`get_constraint`), bis er zerstört ist
## oder sie draußen steht (Blink). `fuse_s` nach dem Schließen schlägt es in der Mitte ein, auch
## ohne Käfig: Schaden, wenn der Einschlag die Figur berührt. Höchstens ein Gefängnis zugleich.
## Zustand eines Echtzeit-Laufs.
##
## Reihenfolge eines Schritts: Ansage oder Käfig, Zünder, zuletzt ein neuer Zauber.

var _config: BoneCageConfig
var _cage_hp: float
var _blast_damage: float
var _ids: TargetIds
var _cage: BoneCage = null
## Bis zum nächsten Zauber, in Millisekunden; negativ, solange das Gefängnis noch in keiner Phase
## verfügbar war (dann beginnt die Uhr mit `first_cast_s`).
var _ms_until_next_cast: float = -1.0
var _is_cast_requested: bool = false
var _cast_started: bool = false
var _closed: bool = false
var _broken: bool = false
var _escaped: bool = false
var _blasts: Array[Vector2] = []


## Das Gefängnis mit dem Leben eines Käfigs und dem Schaden des Einschlags (beides schon mit der
## Ausrüstung skaliert). Die Nummern der Käfige kommen aus `ids` (der Zähler aller Ziele des
## Bosses).
static func create(
	config: BoneCageConfig, cage_hp: float, blast_damage: float, ids: TargetIds
) -> BoneCageAbility:
	var ability := BoneCageAbility.new()
	ability._config = config
	ability._cage_hp = cage_hp
	ability._blast_damage = blast_damage
	ability._ids = ids
	return ability


## Das laufende Gefängnis (`null`: keines; nur lesen).
func get_cage() -> BoneCage:
	return _cage


## Der Schaden des Einschlags.
func get_blast_damage() -> float:
	return _blast_damage


## Sitzt die Figur gerade im geschlossenen Käfig?
func is_player_caged() -> bool:
	return _cage != null and _cage.state == BoneCage.State.CLOSED


## Der Kreis, in dem die Figur bleiben muss (`null`, wenn sie nicht gefangen ist).
func get_constraint() -> PlayerConstraint:
	if not is_player_caged():
		return null
	return PlayerConstraint.create(_cage.center, _config.radius)


## Der geschlossene Käfig als Ziel des Feuerballs (eine Wand).
func get_targets() -> Array[CombatTarget]:
	var targets: Array[CombatTarget] = []
	if not is_player_caged():
		return targets
	var hitbox := CircleHitbox.create(_cage.center, _config.radius)
	targets.append(CombatTarget.create(_cage.id, hitbox, CombatTarget.Kind.CAGE))
	return targets


## Schaden am geschlossenen Käfig mit dieser Nummer; bei 0 Leben ist er zerstört (der Zünder läuft
## weiter). Eine andere Nummer ändert nichts.
func damage_cage(cage_id: int, amount: float) -> void:
	if not is_player_caged() or _cage.id != cage_id:
		return
	_cage.hp = maxf(0.0, _cage.hp - amount)
	if _cage.hp <= 0.0:
		_cage.state = BoneCage.State.FUSE
		_broken = true


## Das Gefängnis endet ohne Einschlag (die Seelenernte beginnt).
func cancel() -> void:
	_cage = null


## Bis zum nächsten Zauber, in Millisekunden (negativ: in noch keiner Phase verfügbar).
func get_ms_until_next_cast() -> float:
	return _ms_until_next_cast


## Wünscht einen Zauber, unabhängig von Abklingzeit und Phase (Debug-Taste). Er wartet, bis der
## Boss zaubern darf, kein Gefängnis läuft und die Abstandsregel ihn zulässt; abgeschaltet nie.
func request_cast() -> void:
	_is_cast_requested = true


## Hat seit dem letzten Aufruf ein Zauber begonnen? Die Antwort ist nur einmal wahr.
func consume_cast_started() -> bool:
	var was_started := _cast_started
	_cast_started = false
	return was_started


## Hat sich seit dem letzten Aufruf der Käfig geschlossen? Die Antwort ist nur einmal wahr.
func consume_closed() -> bool:
	var was_closed := _closed
	_closed = false
	return was_closed


## Wurde der Käfig seit dem letzten Aufruf zerstört? Die Antwort ist nur einmal wahr.
func consume_broken() -> bool:
	var was_broken := _broken
	_broken = false
	return was_broken


## Hat die Figur den Käfig seit dem letzten Aufruf verlassen? Die Antwort ist nur einmal wahr.
func consume_escaped() -> bool:
	var was_escaped := _escaped
	_escaped = false
	return was_escaped


## Die Orte der Einschläge seit dem letzten Aufruf; danach leer.
func consume_blasts() -> Array[Vector2]:
	var blasts := _blasts
	_blasts = []
	return blasts


## Ein Schritt mit der Figur und der Phase des Bosses. `cooldown_multiplier` verkürzt den Abstand
## zum nächsten Zauber, wenn einer beginnt (Seelenhunger); `may_cast` ist falsch, solange der Boss
## nicht zaubern darf (Seelenernte, erschöpft): Dann steht die Uhr. `may_start` ist falsch,
## solange die Abstandsregel einen Start sperrt: Die Uhr läuft, ein fälliger Zauber wartet. Gibt den
## Schaden an der Figur zurück.
func advance(
	delta_ms: float,
	player: CircleHitbox,
	phase: BossPhase.Phase,
	cooldown_multiplier: float,
	may_cast: bool,
	may_start: bool = true
) -> float:
	var damage := _advance_cage(delta_ms, player)
	if not _config.enabled:
		return damage
	var can_start := may_cast and _cage == null and may_start
	if _is_cast_requested and can_start:
		_is_cast_requested = false
		_start_cast(player, phase, cooldown_multiplier)
		return damage
	if not _config.is_available_in(phase):
		return damage
	if _ms_until_next_cast < 0.0:
		_ms_until_next_cast = _config.first_cast_s * 1000.0
	if not may_cast:
		return damage
	_ms_until_next_cast = maxf(0.0, _ms_until_next_cast - delta_ms)
	if _ms_until_next_cast <= 0.0 and can_start:
		_start_cast(player, phase, cooldown_multiplier)
	return damage


## Der Zauber beginnt über der Figur; die Abklingzeit der Phase beginnt (in einer Phase ohne
## Gefängnis bleibt die Uhr, wie sie ist).
func _start_cast(player: CircleHitbox, phase: BossPhase.Phase, cooldown_multiplier: float) -> void:
	_cage = BoneCage.create(_ids.take(), player.center, _cage_hp, _config.cast_s * 1000.0)
	_cast_started = true
	if _config.is_available_in(phase):
		_ms_until_next_cast = _config.get_cooldown_ms(phase) * cooldown_multiplier


## Die Ansage folgt der Figur und schließt sich nach dem Zauber um sie; der geschlossene Käfig
## endet, wenn die Figur draußen steht. Der Zünder läuft ab dem Schritt nach dem Schließen.
func _advance_cage(delta_ms: float, player: CircleHitbox) -> float:
	if _cage == null:
		return 0.0
	if _cage.state == BoneCage.State.CASTING:
		_cage.center = player.center
		_cage.cast_remaining_ms -= delta_ms
		if _cage.cast_remaining_ms <= 0.0:
			_cage.state = BoneCage.State.CLOSED
			_cage.fuse_remaining_ms = _config.fuse_s * 1000.0
			_closed = true
		return 0.0
	if _cage.state == BoneCage.State.CLOSED and not get_constraint().contains(player.center):
		_cage.state = BoneCage.State.FUSE
		_escaped = true
	_cage.fuse_remaining_ms -= delta_ms
	if _cage.fuse_remaining_ms > 0.0:
		return 0.0
	var blast_center := _cage.center
	_cage = null
	_blasts.append(blast_center)
	if blast_center.distance_to(player.center) > _config.blast_radius + player.radius:
		return 0.0
	return _blast_damage
