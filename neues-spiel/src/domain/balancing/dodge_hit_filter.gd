class_name DodgeHitFilter
extends PlayerHitFilter
## Das Ausweichen eines durchschnittlichen Spielers (PRD Balancing-Simulation 2.2): Jeder Treffer
## einer Mechanik kommt mit ihrer Ausweich-Chance aus der `SimulationAssumptionsConfig` nicht an.
## Jeder Mechanik lässt sich so ausweichen (Daniel, 18.11.2026: „Ausweichen kann man immer alles“),
## auch der Feuerwand, wenn Blink gerade nicht bereit ist: Die Figur steht still, ein echter Spieler
## stellt sich so, dass er die Wand erreicht, wenn Blink wieder bereit ist. Weicht sie einer
## Mechanik aus, die Blink abwendet (Feuerwand, Knochengefängnis), und ist Blink bereit, blinkt sie
## (PRD: „Blink wird genutzt, sobald verfügbar und eine Mechanik aktiv ist, die er abwenden kann“);
## das löst Blinkfeuer aus. Allen anderen weicht sie zu Fuß aus.
##
## Ausweichen heißt hier, dass der Treffer nicht zählt, nicht, dass sie sich bewegt (keine
## Positions-Simulation der Mechaniken, PRD 2.2). Wie die Figur läuft, regelt `SimulatedMovement`.

## Getroffen je Mechanik (für die Auswertung und die Kalibrierung).
var hits: Dictionary[CombatMechanic.Kind, int] = {}
## Ausgewichen je Mechanik.
var dodges: Dictionary[CombatMechanic.Kind, int] = {}

var _assumptions: SimulationAssumptionsConfig
var _rng: RandomNumberGenerator
var _is_blink_ready: Callable
var _use_blink: Callable


## `is_blink_ready` gibt zurück, ob Blink bereit ist; `use_blink` blinkt (nur aufgerufen, wenn er
## bereit ist).
static func create(
	assumptions: SimulationAssumptionsConfig,
	rng: RandomNumberGenerator,
	is_blink_ready: Callable,
	use_blink: Callable
) -> DodgeHitFilter:
	var dodge_filter := DodgeHitFilter.new()
	dodge_filter._assumptions = assumptions
	dodge_filter._rng = rng
	dodge_filter._is_blink_ready = is_blink_ready
	dodge_filter._use_blink = use_blink
	return dodge_filter


func filter(mechanic: CombatMechanic.Kind, damage: float) -> float:
	if _rng.randf() < _assumptions.get_dodge_chance(mechanic):
		dodges[mechanic] = dodges.get(mechanic, 0) + 1
		if CombatMechanic.is_averted_by_blink(mechanic) and _is_blink_ready.call():
			_use_blink.call()
		return 0.0
	hits[mechanic] = hits.get(mechanic, 0) + 1
	return damage
