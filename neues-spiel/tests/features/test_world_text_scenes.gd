extends GutTest

# Neu (PRD UI-Überarbeitung, Nachtrag zu Etappe 1): Boss-Arena (und damit jede geerbte Arena) und
# Dungeon haben einen `WorldTextOversampling` mit ihrer Kamera, damit Texte in der Welt scharf
# bleiben (Daniel, 21.11.2026: Zahlen im Boss-Kampf unscharf).

const SCENES_WITH_WORLD: Array[String] = [
	"res://src/features/boss_arena/boss_arena.tscn",
	"res://src/features/dungeon/dungeon_world.tscn",
]


func test_the_arenas_and_the_dungeon_keep_their_world_text_sharp() -> void:
	for scene_path in SCENES_WITH_WORLD:
		var state := (load(scene_path) as PackedScene).get_state()
		var camera_path := NodePath()
		for node_index in state.get_node_count():
			if state.get_node_name(node_index) != &"WorldTextOversampling":
				continue
			for property_index in state.get_node_property_count(node_index):
				if state.get_node_property_name(node_index, property_index) == &"camera":
					camera_path = state.get_node_property_value(node_index, property_index)
		assert_eq(camera_path, NodePath("../Camera"), scene_path)
