class_name PassiveNode
extends RefCounted
## Ein Knoten des Passivbaums (Wunsch von Daniel vom 15.11.2026), von `PassiveTree` aus der Config
## gebaut: Art, Lage, Boni und Nachbarn. Nach dem Bau nie verändert.

enum Kind {
	## Der Startknoten in der Mitte, immer vergeben.
	START,
	## Ein kleiner Knoten im Kreis eines Clusters (wenig auf einen Wert oder ein kleiner Effekt).
	SMALL,
	## Der große Knoten einer Gruppe (mehrere Werte).
	NOTABLE,
	## Ein Schlüsselknoten am Außenrand (ein Vorteil gegen einen Preis).
	KEYSTONE,
	## Ein Wegknoten zwischen zwei Clustern (der Leitwert seines Sektors).
	WAY,
	## Eine Fassung für ein 1×1-Relikt (gibt selbst nichts).
	SOCKET,
}

## Stabile Kennung, so steht er im Spielstand ("start", "<cluster>:small:2", "<cluster>:notable",
## "way:<a>:<b>:0", "keystone:<id>", "socket:<id>").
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
## Prozent-Boni auf den Endwert (-0,4 = 40 % weniger; alle 0 = keine).
var percent_stats: StatBlock = StatBlock.new()
## Effekte für Fähigkeiten; jede Fähigkeit nimmt nur, was zu ihren Tags passt.
var effects: Array[AbilityUpgradeEffect] = []
## Regeln der Figur außerhalb von Fähigkeiten (leer = keine).
var rules: Array[PassiveRuleDef] = []
## Nur für die Spielerstärke: geschätzter Faktor auf den Schaden pro Sekunde für Features, die die
## Rechnung der Werte nicht kennt (nur Schlüsselknoten; 1 = nichts).
var power_dps_factor: float = 1.0
## Nur für die Spielerstärke: geschätzter Faktor auf die effektiven Lebenspunkte (1 = nichts).
var power_ehp_factor: float = 1.0
## Der Cluster (bei einem Schlüsselknoten der, hinter dem er liegt; leer bei Start, Wegknoten und
## Fassungen).
var cluster_id: StringName
## Der Sektor, in dem der Knoten liegt.
var zone: PassiveZone.Zone = PassiveZone.Zone.DESTRUCTION
## Farbe des Kerns (große und Schlüsselknoten).
var color: Color = Color.WHITE
## Das gezeichnete Zeichen eines Schlüsselknotens (sonst `NONE`).
var glyph: PassiveKeystoneDef.Glyph = PassiveKeystoneDef.Glyph.NONE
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


## Übernimmt Werte, Effekte, Regeln, Schätzfaktoren und Beschreibung aus der Config. Ohne eigenen
## Namen heißt der Knoten nach dem ersten Wert, den der Bonus gibt.
func apply_bonus(bonus: PassiveNodeBonus) -> void:
	if bonus == null:
		return
	stats = bonus.get_stats()
	percent_stats = bonus.get_percent_stats()
	effects = bonus.effects
	rules = bonus.rules
	power_dps_factor = bonus.power_dps_factor
	power_ehp_factor = bonus.power_ehp_factor
	if not bonus.description.is_empty():
		description = bonus.description
	if not bonus.display_name.is_empty():
		display_name = bonus.display_name
		return
	for definition in Stats.get_definitions():
		if stats.get_value(definition.key) != 0.0:
			display_name = definition.label
			return
