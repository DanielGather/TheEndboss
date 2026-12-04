class_name BlinkAbility
extends RefCounted
## Blink, die Dodge-Fähigkeit der Spielfigur (`BlinkAbility` in blink.behavior.ts in TheIdle,
## PRD_Blink): teleportiert sofort in die gehaltene Richtung, um Projektilen und Flächenangriffen
## auszuweichen. Die Abklingzeit kommt wie beim Feuerball aus `cooldown_reduction` der Endwerte
## (Regel 9, `AbilityCooldown` und `Cooldown`): Blink führt keine eigene Verringerung und kein
## zweites Cap ein, das Cap steht allein in der `CharacterConfig`. Die Meisterschaft „Leichter
## Sprung“ (PRD Berufungen und Passivbaum 5.4) verkürzt sie danach um ihren Anteil.
##
## Das Objekt hat Zustand (die Abklingzeit) und wird über die Frames des Echtzeit-Laufs geführt.

## Die Abklingzeit (die Anzeige liest Restzeit und Fortschritt).
var cooldown: AbilityCooldown = AbilityCooldown.new()

var _config: BlinkConfig
## Faktor der Meisterschaften auf die Abklingzeit (1 = unverändert).
var _cooldown_factor: float = 1.0


## Mit den Regeln der Figur `rules` (`null` = keine).
static func create(blink_config: BlinkConfig, rules: CharacterRules = null) -> BlinkAbility:
	var ability := BlinkAbility.new()
	ability._config = blink_config
	if rules != null:
		ability._cooldown_factor = rules.get_specialization().blink.get_cooldown_factor()
	return ability


## Die volle Abklingzeit mit dieser Verringerung, in Millisekunden.
func get_cooldown_duration_ms(cooldown_reduction: float) -> float:
	return (
		Cooldown.calculate_cooldown_ms(_config.base_cooldown_s, cooldown_reduction)
		* _cooldown_factor
	)


## Ist Blink bereit?
func is_ready() -> bool:
	return cooldown.is_ready()


## Lässt Zeit vergehen (das gedeckelte Delta des Frames in Millisekunden).
func tick(delta_ms: float) -> void:
	cooldown.tick(delta_ms)


## Blinkt, wenn Blink bereit ist und eine Richtung gehalten wird. `normalized_direction` ist die
## gehaltene Bewegungsrichtung, schon normalisiert. Null ("keine Richtung gedrückt") heißt: kein
## Teleport und kein Start der Abklingzeit, die Fähigkeit gilt als nicht verbraucht (PRD Abschnitt
## 4). Gibt den Sprung zurück oder `null`, wenn nichts geschah.
func use(
	from: Vector2, normalized_direction: Vector2, bounds: Rect2, cooldown_reduction: float
) -> BlinkJump:
	if not is_ready():
		return null
	if normalized_direction == Vector2.ZERO:
		return null

	cooldown.start_ms(get_cooldown_duration_ms(cooldown_reduction))
	var target := Blink.calculate_target(from, normalized_direction, bounds, _config)
	return BlinkJump.create(target, _config.invulnerability_duration_s * 1000.0)
