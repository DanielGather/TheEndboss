class_name RecipeLayout
extends HBoxContainer
## Der Zwei-Spalten-Aufbau der Rezept-Fenster (RecipeLayout.tsx in TheIdle): links die Liste, rechts
## die Detail-Spalte des gewählten Rezepts. Solange nichts gewählt ist, steht dort ein Hinweistext.
## Gemeinsam für Schmiede, Schmelze, ...
##
## Eine Szene setzt die Liste und die Detail-Spalte als Kinder dieses Layouts ein und übergibt der
## Layout-Szene die Detail-Spalte in `_ready()` (`detail`); der Hinweis ist Teil dieser Szene und
## rückt ans Ende.

## Der Hinweis, solange kein Rezept gewählt ist.
@export var empty_text: String = "":
	set(new_text):
		empty_text = new_text
		if is_node_ready():
			_hint_label.text = new_text

## Die Detail-Spalte (ein Kind dieses Layouts), vom Besitzer der Szene gesetzt. Sie ist sichtbar,
## solange ein Rezept gewählt ist.
var detail: Control = null

@onready var _hint_panel: PanelContainer = %HintPanel
@onready var _hint_label: Label = %HintLabel


func _ready() -> void:
	move_child(_hint_panel, -1)
	_hint_label.text = empty_text


## Zeigt die Detail-Spalte (ein Rezept ist gewählt) oder den Hinweis (keins).
func show_detail(is_shown: bool) -> void:
	assert(detail != null, "RecipeLayout.detail fehlt: die Szene setzt es in _ready().")
	detail.visible = is_shown
	_hint_panel.visible = not is_shown
