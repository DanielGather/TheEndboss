extends GutTest

# Neu (PRD Schmiede-Kunstwerke 3, Runde 3; rundere Optik mit Daniel vom 15.11.2026): Ein Blink
# lässt Flammen auf Spur und Boden steigen; sie sprühen so lange, wie die Spur brennt, und
# verschwinden danach.

var _def: PhaseEmberEffectDef


func before_all() -> void:
	var pool := (
		load("res://src/config/crafting/forge_artwork_effect_pool.tres") as ArtworkEffectPool
	)
	_def = pool.get_effect("phase_ember") as PhaseEmberEffectDef


func _view() -> PhaseEmberView:
	return (
		add_child_autofree(PhaseEmberView.create(_def, PhaseEmber.create(_def))) as PhaseEmberView
	)


func test_a_blink_lights_flames_on_trail_and_ground() -> void:
	var view := _view()

	view.on_blink(Vector2.ZERO, Vector2(300.0, 0.0))

	assert_eq(view.get_flame_count(), 2, "Spur und Boden")


func test_the_flames_go_out_after_the_burn_time() -> void:
	var view := _view()
	view.on_blink(Vector2.ZERO, Vector2(300.0, 0.0))

	view.advance(_def.trail_duration_ms)
	assert_eq(view.get_flame_count(), 2, "die letzten Flammen steigen noch")
	view.advance(PhaseEmberView.FLAME_LIFETIME_S * 1000.0)

	assert_eq(view.get_flame_count(), 0)


func test_the_view_glows_additively() -> void:
	var view := _view()

	assert_true(view.material is CanvasItemMaterial)
	assert_eq((view.material as CanvasItemMaterial).blend_mode, CanvasItemMaterial.BLEND_MODE_ADD)
