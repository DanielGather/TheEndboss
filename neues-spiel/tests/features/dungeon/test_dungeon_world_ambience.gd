extends DungeonWorldTestCase

# Neu, ohne TS-Vorlage (PRD Sound-System 4): Die Dungeon-Welt nennt das Ambiente Dungeon; die
# Hauptszene setzt es beim Öffnen einer Vollbild-Szene (test_main_fullscreen_audio.gd).


func test_the_world_asks_for_the_dungeon_ambience() -> void:
	var world := build_world(true, false)

	assert_eq(world.ambience_scene, AmbienceScene.Id.DUNGEON)
