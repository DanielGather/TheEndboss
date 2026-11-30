extends GutTest

# Regel 8 und PRD_Dungeon2_Friedhof 3.2: Jede unendliche Karte prüft sich selbst; die des Friedhofs
# hat ein Kachelset mit Grundmuster und zwei Varianten, Gräber und Fässer als aufrechte Deko.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon/map"
const GRAVEYARD_PATH: String = "res://src/config/dungeon/map/graveyard_map.tres"


func test_all_map_files_are_valid() -> void:
	var all_maps := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, InfiniteMapDef)

	assert_gt(all_maps.size(), 0, "Keine InfiniteMapDef-.tres unter %s" % CONFIG_DIRECTORY)
	for map in all_maps:
		assert_eq((map as InfiniteMapDef).validate(), [] as Array[String], map.resource_path)


func test_the_graveyard_tile_set_holds_the_base_pattern_and_its_variants() -> void:
	var map := load(GRAVEYARD_PATH) as InfiniteMapDef
	var source := map.tile_set.get_source(0) as TileSetAtlasSource

	assert_eq(source.get_atlas_grid_size(), Vector2i(8, map.get_atlas_rows()))
	assert_eq(map.get_atlas_rows(), 24)
	for row in map.get_atlas_rows():
		for column in 8:
			assert_true(source.has_tile(Vector2i(column, row)), "%d:%d" % [column, row])


func test_the_graveyard_has_graves_and_barrels_standing_upright() -> void:
	var map := load(GRAVEYARD_PATH) as InfiniteMapDef
	var upright_files: Array[String] = []
	for decoration in map.decorations:
		if decoration.upright:
			upright_files.append(decoration.texture.resource_path.get_file())

	assert_has(upright_files, "grave_round.png")
	assert_has(upright_files, "grave_cross.png")
	assert_has(upright_files, "barrel.png")
	assert_has(upright_files, "barrel_lying.png")


func test_a_decoration_needs_an_anchor_inside_its_image() -> void:
	var decoration := (
		(load(GRAVEYARD_PATH) as InfiniteMapDef).decorations[0].duplicate() as MapDecorationDef
	)
	decoration.anchor_px = Vector2(-1.0, 0.0)

	assert_string_contains("\n".join(decoration.validate()), "anchor_px")
