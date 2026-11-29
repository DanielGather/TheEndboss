class_name ItemArtEntry
extends RefCounted
## Ein Bild des Katalogs: Dateiname (Item-ID), Form, Farbe und welche Zeichnung es bekommt.

## Was gezeichnet wird.
enum Motif {
	RING,
	SIGNET_RING,
	AMULET,
	NECKLACE,
	BOOTS,
	SHOES,
	GLOVES,
	CLAWS,
	HELMET,
	HOOD,
	HAT,
	ROBE,
	CUIRASS,
	TROUSERS,
	GREAVES,
	SHOULDERS,
	STAFF_PLAIN,
	STAFF_BOOK,
	STAFF_TUNING_FORK,
	STAFF_CRYSTALS,
	STAFF_LENS,
	STAFF_SKULL,
	SKILL_RUNE,
	SUPPORT_RUNE,
}
## Machart: unterscheidet Teile derselben Art (Kupfer schlicht, Eisen mit Platten, Warlock mit
## Zeichen, Todesritter mit Stacheln).
enum Style { PLAIN, PLATED, ARCANE, GRIM }

const FILLED_CELL: String = "X"

## Dateiname ohne Endung, bei Ausrüstung und Stäben die Item-ID.
var item_id: String = ""
## Die Form wie in `ItemShape.rows`: Zeilen aus "X" (belegt) und "." (leer).
var shape_rows: PackedStringArray = PackedStringArray()
## Die Farbe des Items (`ItemDef.color`), bei Runen die Akzentfarbe des Steins.
var color: Color = Color.WHITE
var motif: Motif = Motif.RING
var style: Style = Style.PLAIN
## Akzent im Bild: Stein, Augen, Kristalle.
var accent: Color = Color.WHITE
## Nur Runen: welche Glyphe auf dem Stein steht (`ItemArtRuneGlyphs`).
var glyph_id: String = ""
## Nur Unterstützungs-Runen: die Stufe (1 bis 3), als Kerben am Rand.
var level: int = 0


static func create(
	new_item_id: String,
	new_shape_rows: PackedStringArray,
	new_color: Color,
	new_motif: Motif,
	new_style: Style,
	new_accent: Color
) -> ItemArtEntry:
	var entry := ItemArtEntry.new()
	entry.item_id = new_item_id
	entry.shape_rows = new_shape_rows
	entry.color = new_color
	entry.motif = new_motif
	entry.style = new_style
	entry.accent = new_accent
	return entry


static func create_rune(
	file_name: String, stone_color: Color, new_motif: Motif, new_glyph_id: String, new_level: int
) -> ItemArtEntry:
	var entry := create(
		file_name, PackedStringArray(["X"]), stone_color, new_motif, Style.PLAIN, stone_color
	)
	entry.glyph_id = new_glyph_id
	entry.level = new_level
	return entry


func get_column_count() -> int:
	return shape_rows[0].length()


func get_row_count() -> int:
	return shape_rows.size()


func is_cell_filled(column: int, row: int) -> bool:
	return shape_rows[row][column] == FILLED_CELL
