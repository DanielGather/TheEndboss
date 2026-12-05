extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 7): Jeder Baum hat in seiner Glyphe eigene Farben für
# gewählte und wählbare Knoten und die Pfeile (MasteryGlyphLayout, Regel 14); der Feuerball bleibt
# bei den Feuerfarben von vorher. Gewählte und wählbare Ränder heben sich mit mindestens 3 : 1 vom
# Hintergrund der Knoten ab (Bedienelemente, WCAG 1.4.11).

const POOL_PATH: String = "res://src/config/mastery/mastery_pool_config.tres"
const UI_PATH: String = "res://src/config/mastery/mastery_ui_config.tres"

var _pool: MasteryPoolConfig
var _ui: MasteryUiConfig


func before_all() -> void:
	_pool = load(POOL_PATH) as MasteryPoolConfig
	_ui = load(UI_PATH) as MasteryUiConfig


func _contrast(first: Color, second: Color) -> float:
	var a := first.srgb_to_linear().get_luminance()
	var b := second.srgb_to_linear().get_luminance()
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)


func test_the_fireball_keeps_its_fire_colors() -> void:
	var layout := _pool.get_tree(&"fireball").glyph_layout

	assert_eq(layout.chosen_color, Color(1.0, 0.45, 0.1, 1.0))
	assert_eq(layout.available_color, Color(1.0, 0.82, 0.4, 1.0))
	assert_eq(layout.line_open_color, Color(0.85, 0.66, 0.3, 1.0))
	assert_eq(layout.line_active_color, Color(1.0, 0.55, 0.15, 1.0))


func test_chain_lightning_and_pulse_have_their_own_colors() -> void:
	var fire := _pool.get_tree(&"fireball").glyph_layout.chosen_color
	var chain := _pool.get_tree(&"chain_lightning").glyph_layout
	var pulse := _pool.get_tree(&"pulse").glyph_layout

	assert_ne(chain.chosen_color, fire)
	assert_ne(pulse.chosen_color, fire)
	assert_ne(chain.chosen_color, pulse.chosen_color)


func test_chosen_and_available_borders_stand_out_from_the_node_background() -> void:
	for tree in _pool.trees:
		var layout := tree.glyph_layout
		for color: Color in [layout.chosen_color, layout.available_color, layout.line_active_color]:
			assert_gt(
				_contrast(color, _ui.node_background_color),
				3.0,
				"%s: %s" % [tree.ability_id, color]
			)


func test_the_config_with_tree_colors_takes_the_colors_of_the_layout() -> void:
	var layout := _pool.get_tree(&"chain_lightning").glyph_layout

	var colored := _ui.with_tree_colors(layout)

	assert_eq(colored.chosen_color, layout.chosen_color)
	assert_eq(colored.available_color, layout.available_color)
	assert_eq(colored.line_open_color, layout.line_open_color)
	assert_eq(colored.line_active_color, layout.line_active_color)
	assert_eq(colored.node_size_px, _ui.node_size_px)
	assert_ne(_ui.chosen_color, layout.chosen_color, "die Config selbst bleibt unverändert")


func test_a_chosen_node_of_the_chain_tree_glows_in_its_color() -> void:
	var tree := _pool.get_tree(&"chain_lightning")
	var glyph := add_child_autofree(MasteryGlyph.new()) as MasteryGlyph
	var progress := AbilityMasteryProgress.create(&"chain_lightning", 200, [0] as Array[int])

	glyph.show_tree(tree, progress, progress, _ui, Vector2i(-1, -1))

	var style := glyph.get_buttons()[0].get_theme_stylebox(&"normal") as StyleBoxFlat
	assert_eq(style.border_color, tree.glyph_layout.chosen_color)
