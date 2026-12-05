class_name TriggerRuneState
extends RefCounted
## Die Auslöser-Rune im Kampf (PRD Zauber, Auslöser, Runenwörter 5.3, Etappe 11): Sie entscheidet,
## ob ein Ereignis des Hauptzaubers den gebundenen Zauber zündet. Krit-, Todes- und
## Schmerz-Auslöser haben eine Sperrzeit: Nach dem Zünden löst die Rune so lange nicht erneut aus,
## auch wenn im selben Bild 20 Geschosse kritisch treffen. Der Takt-Auslöser zündet bei jedem n-ten
## Wurf, der Blink-Auslöser nach jedem Blink n-mal hintereinander im Abstand
## `BoundSpellConfig.blink_repeat_interval_ms`. Nur die Ereignisse ihrer Art zählen. Reine Regel
## (Regel 5): Die Zeit kommt über `advance`. Zustand eines Laufs oder Kampfs. Die Fähigkeitsleiste
## liest Sperrzeit, Zahl der Auslösungen und den gebundenen Zauber (Etappe 12).

var _rune: TriggerRuneDef
var _level: int = 1
var _blink_interval_ms: float = 0.0
## So lange löst die Rune nicht erneut aus.
var _lockout_left_ms: float = 0.0
## Die Würfe des Hauptzaubers (Takt-Auslöser).
var _cast_count: int = 0
## Wie oft der Blink-Auslöser noch zündet und wie lange bis zum nächsten Mal.
var _blink_left: int = 0
var _blink_wait_ms: float = 0.0
## Der gebundene Zauber, den die Rune zündet (die Fähigkeitsleiste zeigt sein Bild).
var _spell_id: DungeonAbility.Id = DungeonAbility.Id.FIREBALL
## Wie oft die Rune bisher gezündet hat (die Fähigkeitsleiste blitzt bei jedem neuen Mal).
var _fire_count: int = 0


static func create(
	rune: TriggerRuneDef,
	rune_level: int,
	blink_interval_ms: float,
	spell_id: DungeonAbility.Id = DungeonAbility.Id.FIREBALL
) -> TriggerRuneState:
	var state := TriggerRuneState.new()
	state._rune = rune
	state._level = rune_level
	state._blink_interval_ms = blink_interval_ms
	state._spell_id = spell_id
	return state


func get_kind() -> TriggerRuneDef.Kind:
	return _rune.kind


func get_spell_id() -> DungeonAbility.Id:
	return _spell_id


func get_fire_count() -> int:
	return _fire_count


## So lange löst die Rune noch nicht wieder aus, in Millisekunden (0 = frei).
func get_lockout_left_ms() -> float:
	return _lockout_left_ms


## Die Sperrzeit als Anteil wie eine Abklingzeit: 1 = eben gezündet, 0 = frei.
func get_lockout_progress() -> float:
	var full_ms := float(_rune.get_lockout_ms(_level))
	if full_ms <= 0.0:
		return 0.0
	return clampf(_lockout_left_ms / full_ms, 0.0, 1.0)


## Ein Ereignis dieser Art (Krit, Kill, Schaden an der Figur): Zündet die Rune? Nur ihre eigene
## Art und nur außerhalb der Sperrzeit; dann beginnt die Sperrzeit ihrer Stufe.
func try_fire(kind: TriggerRuneDef.Kind) -> bool:
	if kind != _rune.kind or _lockout_left_ms > 0.0:
		return false
	_lockout_left_ms = float(_rune.get_lockout_ms(_level))
	_fire_count += 1
	return true


## Ein Wurf des Hauptzaubers: Zündet der Takt-Auslöser (jeder n-te Wurf)?
func count_cast() -> bool:
	if _rune.kind != TriggerRuneDef.Kind.CADENCE:
		return false
	_cast_count += 1
	var every := _rune.get_count(_level)
	if every <= 0 or _cast_count % every != 0:
		return false
	_fire_count += 1
	return true


## Die Figur ist geblinkt: Der Blink-Auslöser zündet ab dem nächsten `advance` so oft, wie seine
## Stufe sagt (ein neuer Blink beginnt die Reihe von vorn).
func start_blink() -> void:
	if _rune.kind != TriggerRuneDef.Kind.BLINK:
		return
	_blink_left = _rune.get_count(_level)
	_blink_wait_ms = 0.0


## Ein Bild: Die Sperrzeit läuft ab. Gibt zurück, wie oft der Blink-Auslöser jetzt zündet.
func advance(delta_ms: float) -> int:
	_lockout_left_ms = maxf(0.0, _lockout_left_ms - delta_ms)
	if _blink_left <= 0:
		return 0
	_blink_wait_ms -= delta_ms
	var due := 0
	while _blink_left > 0 and _blink_wait_ms <= 0.0:
		due += 1
		_blink_left -= 1
		_blink_wait_ms += _blink_interval_ms
	_fire_count += due
	return due
