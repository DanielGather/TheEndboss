class_name PassiveSearch
extends RefCounted
## Die Suche im Passivbaum (PRD Stäbe/Runen/Passivbaum 7.6): findet Knoten über ihren Namen und
## über das, was sie geben (Werte wie im Infokasten und die Beschreibung). Groß- und Kleinschreibung
## sind egal. Reine Funktion (Regel 5).


## Die IDs der Knoten, die zu `query` passen, in der Reihenfolge des Baums. Eine leere Suche findet
## nichts. `bonus_line_format` mit den Platzhaltern `{value}` und `{stat}` (wie im Infokasten).
static func find(tree: PassiveTree, query: String, bonus_line_format: String) -> PackedStringArray:
	var hits := PackedStringArray()
	var needle := query.strip_edges()
	if tree == null or needle.is_empty():
		return hits
	for node in tree.get_nodes():
		if build_text(node, bonus_line_format).containsn(needle):
			hits.append(node.id)
	return hits


## Alles, was die Suche von einem Knoten liest: Name, Werte, Beschreibung.
static func build_text(node: PassiveNode, bonus_line_format: String) -> String:
	var parts := PackedStringArray([node.display_name])
	parts.append_array(
		PackedStringArray(
			PassiveBonusText.build_lines(node.stats, node.percent_stats, bonus_line_format)
		)
	)
	parts.append(node.description)
	return "\n".join(parts)
