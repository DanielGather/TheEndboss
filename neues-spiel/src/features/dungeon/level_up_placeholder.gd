class_name LevelUpPlaceholder
extends CanvasLayer
## Platzhalter für das Level-up-Overlay, bis Phase 8c es baut (`LevelUpOverlay.tsx`): ein Knopf je
## angebotenem Upgrade mit dessen Text aus der Config (`AbilityUpgradeOption.label`). Er läuft nur,
## solange der Baum pausiert (`PROCESS_MODE_WHEN_PAUSED`, in der Szene), und entscheidet nichts:
## Ein Klick meldet die Wahl (`upgrade_chosen`), die Welt wendet sie an. Ohne eigenes Aussehen (das
## Theme des Projekts), ohne eigene Texte.

## Der Spieler hat dieses Upgrade gewählt.
signal upgrade_chosen(option_id: String)

@onready var _choices: VBoxContainer = %Choices


func _ready() -> void:
	visible = false


## Zeigt je Option einen Knopf.
func show_choices(options: Array[AbilityUpgradeOption]) -> void:
	_clear()
	for option in options:
		var button := Button.new()
		button.text = option.label
		button.pressed.connect(upgrade_chosen.emit.bind(option.id))
		_choices.add_child(button)
	visible = true


func hide_choices() -> void:
	visible = false
	_clear()


## Die Knöpfe, die gerade zu sehen sind.
func get_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for child in _choices.get_children():
		buttons.append(child as Button)
	return buttons


func _clear() -> void:
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
