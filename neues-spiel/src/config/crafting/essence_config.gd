class_name EssenceConfig
extends Resource
## Die Essenzen (PRD Essenzen 2): eine `EssenceDef` je Stufe, von der kleinsten bis zur glorreichen.
## Jede Stufe außer der höchsten nennt die nächste; zwei gleiche werden zu einer der nächsten Stufe.

@export_group("Stufen")
## Die Stufen der Essenzen, von klein nach groß.
@export var essences: Array[EssenceDef] = []

@export_group("Zusammenführen")
## Item-ID der Tasche, in der zwei gleiche Essenzen zu einer größeren werden (PRD Essenzen 3).
@export var merge_bag_item_id: String = "bag_essence"

@export_group("Oberfläche")
## Beschriftung des Knopfs im Fenster der Essenz-Tasche, der alle Paare zusammenführt.
@export var merge_all_button_text: String = "Alles zusammenführen"
## Tooltip des Knopfs "Alles zusammenführen".
@export var merge_all_tooltip: String = "Je zwei gleiche Essenzen werden zu einer größeren."
## Ein Teil der Kurzmeldung nach dem Zusammenführen; `%d` Stück, `%s` Name der neuen Essenz.
@export var toast_merged_format: String = "+%d %s"
## Trennt die Teile der Kurzmeldung, wenn mehrere Stufen entstanden sind.
@export var toast_separator: String = ", "
## Farbe, in der neu entstandene Essenzen kurz aufleuchten (dann zurück zu normal).
@export var merge_flash_color: Color = Color(1.6, 1.5, 1.1, 1.0)
## Wie lange das Aufleuchten abklingt, in Sekunden.
@export_range(0.05, 3.0, 0.05) var merge_flash_s: float = 0.6
## Zeile im Infokasten eines veredelten Stücks; `%s` Name des Werts, `%d` Prozent.
@export var tooltip_refined_format: String = "Veredelt: %s +%d %%"
## Zeile im Infokasten bei Extra-Sockeln; `%d` ihre Zahl.
@export var tooltip_extra_sockets_format: String = "Extra-Sockel: +%d"

@export_group("Regeln-Fenster")
## Überschrift der Regeln auf der Seite "Essenzen" (Regel 12).
@export var info_heading: String = "Essenzen"
## Die Regeln als Zeilen; Platzhalter `{max_sockets}` (höchstens so viele Sockel je Stück).
@export var info_rules_lines: Array[String] = [
	"Einschmelzen gibt Essenzen: je besser die Qualität des Stücks, desto größer die Essenz.",
	(
		"In der Essenz-Tasche eine Essenz auf eine gleiche ziehen: Je zwei werden zu einer größeren,"
		+ " ein ungerader Rest bleibt liegen. „Alles zusammenführen“ macht das für die ganze Tasche."
	),
	"Eine glorreiche Essenz entspricht 32 kleinen und lässt sich nicht weiter zusammenführen.",
	(
		"In der Schmiede wählt das „+“ im Zusatzfeld eine Essenz (eine je Schmieden); sie wird"
		+ " beim Schmieden aus Taschen und Lager verbraucht."
	),
	(
		"Extra-Sockel gibt es nur an Stücken mit Sockeln (Kopf, Schultern, Halskette, Ring),"
		+ " höchstens {max_sockets} Sockel je Stück."
	),
]
## Zeile mit dem Qualitäts-Bonus einer Stufe; `{quality}` Name der Stufe, `{percent}` Bonus.
@export var info_quality_format: String = "Qualität: +{percent} {quality}"
## Zeile, wozu zwei dieser Essenzen werden; `{next}` Name der nächsten Stufe.
@export var info_next_format: String = "Zwei werden zu: {next}"
## Überschrift der Begriffe auf der Seite.
@export var info_terms_heading: String = "Begriffe"
## Begriff "Veredelt" und seine Erklärung (Tooltip).
@export var term_refined_text: String = "Veredelt"
## Erklärung zu "Veredelt".
@export var term_refined_tooltip: String = "Ein Wert ist durch eine Essenz verstärkt."
## Begriff "Extra-Sockel".
@export var term_extra_sockets_text: String = "Extra-Sockel"
## Erklärung zu "Extra-Sockel".
@export var term_extra_sockets_tooltip: String = "Sockel aus einer Essenz, zu den übrigen dazu."

@export_group("Wirkung (Texte)")
## Wirkung einer Veredelung mit Chance; `{count}` Werte, `{percent}` Bonus in %, `{chance}` Chance.
@export var effect_refine_format: String = "Veredelung: {count} Werte +{percent} %, Chance {chance}"
## Dieselbe Wirkung für genau einen Wert; Platzhalter wie `effect_refine_format`.
@export
var effect_refine_one_format: String = "Veredelung: {count} Wert +{percent} %, Chance {chance}"
## Wirkung einer sicheren Veredelung (Chance 100 %); `{count}` Werte, `{percent}` Bonus in %.
@export var effect_refine_sure_format: String = "Veredelung: {count} Werte +{percent} %"
## Dieselbe sichere Veredelung für genau einen Wert; Platzhalter wie `effect_refine_sure_format`.
@export var effect_refine_sure_one_format: String = "Veredelung: {count} Wert +{percent} %"
## Wirkung der Extra-Sockel; `{count}` Sockel (+1 oder +2), `{chance}` Chance.
@export var effect_socket_format: String = "Extra-Sockel +{count}: Chance {chance}"


## Die Stufe dieser Essenz, oder null, wenn das Item keine Essenz ist.
func get_essence(essence_item_id: String) -> EssenceDef:
	for essence in essences:
		if essence != null and essence.item_id == essence_item_id:
			return essence
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jede Stufe gültig, keine doppelt, jede nächste
## Stufe ist eine Essenz dieser Config, genau eine höchste Stufe und kein Kreis.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Array[String] = []
	var top_count := 0
	if merge_bag_item_id.strip_edges().is_empty():
		problems.append("merge_bag_item_id darf nicht leer sein.")
	if merge_all_button_text.strip_edges().is_empty():
		problems.append("merge_all_button_text darf nicht leer sein.")
	if not toast_merged_format.contains("%d") or not toast_merged_format.contains("%s"):
		problems.append("toast_merged_format braucht %d und %s.")
	if not tooltip_refined_format.contains("%s") or not tooltip_refined_format.contains("%d"):
		problems.append("tooltip_refined_format braucht %s und %d.")
	if not tooltip_extra_sockets_format.contains("%d"):
		problems.append("tooltip_extra_sockets_format braucht %d.")
	for format_name: String in [
		"effect_refine_format", "effect_refine_one_format", "effect_socket_format"
	]:
		if not String(get(format_name)).contains("{chance}"):
			problems.append("%s braucht {chance}." % format_name)
	if info_heading.strip_edges().is_empty() or info_rules_lines.is_empty():
		problems.append("info_heading und info_rules_lines dürfen nicht leer sein.")
	if merge_flash_s <= 0.0:
		problems.append("merge_flash_s muss größer als 0 sein (ist %s)." % merge_flash_s)
	for essence_index in essences.size():
		var essence := essences[essence_index]
		if essence == null:
			problems.append("essences[%d] fehlt." % essence_index)
			continue
		for essence_problem in essence.validate():
			problems.append('Essenz "%s": %s' % [essence.item_id, essence_problem])
		if seen_ids.has(essence.item_id):
			problems.append('Essenz "%s" kommt doppelt vor.' % essence.item_id)
		seen_ids.append(essence.item_id)
		if essence.next_item_id.is_empty():
			top_count += 1
	if not problems.is_empty():
		return problems
	if top_count != 1:
		problems.append(
			"Es braucht genau eine höchste Stufe ohne next_item_id (sind %d)." % top_count
		)
	for essence in essences:
		problems.append_array(_find_chain_problems(essence))
	return problems


## Folgt der Kette ab dieser Stufe: Jede nächste Stufe muss es geben, und sie endet ohne Kreis.
func _find_chain_problems(start: EssenceDef) -> Array[String]:
	var problems: Array[String] = []
	var current := start
	for _step in essences.size():
		if current.next_item_id.is_empty():
			return problems
		var next_essence := get_essence(current.next_item_id)
		if next_essence == null:
			problems.append(
				(
					'Essenz "%s": next_item_id "%s" ist keine Essenz.'
					% [current.item_id, current.next_item_id]
				)
			)
			return problems
		current = next_essence
	problems.append('Essenz "%s": Die Kette der Stufen ergibt einen Kreis.' % start.item_id)
	return problems
