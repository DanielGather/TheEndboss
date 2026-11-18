class_name PassiveNode
extends RefCounted
## Ein Knoten des Passivbaums (Wunsch von Daniel vom 15.11.2026), von `PassiveTree` aus der Config
## gebaut: Art, Lage, Boni und Nachbarn. Nach dem Bau nie verändert.

enum Kind {
	## Der Startknoten in der Mitte, immer vergeben.
	START,
	## Ein kleiner Knoten auf einem Pfad oder im Ring (wenig auf einen Wert).
	SMALL,
	## Der große Knoten einer Gruppe (mehrere Werte).
	NOTABLE,
	## Der Schlüsselknoten einer Gruppe (ein Zusatz-Feature).
	KEYSTONE,
}

## Stabile Kennung, so steht er im Spielstand ("start", "<gruppe>:path:0", "<gruppe>:ring:2",
## "<gruppe>:notable", "<gruppe>:keystone").
var id: String
var kind: Kind
## Name für die Anzeige.
var display_name: String
## Erklärung (beim Schlüsselknoten: was er tut); leer bei kleinen Knoten.
var description: String
## Lage im Baum in Einheiten, der Start liegt bei (0, 0).
var position: Vector2
## Flache Boni (alle 0 = keine).
var stats: StatBlock
## Prozent-Boni auf den Endwert (-0,4 = 40 % weniger; alle 0 = keine). Nur Schlüsselknoten.
var percent_stats: StatBlock = StatBlock.new()
## Zusatz-Features für den Feuerball (nur Schlüsselknoten).
var effects: Array[AbilityUpgradeEffect] = []
## Nur für die Spielerstärke: geschätzter Faktor auf den Schaden pro Sekunde für Features, die die
## Rechnung der Werte nicht kennt (nur Schlüsselknoten; 1 = nichts).
var power_dps_factor: float = 1.0
## Nur für die Spielerstärke: geschätzter Faktor auf die effektiven Lebenspunkte (1 = nichts).
var power_ehp_factor: float = 1.0
## Die Gruppe (leer beim Start).
var cluster_id: StringName
## Farbe des Kerns (große und Schlüsselknoten).
var color: Color = Color.WHITE
## Die IDs der verbundenen Knoten.
var neighbor_ids: PackedStringArray = PackedStringArray()


static func create(
	node_id: String, node_kind: Kind, name: String, node_position: Vector2, node_stats: StatBlock
) -> PassiveNode:
	var node := PassiveNode.new()
	node.id = node_id
	node.kind = node_kind
	node.display_name = name
	node.position = node_position
	node.stats = node_stats if node_stats != null else StatBlock.new()
	return node
