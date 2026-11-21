extends GutTest

# Neu (PRD UI-Überarbeitung, Etappe 7): `PortraitTile` ist die Kachel mit Bild für Bosse und
# Dungeons (vorher `BossTile`). Ohne Clip bleibt der Bildbereich mit dem Schein, das Bild ist leer.

const TileScene = preload("res://src/ui/portrait_tile.tscn")

var _tile: PortraitTile


func before_each() -> void:
	_tile = add_child_autofree(TileScene.instantiate()) as PortraitTile


func test_without_a_clip_only_the_glow_shows() -> void:
	_tile.show_portrait(null, 100, 3.0, Color8(0xd6, 0xb1, 0x6a), 0.35, 200)

	assert_null(_tile.get_portrait().get_clip())
	assert_eq(_tile.get_accent_color(), Color8(0xd6, 0xb1, 0x6a))
	assert_eq((_tile.get_node("%PortraitArea") as Control).custom_minimum_size.y, 200.0)


func test_texts_and_rating_show() -> void:
	_tile.show_texts("Krypta", "Stufe 2", "Höchste Stufe: 1")
	_tile.show_rating("Schwer", Color.ORANGE)

	assert_eq(_tile.get_name_text(), "Krypta")
	assert_eq(_tile.get_tier_text(), "Stufe 2")
	assert_eq(_tile.get_record_text(), "Höchste Stufe: 1")
	assert_eq(_tile.get_rating_text(), "Schwer")
