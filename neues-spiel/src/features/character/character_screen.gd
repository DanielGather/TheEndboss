class_name CharacterScreen
extends VBoxContainer
## Die Charakter-Seite (PRD GUI-Untermenüs P1): Kopfzeile mit dem Enzyklopädie-Knopf, darunter zwei
## Spalten. Links die Figur (Level, Werte, Stab und Fertigkeit, am Ende "Zurücksetzen"), rechts die
## Raster ab Seitenanfang. Der Knopf "Passivbaum ›" im Level-Feld bittet mit
## `fullscreen_scene_requested` um den Passivbaum; die Hauptszene verbindet das Signal wie bei der
## Boss- und Dungeon-Auswahl.

## Bittet die Hauptszene, diese Vollbild-Szene zu öffnen.
signal fullscreen_scene_requested(scene: PackedScene)

## Der Passivbaum, den "Passivbaum ›" öffnet.
@export var passive_tree_scene: PackedScene

@onready var _level_panel: CharacterLevelPanel = %CharacterLevelPanel


func _ready() -> void:
	_level_panel.passive_tree_requested.connect(_on_passive_tree_requested)


func _on_passive_tree_requested() -> void:
	fullscreen_scene_requested.emit(passive_tree_scene)
