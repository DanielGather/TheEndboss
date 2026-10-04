class_name TitledPanel
extends PanelContainer
## Ein Rahmen mit Überschrift (Panel.tsx in TheIdle). Eine Szene hängt ihren Inhalt als Kinder des
## Panels ein; `_ready()` verschiebt sie in den Inhaltsbereich unter der Überschrift
## (`get_content()`). Aussehen (Rahmen, Abstände, Schrift) steht im Theme, nicht hier.

## Die Überschrift. Angezeigt wird sie in Großbuchstaben (`text-transform: uppercase` der
## Referenz); leer = keine Überschriftzeile.
@export var title: String = "":
	set(new_title):
		title = new_title
		if is_node_ready():
			_update_title()

@onready var _title_label: Label = %TitleLabel
@onready var _content: VBoxContainer = %Content


func _ready() -> void:
	# Kinder, die die einbindende Szene gesetzt hat, gehören in den Inhaltsbereich. Der Rumpf mit
	# Überschrift und Inhalt ist das einzige Kind, das dieser Szene selbst gehört.
	var body := _content.get_parent()
	for child in get_children():
		if child != body:
			child.reparent(_content)
	_update_title()


## Der Bereich unter der Überschrift, in den der Inhalt gehört.
func get_content() -> VBoxContainer:
	return _content


func _update_title() -> void:
	_title_label.text = title.to_upper()
	_title_label.visible = not title.is_empty()
