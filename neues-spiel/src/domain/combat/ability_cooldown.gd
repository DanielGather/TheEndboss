class_name AbilityCooldown
extends RefCounted
## Der Abklingzeit-Zustand einer Fähigkeit (`cooldownRemainingMs`, `tick`, `isReady` und
## `cooldownProgress` in blink.behavior.ts und fireball.behavior.ts in TheIdle, dort je einmal
## geführt): wie lange es noch dauert, bis sie wieder bereit ist. Feuerball und Blink nutzen diese
## eine Klasse, die Formel steht in `Cooldown` (Regel 9: Verringerung aus den Endwerten).
##
## Das Objekt hat Zustand und wird verändert (`start`, `tick`): Ein Echtzeit-Lauf führt es über die
## Frames. Wer es startet, gibt die Verringerung mit; die Dauer gilt, wie sie beim Start war. Nur
## `start` und `tick` ändern die Zeit, deshalb ist sie nie länger als die Dauer.

## Verbleibende Zeit in Millisekunden; 0 = bereit.
var _remaining_ms: float = 0.0
## Die Dauer der zuletzt gestarteten Abklingzeit in Millisekunden (Bezug für `get_progress`).
var _duration_ms: float = 0.0


## Ist die Fähigkeit wieder bereit?
func is_ready() -> bool:
	return _remaining_ms <= 0.0


## Die verbleibende Zeit in Millisekunden; 0 = bereit.
func get_remaining_ms() -> float:
	return _remaining_ms


## 0 = bereit, 1 = gerade benutzt (Grundlage für eine Anzeige der Abklingzeit). Bezug ist die
## tatsächliche, verkürzte Dauer. In der Referenz bezieht sich der Feuerball auf die ungekürzte
## Basis (Abweichung in NOTES.md).
func get_progress() -> float:
	if _duration_ms <= 0.0:
		return 0.0
	return _remaining_ms / _duration_ms


## Startet die Abklingzeit: die Basis in Sekunden (vor der Verringerung) mit der Verringerung aus
## den Endwerten. Ersetzt eine noch laufende.
func start(base_cooldown_s: float, cooldown_reduction: float) -> void:
	_duration_ms = Cooldown.calculate_cooldown_ms(base_cooldown_s, cooldown_reduction)
	_remaining_ms = _duration_ms


## Lässt Zeit vergehen (das auf `max_frame_delta_ms` gedeckelte Delta des Frames).
func tick(delta_ms: float) -> void:
	_remaining_ms = maxf(0.0, _remaining_ms - delta_ms)


## Verkürzt die laufende Abklingzeit um so viele Millisekunden (Krit-Glut), höchstens bis bereit.
## Die Dauer als Bezug der Anzeige bleibt, eine bereite Fähigkeit bleibt bereit.
func shorten(reduction_ms: float) -> void:
	_remaining_ms = maxf(0.0, _remaining_ms - reduction_ms)


## Startet die Abklingzeit mit einer schon fertig gerechneten Dauer in Millisekunden (die
## Fähigkeiten des Dungeons: Formel und Upgrades stecken schon in `EffectiveAbilityStats`).
## Ersetzt eine noch laufende. Eine Dauer von 0 oder weniger heißt sofort bereit.
func start_ms(duration_ms: float) -> void:
	_duration_ms = duration_ms
	_remaining_ms = _duration_ms
