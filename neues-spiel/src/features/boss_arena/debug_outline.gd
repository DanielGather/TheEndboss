class_name DebugOutline
extends RefCounted
## Ein Umriss des Debug-Overlays: ein geschlossener Linienzug in Arena-Koordinaten und seine Farbe.
## Das Overlay baut eine Liste davon (das Modell) und zeichnet sie; so lässt sich prüfen, *was*
## gezeigt wird, ohne ein Fenster zu rendern. Ein Wertobjekt.

## Die Ecken des Umrisses in Arena-Einheiten; der Zug ist geschlossen (der letzte Punkt verbindet
## sich mit dem ersten).
var points: PackedVector2Array
var color: Color


static func create(outline_points: PackedVector2Array, outline_color: Color) -> DebugOutline:
	assert(outline_points.size() >= 3, "Ein Umriss hat mindestens drei Punkte.")
	var outline := DebugOutline.new()
	outline.points = outline_points
	outline.color = outline_color
	return outline
