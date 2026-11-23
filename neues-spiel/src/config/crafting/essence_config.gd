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
