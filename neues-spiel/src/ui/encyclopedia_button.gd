class_name EncyclopediaButton
extends Button
## Der Knopf „Mehr in der Enzyklopädie“ in einem Fenster des Spiels (Daniel, 24.11.2026). Er nennt
## die Seite; die Hauptszene hört auf alle diese Knöpfe ihrer Panels und öffnet sie.

## Der Spieler will diese Seite lesen. `subject_id`: Dungeon oder Boss der Seite (leer = keiner).
signal page_requested(page: InfoSection.Category, subject_id: String)

## Text und Symbol des Knopfs.
@export var config: EncyclopediaButtonConfig
## Die Seite, die sich öffnet.
@export var page: InfoSection.Category = InfoSection.Category.FIRST_STEPS

## Dungeon oder Boss ("dungeon:…", "boss:…"), den das Fenster gerade zeigt.
var subject_id: String = ""


func _ready() -> void:
	text = config.text
	icon = config.icon
	pressed.connect(_on_pressed)


func _on_pressed() -> void:
	page_requested.emit(page, subject_id)
