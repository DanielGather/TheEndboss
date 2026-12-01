class_name InfoButton
extends Button
## Der kleine Knopf "i", der die Dungeon-Info-Box zeigt (PRD Fähigkeiten-Upgrades 11.2): Beim
## Darüberfahren erscheint die Box als eigener Tooltip (kein reiner Text), ein Klick pinnt sie an
## (das Fenster öffnet der Besitzer über `pressed`). Den Tooltip baut `tooltip_factory`; Godot gibt
## ihn nach dem Anzeigen frei, jeder Aufruf liefert also eine neue Box. Mindestgröße 44 Pixel, mit
## Fokus und Tastatur bedienbar.

## Baut die Box für den Tooltip; liefert ein `Control` oder `null`. Der Besitzer setzt sie.
var tooltip_factory: Callable = Callable()


## Die Box wird kurz an diesem (sichtbaren) Knopf angeordnet (`TooltipLayout`), bevor Godot sie ins
## noch versteckte Popup legt; dort ordnen Container nicht an, Godot mäße ihre umbrechenden Zeilen
## ohne Breite und das Popup würde bildschirmhoch.
func _make_custom_tooltip(_for_text: String) -> Object:
	if not tooltip_factory.is_valid():
		return null
	var box := tooltip_factory.call() as Control
	if box != null:
		add_child(box)
		TooltipLayout.settle(box)
		remove_child(box)
	return box
