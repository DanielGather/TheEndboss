class_name CardReactionBurst
extends RefCounted
## Eine ausgelöste Reaktion einer Element-Karte (PRD Karten, Builds und Entwicklungen 8.1/8.2), nur
## für das Bild: `CardElementEffects` merkt sie sich, die Welt holt sie ab
## (`CardElementEffects.take_bursts`) und zeigt sie (`CardReactionView`). Wen die Reaktion trifft,
## steht schon fest.

## Welche Reaktion.
enum Kind {
	## Splittertod: Ein Eingefrorener ist gestorben, seine Scherben fliegen zu `target_positions`.
	SHATTER_DEATH,
	## Thermoschock: Ein Feuertreffer hat einen Eingefrorenen zerschmettert, die Fläche bis
	## `radius_px` nimmt Feuerschaden.
	THERMAL_SHOCK,
}

var kind: Kind = Kind.SHATTER_DEATH
## Wo der Auslöser stand (der Tote bzw. der Getroffene).
var center: Vector2 = Vector2.ZERO
## Umkreis der Reaktion (Suche der Scherben bzw. Fläche des Thermoschocks).
var radius_px: float = 0.0
## Wo die Ziele standen (Splittertod: je Scherbe ein Ziel; Thermoschock: alle in der Fläche).
var target_positions: PackedVector2Array = PackedVector2Array()


static func create(
	burst_kind: Kind, at: Vector2, radius: float, targets: PackedVector2Array
) -> CardReactionBurst:
	var burst := CardReactionBurst.new()
	burst.kind = burst_kind
	burst.center = at
	burst.radius_px = maxf(radius, 0.0)
	burst.target_positions = targets
	return burst
