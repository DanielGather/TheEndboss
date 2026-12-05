class_name VocationDef
extends Resource
## Eine Berufung (PRD Berufungen und Passivbaum 4.1): die eine große Entscheidung über dem
## Passivbaum, mit einem eigenen kleinen Baum. Die Knoten hängen über `VocationNodeDef.parent_id`
## aneinander: ein Stamm, dann eine Gabel in zwei Äste, an deren Ende je eine Kernregel steht.

## Das gezeichnete Zeichen der Berufung im Fenster (Etappe 4), solange es kein `portrait` gibt.
enum Emblem { FLAME, STORM, BLOOD, FROST, RUNE, SOUL }

@export_group("Anzeige")
## Feste ID (steht im Spielstand, nie umbenennen). Beispiel: "pyromant".
@export var id: StringName = &""
## Name für den Spieler. Beispiel: "Pyromant".
@export var display_name: String = ""
## Wer diese Berufung ist, in einem Satz, für die Auswahl-Karte.
@export_multiline var description: String = ""
## Akzentfarbe (Regel 14): Auswahl-Karte, Fensterkopf, Hervorhebungen. Text in dieser Farbe nur mit
## mindestens 4,5 : 1 Kontrast zum Hintergrund.
@export var accent_color: Color = Color.WHITE
## Zweitfarbe für Funken, Licht und das Zeichen im Fenster (Sturmrufer: Gelb zum Stahlblau). Nur
## Schein, nie Text.
@export var glow_color: Color = Color.WHITE
## Das gezeichnete Zeichen auf der Auswahl-Karte und im Baum, solange `portrait` leer ist.
@export var emblem: Emblem = Emblem.FLAME
## Gezeichnete Figur für die Auswahl-Karte. Leer = das gezeichnete Zeichen (`emblem`).
@export var portrait: Texture2D

@export_group("Baum")
## Die Knoten des Baums (Stamm, Äste, Kernregeln), Reihenfolge nur für die Anzeige.
@export var nodes: Array[VocationNodeDef] = []


## Der Knoten mit dieser ID, oder null.
func find_node_def(node_id: StringName) -> VocationNodeDef:
	for node_def in nodes:
		if node_def != null and node_def.id == node_id:
			return node_def
	return null


## Prüft sich selbst (Regel 8): Werte, Knoten und den Baum (eindeutige IDs, genau ein Anfang, jeder
## Vorgänger vorhanden, keine Schleife, mindestens eine Kernregel, an einer Kernregel hängt nichts).
## Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id == &"":
		problems.append("id fehlt.")
	if display_name.strip_edges().is_empty():
		problems.append("display_name fehlt.")
	if description.strip_edges().is_empty():
		problems.append("description fehlt.")
	if accent_color.a <= 0.0:
		problems.append("accent_color ist unsichtbar.")
	if glow_color.a <= 0.0:
		problems.append("glow_color ist unsichtbar.")
	for node_def in nodes:
		if node_def == null:
			problems.append("nodes enthält einen leeren Eintrag.")
			continue
		for problem in node_def.validate():
			problems.append('nodes: "%s": %s' % [node_def.id, problem])
	for problem in _find_tree_problems():
		problems.append("nodes: %s" % problem)
	return problems


func _find_tree_problems() -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Dictionary[StringName, bool] = {}
	var root_count := 0
	var core_count := 0
	for node_def in nodes:
		if node_def == null:
			continue
		if seen_ids.has(node_def.id):
			problems.append('Die ID "%s" gibt es doppelt.' % node_def.id)
		seen_ids[node_def.id] = true
		core_count += 1 if node_def.is_core else 0
		if node_def.parent_id == &"":
			root_count += 1
			continue
		var parent := find_node_def(node_def.parent_id)
		if parent == null:
			problems.append(
				'"%s" hängt an "%s", den es nicht gibt.' % [node_def.id, node_def.parent_id]
			)
		elif parent.is_core:
			problems.append('"%s" hängt an der Kernregel "%s".' % [node_def.id, parent.id])
		elif not _reaches_root(node_def):
			problems.append('"%s" liegt in einer Schleife.' % node_def.id)
	if root_count != 1:
		problems.append("Genau ein Knoten braucht keinen Vorgänger (sind %d)." % root_count)
	if core_count == 0:
		problems.append("Es gibt keine Kernregel.")
	return problems


## Führt die Kette der Vorgänger zu einem Anfang (höchstens so viele Schritte wie Knoten)?
func _reaches_root(node_def: VocationNodeDef) -> bool:
	var current := node_def
	for _step in nodes.size():
		if current == null:
			return false
		if current.parent_id == &"":
			return true
		current = find_node_def(current.parent_id)
	return false
