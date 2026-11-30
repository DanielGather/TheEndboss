class_name MapDecorationDef
extends Resource
## Eine Art Deko auf der unendlichen Karte (PRD_Dungeon2_Friedhof 3.2): ein Bild (Grab, Fass, Baum,
## Grasbüschel …), wie oft es je Chunk vorkommt und wie es steht. Rein optisch: Figur und Gegner
## laufen hindurch (es gibt keine Physik). Aufrechte Deko wird nach ihrem Fußpunkt mit Figur und
## Gegnern in die Tiefe sortiert, flache liegt auf dem Boden unter allem.

@export_group("Bild")
## Das Bild (mit eingebranntem Schatten).
@export var texture: Texture2D
## Der Fußpunkt im Bild in Pixeln (dort steht die Deko auf dem Boden; zählt für die Tiefe).
@export var anchor_px: Vector2 = Vector2.ZERO
## Skalierung des Bildes in der Welt.
@export var scale: float = 1.0
## Darf das Bild zufällig waagerecht gespiegelt werden (mehr Abwechslung)?
@export var random_flip: bool = true

@export_group("Häufigkeit")
## Mindestens so viele je Chunk.
@export var min_per_chunk: int = 0
## Höchstens so viele je Chunk (gewürfelt zwischen min und max).
@export var max_per_chunk: int = 2
## Mindestabstand ihres Fußpunkts zu jeder anderen aufrechten Deko in Einheiten (nur aufrechte).
@export var min_spacing_px: float = 120.0

@export_group("Tiefe")
## Aufrecht (nach Fußpunkt mit Figur und Gegnern sortiert) oder flach (auf dem Boden, unter allem).
@export var upright: bool = true


func validate() -> Array[String]:
	var problems: Array[String] = []
	if texture == null:
		problems.append("texture fehlt.")
	problems.append_array(ConfigChecks.find_positive_problems("scale", scale))
	problems.append_array(ConfigChecks.find_non_negative_problems("min_per_chunk", min_per_chunk))
	if max_per_chunk < min_per_chunk:
		problems.append(
			(
				"max_per_chunk (%d) ist kleiner als min_per_chunk (%d)."
				% [max_per_chunk, min_per_chunk]
			)
		)
	problems.append_array(ConfigChecks.find_non_negative_problems("min_spacing_px", min_spacing_px))
	if texture != null:
		var size := texture.get_size()
		if anchor_px.x < 0.0 or anchor_px.y < 0.0 or anchor_px.x > size.x or anchor_px.y > size.y:
			problems.append("anchor_px (%s) liegt außerhalb des Bildes (%s)." % [anchor_px, size])
	return problems
