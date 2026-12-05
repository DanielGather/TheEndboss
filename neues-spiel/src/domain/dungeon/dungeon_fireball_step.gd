class_name DungeonFireballStep
extends RefCounted
## Was ein Schritt der Feuerbälle im Dungeon ergibt (`DungeonFireballShots.advance`): die Treffer
## an den Gegnern, wo Feuerbälle eingeschlagen sind und welche Feuerbälle in diesem Schritt neu
## losgeflogen sind (Zwillinge, Splitter). Nach dem Schritt nie verändert.

## Die Treffer dieses Schritts in der Reihenfolge der Feuerbälle, danach die Takte der Pfützen.
var hits: Array[AbilityHit] = []
## Wo Feuerbälle eingeschlagen sind (letzter Treffer, Rand der Welt, Zerfall in Splitter).
var impact_positions: Array[Vector2] = []
## Das Element je Einschlag, gleich lang wie `impact_positions` (Pfützen: Feuer), damit jeder
## Einschlag wie sein Feuerball aussieht.
var impact_elements: Array[Element.Kind] = []

## Die Feuerbälle, die in diesem Schritt losgeflogen sind: erst die Zwillinge, dann die Splitter.
var launched_flights: Array[FireballFlight] = []


## Ein Einschlag an `at` im Element `element`.
func add_impact(at: Vector2, element: Element.Kind) -> void:
	impact_positions.append(at)
	impact_elements.append(element)
