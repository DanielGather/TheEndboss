extends GutTest

# Neu (PRD UI-Überarbeitung, Etappe 7; Regel 14): Jeder Dungeon hat für seine Kachel eine eigene,
# deckende Akzentfarbe und ein Bild aus seinen Gegnern (der Lauf-Clip eines Gegner-Sprites, in einer
# ganzzahligen Vergrößerung). Ohne Bild (null) zeigt die Kachel nur den Schein.

const CRYPT_PATH: String = "res://src/config/dungeon/dungeons/crypt.tres"


func _valid_dungeon() -> DungeonDef:
	return (load(CRYPT_PATH) as DungeonDef).duplicate() as DungeonDef


func test_the_crypt_has_its_own_accent_and_a_skeleton_as_picture() -> void:
	var crypt := load(CRYPT_PATH) as DungeonDef

	assert_eq(crypt.accent_color.a, 1.0)
	assert_ne(crypt.accent_color, Color.WHITE)
	assert_eq(
		crypt.portrait_sprite.resource_path, "res://src/config/dungeon/skeleton_melee_sprite.tres"
	)
	assert_gte(crypt.portrait_scale, 1.0)
	assert_eq(crypt.validate(), [] as Array[String])


func test_a_see_through_accent_is_rejected() -> void:
	var dungeon := _valid_dungeon()
	dungeon.accent_color = Color(1, 0, 0, 0.5)

	assert_string_contains(" ".join(dungeon.validate()), "accent_color")


func test_a_picture_smaller_than_its_sheet_is_rejected() -> void:
	var dungeon := _valid_dungeon()
	dungeon.portrait_scale = 0.5

	assert_string_contains(" ".join(dungeon.validate()), "portrait_scale")


func test_a_dungeon_without_picture_is_valid() -> void:
	var dungeon := _valid_dungeon()
	dungeon.portrait_sprite = null

	assert_eq(dungeon.validate(), [] as Array[String])
