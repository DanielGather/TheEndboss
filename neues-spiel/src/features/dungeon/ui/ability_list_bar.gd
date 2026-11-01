class_name AbilityListBar
extends Control
## Die Fähigkeiten-Leiste am unteren Rand des Dungeons (neu, ohne Vorbild in der Referenz): je
## gewählter Fähigkeit ein `AbilityListEntry`, von links nach rechts in der Reihenfolge der
## Freischaltung. Sie zeigt, wie lange es bis zum nächsten Einsatz dauert, und Schaden und Radius;
## unter dem Zeiger erscheinen alle Werte.
##
## Ein Baustein: Er kennt weder Spiel noch Welt. Die Welt gibt ihm je Frame die `AbilityInfo`s der
## freigeschalteten Fähigkeiten (`show_abilities`); ändern sich die Stats (Abklingzeit-Verringerung,
## Upgrades), zeigt die nächste Runde die neuen Zahlen. Er fängt nur Klicks auf die Einträge, der
## Rest des Bildschirms bleibt frei. In der Pause läuft er weiter (die Welt setzt ihn auf
## `PROCESS_MODE_ALWAYS`), damit man auch dann über die Fähigkeiten fahren kann.

## Texte, Maße und das Aussehen der Fähigkeiten.
@export var config: AbilityListUiConfig
## Die Szene eines Eintrags.
@export var entry_scene: PackedScene

var _entries: Array[AbilityListEntry] = []

@onready var _margin: MarginContainer = %Margin
@onready var _row: HBoxContainer = %Row


func _ready() -> void:
	_margin.add_theme_constant_override(&"margin_bottom", config.bottom_margin_px)
	_row.add_theme_constant_override(&"separation", config.entry_gap_px)


## Zeigt diese Fähigkeiten, in dieser Reihenfolge. Ändert sich, welche es sind, baut die Leiste die
## Einträge neu auf; sonst aktualisiert sie die vorhandenen.
func show_abilities(infos: Array[AbilityInfo]) -> void:
	if not _has_same_abilities(infos):
		_rebuild(infos)
	for index in infos.size():
		_entries[index].show_info(infos[index], config)


## Die Einträge von links nach rechts.
func get_entries() -> Array[AbilityListEntry]:
	return _entries.duplicate()


func _has_same_abilities(infos: Array[AbilityInfo]) -> bool:
	if infos.size() != _entries.size():
		return false
	for index in infos.size():
		if _entries[index].get_info() == null:
			return false
		if _entries[index].get_info().ability_id != infos[index].ability_id:
			return false
	return true


func _rebuild(infos: Array[AbilityInfo]) -> void:
	for old_entry in _entries:
		_row.remove_child(old_entry)
		old_entry.queue_free()
	_entries = []
	for info in infos:
		var entry := entry_scene.instantiate() as AbilityListEntry
		_row.add_child(entry)
		_entries.append(entry)
		entry.show_info(info, config)
