class_name ItemStatList
extends VBoxContainer
## Die Werte eines Items als Liste (ItemStatList.tsx in TheIdle): eine Zeile je Charakterwert mit
## einem Wert ungleich 0, in der Reihenfolge der Charakterwerte ("+5 Leben", "+5 % Kritische
## Trefferchance", "+0,25 Lebensregeneration/s"). Ein Wert 0 gilt als "nicht auf diesem Item
## vorhanden" und wird ausgeblendet. Wiederverwendet in der Schmiede und später im Tooltip des
## Rasters, damit ein neuer Wert automatisch überall auftaucht.
##
## Der Baustein liest die Werte nur (den `StatBlock` der Ausrüstung aus der Config) und rechnet
## nichts; er kennt den `GameState` nicht.

## Theme-Variante der Zeilen; kleinere Fenster (Stationen) nehmen eine kleinere.
@export var label_variation: StringName = &"AccentLabel"


## Zeigt diese Werte (eine Zeile je Wert ungleich 0). Ohne Werte bleibt die Liste leer: Ob dann
## ein Hinweis wie "Keine Werte" erscheint, entscheidet der Aufrufer (`has_any_stat`).
func show_stats(stats: StatBlock) -> void:
	var active_definitions := _get_active_definitions(stats)
	while get_child_count() > active_definitions.size():
		var surplus_entry := get_child(get_child_count() - 1)
		remove_child(surplus_entry)
		surplus_entry.queue_free()
	while get_child_count() < active_definitions.size():
		var new_entry := Label.new()
		new_entry.theme_type_variation = label_variation
		add_child(new_entry)

	for entry_index in active_definitions.size():
		var definition := active_definitions[entry_index]
		(get_child(entry_index) as Label).text = format_bonus(
			definition, stats.get_value(definition.key)
		)


## Hat das Item mindestens einen Wert ungleich 0?
static func has_any_stat(stats: StatBlock) -> bool:
	return not _get_active_definitions(stats).is_empty()


## Der Text einer Zeile (`formatStatBonus` in der Referenz), aus `Stats.format_bonus`.
static func format_bonus(definition: StatDefinition, value: float) -> String:
	return Stats.format_bonus(definition, value)


static func _get_active_definitions(stats: StatBlock) -> Array[StatDefinition]:
	var active_definitions: Array[StatDefinition] = []
	for definition in Stats.get_definitions():
		if stats.get_value(definition.key) != 0.0:
			active_definitions.append(definition)
	return active_definitions
